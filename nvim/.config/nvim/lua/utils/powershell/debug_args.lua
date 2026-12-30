local M = {}

function M.prompt(abort)
  -- PSES joins the args array into PowerShell command text. Keep the input
  -- intact instead of splitting on spaces and breaking quoted values/expressions.
  -- Do not persist arguments: they may contain sensitive values.
  local thread = coroutine.running()
  vim.ui.input({ prompt = "PowerShell arguments (e.g. -CalibrateAndFill): " }, function(input)
    local args = input == nil and abort or (vim.trim(input) == "" and {} or { input })
    -- Schedule even for synchronous input backends, so the DAP coroutine has
    -- yielded before it is resumed.
    vim.schedule(function()
      local ok, err = coroutine.resume(thread, args)
      if not ok then
        vim.notify("PowerShell argument prompt failed: " .. tostring(err), vim.log.levels.ERROR)
      end
    end)
  end)
  return coroutine.yield()
end

return M
