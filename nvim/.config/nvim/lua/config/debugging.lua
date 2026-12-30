local M = {}

-- dap resolves ${file} and the filetype from the current buffer, so starting
-- from a panel such as the PowerShell console would debug the panel.
local function focus_source_window()
  if vim.bo.buftype == "" then
    return
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "" then
      return vim.api.nvim_set_current_win(win)
    end
  end
end

function M.continue_or_start()
  local dap = require("dap")
  if not dap.session() then
    focus_source_window()
  end
  dap.continue()
end

function M.terminate_and_close_ui()
  require("dap").terminate()
  require("dapui").close()
end

return M
