-- SSH tunnel menu; the tunnels themselves are in utils/ssh_tunnels.lua.

local function is_down(item)
  return item.state == "down"
end

local function is_running(item)
  return item.state ~= "down"
end

return {
  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>T", group = "ssh tunnels", icon = { icon = "󰌘 ", color = "cyan" } } } },
  },
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>Tl", function() require("utils.ssh_tunnels").pick() end, desc = "List tunnels" },
      {
        "<leader>Tc",
        function()
          require("utils.ssh_tunnels").pick({ title = "Connect SSH Tunnel", filter = is_down, empty = "All SSH tunnels are connected" })
        end,
        desc = "Connect tunnel",
      },
      {
        "<leader>Td",
        function()
          require("utils.ssh_tunnels").pick({ title = "Disconnect SSH Tunnel", filter = is_running, empty = "No SSH tunnels are running" })
        end,
        desc = "Disconnect tunnel",
      },
    },
  },
}
