return {
  "EdenEast/nightfox.nvim",
  priority = 1000,
  opts = {
    options = {
      transparent = true,
      styles = {
        comments = "italic",
        conditionals = "bold",
        keywords = "bold",
        types = "italic,bold",
      },
    },
  },
  config = function(_, opts)
    local colors = {
      bg = "#111318",
      surface = "#1b1e24",
      selection = "#28344a",
      muted = "#7b8496",
      blue = "#78a9ff",
      cyan = "#7ee7e1",
      green = "#8bd49c",
      yellow = "#f4c264",
      red = "#ff7a93",
      purple = "#c099ff",
    }

    local function apply_polish()
      local highlights = {
        WinSeparator = { fg = "#525866" },
        CursorLine = { bg = colors.surface },
        CursorLineNr = { fg = colors.cyan, bold = true },
        Visual = { bg = colors.selection },
        Search = { fg = colors.bg, bg = colors.yellow, bold = true },
        IncSearch = { fg = colors.bg, bg = colors.cyan, bold = true },

        NormalFloat = { bg = colors.bg },
        FloatBorder = { fg = colors.blue, bg = colors.bg },
        FloatTitle = { fg = colors.cyan, bg = colors.bg, bold = true },
        Pmenu = { bg = colors.bg },
        PmenuSel = { bg = colors.selection, bold = true },

        DiagnosticError = { fg = colors.red },
        DiagnosticWarn = { fg = colors.yellow },
        DiagnosticInfo = { fg = colors.blue },
        DiagnosticHint = { fg = colors.cyan },
        DiagnosticVirtualTextError = { fg = colors.red, italic = true },
        DiagnosticVirtualTextWarn = { fg = colors.yellow, italic = true },
        DiagnosticVirtualTextInfo = { fg = colors.blue, italic = true },
        DiagnosticVirtualTextHint = { fg = colors.cyan, italic = true },
        DiagnosticUnderlineError = { undercurl = true, sp = colors.red },
        DiagnosticUnderlineWarn = { undercurl = true, sp = colors.yellow },
        DiagnosticUnderlineInfo = { undercurl = true, sp = colors.blue },
        DiagnosticUnderlineHint = { undercurl = true, sp = colors.cyan },

        LspInlayHint = { fg = colors.muted, bg = colors.surface, italic = true },
        LspCodeLens = { fg = colors.muted, italic = true },
        LspCodeLensSeparator = { fg = colors.purple },

        BlinkCmpMenu = { bg = colors.bg },
        BlinkCmpMenuBorder = { fg = colors.blue, bg = colors.bg },
        BlinkCmpMenuSelection = { bg = colors.selection, bold = true },
        BlinkCmpLabelMatch = { fg = colors.cyan, bold = true },
        SnacksPickerBorder = { fg = colors.blue },
        SnacksPickerTitle = { fg = colors.cyan, bold = true },
        WhichKeyBorder = { fg = colors.purple },
        NoiceCmdlinePopupBorder = { fg = colors.cyan },
      }

      for group, spec in pairs(highlights) do
        vim.api.nvim_set_hl(0, group, spec)
      end
    end

    vim.api.nvim_create_autocmd("ColorScheme", {
      pattern = "carbonfox",
      callback = apply_polish,
    })

    require("nightfox").setup(opts)
    vim.cmd.colorscheme("carbonfox")
  end,
}
