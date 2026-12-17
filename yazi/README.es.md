# yazi

[English](README.md) · **Español**

Guía rápida de lo que este repo configura encima de los defaults de yazi, y
cómo verificar la configuración. La config vive en `~/.config/yazi` en los
dos SO.

## Shell

| Comando                | Acción                                                                                         |
| ---------------------- | ---------------------------------------------------------------------------------------------- |
| `y`                    | Abre yazi; al salir, la shell hace `cd` al último directorio en el que estabas                 |
| `yazi`                 | Abre yazi; al salir, la shell se queda donde estaba                                            |
| `y gz`                 | Elige un directorio reciente (zoxide + fzf) y abre yazi ahí. `Esc` no abre nada                |
| `y g1` … `y g9`        | Abre yazi en tu carpeta 1 … 9 de `FOLDER__SHORTCUTS`                                           |
| `y ge`, `y gw`, `y gC` | Abre yazi en cualquier otro salto `g` de la tabla de abajo (Escritorio, Descargas, una unidad) |

`y <teclas>` acepta todos los saltos del menú `g` de abajo como una sola
palabra sin espacio: `g z` dentro de yazi es `y gz` en la shell. La lista
se arma desde el `keymap.toml` desplegado, así que los dos siempre
coinciden. Importan las mayúsculas (`y gC` es la unidad C:). Solo cuenta un
único argumento que no sea una ruta existente: si hay una carpeta llamada
`gz` en el directorio actual, `y gz` abre esa carpeta, y `y <ruta>` sigue
abriendo yazi en cualquier ruta.

## Saltar a un directorio (menú `g`)

Presiona `g` y espera para ver el menú completo. `g h`, `g c`, `g d`, `g t`,
`g <Space>`, `g f` y `g g` son defaults de yazi. El resto vienen de este
repo.

| Tecla             | Acción                                                                                                                        |
| ----------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| `g z`             | Directorios recientes (zoxide + fzf): escribe para filtrar, `Enter` para saltar, `Esc` para cancelar                          |
| `Z`               | Igual que `g z` (default de yazi)                                                                                             |
| `z`               | fzf sobre los archivos y carpetas bajo el directorio actual (default de yazi)                                                 |
| `g e`             | `~/Desktop`                                                                                                                   |
| `g w`             | `~/Downloads`                                                                                                                 |
| `g h`             | `~` (default)                                                                                                                 |
| `g c`             | `~/.config` (default)                                                                                                         |
| `g d`             | `~/Downloads` (default)                                                                                                       |
| `g <Space>`       | Escribe una ruta a la que hacer `cd` (default)                                                                                |
| `g C`, `g D`, ... | Solo Windows: raíz de cada unidad fija (letra mayúscula, generado al instalar)                                                |
| `g 1` .. `g 9`    | Las carpetas listadas en `FOLDER__SHORTCUTS` (`application.properties`), en orden; la etiqueta es `Go to <nombre de carpeta>` |
| `H` / `L`         | Atrás / adelante en el historial de directorios de esta sesión (default)                                                      |

### Atajos de carpetas propios: `FOLDER__SHORTCUTS`

Clave opcional en `application.properties`: hasta 9 carpetas, separadas por
`;`, cada una una ruta absoluta para el SO actual o que empiece por `~` (tu
carpeta de usuario). Los espacios en una ruta no son problema, no hace
falta entrecomillar.

```
FOLDER__SHORTCUTS=~/projects;D:\work\my notes
```

`yazi/install.ps1` escribe cada una en el `keymap.toml` desplegado como
`g <n>` -> `cd "<path>"` (con barras normales, para que las barras
invertidas de Windows no se lean como escapes). Reglas:

- Una carpeta que no existe se omite con un WARN. La numeración sigue siendo
  consecutiva entre las utilizables, así que la segunda carpeta utilizable
  siempre es `g 2`.
- Solo se usan 9; el resto se ignora con un WARN.
- `g 1`..`g 9` no chocan con ningún default de yazi (`g g`, `g h`, `g c`,
  `g d`, `g <Space>`, `g f`, verificado contra yazi 26.5.6).
- El keymap se reconstruye desde el archivo versionado en cada ejecución,
  así que volver a ejecutar nunca duplica entradas. Para cambiar la lista,
  edita la clave y ejecuta `pwsh ./main.ps1 -Tool yazi`.

### Cómo se construye la lista de directorios recientes

`init.lua` activa la opción `update_db` del plugin zoxide integrado en
yazi. Cada directorio al que entras **dentro de yazi** se registra con
`zoxide add`. `cd` en la shell no registra nada, porque el hook de shell de
zoxide no está instalado. La lista se ordena por frecencia (frecuencia más
lo reciente) y persiste entre sesiones. En Windows la lista de fzf no tiene
panel de vista previa; esa vista previa solo existe en Unix en el plugin.

