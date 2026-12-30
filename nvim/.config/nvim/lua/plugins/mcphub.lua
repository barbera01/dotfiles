return {
  {
    "ravitemer/mcphub.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = "VeryLazy", -- must start with nvim so Avante can see the hub's tools
    keys = {
      { "<leader>aH", "<cmd>MCPHub<CR>", desc = "MCP Hub" },
    },
    opts = {
      config = vim.fs.joinpath(vim.uv.os_homedir(), ".config", "mcphub", "servers.json"),
      extensions = {
        avante = { make_slash_commands = true },
      },
    },
  },
  {
    "avante-corp/avante.nvim",
    optional = true,
    opts = {
      -- Gives Avante the active MCP servers' tools via mcphub.
      system_prompt = function()
        local ok, mcphub = pcall(require, "mcphub")
        local hub = ok and mcphub.get_hub_instance() or nil
        return hub and hub:get_active_servers_prompt() or ""
      end,
      custom_tools = function()
        return { require("mcphub.extensions.avante").mcp_tool() }
      end,
    },
  },
  {
    "folke/which-key.nvim",
    optional = true,
    opts = function(_, opts)
      opts.spec = opts.spec or {}
      vim.list_extend(opts.spec, { { "<leader>aH", desc = "MCP Hub" } })
    end,
  },
}
