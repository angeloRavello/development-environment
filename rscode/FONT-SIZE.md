# RSCode — font size of the editor and the Markdown preview

**English** · [Español](FONT-SIZE.es.md)

`Ctrl` + mouse wheel and `Increase Editor Font Size` only change a temporary
zoom: RSCode keeps it in memory (`editor/zoom.rs`, a port of VS Code's editor
zoom) and drops it on restart. A size that stays is a setting.

## The two settings

| What you read          | Setting                     | Default | Also changes                                |
| ---------------------- | --------------------------- | ------- | ------------------------------------------- |
| The file as text       | `editor.fontSize`           | `12`    | Every file in the editor, not only `.md`    |
| The Markdown preview   | `markdown.preview.fontSize` | `14`    | Code blocks in the preview (`1em` of it)    |

Both live in `~/.rscode/User/settings.json` (`$HOME\.rscode` on Windows).

## Change or create them by hand

| Way            | Steps                                                                                         |
| -------------- | --------------------------------------------------------------------------------------------- |
| Settings UI    | `Ctrl+,`, search `editor.fontSize`, type the number; same for `markdown.preview.fontSize`     |
| JSON           | `Ctrl+Shift+P` -> `Preferences: Open User Settings (JSON)`, add or edit the two keys          |

```json
{
  "editor.fontSize": 16,
  "markdown.preview.fontSize": 18
}
```

If an open preview keeps the old size, close and reopen it.

## One value for both

There is no native way: a setting cannot read another setting's value, and
the preview only reads `markdown.preview.fontSize` (its `previewConfig.js`,
minimum `8`). VS Code's `window.zoomLevel` scales the whole window at once,
but no code in RSCode v1.151.0.4 applies it.

So keep one number and write both from it. From the repo root, with RSCode
closed:

```powershell
$size = 16
. ./lib/common.ps1
Set-JsonSettingValues -Path (Join-Path $HOME ".rscode" "User" "settings.json") -Values ([ordered]@{ "editor.fontSize" = $size; "markdown.preview.fontSize" = $size + 2 }) -BackupDir (Get-BootstrapPaths).BackupDir -Tag "rscode"
```

- `+ 2` keeps the gap between the defaults (`12` / `14`). Use `$size` alone
  for the exact same number in both.
- It only rewrites the file when a value changes, after a backup to
  `BACKUP_DIR`; it keeps every other key but drops `//` comments.

## VS Code

Same two settings, in `%APPDATA%\Code\User\settings.json` (Default profile)
or the profile's own `settings.json`. VS Code does apply `window.zoomLevel`
set in `settings.json` (each step is 20%), which grows the editor, the preview
and the rest of the window together.
