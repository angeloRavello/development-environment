# RSCode — tamaño de letra del editor y del preview de Markdown

[English](FONT-SIZE.md) · **Español**

`Ctrl` + rueda del mouse e `Increase Editor Font Size` solo cambian un zoom
temporal: RSCode lo guarda en memoria (`editor/zoom.rs`, un port del zoom del
editor de VS Code) y lo pierde al reiniciar. Un tamaño que se mantenga es un
setting.

## Los dos settings

| Qué lees               | Setting                     | Default | También cambia                                   |
| ---------------------- | --------------------------- | ------- | ------------------------------------------------ |
| El archivo como texto  | `editor.fontSize`           | `12`    | Todos los archivos del editor, no solo los `.md` |
| El preview de Markdown | `markdown.preview.fontSize` | `14`    | Los bloques de código del preview (`1em` de él)  |

Los dos están en `~/.rscode/User/settings.json` (`$HOME\.rscode` en Windows).

## Cambiarlos o crearlos a mano

| Forma          | Pasos                                                                                           |
| -------------- | ----------------------------------------------------------------------------------------------- |
| UI de settings | `Ctrl+,`, busca `editor.fontSize`, escribe el número; lo mismo para `markdown.preview.fontSize` |
| JSON           | `Ctrl+Shift+P` -> `Preferences: Open User Settings (JSON)`, agrega o edita las dos claves       |

```json
{
  "editor.fontSize": 16,
  "markdown.preview.fontSize": 18
}
```

Si un preview abierto sigue con el tamaño anterior, ciérralo y vuelve a abrirlo.

## Un solo valor para los dos

No hay forma nativa: un setting no puede leer el valor de otro, y el preview
solo lee `markdown.preview.fontSize` (su `previewConfig.js`, mínimo `8`). El
`window.zoomLevel` de VS Code escala toda la ventana a la vez, pero ningún
código de RSCode v1.151.0.4 lo aplica.

Así que guarda un solo número y escribe los dos a partir de él. Desde la raíz
del repo, con RSCode cerrado:

```powershell
$size = 16
. ./lib/common.ps1
Set-JsonSettingValues -Path (Join-Path $HOME ".rscode" "User" "settings.json") -Values ([ordered]@{ "editor.fontSize" = $size; "markdown.preview.fontSize" = $size + 2 }) -BackupDir (Get-BootstrapPaths).BackupDir -Tag "rscode"
```

- `+ 2` mantiene la diferencia entre los defaults (`12` / `14`). Usa `$size`
  solo para tener exactamente el mismo número en los dos.
- Solo reescribe el archivo cuando un valor cambia, después de un respaldo en
  `BACKUP_DIR`; mantiene todas las demás claves pero borra los comentarios `//`.

## VS Code

Los mismos dos settings, en `%APPDATA%\Code\User\settings.json` (perfil
Default) o en el `settings.json` propio del perfil. VS Code sí aplica
`window.zoomLevel` puesto en `settings.json` (cada paso es 20%), que agranda
el editor, el preview y el resto de la ventana a la vez.
