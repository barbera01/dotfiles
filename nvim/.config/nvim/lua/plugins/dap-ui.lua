-- DAP inspector UI. Opens for a session and stays visible until manually closed.
return {
  {
    "rcarriga/nvim-dap-ui",
    lazy = false,
    dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
    keys = {
      { "<leader>du", function() require("dapui").toggle() end, desc = "Toggle Debug UI" },
      { "<leader>dq", function() require("config.debugging").terminate_and_close_ui() end, desc = "Quit Debug Session" },
      { "<leader>de", function()
        -- PowerShell's '$' is not normally part of <cword>.
        if vim.bo.filetype == "ps1" then
          local line = vim.api.nvim_get_current_line()
          local col = vim.api.nvim_win_get_cursor(0)[2] + 1
          local start = 1
          while true do
            local first, last = line:find("%$[%w_:]+", start)
            if not first then
              break
            end
            if col >= first and col <= last then
              require("dapui").eval(line:sub(first, last))
              return
            end
            start = last + 1
          end
        end
        require("dapui").eval()
      end, mode = "n", desc = "Evaluate expression" },
      { "<leader>de", function() require("dapui").eval() end, mode = "v", desc = "Evaluate selection" },
      { "<leader>dr", function() require("dapui").float_element("repl") end, desc = "Debug REPL" },
      { "<leader>ds", function()
        require("dapui").open()
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "dapui_scopes" then
            vim.api.nvim_set_current_win(win)
            return
          end
        end
      end, desc = "Focus Debug Locals" },
      { "<leader>dS", function() require("dapui").float_element("scopes", { enter = true }) end, desc = "Floating Debug Locals" },
    },
    opts = {
      -- Icons are left at dap-ui's Nerd Font defaults (WezTerm uses
      -- JetBrainsMono Nerd Font); plain Unicode symbols like ⏸ ⏹ render as
      -- wide emoji and break the controls bar's alignment.
      mappings = {
        expand = { "<CR>", "<Space>", "<Tab>", "<2-LeftMouse>" },
        open = "o",
        remove = "d",
        edit = "e",
        repl = "r",
        toggle = "t",
      },
      layouts = {
        {
          position = "right",
          size = 60,
          elements = {
            { id = "scopes", size = 0.50 },
            { id = "watches", size = 0.25 },
            { id = "breakpoints", size = 0.15 },
            { id = "stacks", size = 0.10 },
          },
        },
        -- Registered in plugins/powershell.lua.
        {
          position = "bottom",
          size = 15,
          elements = {
            { id = "powershell_console", size = 1 },
          },
        },
      },
      controls = {
        enabled = true,
        element = "scopes",
      },
      render = { max_type_length = 20, max_value_lines = 3, indent = 2 },
      floating = {
        max_height = 0.9,
        max_width = 0.9,
        border = "rounded",
        mappings = { close = { "q", "<Esc>" } },
      },
      windows = { indent = 1 },
      -- Keep long local values from opening a hover over the source buffer.
      expand_lines = false,
    },
    config = function(_, opts)
      local dap = require("dap")
      local dapui = require("dapui")
      require("config.dapui_cache").setup()
      dapui.setup(opts)

      local separator_colors = {
        dapui_scopes = "#61afef",
        dapui_breakpoints = "#e06c75",
        dapui_stacks = "#d19a66",
        dapui_watches = "#c678dd",
        dapui_console = "#56b6c2",
        dapui_repl = "#98c379",
      }
      for filetype, color in pairs(separator_colors) do
        vim.api.nvim_set_hl(0, "DapUIWinSeparator_" .. filetype, { fg = color })
      end
      vim.api.nvim_create_autocmd("FileType", {
        pattern = vim.tbl_keys(separator_colors),
        callback = function(args)
          local win = vim.fn.bufwinid(args.buf)
          if win == -1 then
            return
          end
          vim.wo[win].winhighlight = "WinSeparator:DapUIWinSeparator_" .. args.match
          vim.wo[win].fillchars = "vert:█,horiz:▄,horizup:█,horizdown:█,vertleft:█,vertright:█,verthoriz:█"
        end,
      })

      dap.listeners.after.event_initialized["dapui"] = function()
        dapui.open()
      end
    end,
  },
}
