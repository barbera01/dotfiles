return {
  {
    "milanglacier/minuet-ai.nvim",
    event = "InsertEnter",
    opts = {
      provider = "openai_compatible",
      curl_cmd = "curl.exe",
      n_completions = 1,
      context_window = 512, -- Characters, not tokens; excludes prompt instructions.
      request_timeout = 60,
      throttle = 1000,
      debounce = 800,
      provider_options = {
        openai_compatible = {
          name = "Local NPU",
          end_point = "http://127.0.0.1:51295/v1/chat/completions",
          model = "qwen2.5-coder-1.5b-instruct-openvino-npu",
          api_key = function()
            return "local-placeholder" -- No real credential needed by this local server.
          end,
          stream = false, -- Matches the successfully tested API request.
          few_shots = {}, -- Keep prompt processing small on the NPU.
          optional = {
            max_tokens = 32,
            temperature = 0,
          },
        },
      },
      virtualtext = {
        auto_trigger_ft = { "*" }, -- Automatically show inline suggestions.
        auto_trigger_ignore_ft = { "TelescopePrompt", "neo-tree", "lazy", "mason", "help" },
        keymap = {
          next = "<C-g>j",
          prev = "<C-g>k",
          accept = "<C-g>a",
          accept_line = "<C-g>l",
          dismiss = "<C-g>e",
        },
      },
    },
    config = function(_, opts)
      require("minuet").setup(opts)
      require("config.minuet_npu").guard(require("minuet.backends.openai_compatible"))
    end,
  },
  {
    "saghen/blink.cmp",
    optional = true,
    opts = function(_, opts)
      opts.keymap = opts.keymap or {}
      local tab = opts.keymap["<Tab>"]
      if tab == nil then
        local preset = require("blink.cmp.keymap.presets").get(opts.keymap.preset or "default")
        tab = preset["<Tab>"] or { "fallback" }
      end
      if tab == false then
        return
      end
      tab = vim.deepcopy(tab)
      table.insert(tab, 1, function()
        local loaded = package.loaded["minuet.virtualtext"]
        if loaded and loaded.action.is_visible() then
          loaded.action.accept()
          return true
        end
      end)
      opts.keymap["<Tab>"] = tab
    end,
  },
}
