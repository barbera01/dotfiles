-- Complete LSP + DAP Setup for Vue.js/TypeScript
-- Add this to your Neovim config: ~/.config/nvim/lua/plugins/vue-dev.lua

return {
  -- =========================================================================
  -- LSP Setup for Vue.js
  -- =========================================================================
  {
    'neovim/nvim-lspconfig',
    opts = {
      servers = {
        -- TypeScript LSP (required for Vue)
        ts_ls = {
          init_options = {
            plugins = {
              {
                name = '@vue/typescript-plugin',
                location = vim.fn.stdpath('data') .. '/mason/packages/vue-language-server/node_modules/@vue/language-server',
                languages = { 'vue' },
              },
            },
          },
          filetypes = { 'typescript', 'javascript', 'javascriptreact', 'typescriptreact', 'vue' },
        },
        -- Vue LSP (Volar)
        volar = {},

        -- vtsls is installed via Mason (leftover from an earlier experiment)
        -- but this config isn't set up to use it. Left enabled, Mason
        -- auto-enables it for any TS/JS filetype it's installed for, so it
        -- was attaching alongside ts_ls on every JS/TS buffer — two LSPs
        -- racing to supply completions for the same file.
        vtsls = { enabled = false },
      },
    },
  },
}
