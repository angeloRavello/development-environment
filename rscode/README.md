# RSCode — cheat sheet

**English** · [Español](README.es.md)

Optional tool: not in the menu's `A` or `-All`. [RSCode](https://github.com/rokartur/rscode)
is VS Code 1.151 with the Electron workbench replaced by one native Rust
process drawn with GPUI (Zed's UI framework); extensions run unchanged in a
Bun extension host, and webviews (Markdown preview) use the OS web engine
(WebView2 on Windows). It is a young, single-author project.

It is installed through mise's generic `github:` backend: RSCode is in
neither mise's registry nor aqua, so the release archive is downloaded
without a checksum check. Everything below goes through mise, never through
RSCode's own setup `.exe`.

## Install, update, reinstall, remove

| Command                                                    | Action                                                                                  |
| ---------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `pwsh ./main.ps1 -Tool rscode`                             | Install (newest release) and turn off RSCode's own update check                         |
| `rscode <folder>`                                          | Open a folder (new terminal after the first install)                                    |
| `mise outdated github:rokartur/rscode`                     | Show whether a newer release exists; installs nothing                                   |
| `mise upgrade github:rokartur/rscode`                      | Update to the newest release; the old one is removed after `upgrade.prune_after`        |
| `mise upgrade --prune github:rokartur/rscode`              | Update and remove the old version right away                                            |
| `mise install --force github:rokartur/rscode`              | Reinstall the current version (broken or half-deleted install)                          |
| `mise unuse --global github:rokartur/rscode`               | Remove: drops it from mise's global config and uninstalls it                            |
| `mise ls github:rokartur/rscode`                           | Installed versions                                                                      |

Plain `mise upgrade` (no tool name) updates **every** mise tool, not only RSCode.
mise never updates anything by itself: the config says
`"github:rokartur/rscode" = "latest"`, which only means "newest release when
you ask for it".

## Java and Maven

The stage also installs the Java extensions from Open VSX (`redhat.java`,
Maven, Debugger, Test Runner, Project Manager for Java) and the same Java
settings as VS Code: mise JDKs as runtimes, jdtls on the highest JDK >= 21
with a 1G heap, **LightWeight** mode until `Java: Switch to Standard Mode`.
Checked here: the extensions install and jdtls' syntax server starts on a
Maven project; the rest (Standard mode, debug, tests) was not exercised in
RSCode. Modes, reading without a language server (`rscode --disable-extensions
<folder>`: the built-in Java grammar still colors it) and `.code-workspace`
files (RSCode opens them too) work as in [`vscode/README.md`](../vscode/README.md).

## Settings and data

Font sizes (editor, Markdown preview, terminal, others; the UI cannot scale),
and how to set them from one value: [FONT-SIZE.md](FONT-SIZE.md).

| Path                                  | What                                                                        |
| ------------------------------------- | --------------------------------------------------------------------------- |
| `~/.rscode/User/settings.json`        | User settings (same keys as VS Code)                                        |
| `~/.rscode/extensions`                | Installed extensions                                                        |
| `%LOCALAPPDATA%\RSCode\WebView2`      | Webview profile (Windows only)                                              |

`mise unuse` removes only the program. To remove your settings and
extensions too, delete those folders (pwsh):
`Remove-Item -Recurse -Force ~/.rscode, "$env:LOCALAPPDATA\RSCode"`.

The installer sets `"update.mode": "none"` in `settings.json` (backed up to
`BACKUP_DIR` first; comments in the file are not kept by that rewrite, and it
only rewrites when the value differs). Without it RSCode checks its GitHub
release feed 30 s after start and then hourly; an install from the archive,
like this one, cannot replace itself anyway, it only offers the download. No
telemetry sender was found at v1.151.0.4.
