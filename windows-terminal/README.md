# Windows Terminal — cheat sheet

**English** · [Español](README.es.md)

Keybindings applied by `install.ps1` (merged into WT's `settings.json`).
They follow one layered scheme shared with WezTerm and tmux: same letters,
different modifier.

| Layer                                | Modifier                        |
| ------------------------------------ | ------------------------------- |
| Terminal (Windows Terminal, WezTerm) | `Ctrl+Shift+<letter>`           |
| tmux (`tmux/README.md`)              | `Alt+Shift+<letter>`, no prefix |

## Panes

| Key                              | Action                                        |
| -------------------------------- | --------------------------------------------- |
| `Ctrl+Shift+D`                   | Split right, same profile and folder          |
| `Ctrl+Shift+S`                   | Split down, same profile and folder           |
| `Ctrl+Shift+H` / `Ctrl+Shift+L`  | Previous / next pane, in order (wraps around) |
| `Ctrl+Shift+J` / `Ctrl+Shift+K`  | Pane below / above                            |
| `Ctrl+Shift+←` / `↓` / `↑` / `→` | Resize pane                                   |
| `Ctrl+Shift+Z`                   | Zoom pane (toggle)                            |
| `Ctrl+Shift+W`                   | Close pane                                    |

## Tabs

| Key                               | Action                                                                                    |
| --------------------------------- | ----------------------------------------------------------------------------------------- |
| `Ctrl+Shift+T`                    | New tab (default profile: cmd, with nav's `cmd-init`)                                     |
| `Ctrl+Shift+O`                    | Profile menu: new PowerShell 7 / PowerShell 5 / cmd / Git Bash tab                        |
| `Ctrl+Shift+N` / `Ctrl+Shift+B`   | Next / previous ("back") tab                                                              |
| `Ctrl+Tab` / `Ctrl+Shift+Tab`     | Next / previous tab (extra)                                                               |
| `pw7` / `pw5` (typed)             | New PowerShell 7 / Windows PowerShell tab in the current folder ([nav](../nav/README.md)) |
| `Ctrl+Shift+P` -> "Duplicate tab" | New tab of the same profile in the same folder                                            |

## Other

| Key                             | Action                                                                                         |
| ------------------------------- | ---------------------------------------------------------------------------------------------- |
| `Ctrl+Shift+P`                  | Command palette: type to search every action, `Enter` runs it                                  |
| `Ctrl+Shift+F`                  | Find in the scrollback (case-insensitive by default)                                           |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copy / paste (`Ctrl+C` also copies while text is selected)                                     |
| `Ctrl+V`                        | **Not** bound: goes to the program. PowerShell pastes with it; Neovim starts visual-block mode |
| `Ctrl+Shift+PgUp` / `PgDn`      | Scroll one page (WT default)                                                                   |
| `Ctrl+,`                        | Settings (WT default)                                                                          |
| `Alt+Enter` / `F11`             | Full screen (WT default; WezTerm also uses `Alt+Enter`)                                        |

## Profiles and panes

- Default profile: **cmd**, started as
  `cmd.exe /k "%USERPROFILE%\.local\bin\cmd-init.cmd"` (prompt with the path,
  doskey aliases, `t` navigator: see [`../nav/README.md`](../nav/README.md)).
  "PowerShell 7" stays in the `Ctrl+Shift+O` menu.
- **Git Bash** profile, also in that menu: `"<git>\bin\bash.exe" -i -l` of the
  portable Git that `git/install.ps1` extracts into `<INSTALL_DIR>\git` (git is not
  installed through mise: no mise backend unpacks PortableGit, and MinGit has no
  bash); if it is missing, of the Git for Windows `git` resolves to (skipped with
  a WARN if there is none).
  It does not report its folder to WT, so a split from Git Bash starts in
  `%USERPROFILE%`.
- cmd and Git Bash close their tab on `exit` whatever the exit code (`closeOnExit`
  `always`): both return the last commands error code, and WTs default kept the
  tab open with `You can now close this terminal with Ctrl+D, or press Enter to restart`.
- Panes **without** focus get grey plain text and a hollow cursor
  (`profiles.defaults.unfocusedAppearance`: `foreground` `#8A8A8A`,
  `cursorShape` `emptyBox`), so with two panes side by side the focused one
  stands out; colored output keeps its colors. WT has no setting for the
  width or color of the pane border.
- Both shells report their folder to WT (OSC 9;9), so "Duplicate tab" and
  a split pane open in the same folder.

## Overridden and unbound defaults

- Overridden: `Ctrl+Shift+D` (was duplicate tab), `Ctrl+Shift+K` (was clear
  buffer), `Ctrl+Shift+N` (was new window — use the palette or `wt`),
  `Ctrl+Shift+↑`/`↓` (was scroll one line).
- Unbound, so they reach tmux or the shell/nvim (also over SSH): `Alt+Shift+D`,
  `Alt+Shift+-`, `Alt+Shift+Plus`, `Alt+arrows`, `Alt+Shift+arrows`.
- Unbound, so `AltGr` types its character: `Ctrl+Alt+1`…`9` (jump to tab N)
  and `Ctrl+Alt+,` (open defaults file). Windows reports `AltGr` as
  `Ctrl+Alt`, and on the US-International layout `AltGr+1`…`9` / `AltGr+,`
  type `¡ ² ³ ¤ € ¼ ½ ¾ ‘` / `ç`. This repo adds no `Ctrl+Alt` shortcuts.
