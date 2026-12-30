-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.g.mapleader = " "
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/site")
vim.opt.clipboard = "unnamedplus"

-- Disable problematic LSP servers in Mason
vim.g.lazyvim_cmp = "blink.cmp"

-- Steady cursor, shape per mode. Under herdr (native host cursor) every repaint
-- from animating panes restarts the terminal's blink timer, which reads as
-- constant blinking; blinkon0 makes nvim ask for a non-blinking cursor.
vim.opt.guicursor = "n-v-c-sm:block-blinkon0,i-ci-ve:ver25-blinkon0,r-cr-o:hor20-blinkon0"
