-- SSH tunnels: the hosts in ~/.ssh/config with forwards, plus any other `ssh -N`
-- already running. ssh runs detached, so tunnels outlive nvim and ones started
-- elsewhere can still be disconnected here.
local M = {}

M.config = vim.fs.joinpath(vim.uv.os_homedir(), ".ssh", "config")

local forward_kinds = { localforward = "L", remoteforward = "R", dynamicforward = "D" }

-- Pids disconnected on purpose, so their exit is not reported as a drop.
local stopping = {}

local function configured_hosts()
  local hosts, current = {}, {}
  for _, line in ipairs(vim.fn.filereadable(M.config) == 1 and vim.fn.readfile(M.config) or {}) do
    local key, value = line:match("^%s*(%a+)[%s=]+(.-)%s*$")
    key = key and key:lower()
    if key == "host" or key == "match" then
      current = {}
      for _, name in ipairs(key == "host" and vim.split(value, "%s+", { trimempty = true }) or {}) do
        if not name:find("[*?!]") then
          table.insert(current, { host = name, forwards = {}, ports = {} })
        end
      end
      vim.list_extend(hosts, current)
    elseif forward_kinds[key] then
      for _, host in ipairs(current) do
        table.insert(host.forwards, forward_kinds[key] .. " " .. value:gsub("%s+", " → "))
        -- A remote forward listens on the far end, so there is no port to check here.
        if key ~= "remoteforward" then
          table.insert(host.ports, value:match("^%S+"):match("(%d+)$"))
        end
      end
    end
  end
  return vim.tbl_filter(function(host)
    return #host.forwards > 0
  end, hosts)
end

