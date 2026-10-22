return {
  "andy/mpwrap.nvim",
  dir = "~/repos/local/mpr-nvim-wrap",
  dev = true,
  config = function()
    require("mpwrap").setup({
      panel_width = 50,
      keymaps = true,
    })

    -- Recommended keybindings
    vim.keymap.set("n", "<leader>mp", ":MpWrapToggle<CR>", { desc = "MPWrap MicroPython panel" })
  end,
}
