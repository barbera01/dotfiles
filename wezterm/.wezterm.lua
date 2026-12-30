local wezterm = require("wezterm")



local config = wezterm.config_builder()

-- Default environment
config.default_domain = "WSL:Ubuntu-26.04"

-- Launch menu / Command Palette
config.launch_menu = {
  {
    label = "PowerShell 7",
    args = { "pwsh.exe", "-NoLogo" },
    domain = { DomainName = "local" },
  },
  {
    label = "Windows PowerShell",
    args = { "powershell.exe", "-NoLogo" },
    domain = { DomainName = "local" },
  },
  {
    label = "Command Prompt",
    args = { "cmd.exe" },
    domain = { DomainName = "local" },
  },
}

config.colors = {
  background = "#000000",
}

-- Appearance
config.color_scheme = "Catppuccin Mocha"
config.window_background_opacity = 0.93
config.win32_system_backdrop = "Disable"

config.window_padding = {
  left = 8,
  right = 8,
  top = 6,
  bottom = 6,
}

-- Font
-- Text from plain JetBrains Mono (bundled with WezTerm) and icons from the
-- installed Nerd Font, so the icons can be scaled up on their own. Not
-- WezTerm's bundled Symbols Nerd Font Mono: it predates current Nerd Fonts
-- and is missing icons that which-key and dap-ui use.
config.font = wezterm.font_with_fallback({
  "JetBrains Mono",
  { family = "JetBrainsMono Nerd Font Mono", scale = 1.2 },
  "Cascadia Code",
})

config.font_size = 11.0

-- Cursor
config.default_cursor_style = "SteadyBlock"

-- Rendering
config.front_end = "OpenGL"
config.max_fps = 120
config.animation_fps = 60

-- Terminal behaviour
config.scrollback_lines = 10000
config.enable_scroll_bar = false
config.adjust_window_size_when_changing_font_size = false

-- Tabs
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = false
config.hide_tab_bar_if_only_one_tab = true
config.tab_max_width = 32

-- Window
config.window_decorations = "RESIZE"
config.window_close_confirmation = "NeverPrompt"

-- Bell
config.audible_bell = "Disabled"

-- Hyperlinks
config.hyperlink_rules = wezterm.default_hyperlink_rules()

return config