-- Win32_Process is the only way to see another process's command line.
local function tunnel_processes(done)
  vim.system({
    "powershell.exe", "-NoLogo", "-NoProfile", "-Command",
    "Get-CimInstance Win32_Process -Filter \"Name='ssh.exe'\" | ForEach-Object { \"{0}`t{1}\" -f $_.ProcessId, $_.CommandLine }",
  }, { text = true }, vim.schedule_wrap(function(result)
    local processes = {}
    for line in (result.stdout or ""):gmatch("[^\r\n]+") do
      local pid, command = line:match("^(%d+)\t(.*)$")
      local args = vim.split(command or "", "%s+", { trimempty = true })
      local is_tunnel = vim.iter(args):any(function(arg)
        return arg:match("^%-%a*N%a*$") ~= nil
      end)
      if is_tunnel then
        table.insert(processes, { pid = tonumber(pid), host = args[#args]:gsub('"', "") })
      end
    end
    done(processes)
  end))
end

-- Returns the ports each pid listens on, as { [pid] = { [port] = true } }.
local function listening_ports(done)
  vim.system({ "netstat", "-ano" }, { text = true }, vim.schedule_wrap(function(result)
    local listening = {}
    for port, pid in (result.stdout or ""):gmatch("TCP%s+%S-:(%d+)%s+%S+%s+LISTENING%s+(%d+)") do
      pid = tonumber(pid)
      listening[pid] = listening[pid] or {}
      listening[pid][port] = true
    end
    done(listening)
  end))
end

local function is_listening(pid, ports, listening)
  return vim.iter(ports):all(function(port)
    return listening[pid] ~= nil and listening[pid][port] == true
  end)
end

-- Calls done with a list of { host, forwards, ports, pid?, state }, where state
-- is "up", "connecting" or "down".
function M.list(done)
  tunnel_processes(function(processes)
    listening_ports(function(listening)
      local items, seen = {}, {}
      local hosts = configured_hosts()
      for _, host in ipairs(hosts) do
        seen[host.host] = host
      end
      for _, process in ipairs(processes) do
        local host = seen[process.host] or { forwards = {}, ports = {} }
        table.insert(items, {
          host = process.host,
          pid = process.pid,
          forwards = host.forwards,
          ports = host.ports,
          state = is_listening(process.pid, host.ports, listening) and "up" or "connecting",
        })
        host.running = true
      end
      for _, host in ipairs(hosts) do
        if not host.running then
          table.insert(items, { host = host.host, forwards = host.forwards, ports = host.ports, state = "down" })
        end
      end
      for _, item in ipairs(items) do
        item.text = item.host .. " " .. table.concat(item.forwards, " ")
      end
      done(items)
    end)
  end)
end

local function start(item)
  -- ssh is detached, so it has no stderr to read and logs its errors here instead.
  local log = vim.fs.joinpath(vim.fn.stdpath("state"), "ssh-tunnel-" .. item.host .. ".log")
  vim.fn.delete(log)
  vim.notify("Connecting " .. item.host .. "...")

  local exited = false
  local process
  process = vim.system({
    "ssh", "-F", M.config, "-N", "-T",
    "-o", "BatchMode=yes",
    "-o", "ExitOnForwardFailure=yes",
    "-o", "ConnectTimeout=10",
    "-E", log,
    item.host,
  }, { detach = true }, vim.schedule_wrap(function(result)
    exited = true
    if stopping[process.pid] then
      stopping[process.pid] = nil
      return
    end
    local reason = vim.fn.filereadable(log) == 1 and table.concat(vim.fn.readfile(log), "\n") or ""
    vim.notify(("SSH tunnel %s closed (exit %d)\n%s"):format(item.host, result.code, reason), vim.log.levels.ERROR)
  end))

  if #item.ports == 0 then
    return
  end
  local function wait(tries)
    if exited then
      return
    end
    listening_ports(function(listening)
      if is_listening(process.pid, item.ports, listening) then
        vim.notify(item.host .. " connected")
      elseif tries == 0 then
        vim.notify(item.host .. " is still connecting", vim.log.levels.WARN)
      else
        vim.defer_fn(function()
          wait(tries - 1)
        end, 500)
      end
    end)
  end
  wait(30)
end

-- ExitOnForwardFailure does not catch a port already in use: Windows lets ssh
-- bind it a second time, and connections then land on either listener.
function M.connect(item)
  listening_ports(function(listening)
    for pid, ports in pairs(listening) do
      for _, port in ipairs(item.ports) do
        if ports[port] then
          return vim.notify(("Not connecting %s: port %s is in use by pid %d"):format(item.host, port, pid), vim.log.levels.ERROR)
        end
      end
    end
    start(item)
  end)
end

function M.disconnect(item)
  stopping[item.pid] = true
  local ok, err = vim.uv.kill(item.pid, "sigterm")
  if ok then
    vim.notify(item.host .. " disconnected")
  else
    stopping[item.pid] = nil
    vim.notify(("Could not disconnect %s: %s"):format(item.host, err), vim.log.levels.ERROR)
  end
end

local state_display = {
  up = { "●", "DiagnosticOk" },
  connecting = { "◌", "DiagnosticWarn" },
  down = { "○", "Comment" },
}

-- Enter toggles every selected tunnel, or the one under the cursor.
function M.pick(opts)
  opts = opts or {}
  M.list(function(items)
    if opts.filter then
      items = vim.tbl_filter(opts.filter, items)
    end
    if #items == 0 then
      return vim.notify(opts.empty or "No SSH tunnels found")
    end
    Snacks.picker({
      title = opts.title or "SSH Tunnels",
      items = items,
      layout = { preset = "select" },
      format = function(item)
        local icon, hl = unpack(state_display[item.state])
        return {
          { icon .. " ", hl },
          { item.host, "Function" },
          { "  " .. table.concat(item.forwards, ", "), "Comment" },
          { item.pid and ("  pid " .. item.pid) or "", "Special" },
        }
      end,
      confirm = function(picker)
        local selected = picker:selected({ fallback = true })
        picker:close()
        for _, item in ipairs(selected) do
          if item.pid then
            M.disconnect(item)
          else
            M.connect(item)
          end
        end
      end,
    })
  end)
end

return M
