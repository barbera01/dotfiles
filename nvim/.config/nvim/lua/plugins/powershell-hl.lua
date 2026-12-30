-- PowerShell-only highlight overrides. The default carbonfox mapping leaves
-- variables as plain text and paints cmdlets and -Parameters in near-identical
-- blues, so everything reads as one colour. `@group.powershell` is language
-- scoped and doesn't affect other filetypes. Re-applied on ColorScheme because
-- colorscheme reloads (e.g. transparency toggles) wipe custom highlights.
local function apply()
  local set = function(group, spec)
    vim.api.nvim_set_hl(0, "@" .. group .. ".powershell", spec)
  end
  set("variable", { fg = "#3ddbd9" }) -- $name           teal
  set("variable.builtin", { fg = "#ff7eb6" }) -- $_ $true $env:  pink
  set("variable.member", { fg = "#82cfff" }) -- .Property       light blue
  set("variable.parameter", { fg = "#f1c21b" }) -- -Parameter      yellow
  set("function.call", { fg = "#78a9ff", bold = true }) -- Cmdlet-Name    blue
  set("function.builtin", { fg = "#78a9ff", bold = true })
  set("operator", { fg = "#be95ff" }) -- = | -eq -and   purple
  set("keyword.operator", { fg = "#be95ff" })
end

return {
  {
    "EdenEast/nightfox.nvim",
    optional = true,
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", { callback = apply })
      apply()
    end,
  },
}
