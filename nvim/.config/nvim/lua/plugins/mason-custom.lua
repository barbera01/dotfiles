return {
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        -- gopls is installed outside Mason and resolved from PATH.
        "stylua",
        "shfmt",
        "lua-language-server",
        "bash-language-server",
        "terraform-ls",
        "tflint",
        "yaml-language-server",
        "json-lsp",
        "marksman",
        "prettier",
        "eslint_d",
        "typescript-language-server",
        "debugpy",
      },
    },
  },
  {
    "mason-org/mason-lspconfig.nvim",
    opts = {
      -- gopls is intentionally omitted because it is managed externally.
      ensure_installed = {
        "lua_ls",
        "bashls",
        "terraformls",
        "yamlls",
        "jsonls",
        "marksman",
        "ts_ls",
        "pyright", -- Python LSP
        "ruff", -- Python linter/formatter (also acts as LSP)
      },
    },
  },
}
