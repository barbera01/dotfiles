local M = {}

---Wrap a completion backend with a single-request guard.
---@param backend table
function M.guard(backend)
  local complete = backend.complete
  local busy = false
  backend.complete = function(context, callback)
    if busy then
      callback({})
      return
    end

    busy = true
    local bufnr = vim.api.nvim_get_current_buf()
    local tick = vim.api.nvim_buf_get_changedtick(bufnr)
    local cursor = vim.api.nvim_win_get_cursor(0)
    local ok, err = pcall(complete, context, function(items)
      busy = false
      if
        vim.api.nvim_get_current_buf() ~= bufnr
        or vim.api.nvim_buf_get_changedtick(bufnr) ~= tick
        or not vim.deep_equal(vim.api.nvim_win_get_cursor(0), cursor)
        or vim.fn.mode() ~= "i"
      then
        callback({})
        return
      end
      callback(items)
    end)
    if not ok then
      busy = false
      callback({})
      vim.notify("NPU completion failed: " .. tostring(err), vim.log.levels.ERROR)
    end
  end
end

return M
