return {
  {
    "github/copilot.vim",
    lazy = false,
    keys = {
      { "<leader>aps", "<cmd>Copilot status<CR>", desc = "Copilot status" },
      { "<leader>ape", "<cmd>Copilot enable<CR>", desc = "Enable inline suggestions" },
      { "<leader>apd", "<cmd>Copilot disable<CR>", desc = "Disable inline suggestions" },
      { "<leader>apl", "<cmd>Copilot setup<CR>", desc = "Sign in to Copilot" },
      { "<leader>app", "<cmd>Copilot panel<CR>", desc = "Suggestion panel" },
    },
    init = function()
      vim.g.copilot_no_tab_map = true
    end,
    config = function()
      vim.keymap.set("i", "<C-g>j", "<Plug>(copilot-next)", { desc = "Next Copilot suggestion" })
      vim.keymap.set("i", "<C-g>k", "<Plug>(copilot-previous)", { desc = "Previous Copilot suggestion" })
      vim.keymap.set("i", "<C-g>l", "<Plug>(copilot-accept-line)", { desc = "Accept Copilot line" })
      vim.keymap.set("i", "<C-g>e", "<Plug>(copilot-dismiss)", { desc = "Dismiss Copilot suggestion" })
    end,
  },
  {
    "saghen/blink.cmp",
    optional = true,
    opts = function(_, opts)
      opts.keymap = opts.keymap or {}
      local tab = opts.keymap["<Tab>"]
      if tab == nil then
        tab = require("blink.cmp.keymap.presets").get(opts.keymap.preset or "default")["<Tab>"]
          or { "fallback" }
      end
      if tab == false then
        return
      end
      tab = vim.deepcopy(tab)
      table.insert(tab, 1, function()
        if vim.fn.exists(":Copilot") == 0 then
          return
        end
        local keys = vim.fn["copilot#Accept"]("")
        if keys ~= "" then
          vim.api.nvim_feedkeys(keys, "n", false)
          return true
        end
      end)
      opts.keymap["<Tab>"] = tab
    end,
  },
}
