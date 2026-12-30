-- No kitty-protocol terminal / magick under WSL; silence the image health errors
return {
  {
    "folke/snacks.nvim",
    opts = { image = { enabled = false } },
  },
}
