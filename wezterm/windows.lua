-- Windows-specific WezTerm config: PowerShell 7 as the default shell
-- (matches this repo's Windows Terminal profile - see
-- ../windows-terminal/install.ps1, set up the same way), plus PowerShell 5
-- and cmd in the launcher menu (Ctrl+Shift+O, bound in wezterm.lua).
-- No Ctrl+Alt+<digit> shortcuts: Windows reports AltGr as Ctrl+Alt, and
-- on the user's US-International layout AltGr+1/2/3 type ¡ ² ³.
local module = {}

function module.apply_to_config(config)
  config.default_prog = { "pwsh.exe", "-NoLogo" }
  config.launch_menu = {
    { label = "PowerShell 7", args = { "pwsh.exe", "-NoLogo" } },
    { label = "Windows PowerShell 5", args = { "powershell.exe", "-NoLogo" } },
    { label = "Command Prompt", args = { "cmd.exe" } },
  }
end

return module
