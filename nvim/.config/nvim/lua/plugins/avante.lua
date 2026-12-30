return {
  {
    "avante-corp/avante.nvim",
    event = "VeryLazy",
    version = "v0.4.6", -- Matches the installed Windows native libraries.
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
      {
        "<leader>ae",
        function()
          require("avante.api").edit()
        end,
        mode = "x",
        desc = "Edit selection",
      },
      {
        "<leader>ae",
        function()
          vim.notify("Select code in visual mode first, then press <leader>ae.", vim.log.levels.INFO)
        end,
        mode = "n",
        desc = "Edit selection (visual mode only)",
      },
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
      acp_providers = {
        codex = {
          command = vim.fn.exepath("node"),
          args = {
            vim.fs.joinpath(
              vim.env.APPDATA,
              "npm",
              "node_modules",
              "@agentclientprotocol",
              "codex-acp",
              "dist",
              "index.js"
            ),
          },
          env = {
            NODE_NO_WARNINGS = "1",
            INITIAL_AGENT_MODE = "read-only",
            OPENAI_API_KEY = "",
            CODEX_API_KEY = "",
          },
        },
      },
      providers = {
        llama_swap = {
          __inherited_from = "openai",
          endpoint = "https://llama-swap-p920.home-cloud.uk/v1",
          model = "qwen4",
          api_key_name = "",
          timeout = 120000,
          disable_tools = true,
          use_response_api = false,
          list_models = {
            { id = "qwen4", name = "Qwen4 35B-A3B (P920)" },
            { id = "qwen-q4ks", name = "Qwen 3.8 coding (Q4_K_S, q8 KV)" },
            { id = "qwen3-coder", name = "Qwen3-Coder 30B A3B Instruct" },
          },
          parse_curl_args = function(self, opts)
            local request = require("avante.providers.openai").parse_curl_args(self, opts)
            local model = request and request.body.model
            if model == "qwen3-coder" or (model and model:find("^qwen4:")) then
              request.body.chat_template_kwargs = nil
            elseif model == "qwen4" then
              -- qwen4 template rejects "medium"; only xhigh, high, low and off are valid.
              request.body.chat_template_kwargs = { reasoning_effort = "high" }
            end
            return request
          end,
          extra_request_body = {
            max_tokens = 8192,
            chat_template_kwargs = { reasoning_effort = "medium" },
          },
        },
        foundry_local = {
          __inherited_from = "openai",
          endpoint = "http://127.0.0.1:51295/v1",
          model = "qwen2.5-coder-7b-instruct-openvino-npu",
          api_key_name = "",
          timeout = 120000,
          disable_tools = true,
          use_response_api = false,
          is_disable_stream = function()
            return true
          end,
          extra_request_body = { stream = false, temperature = 0.2, max_tokens = 1024 },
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
        { "<leader>ap", group = "Copilot", mode = "n" },
        { "<leader>am", desc = "Select model" },
        { "<leader>ao", desc = "Select provider" },
        { "<leader>ae", desc = "Edit selection", mode = { "n", "x" } },
      })
    end,
  },
}
