# nav

[English](README.md) · **Español**

Un navegador de carpetas rápido para Windows Terminal, igual en PowerShell 7
y en cmd, sin Clink: `t` abre una sola pantalla de fzf con las subcarpetas de
la carpeta actual, precedidas por tus carpetas de atajos y seguidas por las
unidades y tus carpetas recientes. Además, `z`/`zi` de
zoxide, un historial de carpetas recientes que se alimenta con cada cambio de
carpeta y unos alias cortos para cmd. Solo Windows (la etapa `nav` no hace
nada en Linux).

## Teclas dentro de `t`

| Tecla                             | Acción                                                        |
| --------------------------------- | ------------------------------------------------------------- |
| `Up` / `Down`                     | Moverse                                                       |
| escribir texto                    | Filtrar toda la lista                                         |
| `Enter` / doble clic              | Abrir la carpeta (cualquier entrada) y listarla               |
| `Backspace` (filtro vacío) o `..` | Subir una carpeta                                             |
| `Esc` / `Ctrl+Q`                  | Salir; la shell cambia a la carpeta que muestra el encabezado |
| `Ctrl+C`                          | Salir sin cambiar de carpeta                                  |

El encabezado muestra la carpeta actual y las teclas. Secciones, en orden,
alternando el color normal del texto y un azul suave:

