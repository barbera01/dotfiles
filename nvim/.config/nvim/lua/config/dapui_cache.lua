-- Cache only dap-ui reads, never nvim-dap's transport or installed plugin files.
local M = {}

function M.wrap(client, session_factory)
  local request = client.request.variables
  local cache, generation = {}, 0
  local last_session, last_frame
  local function clear()
    cache = {}
    generation = generation + 1
  end

  for _, event in ipairs({
    -- client.listen prefixes "event_" itself for event names.
    "initialized", "stopped", "continued", "terminated",
    "exited", "invalidated", "scopes", "evaluate", "setVariable",
    "setExpression", "continue", "next", "stepIn", "stepOut", "stepBack",
    "reverseContinue", "restart", "restartFrame", "disconnect",
  }) do
    client.listen[event](clear, { before = true })
  end

  -- dap-ui suppresses its own response listeners, so clear before its writes too.
  for _, command in ipairs({ "evaluate", "setVariable", "setExpression" }) do
    local original = client.request[command]
    client.request[command] = function(args)
      clear()
      local result = original(args)
      clear()
      return result
    end
  end

  client.request.variables = function(args)
    local session = session_factory()
    local frame = session and session.current_frame
    if session ~= last_session or frame ~= last_frame then
      clear()
      last_session, last_frame = session, frame
    end
    -- Do not reuse data while the target is running.
    if not session or not session.stopped_thread_id then
      return request(args)
    end
    local key = vim.json.encode({
      args.variablesReference, args.filter or "", args.start or 0,
      args.count or 0, args.format or {},
    })
    if cache[key] then
      return vim.deepcopy(cache[key])
    end
    local version = generation
    local result = request(args)
    -- Requests yield; a stop/frame/session change can happen before completion.
    if version == generation and session_factory() == session
      and session.current_frame == frame and session.stopped_thread_id then
      cache[key] = vim.deepcopy(result)
    end
    return result
  end
  return client
end

function M.setup()
  if M.installed then
    return
  end
  local factory = require("dapui.client")
  package.loaded["dapui.client"] = function(session_factory, ...)
    return M.wrap(factory(session_factory, ...), session_factory)
  end
  M.installed = true
end

return M