Flujo típico desde un panel nuevo: `y gz` (o `y` → `g z`) → elegir → `q`.
La shell ya está en ese directorio.

## Cambios hechos en esta configuración

1. **`YAZI_CONFIG_HOME` (solo Windows).** Sin esta variable, yazi en Windows
   lee `%APPDATA%\yazi\config`, así que los archivos que este repo
   desplegaba en `~/.config/yazi` se ignoraban. `install.ps1` ahora define
   `YAZI_CONFIG_HOME=%USERPROFILE%\.config\yazi` como variable de usuario
   (`HKCU\Environment`, sin admin). Linux ya lee `~/.config/yazi`.
2. **Respaldo de la config antigua de AppData.** Si existe
   `%APPDATA%\yazi\config`, se mueve a
   `<WINDOWS__BACKUP_DIR>/<timestamp>/AppData-yazi-config`. La carpeta
   `state` de yazi que está al lado no se toca. Los saltos hechos a mano que
   vivían ahí se migraron a `keymap.toml`:
   - `g e` (Escritorio) y `g w` (Descargas) no cambian.
   - `g h` ya es un default de yazi.
   - Los saltos de unidad `g c` → `C:\` y `g d` → `D:\` ahora son
     **`g C` / `g D`** (mayúsculas). Se generan para las unidades fijas que
     tenga la máquina. `g c` / `g d` en minúscula vuelven a los defaults de
     yazi (`~/.config`, `~/Downloads`).
3. **zoxide y fzf** se instalan con `mise use --global` en los dos SO, en
   sus propias etapas ([`../zoxide`](../zoxide/README.es.md),
   [`../fzf`](../fzf/README.es.md)), que se ejecutan antes de `yazi`.
   Instálalos solo con mise: una copia de winget/apt solo duplica la de mise
   en el PATH.
4. **`init.lua`** (nuevo, desplegado en `~/.config/yazi/init.lua`) activa el
   `update_db` de zoxide.
5. **`keymap.toml`** agrega `g z`, `g e` y `g w`.
6. **`y` acepta un salto como argumento** (`y gz`, `y g1`, ...).
   `install.ps1` lee los saltos `g` del keymap desplegado y los escribe en
   la función `y`, así que vuelve a ejecutar `pwsh ./main.ps1 -Tool yazi`
   después de cambiar `FOLDER__SHORTCUTS` y abre una terminal nueva.

## Cómo probarlo

Ejecútalos desde una **terminal nueva** después de la instalación, porque
los cambios de `YAZI_CONFIG_HOME` y del PATH solo llegan a procesos nuevos.

1. Instala (las dependencias primero, en el mismo orden que `main.ps1`):
   ```
   pwsh fzf/install.ps1
   pwsh zoxide/install.ps1
   pwsh yazi/install.ps1
   ```
   En Windows, el log de yazi debería mostrar
   `Set-UserEnvVar: YAZI_CONFIG_HOME=...` y, solo en la primera ejecución,
   `Moving legacy ...AppData\Roaming\yazi\config`.
2. Abre una terminal nueva y verifica la ruta de la config:
   ```
   yazi --debug
   ```
   En la sección `Config`, `Init`, `Yazi`, `Keymap` y `Theme` deben apuntar
   a `~/.config/yazi/...` y mostrar un tamaño en caracteres, no
   `cannot find the file`. En `Variables`, `YAZI_CONFIG_HOME` debe estar
   definida en Windows.
3. Verifica los binarios:
   ```
   zoxide --version
   fzf --version
   ```
4. Llena el historial: ejecuta `y`, entra en dos o tres carpetas distintas y
   sal con `q`. Verifica que se registraron:
   ```
   zoxide query -l
   ```
5. Salta: abre un panel nuevo, ejecuta `y` y presiona `g z`. fzf debería listar
   esas carpetas. Elige una y presiona `Enter`, después presiona `q`. El prompt
   de la shell debería estar ahora en esa carpeta.
6. Con el historial vacío, `g z` muestra "No directory history found". Es lo
   esperado en una máquina nueva hasta que se haya hecho el paso 4.
7. Solo Windows: presiona `g` y verifica que `g C` / `g D` (uno por unidad
   fija), `g e` y `g w` aparecen en el menú.
8. Si `FOLDER__SHORTCUTS` está definida, presiona `g` y verifica que aparecen
   `g 1`.. y que cada uno salta a su carpeta.

Para deshacer el cambio de ruta de config en Windows, borra la variable de
usuario `YAZI_CONFIG_HOME` y restaura la carpeta del respaldo en
`%APPDATA%\yazi\config`.
