#Requires -Version 7.0
# Installs Inlyne (https://github.com/Inlyne-Project/inlyne), a GPU-rendered
# markdown viewer, via mise, and deploys its config. Runs under pwsh7 on both
# Windows and Linux.
#
# Inlyne has no mise registry or aqua entry (verified), but ships prebuilt
# GitHub release binaries (Windows zip, Linux x86_64/aarch64 tarballs), so
# mise's generic "github:" backend installs it - same approach as
# atac/install.ps1.
#
# Config location comes from the `dirs` crate's config_dir(), which does NOT
# honor XDG_CONFIG_HOME on Windows:
#   Windows: %APPDATA%\inlyne\inlyne.toml
#   Linux:   ~/.config/inlyne/inlyne.toml
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")
$paths = Get-BootstrapPaths

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "github:Inlyne-Project/inlyne") -Label "mise use --global github:Inlyne-Project/inlyne"

# Sync-DotLink takes any non-"~" target as an absolute path, so the Windows
# location (outside ~/.config) is built from $env:APPDATA.
if ($IsWindows) {
  $target = Join-Path $env:APPDATA "inlyne" "inlyne.toml"
} else {
  $target = "~/.config/inlyne/inlyne.toml"
  Write-Log -Tag "inlyne" -Level "INFO" -Message "Inlyne opens a GPU window and needs fontconfig, xkbcommon and wayland or X11 runtime libraries (present on a desktop Ubuntu; this script does not install them - no sudo)."
}
Sync-DotLink -Source (Join-Path $PSScriptRoot "inlyne.toml") -Target $target -BackupDir $paths.BackupDir
