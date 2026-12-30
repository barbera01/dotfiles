-- PowerShell LSP, formatting/lint diagnostics, and DAP via PowerShell Editor Services.
-- The Mason-managed PSES bundle is started with Windows PowerShell 5.1.

-- nvim launched from pwsh 7 inherits its PSModulePath, which makes Windows
-- PowerShell autoload pwsh 7's core modules and miss the 5.1 user module dir.
local function windows_powershell_module_path()
  local paths, seen = {}, {}
  for _, path in ipairs(vim.split(vim.env.PSModulePath or "", ";", { trimempty = true })) do
    local lower = path:lower()
    if not (lower:find("\\windowsapps\\microsoft.powershell_", 1, true) or lower:find("\\program files\\powershell\\", 1, true)) then
      local s = lower:find("[/\\]powershell[/\\]modules[/\\]?$")
      if s and lower:sub(1, s):find("documents[/\\]$") then
        path = path:sub(1, s) .. "WindowsPowerShell" .. path:sub(s + #"\\PowerShell")
      end
      if not seen[path:lower()] then
        seen[path:lower()] = true
        table.insert(paths, path)
      end
    end
  end
  return table.concat(paths, ";")
end

-- Listing every command takes a few seconds, so do it once per nvim session.
local command_items
-- Get-Help starts a process each time, so keep every page it returns.
local help_pages = {}

local function preview_help(ctx)
  local preview, item = ctx.preview, ctx.item
  local function show(lines)
    if preview.item == item and preview.win:valid() then
      preview:set_lines(lines)
    end
  end

  preview:reset()
  preview:set_title(item.name)
  if help_pages[item.name] then
    return show(help_pages[item.name])
  end
  show({ "Loading help..." })
  local width = math.max(vim.api.nvim_win_get_width(ctx.win) - 2, 60)
  -- Wait for the cursor to settle so scrolling the list starts no processes.
  vim.defer_fn(function()
    if preview.item ~= item then
      return
    end
    -- Passed through the environment because names such as % and ? need quoting.
    vim.system({
      "powershell.exe", "-NoLogo", "-NoProfile", "-NonInteractive", "-Command",
      "Get-Help -Name $env:PS_HELP_NAME -Full | Out-String -Width " .. width,
    }, {
      text = true,
      env = { PSModulePath = windows_powershell_module_path(), PS_HELP_NAME = item.name },
    }, vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        return show(vim.split(result.stderr or "Get-Help failed.", "\r?\n"))
      end
      help_pages[item.name] = vim.split(vim.trim(result.stdout), "\r?\n")
      show(help_pages[item.name])
    end))
  end, 150)
end

local show_commands

local function select_module(current)
  local counts = {}
  for _, item in ipairs(command_items) do
    counts[item.module] = (counts[item.module] or 0) + 1
  end
  local modules = vim.tbl_keys(counts)
  table.sort(modules, function(a, b)
    return a:lower() < b:lower()
  end)
  table.insert(modules, 1, false)
  vim.ui.select(modules, {
    prompt = "PowerShell Module",
    format_item = function(module)
      if not module then
        return ("All modules (%d)"):format(#command_items)
      end
      return ("%s (%d)"):format(module == "" and "No module" or module, counts[module])
    end,
  }, function(module)
    -- Cancelling goes back to the list it was opened from.
    if module == nil then
      module = current
    end
    show_commands(module or nil)
  end)
end

show_commands = function(module)
  local items = command_items
  if module then
    items = vim.tbl_filter(function(item)
      return item.module == module
    end, items)
  end
  local keys = { ["<a-m>"] = { "pick_module", mode = { "n", "i" } } }
  Snacks.picker({
    title = ("PowerShell 5.1 Commands: %s (<a-m> module)"):format(module == "" and "No module" or module or "All"),
    items = items,
    preview = preview_help,
    format = function(item)
      return {
        { item.name, "Function" },
        { "  " .. item.kind, "Comment" },
        { "  " .. item.module, "Special" },
      }
    end,
    actions = {
      pick_module = function(picker)
        picker:close()
        vim.schedule(function()
          select_module(module)
        end)
      end,
    },
    win = { input = { keys = keys }, list = { keys = keys } },
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.api.nvim_put({ item.name }, "c", true, true)
      end
    end,
  })
end

local function with_commands(show)
  if command_items then
    return show()
  end
  vim.notify("Loading PowerShell commands...")
  vim.system({
    "powershell.exe", "-NoLogo", "-NoProfile", "-Command",
    "Get-Command -CommandType Cmdlet,Function,Alias | ForEach-Object { \"{0}`t{1}`t{2}\" -f $_.Name, $_.CommandType, $_.Source }",
  }, { text = true, env = { PSModulePath = windows_powershell_module_path() } }, vim.schedule_wrap(function(result)
    if result.code ~= 0 then
      return vim.notify("Get-Command failed: " .. (result.stderr or ""), vim.log.levels.ERROR)
    end
    command_items = {}
    for line in result.stdout:gmatch("[^\r\n]+") do
      local name, kind, module = line:match("^([^\t]+)\t([^\t]*)\t?(.*)$")
      if name then
        table.insert(command_items, { text = name .. " " .. module, name = name, kind = kind, module = module })
      end
    end
    show()
  end))
end

-- The LSP's PowerShell console, shown by the dap-ui element in the plugin config.
local console_buf

local function show_console(term)
  console_buf = term.buf
  -- dap-ui only re-reads element buffers on its own triggers.
  pcall(function()
    for _, layout in ipairs(require("dapui.windows").layouts) do
      layout:force_buffers(false)
    end
  end)
end

-- Runs the visual selection in the console, like F8 in VS Code. Not the
-- plugin's eval(): it reads the selection with col("'>"), which is out of range
-- for a linewise selection.
local function run_selection()
  local util = require("powershell.util")
  local client_id = util.clients_id[vim.api.nvim_get_current_buf()]
  local client = client_id and vim.lsp.get_client_by_id(client_id)
  local term = client_id and util.terms[client_id]
  if not (client and term and client.initialized) then
    return vim.notify("PowerShell language server has not started yet.", vim.log.levels.WARN)
  end
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
  vim.cmd.normal({ args = { "\27" }, bang = true })

  require("dapui").open({ layout = 2 })
  show_console(term)
  -- A terminal window only follows new output with its cursor on the last line.
  for _, win in ipairs(vim.fn.win_findbuf(term.buf)) do
    vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(term.buf), 0 })
  end
  client:request("evaluate", { expression = table.concat(lines, "\n") }, util.noop, 0)
