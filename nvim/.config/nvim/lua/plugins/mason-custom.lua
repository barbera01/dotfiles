return {
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      -- dotnet extra pulls these in, but they need the dotnet SDK (not installed)
      if vim.fn.executable("dotnet") == 0 then
        local skip = { csharpier = true, fantomas = true }
        opts.ensure_installed = vim.tbl_filter(function(p)
          return not skip[p]
        end, opts.ensure_installed or {})
      end
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, {
        -- Remove nil and gopls from auto-install to prevent errors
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
        -- PSES bundle for powershell.nvim (LSP + interactive dap debugging)
        "powershell-editor-services",
      })
      opts.blacklist = { "nil", "gopls" }
    end,
  },
  {
    "mason-org/mason-lspconfig.nvim",
    opts = {
      -- Configure specific servers without nil and gopls
      ensure_installed = {
        "lua_ls",
        "bashls", 
        "terraformls",
        "yamlls",
        "jsonls",
        "marksman",
        "ts_ls",
        "pyright",  -- Python LSP
        "ruff",     -- Python linter/formatter (also acts as LSP)
      },
    },
  },
}