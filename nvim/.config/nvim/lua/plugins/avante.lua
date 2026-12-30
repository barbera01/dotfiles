return {
  {
    "avante-corp/avante.nvim",
    event = "VeryLazy",
    version = "v0.4.6", -- Pinned to match the Windows config.
    build = "make",
    keys = {
      {
        "<leader>am",
        function()
          local config = require("avante.config")
          local api = require("avante.api")
          if config.acp_providers[config.provider] then
            local sidebar = require("avante").get(false)
            if not sidebar or not sidebar:is_open() then
              vim.notify("Open an Avante chat with <leader>aa before choosing a Codex model.", vim.log.levels.WARN)
              return
            end
            if not sidebar.chat_history then
              sidebar:reload_chat_history()
            end
            if not sidebar.chat_history then
              vim.notify("Avante chat is not initialized. Open a code file and start a new chat.", vim.log.levels.WARN)
              return
            end
            api.select_acp_model()
          else
            api.select_model()
          end
        end,
        desc = "Select model (current provider)",
      },
      { "<leader>ao", "<cmd>AvanteSwitchProvider<CR>", desc = "Select provider" },
    },
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } },
      "nvim-mini/mini.icons",
    },
    opts = {
      provider = "llama_swap",
      mode = "legacy",
      -- Codex via ACP only when the adapter binary is installed.
      acp_providers = vim.fn.executable("codex-acp") == 1 and {
        codex = {
          command = vim.fn.exepath("codex-acp"),
          env = {
            NODE_NO_WARNINGS = "1",
            INITIAL_AGENT_MODE = "read-only",
            OPENAI_API_KEY = "",
            CODEX_API_KEY = "",
          },
        },
      } or {},
      providers = {
        -- Local oMLX server (previous Linux default); pick with <leader>ao.
        omlx = {
          __inherited_from = "openai",
          endpoint = "http://127.0.0.1:8000/v1",
          model = "",
          api_key_name = "OMLX_API_KEY",
          timeout = 60000,
          context_window = 131072,
          extra_request_body = { temperature = 0.3, max_tokens = 4096 },
        },
        llama_swap = {
          __inherited_from = "openai",
          endpoint = "https://llama-swap.home-cloud.uk/v1",
          model = "qwen-q4ks",
          api_key_name = "",
          timeout = 120000,
          disable_tools = true,
          use_response_api = false,
          list_models = {
            { id = "qwen-q4ks", name = "Qwen 3.8 coding (Q4_K_S, q8 KV)" },
            { id = "qwen3-coder", name = "Qwen3-Coder 30B A3B Instruct" },
          },
          parse_curl_args = function(self, opts)
            local request = require("avante.providers.openai").parse_curl_args(self, opts)
            if request and request.body.model == "qwen3-coder" then
              request.body.chat_template_kwargs = nil
            end
            return request
          end,
          extra_request_body = {
            max_tokens = 8192,
            chat_template_kwargs = { reasoning_effort = "medium" },
          },
        },
      },
      behaviour = {
        auto_suggestions = false,
        auto_apply_diff_after_generation = false,
        auto_approve_tool_permissions = false,
      },
      prompt_logger = { enabled = false },
      selector = { provider = "snacks" },
      input = { provider = "snacks" },
      mappings = {
        ask = "<leader>aa",
        new_ask = "<leader>an",
        zen_mode = "<leader>az",
        edit = "<leader>ae",
        refresh = "<leader>ar",
        focus = "<leader>af",
        stop = "<leader>aS",
        toggle = {
          default = "<leader>at",
          debug = "<leader>ad",
          selection = "<leader>aC",
          suggestion = "<leader>as",
          repomap = "<leader>aR",
        },
        files = { add_current = "<leader>ac", add_all_buffers = "<leader>aB" },
        select_model = "<leader>am",
        select_history = "<leader>ah",
        select_acp_model = "<leader>aM",
        select_acp_mode = "<leader>aP",
      },
    },
  },
  {
    "folke/which-key.nvim",
    optional = true,
    opts = function(_, opts)
      opts.spec = opts.spec or {}
      vim.list_extend(opts.spec, {
        { "<leader>a", group = "AI / Avante", mode = { "n", "x" } },
        { "<leader>am", desc = "Select model" },
        { "<leader>ao", desc = "Select provider" },
      })
    end,
  },
}