| Sección           | Contenido                                                         |
| ----------------- | ----------------------------------------------------------------- |
| `-- shortcuts --` | tus carpetas de atajos; oculta si no hay ninguna                  |
| `-- folders --`   | `..` y las subcarpetas, terminan en `\` (azul suave)              |
| `-- drives --`    | las demás unidades, como `[D:]`                                   |
| `-- recent --`    | carpetas recientes (azul suave, ruta completa, la última primero) |

Sin atajos, la lista empieza directamente con las carpetas. El filtro se
limpia en cada recarga. Solo carpetas, sin
vista previa. Las carpetas ocultas o de sistema (como `AppData`) no se
listan: `for /d` las omite; para entrar escribe la ruta con `cd`.

Para cambiar de unidad, escribe `[` y su letra (`[d`) y presiona `Enter`.

### Carpetas de atajos

Son las carpetas de `FOLDER__SHORTCUTS` en `application.properties`, las mismas
que yazi abre con `g 1`..`g 9`:

```properties
FOLDER__SHORTCUTS=~/projects;D:\work\my notes
```

Después de editar la clave: `pwsh ./main.ps1 -Tool nav,yazi`.
`nav/install.ps1` las escribe en `~/.config/nav/shortcuts.txt`; una carpeta
que no existe queda oculta hasta que exista. Las unidades no necesitan
configuración: se leen cada vez que arranca `t`.

## Comandos y alias

| Comando      | PowerShell 7                                       | cmd (perfil "cmd" de Windows Terminal)  |
| ------------ | -------------------------------------------------- | --------------------------------------- |
| `t`          | navegador (función en `nav.ps1`)                   | navegador (`t.cmd`)                     |
| `z <words>`  | salto con zoxide (init oficial)                    | salto con zoxide (`z.cmd`)              |
| `z` solo     | carpeta de usuario                                 | carpeta de usuario                      |
| `zi [words]` | elegir con fzf (zoxide)                            | elegir con fzf (`zi.cmd`)               |
| `cd <dir>`   | el nativo; lo registra el hook del prompt          | doskey -> `nav-cd.cmd` (`/d` implícito) |
| `..`         | - (usa `cd ..`)                                    | doskey: subir una carpeta               |
| `ll`         | -                                                  | doskey: `dir /a /o:gn`                  |
| `e`          | -                                                  | doskey: `explorer .`                    |
| `pw7`        | pestaña nueva: PowerShell 7, misma carpeta         | igual                                   |
| `pw5`        | pestaña nueva: Windows PowerShell 5, misma carpeta | igual                                   |

Cada cambio de carpeta (`t`, `cd`, `z`, `zi`, `..`) alimenta zoxide
(`zoxide add`) y pone la carpeta primero en el archivo de recientes. En cmd,
`cd` también cambia de unidad (`cd D:\x` funciona como `cd /d D:\x`).

## Archivo de carpetas recientes

`%USERPROFILE%\.local\state\nav\recent-dirs.txt` (se cambia con la variable
de entorno `NAV_RECENT`). UTF-8 sin BOM, una carpeta por línea, la más
reciente primero, sin duplicados (sin distinguir mayúsculas), máximo 30
entradas. Las carpetas que ya no existen se quitan en la siguiente escritura
y `t` nunca las muestra. Solo se registra la carpeta donde terminas, no las
que recorres dentro de `t`. Tampoco se registra la carpeta donde arranca una
pestaña nueva.

## Archivos

| Archivo (repo `nav/`) | Se copia a              | Función                                                              |
| --------------------- | ----------------------- | -------------------------------------------------------------------- |
| `t.cmd`               | `~/.local/bin`          | ejecuta fzf; `/print` imprime la carpeta (pwsh) en vez de hacer `cd` |
| `nav-list.cmd`        | `~/.local/bin`          | arma la lista en cada recarga (solo comandos internos de cmd)        |
| `nav-hook.cmd`        | `~/.local/bin`          | registro del lado de cmd: `zoxide add` + archivo de recientes        |
| `nav-cd.cmd`          | `~/.local/bin`          | el `cd`/`chdir`/`..` al que apunta doskey                            |
| `z.cmd`, `zi.cmd`     | `~/.local/bin`          | zoxide para cmd (zoxide no tiene init para cmd)                      |
| `pw5.cmd`, `pw7.cmd`  | `~/.local/bin`          | `wt -w 0 new-tab -p <profile> -d <carpeta actual>`                   |
| `cmd-init.cmd`        | `~/.local/bin`          | lo carga el perfil cmd de WT: prompt, doskey, UTF-8                  |
| `nav.ps1`             | `~/.config/nav/nav.ps1` | pwsh: init de zoxide, `t`, hook del prompt (recientes + OSC 9;9)     |

`nav/install.ps1` los copia (`Sync-DotLink`), agrega `~/.local/bin` al PATH
del usuario y escribe este bloque en `$PROFILE.CurrentUserAllHosts` (antes de
cambiar el bloque guarda un respaldo del perfil en `BACKUP_DIR`):

```powershell
# >>> nav (managed by development-environment/nav) >>>
$navProfile = Join-Path $HOME ".config" "nav" "nav.ps1"
if (Test-Path -LiteralPath $navProfile) { . $navProfile }
# <<< nav (managed by development-environment/nav) <<<
```

cmd no tiene archivo de perfil y este repo **no usa AutoRun del registro**:
el perfil `cmd` de Windows Terminal (lo escribe
`windows-terminal/install.ps1`, y es el perfil por defecto) arranca
`%SystemRoot%\System32\cmd.exe /k "%USERPROFILE%\.local\bin\cmd-init.cmd"`.
Un `cmd.exe` abierto de otra forma es cmd normal (`t`, `z`, `zi`, `pw5` y
`pw7` igual funcionan porque están en el PATH; los alias y el registro de
`cd`, no).

## Instalar, verificar, actualizar

fzf y zoxide vienen de mise (`mise registry fzf` -> `aqua:junegunn/fzf`,
`mise registry zoxide` -> `aqua:ajeetdsouza/zoxide`). `-Tool nav` instala
antes mise/fzf/zoxide si faltan:

```powershell
pwsh ./main.ps1 -Tool nav                 # o: -Tool mise,fzf,zoxide,nav,windows-terminal
```

La etapa `mise` deja mise en `INSTALL_DIR\mise` y agrega su carpeta de shims
al PATH del usuario, que es lo que hace funcionar `fzf`/`zoxide` en cmd (cmd
no puede ejecutar `mise activate`):
`%USERPROFILE%\.local\share\mise\shims` (este repo define `XDG_DATA_HOME`,
así que no es el valor por defecto de mise en Windows,
`%LOCALAPPDATA%\mise\shims`). Sin este repo: `winget install jdx.mise`
(winget llega tarde a las versiones nuevas y desactiva `mise self-update`;
actualiza con `winget upgrade jdx.mise`), luego `mise use -g fzf zoxide` y
agrega la carpeta de shims al PATH del usuario.

Abre una terminal **nueva** y luego:

| Verificación               | cmd                          | PowerShell 7              |
| -------------------------- | ---------------------------- | ------------------------- |
| shims en el PATH           | `echo %PATH%`                | `$env:Path -split ';'`    |
| fzf / zoxide se encuentran | `where fzf` / `where zoxide` | `Get-Command fzf, zoxide` |
| versiones                  | `fzf --version`              | `zoxide --version`        |
| scripts de nav en el PATH  | `where t.cmd`                | `Get-Command t, t.cmd`    |

Actualizar: `mise up fzf zoxide` (o `pwsh ./main.ps1 -Tool fzf,zoxide`); mise
mismo: `pwsh ./main.ps1 -Tool mise` (instalado con winget:
`winget upgrade jdx.mise`). Después de editar algo en `nav/`:
`pwsh ./main.ps1 -Tool nav`.

## Rendimiento

Cada `Enter`/`Backspace` en `t` es un `reload` de fzf, que arranca un
`cmd.exe` con `nav-list.cmd` (solo comandos internos: `for /d`, `echo`, sin
programas externos). Arrancar `pwsh` para lo mismo cuesta unos cientos de ms
por recarga, `cmd.exe` decenas de ms, por eso la lista se arma en cmd para las
dos shells. Mídelo en tu computadora (PowerShell 7, en una carpeta con
subcarpetas):

```powershell
Measure-Command { cmd /c nav-list.cmd | Out-Null }                    # una recarga de t
Measure-Command { pwsh -NoProfile -Command 'Get-ChildItem -Directory' } # lo mismo con pwsh
Measure-Command { zoxide add $PWD }                                   # por cada cd
```

Del lado de PowerShell el registro se hace dentro del mismo proceso, desde el
prompt (ningún proceso extra aparte del `zoxide add` del propio zoxide).

## Límites en cmd sin Clink

- Las macros de doskey solo se expanden cuando son la **primera palabra de
  una línea escrita**: `cd x & dir` funciona, `dir & cd x` usa el `cd`
  nativo (no se registra), y lo mismo pasa en archivos batch y bucles `for`.
- cmd no tiene hook de prompt: un cambio de carpeta que no pasa por
  `cd`/`chdir`/`..`/`t`/`z`/`zi` (por ejemplo `pushd`, `popd`, `C:` solo) no
  se registra. El prompt igual muestra la ruta y avisa a Windows Terminal
  (OSC 9;9), porque eso solo usa `$P`.
- Las rutas de `cd` se pasan tal como las escribes: pon entre comillas las
  rutas con `&`, `(`, `)` o `^` (`cd "a&b"`), como ya pide cmd normal.
- `t` abre fzf en pantalla completa: en Windows fzf solo lee texto no ASCII
  sin `--height` (fzf CHANGELOG 0.54.2).

## Windows Terminal

| Tecla / comando                   | Acción                                                             |
| --------------------------------- | ------------------------------------------------------------------ |
| `Ctrl+Shift+T`                    | pestaña nueva con el perfil por defecto (`cmd`)                    |
| `Ctrl+Shift+O`                    | menú de perfiles (cmd, PowerShell 7, Windows PowerShell, ...)      |
| `pw7` / `pw5`                     | pestaña nueva con PowerShell 7 / Windows PowerShell, misma carpeta |
| `Ctrl+Shift+P` -> "Duplicate tab" | pestaña nueva en la misma carpeta (las dos shells envían OSC 9;9)  |

Detalles y todas las teclas: [`../windows-terminal/README.es.md`](../windows-terminal/README.es.md).

## Pasos de prueba

Haz cada uno en una pestaña `cmd` y en una de PowerShell 7:

1. **Espacios:** `mkdir "%TEMP%\nav test\sub dir"` (pwsh:
   `mkdir "$env:TEMP\nav test\sub dir"`), `cd` a `%TEMP%`, `t`, abre
   `nav test\`, luego `sub dir\`, `Esc`: el prompt muestra `...\nav test\sub dir`.
   `t` otra vez: sale primera bajo `-- recent --`; `z sub` vuelve ahí.
2. **Cambio de unidad** (necesita otra unidad, por ejemplo `D:`): desde `C:`,
   `cd D:\` y luego `cd C:\Windows` (en cmd sin `/d`); `t` desde `D:\`, elige
   una reciente en `C:`, `Esc`: también cambia la unidad. `pw7` desde `D:\`
   abre en `D:\`.
3. **Recientes que ya no existen:** entra a `%TEMP%\nav test\sub dir`, sal,
   `rmdir /s /q "%TEMP%\nav test"`, ejecuta `t`: no aparece; después del
   siguiente `cd` tampoco está en `recent-dirs.txt`.
4. **Cancelar:** `t`, entra a una subcarpeta, `Ctrl+C`: sigues en la carpeta
   inicial. Con `Esc`, en cambio: en la subcarpeta.
5. **Subir:** `t`, `Backspace` con el filtro vacío sube; en `C:\` se queda.
