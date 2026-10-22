return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      -- Surface diagnostics only on the active line to keep buffers calm.
      diagnostics = {
        severity_sort = true,
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "󰅚 ",
            [vim.diagnostic.severity.WARN] = "󰀪 ",
            [vim.diagnostic.severity.INFO] = "󰋽 ",
            [vim.diagnostic.severity.HINT] = "󰌶 ",
          },
        },
        underline = true,
        update_in_insert = false,
        virtual_text = {
          current_line = true,
          severity = { min = vim.diagnostic.severity.HINT },
          source = "if_many",
          spacing = 3,
          prefix = "●",
        },
        float = {
          border = "rounded",
          focusable = true,
          header = "",
          prefix = "",
          source = true,
        },
      },
      codelens = {
        enabled = true,
      },
    },
  },
}
