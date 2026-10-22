-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.g.mapleader = " "
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/site")
vim.opt.clipboard = "unnamedplus"
vim.opt.cursorline = true
vim.opt.cursorlineopt = "number,line"
vim.opt.smoothscroll = true
vim.opt.termguicolors = true
vim.opt.winborder = "rounded"
vim.opt.fillchars = {
  eob = " ",
  fold = " ",
  foldclose = "",
  foldopen = "",
  foldsep = " ",
  diff = "╱",
}

vim.g.lazyvim_cmp = "blink.cmp"

-- LazyVim defaults this to true, which disables Copilot's inline ghost-text
-- suggestions in favor of routing them through the completion menu (via the
-- "coding.blink" extra + blink-copilot, neither of which is set up here).
-- We want real inline ghost text instead, so turn it back off.
vim.g.ai_cmp = false
