return {
  -- LazyVim's base treesitter install doesn't include Go (only the
  -- lang.go extra does, which isn't enabled). Declare it explicitly so
  -- the parser survives a fresh install instead of relying on it already
  -- being present on disk.
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "go", "gomod", "gowork", "gosum" } },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- gopls is managed outside Mason and resolved from PATH.
        gopls = {
          settings = {
            gopls = {
              gofumpt = true,
              staticcheck = true,
              usePlaceholders = true,

              analyses = {
                nilness = true,
                shadow = true,
                unreachable = true,
                unusedparams = true,
                unusedwrite = true,
                useany = true,
              },

              hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                compositeLiteralTypes = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
              },

              codelenses = {
                gc_details = false,
                generate = true,
                regenerate_cgo = true,
                run_govulncheck = true,
                test = true,
                tidy = true,
                upgrade_dependency = true,
                vendor = true,
              },

              directoryFilters = {
                "-.git",
                "-.idea",
                "-.vscode",
                "-node_modules",
              },
            },
          },
        },
      },
    },
  },
}