end

return {
  -- Tree-sitter highlighting instead of Vim's regex ps1 syntax file.
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "powershell" } },
  },
  -- Names the visual mode <leader>p group; which-key hides it where it is empty.
  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>p", group = "powershell", mode = "x" } } },
  },
  -- Mason auto-enables every installed server. powershell.nvim owns the PSES
  -- instance because it also exposes its debug service and console terminal.
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        powershell_es = false,
      },
    },
  },
  {
    "TheLeoP/powershell.nvim",
    ft = "ps1",
    dependencies = { "mfussenegger/nvim-dap", "rcarriga/nvim-dap-ui" },
    init = function()
      -- @variable is the plain foreground colour; give $variables their own.
      -- Re-applied on ColorScheme because loading a scheme clears it.
      local function variable_colour()
        vim.api.nvim_set_hl(0, "@variable.powershell", { link = "Identifier" })
      end
      variable_colour()
      vim.api.nvim_create_autocmd("ColorScheme", { callback = variable_colour })
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "ps1",
        callback = function(args)
          -- Layout 2 is the console panel in plugins/dap-ui.lua.
          vim.keymap.set("n", "<leader>dt", function()
            require("dapui").toggle({ layout = 2 })
          end, { buffer = args.buf, desc = "Toggle PowerShell console" })
          vim.keymap.set("n", "<leader>sp", function()
            with_commands(show_commands)
          end, { buffer = args.buf, desc = "Search PowerShell commands" })
          vim.keymap.set("n", "<leader>sP", function()
            with_commands(select_module)
          end, { buffer = args.buf, desc = "Search PowerShell commands by module" })
          vim.keymap.set("x", "<leader>pp", function()
            require("utils.powershell.splat").to_splat()
          end, { buffer = args.buf, desc = "PowerShell: Convert to splatting" })
          vim.keymap.set("x", "<leader>pr", run_selection, { buffer = args.buf, desc = "PowerShell: Run selection" })
          vim.keymap.set("x", "<F8>", run_selection, { buffer = args.buf, desc = "PowerShell: Run selection" })
        end,
      })
    end,
    config = function(_, opts)
      -- PSES (LSP and DAP) is spawned as a child of nvim, inheriting this.
      vim.env.PSModulePath = windows_powershell_module_path()
      -- powershell.nvim starts its LSP with -LanguageServiceOnly and spawns a
      -- cold PSES for every debug session (~15 s to a breakpoint vs ~7.5 s).
      -- Let the LSP's PSES host the debug service too, so F5 reuses it and
      -- there is only ever one PowerShell console.
      local jobstart = vim.fn.jobstart
      vim.fn.jobstart = function(cmd, ...)
        if type(cmd) == "table" and vim.tbl_contains(cmd, "-LanguageServiceOnly") then
          cmd = vim.tbl_filter(function(arg)
            return arg ~= "-LanguageServiceOnly"
          end, cmd)
        end
        return jobstart(cmd, ...)
      end
      require("powershell").setup(opts)

      local dap = require("dap")
      local util = require("powershell.util")

      -- Keep the plugin's normal current-file launch and add an explicit args
      -- option to the configuration picker used by <leader>dc.
      dap.configurations.ps1 = dap.configurations.ps1 or {}
      local args_config_name = "PowerShell: Current file with arguments"
      local has_args_config = false
      for _, configuration in ipairs(dap.configurations.ps1) do
        has_args_config = has_args_config or configuration.name == args_config_name
      end
      if not has_args_config then
        table.insert(dap.configurations.ps1, {
          type = "ps1",
          request = "launch",
          name = args_config_name,
          script = "${file}",
          cwd = "${fileDirname}",
          args = function()
            return require("utils.powershell.debug_args").prompt(dap.ABORT)
          end,
        })
      end

      -- PSES does not use DAP's `runInTerminal`, so script output goes to the
      -- LSP's PowerShell console. Show that console as a dap-ui element so it
      -- opens and hides with dap-ui and keeps its output after a session ends.
      local placeholder = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_buf_set_lines(placeholder, 0, -1, false, { "PowerShell console appears here once a debug session starts." })
      vim.bo[placeholder].modifiable = false
      require("dapui").register_element("powershell_console", {
        render = function() end,
        buffer = function()
          if console_buf and vim.api.nvim_buf_is_valid(console_buf) then
            return console_buf
          end
          return placeholder
        end,
        allow_without_session = true,
      })

      local function show_clean_console(term)
        show_console(term)
        -- Start each run with an empty console. Not Clear-Host: PSES turns that
        -- into an editor/clearTerminal request. No leading Esc either: Esc then
        -- "[" is read as a terminal escape sequence and mangles the command.
        vim.api.nvim_chan_send(term.channel, "[System.Console]::Clear()\r")
        local scrollback = vim.bo[term.buf].scrollback
        vim.bo[term.buf].scrollback = 1
        vim.defer_fn(function()
          if vim.api.nvim_buf_is_valid(term.buf) then
            vim.bo[term.buf].scrollback = scrollback
          end
        end, 500)
      end

      -- Attach to the LSP's debug service, waiting for the language server if
      -- F5 is pressed before it has started.
      dap.adapters.ps1 = function(on_config)
        local buf = vim.api.nvim_get_current_buf()
        local function attach(tries)
          local client_id = util.clients_id[buf]
          local term = client_id and util.terms[client_id]
          local client = client_id and vim.lsp.get_client_by_id(client_id)
          local details = util.all_session_details[require("powershell.config").config.root_dir(buf)]
          -- Connecting before the LSP handshake finishes crashes PSES with a
          -- NullReferenceException in CreateDebugServerWithLanguageServer.
          if term and client and client.initialized and details and details.debugServicePipeName then
            return vim.defer_fn(function()
              show_clean_console(term)
              -- The first session after the LSP starts can be slow to answer.
              on_config({
                type = "pipe",
                pipe = details.debugServicePipeName,
                options = { initialize_timeout_sec = 20 },
              })
            end, 500)
          end
          if tries == 0 then
            return vim.notify("PowerShell language server did not start, so there is nothing to debug with.", vim.log.levels.ERROR)
          end
          if tries == 600 then
            vim.notify("Waiting for the PowerShell language server...")
          end
          vim.defer_fn(function()
            attach(tries - 1)
          end, 100)
        end
        attach(600)
      end
      -- .vscode/launch.json configs use VS Code's name for the adapter.
      dap.adapters.PowerShell = dap.adapters.ps1

      -- When a script finishes, dap closes the pipe without a disconnect request,
      -- and PSES only reopens its debug service after one. The LSP's PSES outlives
      -- each session, so without this every later run times out on the pipe.
      dap.listeners.before.event_terminated["powershell_disconnect"] = function(session)
        if session.config.type == "ps1" or session.config.type == "PowerShell" then
          session:request("disconnect", { restart = false }, function() end)
        end
      end
    end,
    opts = {
      bundle_path = vim.fn.stdpath("data") .. "/mason/packages/powershell-editor-services",
      shell = "powershell.exe",
      handlers = {
        -- `cls`/Clear-Host in the console sends this as a notification, which
        -- has no buffer, so the plugin's lookup by ctx.bufnr asserts. Find the
        -- console by LSP client instead.
        ["editor/clearTerminal"] = function(err, _, ctx)
          local term = not err and require("powershell.util").terms[ctx.client_id]
          if term then
            vim.api.nvim_chan_send(term.channel, "[System.Console]::Clear()\r")
          end
        end,
      },
      settings = {
        powershell = {
          codeFormatting = { preset = "OTBS" },
          scriptAnalysis = { enable = true },
        },
      },
    },
  },
}
