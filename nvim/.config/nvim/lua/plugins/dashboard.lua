local logo = [[
         ███
         ███
         ███
        ████              ██
        █████           ████        █   ███      ███                 █
       ██████          ████████ ██████████████ ███████ ██████    █████
       ███████          ████     █████    █████    ████ █████     ████
       █████████        ████     ████     ████     ████ █████     ████
████████████████████    ████     ████     ████     ████ █████     ████
    ███████████         ████     ████     ████     ████ █████     ████
      ████████          ████     ████     ████     ████ █████     ████
        █████           ████     ████     ████     ████  ████    █████
         ███             ███████ █████    █████    █████  ███████ █████
]]

-- Pad every line to the same width.
-- This prevents Snacks from centring individual lines differently.
local lines = vim.split(logo, "\n", {
  plain = true,
  trimempty = true,
})

local max_width = 0
for _, line in ipairs(lines) do
  max_width = math.max(max_width, vim.fn.strdisplaywidth(line))
end

for i, line in ipairs(lines) do
  lines[i] = line .. string.rep(
    " ",
    max_width - vim.fn.strdisplaywidth(line)
  )
end

local header = table.concat(lines, "\n")

local function set_logo_colour()
  vim.api.nvim_set_hl(0, "SnacksDashboardHeader", {
    fg = "#cba6f7", -- Catppuccin Mocha Mauve
    bold = true,
  })
end

return {
  {
    "folke/snacks.nvim",

    init = function()
      set_logo_colour()

      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup(
          "TMUDashboardColours",
          { clear = true }
        ),
        callback = set_logo_colour,
      })
    end,

    opts = {
      dashboard = {
        enabled = true,
        width = 55,

        preset = {
          header = header,
        },

        sections = {
          { section = "header", padding = 1 },
          { section = "keys",   gap = 1,    padding = 1 },
          { section = "startup" },
        },
      },
    },
  },
}
