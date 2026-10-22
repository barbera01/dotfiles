-- Import LazyVim's Python language extra for complete Python support
-- This provides: treesitter, LSP (pyright + ruff), DAP debugging, and testing
return {
  -- Override/extend the Python LSP configuration if needed
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        pyright = {
          settings = {
            python = {
              analysis = {
                typeCheckingMode = "basic", -- or "strict" for more checking
                autoSearchPaths = true,
                useLibraryCodeForTypes = true,

                -- "workspace" analyses every file under the project root, not
                -- just open ones. On a repo carrying terraform providers and
                -- node_modules that is a lot of scanning for diagnostics you
                -- are not looking at.
                diagnosticMode = "openFilesOnly",

                -- Pyright otherwise offers every importable symbol from every
                -- installed package as an auto-import candidate — with the
                -- Azure SDKs installed that is thousands of entries competing
                -- with the completions you actually asked for.
                autoImportCompletions = false,
              },
            },
          },
        },
        ruff = {
          -- Ruff is used for linting and formatting
          -- It's much faster than flake8/black
        },

        -- python-lsp-server (pylsp) is installed via Mason (leftover from
        -- an earlier experiment) but never configured here. Left enabled,
        -- Mason auto-attaches it to every Python buffer alongside pyright,
        -- so two LSPs were double-supplying (and burying) completions —
        -- same class of bug as the vtsls/ts_ls collision fixed in
        -- vue-dev.lua.
        pylsp = { enabled = false },
      },
    },
  },

  -- Enhanced virtual environment selector
  {
    "linux-cultist/venv-selector.nvim",
    opts = {
      options = {
        notify_user_on_venv_activation = true,
        auto_refresh = true,
      },
    },
  },

  -- DAP (Debug Adapter Protocol) for Python debugging
  {
    "mfussenegger/nvim-dap-python",
    config = function()
      -- debugpy's own venv, installed by Mason (used to launch the adapter itself)
      local debugpy_path = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"
      require("dap-python").setup(debugpy_path)

      local dap = require("dap")

      -- Keep dap-python's default console = "integratedTerminal": it runs the
      -- debuggee in a real terminal (via runInTerminal -> termopen into
      -- dapui's "console" element, docked in dap-ui.lua), which is the only
      -- mode that supports interactive stdin (input()) — same reason Go's
      -- interactive debugging uses a real terminal instead of a plain
      -- DAP-piped console. internalConsole/REPL only ever gets output, never
      -- stdin, so it can't support input() prompts.

      -- Add custom debug configurations
      table.insert(dap.configurations.python, {
        type = "python",
        request = "launch",
        name = "Launch file with arguments",
        program = "${file}",
        args = function()
          local args_string = vim.fn.input("Arguments: ")
          return vim.split(args_string, " +")
        end,
        console = "integratedTerminal",
        -- Run the debuggee under the active venv-selector venv, if any,
        -- rather than debugpy's own internal venv.
        pythonPath = function()
          local venv = vim.env.VIRTUAL_ENV
          if venv then
            return venv .. "/bin/python"
          end
          return "/opt/homebrew/bin/python3"
        end,
      })
    end,
  },
}
