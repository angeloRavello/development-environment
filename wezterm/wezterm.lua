-- WezTerm config - https://wezterm.org/config/files.html
-- Linked to ~/.config/wezterm/wezterm.lua on both Windows and Linux, along
-- with platform.lua/windows.lua/linux.lua (deployed to the same directory
-- by wezterm/install.ps1) - WezTerm's Lua `require` resolves relative to
-- this file's own directory, so they have to live alongside it.
--
-- Structure: settings shared across both OSes stay in this file; anything
-- OS-specific is delegated to windows.lua/linux.lua's apply_to_config,
-- selected via platform.lua. Keeps this file from accumulating OS checks
-- as more platform-specific config gets added over time.

local wezterm = require("wezterm")
local config = wezterm.config_builder()

config.color_scheme = "Tokyo Night"
-- Nerd Font first (installed by fonts/install.ps1) so Neovim/yazi icons use
-- the same face as the text; WezTerm's built-in Nerd Font symbols are only a
-- fallback if it's missing.
config.font = wezterm.font_with_fallback({ "JetBrainsMono Nerd Font", "JetBrains Mono", "Cascadia Code", "monospace" })
config.font_size = 11.0

-- Remote Desktop / Cloud PC session (Windows sets SESSIONNAME=RDP-Tcp#<n>):
-- cursor and other eased animations run at 10 fps by default, and each frame
-- is sent over the connection. 1 fps keeps them, without the extra traffic.
if (os.getenv("SESSIONNAME") or ""):match("^RDP") then
  config.animation_fps = 1
end

config.window_decorations = "RESIZE"
config.window_close_confirmation = "NeverPrompt"
config.scrollback_lines = 10000
config.enable_scroll_bar = false

-- No GitHub update check (every 24h by default). It compares against the
-- latest STABLE release, which is meaningless for the nightly build this
-- repo installs; wezterm/install.ps1 re-downloads nightly on every run.
config.check_for_updates = false

config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true
config.hide_tab_bar_if_only_one_tab = true

-- Keybindings - one layered scheme shared with Windows Terminal and tmux
-- (see README.md next to this file): same letters everywhere, terminal
-- layer on Ctrl+Shift+<letter>, tmux layer on Alt+Shift+<letter>. Letters
-- only, no symbols, and no Ctrl+Alt (Windows reports AltGr as Ctrl+Alt,
-- which types characters on the user's US-International layout).
-- Next/previous tab is N/B (same letters as tmux, which can't use Tab);
-- Ctrl+Tab stays as an extra.
-- Overrides these WezTerm defaults on purpose: Ctrl+Shift+N (new window),
-- Ctrl+Shift+K (clear scrollback), Ctrl+Shift+L (debug overlay),
-- Ctrl+Shift+W (close TAB -> now closes the current PANE),
-- Ctrl+Shift+arrows (move focus -> now resizes; focus moves with
-- Ctrl+Shift+H/J/K/L instead).
-- H/L cycle panes in order (previous/next), so they never dead-end at
-- an edge; J/K stay directional (down/up).
-- Splits use CurrentPaneDomain, so they open in the current pane's cwd
-- whenever the shell reports it (OSC 7).
local act = wezterm.action
config.keys = {
  { key = "D", mods = "CTRL|SHIFT", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
  { key = "S", mods = "CTRL|SHIFT", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
  { key = "H", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Prev") },
  { key = "J", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Down") },
  { key = "K", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Up") },
  { key = "L", mods = "CTRL|SHIFT", action = act.ActivatePaneDirection("Next") },
  { key = "LeftArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Left", 3 }) },
  { key = "DownArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Down", 3 }) },
  { key = "UpArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Up", 3 }) },
  { key = "RightArrow", mods = "CTRL|SHIFT", action = act.AdjustPaneSize({ "Right", 3 }) },
  { key = "Z", mods = "CTRL|SHIFT", action = act.TogglePaneZoomState },
  { key = "W", mods = "CTRL|SHIFT", action = act.CloseCurrentPane({ confirm = false }) },
  { key = "T", mods = "CTRL|SHIFT", action = act.SpawnTab("CurrentPaneDomain") },
  { key = "N", mods = "CTRL|SHIFT", action = act.ActivateTabRelative(1) },
  { key = "B", mods = "CTRL|SHIFT", action = act.ActivateTabRelative(-1) },
  { key = "Tab", mods = "CTRL", action = act.ActivateTabRelative(1) },
  { key = "Tab", mods = "CTRL|SHIFT", action = act.ActivateTabRelative(-1) },
  { key = "P", mods = "CTRL|SHIFT", action = act.ActivateCommandPalette },
  -- Copy / paste / find: Ctrl+Shift+C/V/F, same as Windows Terminal, on both
  -- OSes. Plain Ctrl+V is NOT bound here (or in Windows Terminal): it reaches
  -- the program, so Neovim gets its visual-block mode and PowerShell
  -- (PSReadLine binds Ctrl+V to Paste) still pastes. Find is
  -- case-insensitive like Windows Terminal's (Ctrl+R in the search bar
  -- cycles case-sensitive / regex).
  { key = "C", mods = "CTRL|SHIFT", action = act.CopyTo("Clipboard") },
  { key = "V", mods = "CTRL|SHIFT", action = act.PasteFrom("Clipboard") },
  { key = "F", mods = "CTRL|SHIFT", action = act.Search({ CaseInSensitiveString = "" }) },
  -- Launcher (launch_menu from windows.lua/linux.lua), same key as Windows
  -- Terminal's profile dropdown.
  { key = "O", mods = "CTRL|SHIFT", action = act.ShowLauncherArgs({ flags = "LAUNCH_MENU_ITEMS" }) },
  -- Default Ctrl+Alt+" splits: Windows reports AltGr as Ctrl+Alt, and on a
  -- US-International layout AltGr+Shift+' types the ¨ dead key. Splits
  -- live on Ctrl+Shift+D/S instead.
  { key = '"', mods = "CTRL|ALT", action = act.DisableDefaultAssignment },
  { key = '"', mods = "CTRL|ALT|SHIFT", action = act.DisableDefaultAssignment },
  { key = "'", mods = "CTRL|ALT|SHIFT", action = act.DisableDefaultAssignment },
}

local platform = require("platform")
if platform.is_win then
  require("windows").apply_to_config(config)
end
if platform.is_linux then
  require("linux").apply_to_config(config)
end

return config
