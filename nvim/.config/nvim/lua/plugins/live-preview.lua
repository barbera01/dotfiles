return {
  {
    "brianhuster/live-preview.nvim",
    cmd = { "LivePreview" },
    keys = {
      { "<leader>lp", "<cmd>LivePreview start<cr>", desc = "Live Preview: Start" },
      { "<leader>lc", "<cmd>LivePreview close<cr>", desc = "Live Preview: Close" },
    },
  },
}
