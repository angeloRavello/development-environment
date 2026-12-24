# JetBrains Toolbox — cheat sheet

**English** · [Español](README.es.md)

Optional tool, Windows only: not in the menu's `A` or `-All`. The
[Toolbox App](https://www.jetbrains.com/toolbox-app/) installs, updates and
removes JetBrains IDEs (IntelliJ IDEA, ...). It is not in mise's registry
nor aqua, so `toolbox/install.ps1` downloads it from JetBrains itself.

## What the install does

| Step       | Detail                                                                                                                  |
| ---------- | ----------------------------------------------------------------------------------------------------------------------- |
| Check      | Skips the install when `%LOCALAPPDATA%\JetBrains\Toolbox\bin\jetbrains-toolbox.exe` exists: Toolbox updates itself      |
| Download   | Latest release from JetBrains' release API (`code=TBA`), x64 or arm64, into `DOWNLOADS_DIR`                             |
| Verify     | SHA-256 against the `.sha256` file the API links to; a mismatch deletes the file and installs nothing                   |
| Install    | `jetbrains-toolbox-<build>.exe /headless`: silent, per-user (registered under `HKCU`), no admin, 600 s timeout          |
| Statistics | `"statistics": {"allow": false}` in `%LOCALAPPDATA%\JetBrains\Toolbox\.settings.json`; skipped while Toolbox runs       |

## Commands

| Command                                                             | Action                                                 |
| ------------------------------------------------------------------- | ------------------------------------------------------ |
| `pwsh ./main.ps1 -Tool toolbox`                                     | Install if missing, then turn statistics off           |
| `& "$env:LOCALAPPDATA\JetBrains\Toolbox\bin\jetbrains-toolbox.exe"` | Start Toolbox (or the Start menu)                      |
| `& "$env:LOCALAPPDATA\JetBrains\Toolbox\bin\Uninstall.exe"`         | Uninstall Toolbox (the IDEs it installed are separate) |

Quit Toolbox from its tray icon before running the install again, or the
statistics setting is skipped with a WARN (a running Toolbox keeps its
settings in memory).

## Updates

Toolbox's own self-update is deliberately left on: keeping itself and the
IDEs current is what it is for. This repo never reinstalls or downgrades an
existing Toolbox.

## Not checked

- The `/headless` install itself: Toolbox was already installed on the
  machine this was written on, so only the download, the SHA-256 check and
  the statistics setting were run. The switch comes from winget's manifest
  for `JetBrains.Toolbox`.
- Installing IDEs through Toolbox from the command line.
