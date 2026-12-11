# Inlyne

**English** · [Español](README.es.md)

GPU-rendered markdown viewer (no browser). Opens a window per file and
live-reloads when the file changes.

## Install and config

| Item                 | Value                                                                                                        |
| -------------------- | ------------------------------------------------------------------------------------------------------------ |
| Install              | `mise use --global github:Inlyne-Project/inlyne` (`pwsh main.ps1 -Tool inlyne`)                              |
| Config (Windows)     | `%APPDATA%\inlyne\inlyne.toml` (does not follow `XDG_CONFIG_HOME`)                                           |
| Config (Linux)       | `~/.config/inlyne/inlyne.toml`                                                                               |
| Source of the config | `inlyne/inlyne.toml` in this repo: `theme = "Auto"`, `page-width = 900`; everything else is Inlyne's default |

Editing the repo file needs a re-run of `inlyne/install.ps1` to redeploy it.

## CLI

| Command                                             | Action                                |
| --------------------------------------------------- | ------------------------------------- |
| `inlyne view <FILE>` (or `inlyne <FILE>`)           | Open a markdown file                  |
| `inlyne view <FILE> -t dark`                        | Force theme (`auto`, `dark`, `light`) |
| `inlyne view <FILE> -w 700`                         | Max page width in pixels              |
| `inlyne view <FILE> -c <config>`                    | Use another config file               |
| `inlyne view <FILE> -s 1.5`                         | Scale factor                          |
| `inlyne view <FILE> --win-size 1000x800` / `-p x,y` | Window size / position                |
| `inlyne config open`                                | Open the config file in your editor   |

## Keys (defaults, Inlyne v0.5.3)

| Key                                   | Action                                                   |
| ------------------------------------- | -------------------------------------------------------- |
| `j` / `Down`, `k` / `Up`              | Scroll down / up                                         |
| `PageDown` / `PageUp`                 | Page down / up                                           |
| `Home` / `gg`, `End` / `G`            | Top / bottom                                             |
| `y`, `Ctrl+C`                         | Copy selection                                           |
| `Ctrl+=` / `Ctrl+-`                   | Zoom in / out                                            |
| `Alt+Right` / `bn`, `Alt+Left` / `bp` | Next / previous file in history (after following a link) |
| `Esc`, `q`, `ZZ`, `ZQ`                | Quit                                                     |

Verified against `src/keybindings/defaults.rs` and `inlyne.default.toml` at
tag `v0.5.3`.

## Neovim

`<leader>cv` in a markdown buffer opens the file in Inlyne (detached).

## Telemetry

None: no telemetry or update check in the code. The only network use is
fetching remote images referenced by the markdown.

## Linux

Needs fontconfig, xkbcommon and wayland or X11 runtime libraries (present on
a desktop Ubuntu). `install.ps1` does not install them (no sudo).
