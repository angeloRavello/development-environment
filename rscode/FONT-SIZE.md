# RSCode — font sizes

**English** · [Español](FONT-SIZE.es.md)

`Ctrl` + mouse wheel and `Increase Editor Font Size` only change a temporary
zoom: RSCode keeps it in memory (`editor/zoom.rs`, a port of VS Code's editor
zoom) and drops it on restart. A size that stays is a setting. The terminal is
the exception: `Terminal: Increase Font Size` writes
`terminal.integrated.fontSize` itself (`terminal_contrib.rs`), so it stays.

## The main settings

| What you read         | Setting                        | Default | Also changes                                |
| --------------------- | ------------------------------ | ------- | ------------------------------------------- |
| The file as text      | `editor.fontSize`              | `12`    | Every file in the editor, not only `.md`    |
| The Markdown preview  | `markdown.preview.fontSize`    | `14`    | Code blocks in the preview (`1em` of it)    |
| The terminal          | `terminal.integrated.fontSize` | `12`    | Every terminal (min `6`, max `100`)         |

All of them live in `~/.rscode/User/settings.json` (`$HOME\.rscode` on
Windows).

## Other font sizes RSCode reads

Listed in RSCode v1.151.0.4's settings and read by its code. A `0` default
means "derived from `editor.fontSize`", so these usually follow it on their
own.

| Setting                                | Default | What                                                         |
| -------------------------------------- | ------- | ------------------------------------------------------------ |
| `editor.suggestFontSize`               | `0`     | Suggest widget; `0` = `editor.fontSize`                      |
| `editor.codeLensFontSize`              | `0`     | CodeLens; `0` = 90% of `editor.fontSize`                     |
| `editor.inlayHints.fontSize`           | `0`     | Inlay hints; below `5` or above `editor.fontSize` = that one |
| `editor.minimap.sectionHeaderFontSize` | `9`     | Section headers in the minimap                               |
| `scm.inputFontSize`                    | `13`    | Commit message box                                           |
| `chat.fontSize`                        | `13`    | Chat messages and input                                      |
| `notebook.markup.fontSize`             | `0`     | Notebook text cells; `0` = 120% of `editor.fontSize`         |
| `notebook.output.fontSize`             | `0`     | Notebook output; `0` = `editor.fontSize`                     |

## The UI (menus, sidebar, tabs, status bar)

There is no setting for it. VS Code scales its whole window with
`window.zoomLevel` / `View: Zoom In`, but RSCode dropped both:
`keybindings.rs` skips the zoom shortcuts because "window-wide scaling ...
GPUI cannot apply", and no code reads `window.zoomLevel`. The only lever left
is Windows' own display scale (`Settings > System > Display > Scale`, no admin
needed), which affects every app; not tested with RSCode.

## Change or create them by hand

| Way            | Steps                                                                                     |
| -------------- | ----------------------------------------------------------------------------------------- |
| Settings UI    | `Ctrl+,`, search the setting name, type the number                                        |
| JSON           | `Ctrl+Shift+P` -> `Preferences: Open User Settings (JSON)`, add or edit the keys          |

```json
{
  "editor.fontSize": 16,
  "markdown.preview.fontSize": 18,
  "terminal.integrated.fontSize": 16
}
```

If an open preview keeps the old size, close and reopen it.

## One value for all

There is no native way: a setting cannot read another setting's value, and
the preview only reads `markdown.preview.fontSize` (its `previewConfig.js`,
minimum `8`).

So keep one number and write them from it. From the repo root, with RSCode
closed:

```powershell
$size = 16
. ./lib/common.ps1
Set-JsonSettingValues -Path (Join-Path $HOME ".rscode" "User" "settings.json") -Values ([ordered]@{ "editor.fontSize" = $size; "markdown.preview.fontSize" = $size + 2; "terminal.integrated.fontSize" = $size }) -BackupDir (Get-BootstrapPaths).BackupDir -Tag "rscode"
```

- `+ 2` keeps the gap between the editor and preview defaults (`12` / `14`).
  Use `$size` alone for the exact same number.
- The settings with a `0` default above follow `editor.fontSize` by
  themselves; add a key to the list only to pin it.
- It only rewrites the file when a value changes, after a backup to
  `BACKUP_DIR`; it keeps every other key but drops `//` comments.

## VS Code

Same settings, in `%APPDATA%\Code\User\settings.json` (Default profile) or
the profile's own `settings.json`. VS Code does apply `window.zoomLevel` set
in `settings.json` (each step is 20%), which grows the UI, the editor, the
preview and the terminal together.
