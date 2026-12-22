#Requires -Version 7.0
# Configures Windows Terminal - Windows only. Not a tool this repo
# installs (Windows 11 ships it by default; if it's missing, install it
# from the Microsoft Store first, then re-run this). What this adds on
# top of whatever WT already has configured:
#   - A "PowerShell 7" profile pointing at the pwsh7 this repo's
#     prereq.ps1 installs, resolved dynamically via `Get-Command pwsh`
#     (never hardcoded - depending on whether pwsh was already on PATH
#     before this repo ran, it can end up in different places).
#   - A "cmd" profile that loads nav's cmd-init.cmd (`cmd /k`: prompt with
#     the path, doskey aliases, the `t` navigator - see nav/README.md; no
#     registry AutoRun), set as the default profile.
#   - A "Git Bash" profile: bin\bash.exe -i -l of this repos portable git
#     (<InstallDir>/git), else of the Git for Windows `git` resolves to;
#     skipped with a WARN when there is none.
#   - profiles.defaults.unfocusedAppearance: the panes WITHOUT focus get a
#     grey default text color and a hollow cursor, so with two panes side
#     by side it is obvious which one has focus (WT has no pane-border
#     width setting; the accent-colored line is all it draws).
#   - JetBrainsMono Nerd Font (installed by fonts/install.ps1) as the
#     default font for every profile, so Neovim's icons render.
#   - The Ctrl+Shift+<letter> pane/tab keybindings shared with WezTerm,
#     and the Alt-based WT defaults unbound so tmux's Alt+Shift+<letter>
#     layer reaches tmux (see README.md next to this file for the full table).
#   - windowingBehavior = "useExisting", so "Open in Terminal" from
#     Explorer (and any other `wt`/protocol launch) opens a new TAB in the
#     current window instead of spawning a fresh window every time.
#   - startOnUserLogin / minimizeToNotificationArea / alwaysShowNotificationIcon
#     all forced OFF, so WT never lives in the system tray: minimizing goes
#     to the taskbar like any normal window, and closing every window fully
#     exits WT - no lingering tray icon, no per-window list in a tray menu.
#     This script previously turned those ON to power a global Win+` "Quake
#     mode" summon (which needs WT always running in the background); that
#     feature was dropped - `git log -p -- windows-terminal/install.ps1` has
#     it if you ever want it back.
#
# This MERGES into WT's existing settings.json (matched by a fixed GUID,
# so re-running this updates the same profile/actions instead of
# duplicating them) instead of overwriting it outright the way
# Sync-DotLink does for static config files - settings.json is a live
# file WT itself rewrites (color schemes, other profiles, window state),
# so blindly replacing it would silently discard anything not defined
# here. The previous file is still backed up first, into the same
# BackupDir every other tool's config backups land in.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

