# RSCode — tamaños de letra

[English](FONT-SIZE.md) · **Español**

`Ctrl` + rueda del mouse e `Increase Editor Font Size` solo cambian un zoom
temporal: RSCode lo guarda en memoria (`editor/zoom.rs`, un port del zoom del
editor de VS Code) y lo pierde al reiniciar. Un tamaño que se mantenga es un
setting. La terminal es la excepción: `Terminal: Increase Font Size` escribe
`terminal.integrated.fontSize` directamente (`terminal_contrib.rs`), así que
se mantiene.

## Los settings principales

| Qué lees               | Setting                        | Default | También cambia                                   |
| ---------------------- | ------------------------------ | ------- | ------------------------------------------------ |
| El archivo como texto  | `editor.fontSize`              | `12`    | Todos los archivos del editor, no solo los `.md` |
| El preview de Markdown | `markdown.preview.fontSize`    | `14`    | Los bloques de código del preview (`1em` de él)  |
| La terminal            | `terminal.integrated.fontSize` | `12`    | Todas las terminales (mín. `6`, máx. `100`)      |

Todos están en `~/.rscode/User/settings.json` (`$HOME\.rscode` en Windows).

## Otros tamaños de letra que RSCode lee

Están en los settings de RSCode v1.151.0.4 y su código los lee. Un default
`0` significa "derivado de `editor.fontSize`", así que normalmente lo siguen
solos.

| Setting                                | Default | Qué                                                                |
| -------------------------------------- | ------- | ------------------------------------------------------------------ |
| `editor.suggestFontSize`               | `0`     | Widget de sugerencias; `0` = `editor.fontSize`                     |
| `editor.codeLensFontSize`              | `0`     | CodeLens; `0` = 90% de `editor.fontSize`                           |
| `editor.inlayHints.fontSize`           | `0`     | Inlay hints; menos de `5` o más que `editor.fontSize` = ese valor  |
| `editor.minimap.sectionHeaderFontSize` | `9`     | Encabezados de sección en el minimapa                              |
| `scm.inputFontSize`                    | `13`    | Cuadro del mensaje de commit                                       |
| `chat.fontSize`                        | `13`    | Mensajes y entrada del chat                                        |
| `notebook.markup.fontSize`             | `0`     | Celdas de texto de notebooks; `0` = 120% de `editor.fontSize`      |
| `notebook.output.fontSize`             | `0`     | Salida de notebooks; `0` = `editor.fontSize`                       |

## La UI (menús, barra lateral, pestañas, barra de estado)

No hay setting para eso. VS Code escala toda su ventana con
`window.zoomLevel` / `View: Zoom In`, pero RSCode quitó los dos:
`keybindings.rs` omite los atajos de zoom porque "window-wide scaling ...
GPUI cannot apply", y ningún código lee `window.zoomLevel`. La única opción
que queda es la escala de pantalla de Windows
(`Settings > System > Display > Scale`, sin admin), que afecta a todas las
aplicaciones; no probada con RSCode.

## Cambiarlos o crearlos a mano

| Forma          | Pasos                                                                                  |
| -------------- | -------------------------------------------------------------------------------------- |
| UI de settings | `Ctrl+,`, busca el nombre del setting, escribe el número                               |
| JSON           | `Ctrl+Shift+P` -> `Preferences: Open User Settings (JSON)`, agrega o edita las claves  |

```json
{
  "editor.fontSize": 16,
  "markdown.preview.fontSize": 18,
  "terminal.integrated.fontSize": 16
}
```

Si un preview abierto sigue con el tamaño anterior, ciérralo y vuelve a abrirlo.

## Un solo valor para todos

No hay forma nativa: un setting no puede leer el valor de otro, y el preview
solo lee `markdown.preview.fontSize` (su `previewConfig.js`, mínimo `8`).

Así que guarda un solo número y escribe los demás a partir de él. Desde la
raíz del repo, con RSCode cerrado:

```powershell
$size = 16
. ./lib/common.ps1
Set-JsonSettingValues -Path (Join-Path $HOME ".rscode" "User" "settings.json") -Values ([ordered]@{ "editor.fontSize" = $size; "markdown.preview.fontSize" = $size + 2; "terminal.integrated.fontSize" = $size }) -BackupDir (Get-BootstrapPaths).BackupDir -Tag "rscode"
```

- `+ 2` mantiene la diferencia entre los defaults del editor y del preview
  (`12` / `14`). Usa `$size` solo para tener exactamente el mismo número.
- Los settings con default `0` de arriba siguen a `editor.fontSize` solos;
  agrega una clave a la lista solo para fijarla.
- Solo reescribe el archivo cuando un valor cambia, después de un respaldo en
  `BACKUP_DIR`; mantiene todas las demás claves pero borra los comentarios `//`.

## VS Code

Los mismos settings, en `%APPDATA%\Code\User\settings.json` (perfil Default)
o en el `settings.json` propio del perfil. VS Code sí aplica
`window.zoomLevel` puesto en `settings.json` (cada paso es 20%), que agranda
la UI, el editor, el preview y la terminal a la vez.
