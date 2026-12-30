-- Temporary, opt-in diagnostics. Never records variable names or values.
local M = {}
local stop

function M.toggle()
  if stop then
    stop()
    stop = nil
    vim.notify("DAP timing disabled")
    return
  end

  local dap = require("dap")
  local session = dap.session()
  if not session then
    vim.notify("Pause at a breakpoint first", vim.log.levels.WARN)
    return
  end
  local original = session.request
  local pending = {}
  local wrapper = function(self, command, arguments, callback)
    if command == "variables" then
      pending[self.seq] = vim.uv.hrtime()
    end
    -- Preserve nvim-dap's callback and coroutine behavior unchanged.
    return original(self, command, arguments, callback)
  end
  session.request = wrapper

  dap.listeners.before.variables["local_dap_timing"] = function(current, err, _, _, seq)
    if current ~= session or not pending[seq] then
      return
    end
    local elapsed = (vim.uv.hrtime() - pending[seq]) / 1e6
    pending[seq] = nil
    vim.notify(("DAP variables response: %.0f ms%s"):format(elapsed, err and " (failed)" or ""))
  end

  stop = function()
    if session.request == wrapper then
      session.request = original
    end
    dap.listeners.before.variables["local_dap_timing"] = nil
  end
  vim.notify("DAP timing enabled: expand an unexpanded variable")
end

return M