if ($IsWindows) {
  $pwshCmd = Get-Command pwsh -ErrorAction SilentlyContinue
  if (-not $pwshCmd) {
    Write-Log -Tag "windows-terminal" -Level "WARN" -Message "pwsh not found on PATH - run prereq.ps1 first. Skipping Windows Terminal configuration."
  } else {
    # Get-Command resolves past the App Execution Alias reparse point to the
    # real target - fine for a portable pwsh7 (this repo's own install under
    # the configured install dir, a stable path), but wrong for a Store/MSIX-installed pwsh:
    # .Source there is a version-pinned folder
    # (Microsoft.PowerShell_7.x.x.0_x64__...) that disappears the moment the
    # Store silently updates the package, breaking this hardcoded commandline
    # with no warning. The alias itself, at a fixed path Windows keeps
    # pointing at whatever version is currently installed, is what should be
    # used whenever it exists.
    $storeAlias = Join-Path $env:LOCALAPPDATA "Microsoft" "WindowsApps" "pwsh.exe"
    $pwshExe = (Test-Path $storeAlias) ? $storeAlias : $pwshCmd.Source

    # The Store-packaged build (how Windows 11 ships it by default) keeps
    # user settings under a per-package LocalState folder whose exact name
    # embeds a fixed publisher suffix - matched with a wildcard instead of
    # hardcoding it, in case that ever changes across WT versions.
    $wtPackageDir = Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA "Packages") -Filter "Microsoft.WindowsTerminal_*" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $wtPackageDir) {
      Write-Log -Tag "windows-terminal" -Level "WARN" -Message "Windows Terminal package folder not found under $(Join-Path $env:LOCALAPPDATA 'Packages') - open Windows Terminal at least once (its settings.json is only created on first run), then re-run this script."
    } else {
      $settingsPath = Join-Path $wtPackageDir.FullName "LocalState" "settings.json"
      Write-Log -Tag "windows-terminal" -Message "Configuring $settingsPath"

      $paths = Get-BootstrapPaths
      # Fixed, arbitrary GUID - not meant to be "real"/random, just stable
      # across re-runs so this always updates the SAME profile entry
      # instead of appending a duplicate one every time.
      $profileGuid = "{574e775e-4f2a-5b96-ac1e-a2962a402336}"
      $cmdProfileGuid = "{3b1c6f0e-8d2a-4e57-9c41-6a0f5d2e7b19}"
      $gitBashProfileGuid = "{9e4d2a71-5c3b-4f86-a0e2-7b1d6c8f3a54}"

      $settings = @{}
      if (Test-Path $settingsPath) {
        $settings = Get-Content -Path $settingsPath -Raw | ConvertFrom-Json -AsHashtable -Depth 32
      } else {
        Write-Log -Tag "windows-terminal" -Message "$settingsPath does not exist yet - creating a new one"
      }

      if (-not $settings.ContainsKey("profiles")) { $settings["profiles"] = @{} }
      if (-not $settings["profiles"].ContainsKey("list")) { $settings["profiles"]["list"] = @() }
      $profileList = [System.Collections.Generic.List[object]]::new()
      foreach ($p in $settings["profiles"]["list"]) {
        if ($p["guid"] -notin @($profileGuid, $cmdProfileGuid, $gitBashProfileGuid)) { $profileList.Add($p) }
      }
      $profileList.Add(@{
        guid              = $profileGuid
        name              = "PowerShell 7"
        commandline       = $pwshExe
        icon              = $pwshExe
        startingDirectory = "%USERPROFILE%"
      })
      # cmd + nav's cmd-init.cmd (deployed to ~/.local/bin by nav/install.ps1).
      # WT expands the %VARS% itself. Without cmd-init the tab is a plain
      # cmd that prints "not recognized" once - run the nav stage.
      $cmdInit = Join-Path (Get-HomeDir) ".local" "bin" "cmd-init.cmd"
      if (-not (Test-Path -LiteralPath $cmdInit)) {
        Write-Log -Tag "windows-terminal" -Level "WARN" -Message "$cmdInit not found - the cmd profile needs it: run pwsh ./main.ps1 -Tool nav"
      }
      $profileList.Add(@{
        guid              = $cmdProfileGuid
        name              = "cmd"
        # cmd and bash `exit` return the LAST command's error code, and WT's
        # default closeOnExit ("automatic") keeps the tab open on a non-zero
        # code ("You can now close this terminal with Ctrl+D..."): close always.
        closeOnExit       = "always"
        commandline       = '%SystemRoot%\System32\cmd.exe /k "%USERPROFILE%\.local\bin\cmd-init.cmd"'
        icon              = '%SystemRoot%\System32\cmd.exe'
        startingDirectory = "%USERPROFILE%"
      })
      # Git Bash from this repo's portable Git for Windows (git/install.ps1
      # extracts PortableGit into <InstallDir>/git, never through mise: no
      # mise backend extracts its .7z.exe, and MinGit has no bash). Only when
      # that is missing, from whichever Git for Windows `git` resolves to
      # (e.g. a machine-wide install): the first parent of git.exe (cmd\,
      # mingw64\bin\ or bin\) that holds bin\bash.exe, the launcher that sets MSYSTEM/PATH before
      # starting usr\bin\bash.exe. `-i -l` = interactive login shell, so
      # ~/.bash_profile and ~/.bashrc load, as in git-bash.exe.
      $gitBashExe = $null
      $gitCmd = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
      $gitCandidates = [System.Collections.Generic.List[string]]::new()
      $gitCandidates.Add((Join-Path $paths.InstallDir "git"))
      if ($gitCmd) {
        $dir = Split-Path -Parent $gitCmd.Source
        for ($i = 0; $i -lt 3 -and $dir; $i++) { $gitCandidates.Add($dir); $dir = Split-Path -Parent $dir }
      }
      foreach ($root in $gitCandidates) {
        $candidate = Join-Path $root "bin" "bash.exe"
        if (Test-Path -LiteralPath $candidate) { $gitBashRoot = $root; $gitBashExe = $candidate; break }
      }
      if ($gitBashExe) {
        # Git for Windows 2.56 moved its files from mingw64\ to ucrt64\.
        $gitBashIcon = @("ucrt64", "mingw64") | ForEach-Object { Join-Path $gitBashRoot $_ "share" "git" "git-for-windows.ico" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        $profileList.Add(@{
          guid              = $gitBashProfileGuid
          name              = "Git Bash"
          closeOnExit       = "always"
          commandline       = "`"$gitBashExe`" -i -l"
          icon              = $gitBashIcon ?? $gitBashExe
          startingDirectory = "%USERPROFILE%"
        })
        Write-Log -Tag "windows-terminal" -Message "Git Bash profile: $gitBashExe"
      } else {
        Write-Log -Tag "windows-terminal" -Level "WARN" -Message "Git Bash not found (no bin\bash.exe next to git) - skipping its profile: run pwsh ./main.ps1 -Tool git"
      }
      $settings["profiles"]["list"] = $profileList
      $settings["defaultProfile"] = $cmdProfileGuid

      # Panes without focus: grey default text + hollow cursor (WT docs,
      # "Unfocused appearance"). Only these two keys are owned; anything else
      # the user put in unfocusedAppearance is kept. ANSI-colored text keeps
      # its colors - just the plain text dims.
      $defaults = $settings["profiles"]["defaults"] ?? @{}
      $unfocused = $defaults["unfocusedAppearance"] ?? @{}
      $unfocused["foreground"] = "#8A8A8A"
      $unfocused["cursorShape"] = "emptyBox"
      $defaults["unfocusedAppearance"] = $unfocused
      $settings["profiles"]["defaults"] = $defaults

      # Nerd Font as the default for EVERY profile (profiles.defaults, not
      # just ours): Neovim/LazyVim icons are drawn by WT itself, also in
      # WSL/SSH tabs, and Cascadia Mono has none of them. Only set once
      # fonts/install.ps1 (or a system-wide install) actually put the font
      # on disk - WT shows an error banner for a font face it can't find.
      # Other font.* keys (size, weight) already in defaults are kept.
      $nerdFontFace = "JetBrainsMono Nerd Font"
      $nerdFontFile = "JetBrainsMonoNerdFont-Regular.ttf"
      $nerdFontInstalled = (Test-Path (Join-Path $env:LOCALAPPDATA "Microsoft" "Windows" "Fonts" $nerdFontFile)) -or (Test-Path (Join-Path $env:WINDIR "Fonts" $nerdFontFile))
      if ($nerdFontInstalled) {
        $defaults = $settings["profiles"]["defaults"] ?? @{}
        $font = $defaults["font"] ?? @{}
        $font["face"] = $nerdFontFace
        $defaults["font"] = $font
        $settings["profiles"]["defaults"] = $defaults
        Write-Log -Tag "windows-terminal" -Message "Default font for all profiles: $nerdFontFace"
      } else {
        Write-Log -Tag "windows-terminal" -Level "WARN" -Message "$nerdFontFace not installed - leaving the font unchanged (run fonts/install.ps1 first; Neovim icons will render as boxes until then)"
      }

      # --- Keybindings -------------------------------------------------------
      # WT 1.21+ format: "actions" holds commands with an "id", and a
      # separate "keybindings" array maps keys -> id. Built-in commands are
      # referenced by their Terminal.* id (verified against WT 1.25's
      # defaults.json), so only our own new-pwsh7-tab command needs an
      # action entry.
      #
      # Layered scheme shared with WezTerm and tmux (see README.md next to
      # this file): terminal layer on Ctrl+Shift+<letter>, tmux layer on
      # Alt+Shift+<letter>. Next/previous tab is N/B in both layers (tmux
      # can't use Tab: Windows owns Alt+Tab); Ctrl+Tab stays as an extra.
      # Overrides these WT defaults on purpose: Ctrl+Shift+D (duplicate
      # tab), Ctrl+Shift+K (clear buffer), Ctrl+Shift+N (new window - use
      # the command palette or `wt`), Ctrl+Shift+Up/Down (scroll one line -
      # Ctrl+Shift+PgUp/PgDn still scroll).
      # H/L cycle panes in order (previous/next, wrapping around) instead of
      # moving left/right: a directional move with no pane on that side is
      # passed through to the shell by WT, which typed the letter at the
      # prompt. J/K stay directional (down/up).
      # No Ctrl+Alt+<key> bindings: Windows reports AltGr as Ctrl+Alt, and on
      # the user's US-International layout AltGr+P/digits/comma type
      # ö ¡ ² ³ ¤ € ¼ ½ ¾ ‘ ç - a Ctrl+Alt binding there can eat the character.
      # Ctrl+Shift+O opens the profile dropdown (pwsh7 / PowerShell 5 / cmd / Git Bash)
      # instead, same key as WezTerm's launcher.
      $bindings = [ordered]@{
        # Duplicate, not SplitPane*: that one opens the default profile in its
        # startingDirectory; this keeps the profile and the folder (OSC 9;9).
        "ctrl+shift+d"     = "Terminal.DuplicatePaneRight"
        "ctrl+shift+s"     = "Terminal.DuplicatePaneDown"
        "ctrl+shift+h"     = "Terminal.MoveFocusPreviousInOrder"
        "ctrl+shift+j"     = "Terminal.MoveFocusDown"
        "ctrl+shift+k"     = "Terminal.MoveFocusUp"
        "ctrl+shift+l"     = "Terminal.MoveFocusNextInOrder"
        "ctrl+shift+left"  = "Terminal.ResizePaneLeft"
        "ctrl+shift+down"  = "Terminal.ResizePaneDown"
        "ctrl+shift+up"    = "Terminal.ResizePaneUp"
        "ctrl+shift+right" = "Terminal.ResizePaneRight"
        "ctrl+shift+z"     = "Terminal.TogglePaneZoom"
        "ctrl+shift+w"     = "Terminal.ClosePane"
        "ctrl+shift+t"     = "Terminal.OpenNewTab"
        "ctrl+shift+n"     = "Terminal.NextTab"
        "ctrl+shift+b"     = "Terminal.PrevTab"
        "ctrl+tab"         = "Terminal.NextTab"
        "ctrl+shift+tab"   = "Terminal.PrevTab"
        "ctrl+shift+p"     = "Terminal.ToggleCommandPalette"
        "ctrl+shift+o"     = "Terminal.OpenNewTabDropdown"
        # Copy / paste / find on Ctrl+Shift+C/V/F, same as WezTerm. These are
        # WT defaults too (defaults.json 1.25), pinned so both terminals stay
        # identical even if WT's defaults change.
        "ctrl+shift+c"     = "Terminal.CopyToClipboard"
        "ctrl+shift+v"     = "Terminal.PasteFromClipboard"
        "ctrl+shift+f"     = "Terminal.FindText"
      }
      # Alt-based WT defaults that would swallow tmux's Alt+Shift layer
      # (Alt+Shift+D split, Alt+Shift+arrows resize) or the shell's/nvim's
      # Alt+arrows before they reach the pane (locally or over SSH): split, move
      # focus, resize. "unbound" lets the keystroke pass through to the
      # shell/tmux. alt+shift+d isn't in WT's defaults.json but WT writes
      # it into the user file (Terminal.DuplicatePaneAuto), so it's here too.
      $unbound = @(
        "alt+shift+d", "alt+shift+-", "alt+shift+plus",
        "alt+left", "alt+down", "alt+up", "alt+right",
        "alt+shift+left", "alt+shift+down", "alt+shift+up", "alt+shift+right",
        # WT defaults on Ctrl+Alt that collide with AltGr characters (see
        # above): switch to tab N, open defaults.json. Tabs: Ctrl+Shift+N/B.
        "ctrl+alt+1", "ctrl+alt+2", "ctrl+alt+3", "ctrl+alt+4", "ctrl+alt+5",
        "ctrl+alt+6", "ctrl+alt+7", "ctrl+alt+8", "ctrl+alt+9", "ctrl+alt+,",
        # Plain Ctrl+V: WT writes it into a new settings.json as paste, which
        # stops it reaching the program - Neovim's visual-block mode never
        # started. Unbound, it still pastes in PowerShell (PSReadLine binds
        # Ctrl+V to Paste); Ctrl+Shift+V pastes everywhere. Ctrl+C is left
        # alone: WT only copies with it when text is selected.
        "ctrl+v"
      )
      # Keys this script owns: everything above, plus bindings earlier
      # versions of this script added and no longer do - Win+` (Quake mode)
      # and Ctrl+Alt+P (new pwsh7 tab, redundant with Ctrl+Shift+T since
      # pwsh7 used to be the default profile).
      $retiredActionId = "User.dotfiles.NewPwsh7Tab"
      $managedKeys = @($bindings.Keys) + $unbound + @('win+`', "ctrl+alt+p")

      $isManaged = { param($keys) foreach ($k in @($keys)) { if ($managedKeys -contains "$k".ToLowerInvariant()) { return $true } }; return $false }

      # Drop every existing binding for a managed key (re-added below),
      # remembering which actions they pointed at.
      $droppedIds = [System.Collections.Generic.HashSet[string]]::new()
      $keybindingList = [System.Collections.Generic.List[object]]::new()
      foreach ($kb in @($settings["keybindings"] ?? @())) {
        if (& $isManaged $kb["keys"]) {
          if ($kb["id"]) { [void]$droppedIds.Add($kb["id"]) }
        } else {
          $keybindingList.Add($kb)
        }
      }
      $stillReferenced = @($keybindingList | ForEach-Object { $_["id"] })

      # Drop legacy-format actions that carry a managed key inline, and
      # user actions orphaned by the cleanup above (e.g. the old
      # User.newTab.* / User.globalSummon.* entries WT auto-migrated from
      # this script's previous inline-keys format). Built-in Terminal.*
      # ids never live in the user file, so they're never touched.
      $actionList = [System.Collections.Generic.List[object]]::new()
      foreach ($a in @($settings["actions"] ?? @())) {
        $legacyManaged = $a.ContainsKey("keys") -and (& $isManaged $a["keys"])
        $orphaned = $a["id"] -and $droppedIds.Contains($a["id"]) -and ($stillReferenced -notcontains $a["id"])
        $isRetired = $a["id"] -eq $retiredActionId
        if (-not $legacyManaged -and -not $orphaned -and -not $isRetired) { $actionList.Add($a) }
      }

      foreach ($key in $bindings.Keys) { $keybindingList.Add(@{ id = $bindings[$key]; keys = $key }) }
      foreach ($key in $unbound) { $keybindingList.Add(@{ id = "unbound"; keys = $key }) }

      $settings["actions"] = $actionList
      $settings["keybindings"] = $keybindingList

      # Forced OFF (not just left unset): a previous run of this script may
      # have written these as true for the old Quake-mode feature, and the
      # whole point now is that WT never keeps running in the system tray -
      # minimize goes to the taskbar, closing all windows exits WT.
      $settings["startOnUserLogin"] = $false
      $settings["minimizeToNotificationArea"] = $false
      $settings["alwaysShowNotificationIcon"] = $false

      # Explorer's "Open in Terminal", a bare `wt` from Run, the shell
      # protocol handler, etc. all open as a new TAB in the current window
      # instead of a brand-new window each time. "useExisting" reuses the
      # most-recent window on the CURRENT virtual desktop; "useAnyExisting"
      # would also yank one over from another desktop, which is more jarring.
      $settings["windowingBehavior"] = "useExisting"

      if (Test-Path $settingsPath) {
        $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
        $backupPath = Join-Path $paths.BackupDir $timestamp "windows-terminal-settings.json"
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
        Write-Log -Tag "windows-terminal" -Message "Backing up existing settings.json -> $backupPath"
        Copy-Item -Path $settingsPath -Destination $backupPath -Force
      }

      ($settings | ConvertTo-Json -Depth 32) | Set-Content -Path $settingsPath -Encoding utf8
      Write-Log -Tag "windows-terminal" -Message "Done: cmd (with nav's cmd-init) is now the default profile; PowerShell 7 is still in the profile menu (or type pw7). Ctrl+Shift+O opens the profile menu (pwsh7 / PowerShell 5 / cmd / Git Bash). Pane/tab keybindings applied (Ctrl+Shift+<letter>; Alt+Shift+<letter> left free for tmux). New terminal launches (Explorer's 'Open in Terminal', bare 'wt', etc.) open as a tab in the current window, not a new one. WT no longer starts on login or minimizes to the system tray - minimizing goes to the taskbar, closing all windows exits WT."
    }
  }
}
if ($IsLinux) {
  Write-Log -Tag "windows-terminal" -Message "Windows Terminal is Windows-only - nothing to do on Linux"
}
