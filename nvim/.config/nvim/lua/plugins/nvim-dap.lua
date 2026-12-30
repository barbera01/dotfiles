-- Core DAP behavior. Adapters/configurations belong in language-specific files.
return {
  {
    "mfussenegger/nvim-dap",
    keys = {
      { "<F5>", function() require("config.debugging").continue_or_start() end, desc = "Start/Continue Debug" },
      { "<F10>", function() require("dap").step_over() end, desc = "DAP Step Over" },
      { "<F11>", function() require("dap").step_into() end, desc = "DAP Step Into" },
      { "<F12>", function() require("dap").step_out() end, desc = "DAP Step Out" },
      { "<leader>dd", function() require("config.debugging").continue_or_start() end, desc = "Debug current file" },
      { "<leader>dc", function() require("config.debugging").continue_or_start() end, desc = "Continue (or start)" },
      { "<leader>dD", function() require("config.debugging").continue_or_start() end, desc = "Select debug configuration" },
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle Breakpoint" },
      { "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: ")) end, desc = "Conditional Breakpoint" },
      { "<leader>dj", function() require("dap").step_over() end, desc = "Step Over" },
      { "<leader>di", function() require("dap").step_into() end, desc = "Step Into" },
      { "<leader>do", function() require("dap").step_out() end, desc = "Step Out" },
      { "<leader>dC", function() require("dap").run_to_cursor() end, desc = "Run to Cursor" },
      { "<leader>dp", function() require("dap").pause() end, desc = "Pause" },
      { "<leader>dR", function() require("dap").restart() end, desc = "Restart Debug" },
      { "<leader>dx", function() require("dap").terminate() end, desc = "Terminate Debug" },
    },
    config = function()
      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticSignError" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◉", texthl = "DiagnosticSignWarn" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticSignInfo", linehl = "Visual" })
    end,
  },
}
