# development-environment

[English](README.md) · **Español**

Repo de dotfiles + bootstrap. Dos pasos preparan una máquina nueva con
Windows 11 o Ubuntu/Linux con las herramientas de abajo (todas, o solo las
que elijas), sin necesitar una cuenta de administrador/root en ningún lugar
donde técnicamente se pueda evitar.

**PowerShell puro, sin herramienta de orquestación externa.** Todos los
scripts de este repo (pasado el primer paso de prerrequisitos) son
PowerShell 7 (`pwsh`) y se ejecutan sin cambios en Windows y en Linux.
`main.ps1` *es* el orquestador: llama directamente al `install.ps1` de cada
herramienta, en un orden fijo y explícito, sin ninguna herramienta externa
de resolución de dependencias. (Antes este repo usaba
[rotz](https://volllly.github.io/rotz) para eso; se eliminó; ver "Por qué no
hay herramienta de orquestación externa" más abajo.)

## Qué se instala

| Herramienta             | Cómo                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Windows                                                       | Linux                                             |
| ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------- | ------------------------------------------------- |
| `git`                   | descarga portable, sin admin                                                                                                                                                                                                                                                                                                                                                                                                                                                | `PortableGit-*-64-bit.7z.exe` de git-for-windows              | `apt` (sudo) o manual si no hay sudo              |
| `mise`                  | zip portable / instalador oficial                                                                                                                                                                                                                                                                                                                                                                                                                                           | `mise-*-windows-x64.zip`                                      | `curl https://mise.run \| sh`                     |
| `fonts`                 | JetBrainsMono Nerd Font de las releases de `ryanoasis/nerd-fonts`, **por usuario** (sin admin): necesaria para los iconos de Neovim/LazyVim; se pone como fuente por defecto en Windows Terminal y WezTerm                                                                                                                                                                                                                                                                  | `%LOCALAPPDATA%\Microsoft\Windows\Fonts` + registro en `HKCU` | `~/.local/share/fonts` + `fc-cache`               |
| `wezterm`               | descarga portable, **siempre nightly** (ver abajo); se elimina en lugar de instalarse con `CORPORATE__RESTRICTED=true`                                                                                                                                                                                                                                                                                                                                                      | `WezTerm-windows-nightly.zip`                                 | `.AppImage` portable, nightly (sin apt, sin sudo) |
| `atac`                  | `mise use --global github:Julien-cpsn/ATAC` (el backend genérico de releases de GitHub de mise, no necesita entrada en el registro)                                                                                                                                                                                                                                                                                                                                         | vía mise                                                      | vía mise                                          |
| `gh` (GitHub CLI)       | `mise use --global github:cli/cli` (mismo backend genérico, no necesita entrada en el registro)                                                                                                                                                                                                                                                                                                                                                                             | vía mise                                                      | vía mise                                          |
| `python`, `rust`, `zig` | `mise use --global <tool>`                                                                                                                                                                                                                                                                                                                                                                                                                                                  | vía mise                                                      | vía mise                                          |
| `java`                  | `mise install` de las versiones mayores de Eclipse Temurin listadas en `JAVA__VERSIONS` (por defecto 8, 11, 17, 21, 25) en paralelo, o `mise link` de un JDK que ya tengas (`JAVA__LOCAL_PATHS`); `JAVA__DEFAULT` queda como default de `mise use --global` y como variable de usuario `JAVA_HOME`; conserva 2 parches por versión mayor; desinstala los JDK eliminados/reemplazados; importa `~/.config/java/certs` en cada JDK - [`java/README.es.md`](java/README.es.md) | vía mise                                                      | vía mise                                          |
| `maven`                 | `mise use --global maven@latest` (conserva solo la más nueva), o `mise link` de un Maven existente (`MAVEN__LOCAL_PATH`) - [`maven/README.es.md`](maven/README.es.md)                                                                                                                                                                                                                                                                                                       | vía mise                                                      | vía mise                                          |
| `fzf`                   | `mise use --global fzf` (buscador difuso; lo usan `g z` de yazi y la paleta de tmux) - [`fzf/README.es.md`](fzf/README.es.md)                                                                                                                                                                                                                                                                                                                                               | vía mise                                                      | vía mise                                          |
| `zoxide`                | `mise use --global zoxide` (saltos a directorios recientes: yazi, y `z`/`zi` con nav en Windows) - [`zoxide/README.es.md`](zoxide/README.es.md)                                                                                                                                                                                                                                                                                                                             | vía mise                                                      | vía mise                                          |
| `yazi`                  | `mise use --global yazi` + config + wrapper de shell `y` (ver abajo)                                                                                                                                                                                                                                                                                                                                                                                                        | vía mise                                                      | vía mise                                          |
| `nav`                   | Navegador de carpetas `t` (fzf: subcarpetas + carpetas recientes), `z`/`zi`, historial de carpetas recientes, alias y prompt de cmd, `pw5`/`pw7`; scripts en `~/.local/bin` + un bloque en `$PROFILE` - [`nav/README.es.md`](nav/README.es.md)                                                                                                                                                                                                                              | scripts copiados                                              | n/a (no hace nada)                                |
| `lazygit`               | `mise use --global lazygit` (lo usa `<leader>gg` de LazyVim)                                                                                                                                                                                                                                                                                                                                                                                                                | vía mise                                                      | vía mise                                          |
| `lazysql`               | `mise use --global aqua:jorgerojas26/lazysql` (cliente SQL de terminal) - [`lazysql/README.es.md`](lazysql/README.es.md)                                                                                                                                                                                                                                                                                                                                                    | vía mise                                                      | vía mise                                          |
| `tmux`                  | `mise use --global tmux` (registro: `aqua:tmux/tmux-builds`) + config. **Solo Linux**: no hay build nativo para Windows; ahí lo cubre el multiplexor propio de WezTerm                                                                                                                                                                                                                                                                                                      | n/a (no hace nada)                                            | vía mise                                          |
| `tree-sitter`           | `mise use --global tree-sitter` (registro: `aqua:tree-sitter/tree-sitter`); nvim-treesitter compila los parsers con él - [`tree-sitter/README.es.md`](tree-sitter/README.es.md)                                                                                                                                                                                                                                                                                             | vía mise                                                      | vía mise                                          |
| `node`                  | `mise use --global node@lts` (Mason instala `markdownlint-cli2`, `pyright`, `markdown-toc` con npm)                                                                                                                                                                                                                                                                                                                                                                         | vía mise                                                      | vía mise                                          |
| `ripgrep`               | `mise use --global ripgrep` (`rg`, los pickers de grep de Neovim y grug-far)                                                                                                                                                                                                                                                                                                                                                                                                | vía mise                                                      | vía mise                                          |
| `fd`                    | `mise use --global fd` (los pickers de archivos de Neovim)                                                                                                                                                                                                                                                                                                                                                                                                                  | vía mise                                                      | vía mise                                          |
| `rumdl`                 | `mise use --global rumdl` (alinea tablas markdown: `<leader>cT` en Neovim, `rumdl fmt` en este repo)                                                                                                                                                                                                                                                                                                                                                                        | vía mise                                                      | vía mise                                          |
| `neovim` + `LazyVim`    | `mise use --global neovim` + clonar/actualizar [LazyVim/starter](https://github.com/LazyVim/starter) (ver abajo)                                                                                                                                                                                                                                                                                                                                                            | vía mise                                                      | vía mise                                          |
| `azure-cli` (opcional)  | `mise use --global azure-cli` (release portable, Python incluido) - guía de login/proxy/certificados en [`azure-cli/README.es.md`](azure-cli/README.es.md)                                                                                                                                                                                                                                                                                                                  | vía mise                                                      | vía mise                                          |
| `kubectl` (opcional)    | `mise use --global kubectl` + `azure-kubelogin` (login de AKS con Entra ID) - [`kubectl/README.es.md`](kubectl/README.es.md)                                                                                                                                                                                                                                                                                                                                                | vía mise                                                      | vía mise                                          |
| `rscode` (opcional)     | `mise use --global github:rokartur/rscode` (VS Code portado a Rust/GPUI; actualizar/reinstalar/eliminar en [`rscode/README.es.md`](rscode/README.es.md))                                                                                                                                                                                                                                                                                                                    | vía mise                                                      | vía mise                                          |
| `vscode` (opcional)     | Se instala solo si falta (instalador por usuario en Windows, `.tar.gz` en Linux) + perfiles `Lite` / `NoAI-NoGit` + Workspace Trust apagado - [`vscode/README.es.md`](vscode/README.es.md)                                                                                                                                                                                                                                                                                  | `%LOCALAPPDATA%\Programs\Microsoft VS Code`                   | `INSTALL_DIR/vscode`                              |
| `toolbox` (opcional)    | JetBrains Toolbox App, solo Windows, se instala solo si falta (instalador por usuario verificado con SHA-256) + estadísticas anónimas apagadas - [`toolbox/README.es.md`](toolbox/README.es.md)                                                                                                                                                                                                                                                                             | `%LOCALAPPDATA%\JetBrains\Toolbox`                            | -                                                 |

**Las herramientas opcionales** (`azure-cli`, `kubectl`, `rscode`, `vscode` y, en Windows,
`toolbox` / `windows-optimize` / `edge-tabs`, ver [`windows/README.es.md`](windows/README.es.md))
no forman parte de `-All` ni de la `A` del menú. El menú las lista bajo un
encabezado aparte, "Other installs" (se eligen por número), y
`-Tool azure-cli,kubectl` las instala directamente. `-List` también las
muestra por separado.

`git` y `wezterm` **no** están en el registro de herramientas de mise
(verificado contra `github.com/jdx/mise/registry/*.toml`), así que esas dos
se descargan directamente de sus GitHub Releases como zips portables,
AppImage o archivos autoextraíbles: sin depender de winget/scoop/apt, sin
admin.

El propio PowerShell 7 lo instala el paso de prerrequisitos de abajo, antes
que cualquier otra cosa de esta tabla.

## Preparar una máquina nueva

Dos pasos: **(1) prereq** instala PowerShell 7, **(2) `main.ps1`** instala
las herramientas que elijas.

```powershell
# Windows 11, desde un PowerShell normal (sin admin)
git clone <url-de-este-repo> $env:USERPROFILE\development-environment  # o copia la carpeta
cd $env:USERPROFILE\development-environment
powershell -ExecutionPolicy Bypass -File .\prereq.ps1
```

```bash
# Ubuntu/Linux
git clone <url-de-este-repo> ~/development-environment  # o copia la carpeta
cd ~/development-environment
bash prereq.sh
```

`prereq.ps1` primero quita la marca de "descargado de internet"
(`Zone.Identifier`, Mark of the Web) de cada `.ps1` del repo (si el repo se
copió como zip, la política `RemoteSigned` que configura los rechazaría) y
registra en el log cuántos archivos desbloqueó. Después pide tu
configuración (ver abajo). Si aun así algún script es rechazado, ejecútalo
saltándote la política: `pwsh -ExecutionPolicy Bypass -File .\main.ps1`.

Si Windows sigue rechazando un script por "not digitally signed" (por
ejemplo, porque el repo se copió como zip y ejecutas un script antes de
`prereq.ps1`), desbloquea a mano todos los archivos del repo, sin necesidad
de admin; cambia la ruta por donde esté tu copia:

```powershell
Get-ChildItem -Path "$env:USERPROFILE\development-environment" -Recurse -File |
    Unblock-File
```

Después abre una **terminal nueva** (para que tome el PATH actualizado) y,
desde la raíz del repo:

```
pwsh ./main.ps1                  # menú interactivo: elige herramientas por número
pwsh ./main.ps1 -All             # todo, sin interacción
pwsh ./main.ps1 -Tool lazysql    # una herramienta (se agregan sus dependencias si faltan)
pwsh ./main.ps1 -Tool neovim,fonts   # varias herramientas (separadas por comas)
pwsh ./main.ps1 -List            # muestra las herramientas y sale
pwsh ./main.ps1 -Tool azure-cli,kubectl   # herramientas opcionales: solo se instalan así
```

El menú lista cada herramienta con un número; escribe `A` para todas,
números separados por comas/espacios (p. ej. `3,5 7`) para herramientas
concretas, o `Q` para salir. Una entrada inválida simplemente vuelve a
preguntar. Sin terminal (CI, entrada por tubería) el menú se niega a
ejecutarse y te indica usar `-All` o `-Tool`.

Como puede que git aún no exista en una máquina nueva, también puedes
copiar esta carpeta a la máquina nueva (USB, `scp`, sincronización en la
nube, etc.) y ejecutar el script de prerrequisitos desde ahí: `main.ps1`
instala git por ti (ver "Qué se ejecuta realmente, y en qué orden" más
abajo).

### `application.properties`: configuración por máquina

Dónde quedan las descargas/instalaciones/respaldos, y tu
identidad de git, se configura en `application.properties`, en la raíz del
repo. Es **por máquina y está en el gitignore** (contiene datos
personales); el `application.properties.sample` versionado contiene valores
por defecto seguros, relativos a tu carpeta de usuario, y documenta los dos
bloques de SO como referencia. **`prereq.ps1` / `prereq.sh` lo configuran de
forma interactiva**, y el archivo que escriben contiene solo el bloque de TU
SO (`WINDOWS__*` en Windows, `LINUX__*` en Linux) más `GIT__*` y `JAVA__*`,
con un encabezado corto:

- **Archivo ausente:** preguntan, para este SO, `DOWNLOADS_DIR`,
  `INSTALL_DIR`, `BACKUP_DIR`, después `GIT__NAME`, `GIT__EMAIL` y
  `GIT__SSL_VERIFY`, y después `JAVA__VERSIONS`/`JAVA__DEFAULT`. El valor por
  defecto aparece entre corchetes (el valor del sample para rutas y Java;
  `git config --global` para la identidad de git si git existe) y Enter lo
  acepta.
- **Archivo presente:** primero se pregunta cualquier clave obligatoria que
  falte, esté vacía o sea inválida; después se muestran las rutas absolutas
  resueltas y la identidad de git con `Use these settings? [Y/n/e]`:
  `Y`/Enter continúa, `n` cancela limpiamente (nada instalado, archivo sin
  tocar), `e` vuelve a preguntar todos los valores con los actuales como
  defaults. Cada vez que se guarda, el archivo se reconstruye a partir de
  las claves conocidas, así que el bloque del otro SO (y cualquier clave
  desconocida) se elimina; los scripts lo avisan antes de hacerlo.
- **Todos los valores son obligatorios.** Las rutas no pueden estar vacías;
  una ruta es relativa a tu carpeta de usuario o absoluta *para este SO*
  (la forma del otro SO se rechaza y se vuelve a preguntar), y tiene que
  poder crearse y escribirse (sin admin/sudo; se crea y se escribe/borra un
  archivo temporal para verificarlo). `GIT__NAME` no puede estar vacío y
  `GIT__EMAIL` debe contener `@`. `GIT__SSL_VERIFY` debe ser `true` o
  `false` (en cualquier combinación de mayúsculas, se guarda en minúsculas;
  por defecto `true`, y responder `false` muestra una advertencia de
  man-in-the-middle). `JAVA__VERSIONS` es una lista de enteros positivos
  separados por comas (se toleran espacios, se descartan duplicados) y
  `JAVA__DEFAULT` debe ser uno de ellos; las respuestas inválidas se
  vuelven a preguntar.
- **Sin interacción** (sin terminal, entrada por tubería, CI): sin
  preguntas. Un archivo ausente se genera con los valores por defecto del
  sample, y el script **falla** listando las claves que siguen vacías: la
  identidad de git está vacía en el sample, así que una primera ejecución
  sin interacción falla a propósito; completa `application.properties` y
  vuelve a ejecutar. Un archivo existente no se toca (con una advertencia si
  todavía tiene las claves del otro SO).
- `main.ps1` se niega a ejecutarse hasta que el bloque de este SO, `GIT__*`
  y `JAVA__*` estén completos (así un archivo editado a mano no se salta las
  verificaciones); ahí las claves del otro SO solo producen una advertencia.

Ver "Dónde quedan descargas e instalaciones, y tu identidad de git" más
abajo.

Cada línea impresa sigue el mismo formato:
```
[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message
```
La marca de tiempo con milisegundos es lo importante: si una ejecución se
cuelga o falla, mira la última línea impresa y el tiempo transcurrido desde
la anterior; eso te dice exactamente qué etapa se estaba ejecutando y
cuánto tiempo llevaba. Ver "Formato estándar de log" más abajo para la
historia completa, incluido `Invoke-Stage`, que es lo que realmente produce
las líneas de inicio/fin/tiempo transcurrido de cada etapa.

### Qué se ejecuta realmente, y en qué orden

1. **`prereq.ps1`** (Windows, con el PowerShell 5.1 que trae Windows: no se
   garantiza que exista nada más todavía) o **`prereq.sh`** (Linux, con bash
   normal). Su único trabajo: instalar PowerShell 7 (`pwsh`) de forma
   portable, sin admin/sudo, si aún no está en el PATH, desbloquear los
   `.ps1` del repo (Windows) y pedir / confirmar `application.properties`
   (ver arriba). No instala ninguna herramienta y no pasa el control a nada:
   tú abres una terminal nueva y ejecutas `main.ps1`. Es la *única* pieza de
   lógica duplicada a propósito en el repo; ver "Por qué PowerShell 7 para
   todo" más abajo.
2. **`main.ps1`**, el *único* script a partir de aquí, en los dos SO. Las
   herramientas están en una tabla ordenada al principio del archivo; lo que
   selecciones se ejecuta en este orden canónico:
   1. Variables de entorno (siempre primero): `$env:DOTFILES` (persistida)
      y, solo en Windows, `XDG_CONFIG_HOME`/`XDG_DATA_HOME`/
      `XDG_CACHE_HOME`/`XDG_STATE_HOME`, para que las herramientas lean su
      config de `~/.config/<tool>` igual que hacen por defecto en Linux.
      También en Windows: `ssl-revoke-best-effort` en
      `%USERPROFILE%\.curlrc`, para que el `curl.exe` de Windows no falle con
      `CRYPT_E_NO_REVOCATION_CHECK` detrás de un proxy o de inspección SSL
      (el mismo arreglo que git recibe con `http.schannelCheckRevoke`). Un
      `.curlrc` existente se conserva; solo se agrega esa línea.
   2. **mise**: una dependencia *dura*: atac/gh/python/rust/zig/java/maven/
      fzf/zoxide/yazi/nav/tmux/lazygit/lazysql/tree-sitter/rumdl/neovim la
      necesitan. Si esta etapa falla, toda la ejecución se aborta de inmediato
      en lugar de seguir con etapas que no pueden funcionar sin ella.
   3. **git**: también dura: neovim (y los plugins de tmux) necesitan `git`
      en el PATH para clonar/actualizar.
   4. **fonts, wezterm, windows-terminal, atac, gh, python, rust, zig, java,
      maven, fzf, zoxide, yazi, nav, tmux, lazygit, lazysql, tree-sitter,
      node, ripgrep, fd, rumdl, neovim**, en ese orden: etapas *blandas*: una falla
      aquí se registra y la ejecución continúa, porque ninguna bloquea a las
      demás. `windows-terminal` y `nav` no hacen nada en Linux y `tmux` no hace nada
      en Windows (no hay build nativo; ahí lo cubre el multiplexor propio de
      WezTerm). `neovim` va al final porque necesita las dos herramientas
      duras de arriba.
   5. Un resumen final: el nombre de cada etapa con `OK`/`FAILED`, y el
      tiempo total.

   Con `-All` (o `A` en el menú) se ejecutan todas las herramientas. Con
   una selección, solo se ejecutan las seleccionadas, más **mise y/o git
   primero, como etapas duras, cuando la selección los necesita y todavía no
   están en el PATH** (`-Tool lazysql` en una máquina que ya tiene mise
   instala solo lazysql; en una máquina vacía instala mise y después
   lazysql). Si seleccionas `mise` o `git` tú mismo, siempre se ejecutan.

Abre una **terminal nueva** después, para que los cambios de PATH/variables
de entorno surtan efecto.
## Por qué no hay herramienta de orquestación externa

Este repo antes ejecutaba el comando de instalación de cada herramienta a
través de [rotz](https://volllly.github.io/rotz), un gestor de dotfiles, con
un `dot.yaml` en la carpeta de cada herramienta que describía sus
`installs:`/`links:`/`depends:`. Se eliminó:

- **`rotz link` no podía desplegar archivos de config de forma fiable
  aquí.** Confirmado leyendo el propio código de rotz (`src/config.rs`,
  `src/commands/link.rs`): sus dos únicos modos de enlace son `Symbolic`
  (necesita el Modo de desarrollador de Windows, que a su vez necesita una
  sesión de admin para activarse; se reprodujo la falla real: `rotz link`
  devolviendo "A required privilege is not held by the client (os error
  1314)") y `Hard` (los enlaces duros de archivos fallan directamente en
  cuanto el repo de dotfiles y `$HOME` están en unidades distintas, p. ej.
  `D:\...\development-environment` frente a `C:\Users\...`: una
  configuración normal, no un caso raro). Ninguno está garantizado, así que
  ahora los dotfiles se despliegan **copiándolos**; ver "Despliegue de
  dotfiles" más abajo.
- Una vez que `link` había que reemplazarlo, `install` era lo único que
  seguía haciendo rotz, y eso es solo "ejecutar un comando por herramienta,
  en orden de dependencias": fácil de hacer directamente en `main.ps1` con
  un orden explícito y fijo (ver "Qué se ejecuta realmente, y en qué orden"
  arriba) en lugar de un resolvedor genérico basado en `depends:`. Una pieza
  móvil menos, una cosa menos que instalar antes de que puedan empezar a
  instalarse las herramientas de verdad.

## Por qué PowerShell 7 para todo

Este repo antes tenía un `install.ps1` **y** un `install.sh` por
herramienta. Eso significaba escribir cada arreglo dos veces, en dos
dialectos de shell con reglas distintas de manejo de errores y de comillas:
fácil que los dos se desincronizaran sin que nadie lo notara (que es
justamente lo que pasó, y parte de por qué este repo se sigue
simplificando).

PowerShell 7 (`pwsh`) se ejecuta de forma nativa tanto en Linux como en
Windows, y este repo ya lo instala como una de sus herramientas. Así que, en
lugar de introducir un lenguaje nuevo (p. ej. Python) para unificar, cada
`install.ps1` de este repo es un único script de pwsh7 con ramas
`$IsWindows`/`$IsLinux` solo donde el SO realmente difiere (el registro de
Windows frente a `~/.profile` para persistir PATH/variables de entorno,
`apt` frente a un zip portable para una herramienta concreta, etc.): un
archivo, un único lugar donde arreglar las cosas, en lugar de dos.

El único lugar donde esto no aplica del todo es el paso de prerrequisitos
(`prereq.ps1` / `prereq.sh`): pwsh7 lo tiene que instalar *algo*, y ese algo
no puede ser un script de pwsh7, así que es un bloque pequeño, duplicado a
propósito y autocontenido de "descargar y extraer pwsh7" (con su propia
copia mínima de la función de log estándar) en PowerShell 5.1 nativo
(Windows) y bash (Linux). Todo lo que viene después vive en un único lugar.

## Formato estándar de log

Todos los scripts de este repo registran igual:
```
[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message
```
- **Marca de tiempo**, con resolución de milisegundos: permite calcular
  exactamente cuánto duró cualquier hueco entre dos líneas, que es la
  herramienta principal para encontrar a posteriori un cuelgue o un paso
  lento.
- **LEVEL**: `INFO`/`WARN`/`ERROR`, con ancho fijo para que las líneas
  queden alineadas.
- **tag**: qué script/etapa produjo la línea (`bootstrap`, `mise`, `git`,
  `external`, ...).

`Write-Log` (`lib/common.ps1`) es la función que hay detrás de esto en todos
los scripts de pwsh7. Además, `main.ps1` envuelve cada etapa en
`Invoke-Stage`, que registra una línea de inicio, una de fin con el tiempo
transcurrido y, si falla, una línea `ERROR` también con el tiempo
transcurrido, así siempre sabes qué etapa se estaba ejecutando y cuánto
llevaba. `Invoke-ExternalCommand` (también en `common.ps1`) hace lo mismo
con una llamada a un programa externo real (mise, git, apt-get, ...),
encerrando su salida sin modificar entre líneas de log `STARTING`/`FINISHED`
para que no haya duda de qué salida es del propio repo y cuál del programa.

`prereq.ps1` y `prereq.sh` tienen cada uno su propia copia mínima de esta
misma función de log (ver "Por qué PowerShell 7 para todo" arriba para saber
por qué no pueden compartir `common.ps1`), así que el formato es coherente
desde la primera línea que imprime el bootstrap.

## Dónde quedan descargas e instalaciones, y tu identidad de git (`application.properties`)

Se configura en un único lugar, `application.properties` en la raíz del
repo (por máquina, en el gitignore, escrito por `prereq.ps1`/`prereq.sh` a
partir de tus respuestas; el `application.properties.sample` versionado es
la referencia con los dos bloques de SO, el archivo real conserva solo el
tuyo), en lugar de fijarlo en el código de cada herramienta. Líneas
`KEY=value` simples con comentarios `#`; las claves usan un doble guion bajo
como separador de sección. El sample es así:

```
WINDOWS__DOWNLOADS_DIR=.local/downloads   # where downloaded archives are saved
WINDOWS__INSTALL_DIR=.local/opt           # where they get extracted to, one folder per tool
WINDOWS__BACKUP_DIR=.local/backup         # where replaced config files are moved to
LINUX__DOWNLOADS_DIR=.local/downloads
LINUX__INSTALL_DIR=.local/opt
LINUX__BACKUP_DIR=.local/backup
GIT__NAME=                                # git identity, used on both OSes
GIT__EMAIL=
GIT__SSL_VERIFY=true                      # false = git does NOT verify TLS certificates (insecure, see below)
JAVA__VERSIONS=8,11,17,21,25                 # Temurin majors java/install.ps1 installs, both OSes
JAVA__DEFAULT=25                              # system default (java/javac, JAVA_HOME); must be in the list
JAVA__LOCAL_PATHS=                            # OPTIONAL, may be empty: existing JDK homes, ";"-separated
MAVEN__LOCAL_PATH=                            # OPTIONAL, may be empty: an existing Maven home
FOLDER__SHORTCUTS=                            # OPTIONAL, may be empty: up to 9 folders for yazi's g 1..g 9 and nav's t, ";"-separated
CORPORATE__RESTRICTED=                        # OPTIONAL, may be empty (= false): true on a corporate machine, WezTerm is removed instead of installed
```

Cada SO lee solo su propia sección (`WINDOWS__*` en Windows, `LINUX__*` en
Linux; `GIT__*`, `JAVA__*`, `MAVEN__*`, `FOLDER__*` y `CORPORATE__*` en los dos). Cada valor de
directorio puede ser **relativo** (se une con `$HOME`/`%USERPROFILE%`, como
arriba) o una **ruta absoluta**, p. ej.:

```
WINDOWS__DOWNLOADS_DIR=D:\tools\download
LINUX__DOWNLOADS_DIR=/opt/tools/download
```

Las rutas de Windows y de Linux nunca son intercambiables: un valor absoluto
de `WINDOWS__` debe tener forma de Windows (letra de unidad o UNC) y un
valor de `LINUX__` no debe tener letra de unidad. Un valor con la forma
equivocada, o una clave ausente/vacía para el SO en uso, hace que todos los
scripts que leen estos valores (`Get-BootstrapPaths` en `lib/common.ps1`, y
`prereq.ps1`/`prereq.sh` a mano) fallen de inmediato con un mensaje claro que
nombra la clave, en lugar de destrozar la ruta en silencio.

**Identidad de git.** El `git/gitconfig` versionado no tiene sección
`[user]`; incluye `~/.gitconfig.local` en su lugar. `git/install.ps1`
escribe ahí `GIT__NAME`/`GIT__EMAIL` (solo cuando difieren, sin tocar nunca
otras claves de ese archivo y sin escribir nunca valores vacíos). Los dos
son obligatorios (prereq los pide y `main.ps1` se niega a ejecutarse si
están vacíos); para cambiarlos después, edita `application.properties` (o
vuelve a ejecutar prereq y elige `e`) y ejecuta de nuevo
`pwsh ./main.ps1 -Tool git`.

**Verificación TLS de git.** `GIT__SSL_VERIFY` (`true`/`false`, obligatorio)
controla `http.sslVerify` en `~/.gitconfig.local`. `false` DESACTIVA la
verificación de certificados para todos los remotos HTTPS (riesgo de
man-in-the-middle; se registra un WARN en cada ejecución de la etapa git);
`true` vuelve a quitar ese ajuste. Es preferible el almacén de certificados
del sistema, `http.sslCAInfo` o un ajuste por host; ver
`git/README.es.md`.

**Versiones de Java.** `JAVA__VERSIONS` (versiones mayores de Temurin
separadas por comas) y `JAVA__DEFAULT` (una de ellas) le dicen a
`java/install.ps1` qué instalar y qué JDK es el predeterminado; también
pone la variable de usuario `JAVA_HOME` apuntando al enlace
`temurin-<DEFAULT>` de mise. Las dos son obligatorias. Después de cambiarlas,
ejecuta de nuevo `pwsh ./main.ps1 -Tool java` (ver
[`java/README.es.md`](java/README.es.md)). Quitar una versión mayor de la
lista **desinstala** sus JDK Temurin en esa ejecución (nunca el
predeterminado; solo se tocan los nombres `temurin-*`/`local-*`).

**JDK / Maven locales (claves opcionales).** `JAVA__LOCAL_PATHS` (homes de
JDK separados por `;`; la versión mayor de cada uno debe estar en
`JAVA__VERSIONS`) y `MAVEN__LOCAL_PATH` (un home de Maven) te permiten usar
instalaciones que ya tienes: se enlazan en mise (`mise link`, una
junction/symlink; tu directorio nunca se modifica) en lugar de descargarse,
y la descarga de Temurin de una versión mayor cubierta se desinstala. Son
las **únicas claves que pueden estar vacías o ausentes** (todo lo demás es
obligatorio). `prereq` las pregunta (Enter = vacío = descargar; `-` borra un
valor existente) y rechaza rutas que no existen o que no tienen
`bin/java(.exe)` / `bin/mvn(.cmd)`. Detalles:
[`java/README.es.md`](java/README.es.md),
[`maven/README.es.md`](maven/README.es.md).

**Atajos de yazi (clave opcional).** `FOLDER__SHORTCUTS` es una tercera clave
que puede estar vacía o ausente: hasta 9 carpetas, separadas por `;`, cada
una una ruta absoluta para el SO o que empiece por `~` (tu carpeta de
usuario), p. ej. `~/projects;D:\work\my notes`. La etapa de yazi las
convierte en saltos `g 1` .. `g 9` (`Go to <nombre de carpeta>`). `prereq`
solo verifica la *forma* de cada ruta; una carpeta que no existe se omite
con un WARN cuando se ejecuta la etapa de yazi, y los números siguen siendo
consecutivos. En Windows, el navegador de carpetas `t` lista las mismas
carpetas. Después de cambiarla, ejecuta de nuevo
`pwsh ./main.ps1 -Tool yazi,nav`. Detalles:
[`yazi/README.es.md`](yazi/README.es.md), [`nav/README.es.md`](nav/README.es.md#carpetas-de-atajos).

**Computadora corporativa (clave opcional).** `CORPORATE__RESTRICTED` es una
cuarta clave que puede estar vacía o ausente (= `false`). Ponla en `true` en
una computadora corporativa donde el antivirus/EDR o los permisos
restringidos estorban: la etapa `wezterm` (elegida en el menú, con
`-Tool wezterm` o con `-All`) entonces no instala nada y **elimina** WezTerm -
ver [WezTerm en una computadora corporativa](#wezterm-en-una-computadora-corporativa).
`prereq` la pregunta una vez (`true`, `false` o Enter = vacío; `-` la borra) y
rechaza cualquier otro valor.
En la práctica:

- **`DOWNLOADS_DIR`** acaba conteniendo el `.zip`/`.tar.gz`/`.exe`
  autoextraíble tal cual de cada herramienta portable (mise, git, wezterm, el
  propio pwsh7), exactamente como se descargó de GitHub Releases. Los
  archivos de aquí **se conservan, no se borran** después de extraerlos:
  una nueva ejecución que encuentra ya el mismo nombre de archivo se salta
  la descarga por completo (los nombres de los assets de las releases de
  GitHub casi siempre incluyen la versión, así que es una caché útil, no
  solo una comodidad para depurar).
- **`INSTALL_DIR`** (el `INSTALL_DIR` del SO actual) acaba conteniendo una
  subcarpeta por herramienta: `<INSTALL_DIR>/git`, `<INSTALL_DIR>/wezterm`,
  `<INSTALL_DIR>/mise`, `<INSTALL_DIR>/pwsh7`, cada una con el contenido
  completo extraído del archivo de esa herramienta. Cada script de
  instalación localiza su ejecutable dentro de su propia subcarpeta (y lo
  busca si el archivo anida carpetas) y agrega esa subcarpeta al PATH: no se
  copia nada a un directorio `bin` aparte.

Dos excepciones, ambas señaladas en los propios scripts: mise en Linux lo
instala el script instalador oficial de mise, que elige su propia ubicación
(`~/.local/bin/mise`); y los datos internos *propios* de mise (toolchains
instalados, shims) viven en `~/.local/share/mise/...`, la convención propia
de mise, sin relación con `INSTALL_DIR`.

**Rutas largas en Windows.** En Windows, `main.ps1` lee (nunca escribe)
`HKLM\SYSTEM\CurrentControlSet\Control\FileSystem\LongPathsEnabled` justo
después de la etapa de entorno y registra OK o un WARN. Git ya lo resuelve
con `core.longpaths` en `git/gitconfig`; activar las rutas largas para todo
el SO necesita admin, así que el repo nunca lo hace. Desde un PowerShell
elevado, ejecuta
`New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force`.

## WezTerm fijado a nightly (la única excepción)

Todas las demás herramientas portables de este repo instalan la última
release **estable**. WezTerm es la excepción deliberada:
`wezterm/install.ps1` siempre descarga el build **nightly**, en Windows y en
Linux.

- El nightly de WezTerm tiene la etiqueta `nightly` en GitHub y está marcado
  como **prerelease**: el endpoint habitual de la API `/releases/latest`
  nunca lo devolvería. `Get-LatestGithubAsset` acepta un parámetro opcional
  `-Tag` justamente para esto; solo `wezterm/install.ps1` pasa
  `-Tag "nightly"`.
- La misma etiqueta se **sobrescribe** continuamente, y los nombres de los
  assets nunca cambian aunque cambie su contenido, así que
  `Install-PortableZip` acepta un switch opcional `-Force` (solo
  `wezterm/install.ps1` lo pasa) para volver a descargar siempre encima de
  lo que haya en caché, en lugar de suponer que un archivo con el mismo
  nombre significa "ya tengo la última", como hacen todas las demás
  herramientas.
- `wezterm/install.ps1` además nunca se detiene antes con "ya instalado":
  vuelve a verificar y a instalar en cada ejecución del bootstrap.
- En Linux no hay ninguna ruta por repositorio apt, ni siquiera con sudo: el
  repositorio apt de WezTerm solo tiene builds estables. La ruta del
  AppImage está fijada al build de Ubuntu 20.04 por compatibilidad amplia
  hacia adelante (los builds con un glibc más antiguo en general funcionan
  bien en distros más nuevas).
- **La instalación falla a menos que acabes de verdad en nightly.**
  Verifica que el binario instalado reporta la versión nightly que acaba de
  descargar, y que una terminal **nueva** resuelve `wezterm` a ese binario
  (primero el PATH de máquina, después el de usuario). Cualquier otra copia
  que ganaría (una estable antigua, winget, scoop) hace fallar la etapa
  `wezterm` con su ruta en el error. La ubicación antigua
  `~/.local/opt/wezterm` se elimina automáticamente. Una copia en el PATH de
  máquina necesita admin para eliminarse.

### WezTerm en una computadora corporativa

Con `CORPORATE__RESTRICTED=true` en `application.properties`, la etapa
`wezterm` registra un WARN, no instala nada y elimina lo que encuentra en tus
carpetas de usuario: `<INSTALL_DIR>/wezterm` y el antiguo
`~/.local/opt/wezterm` (más sus entradas en el PATH de usuario), las
descargas `WezTerm-*` en caché en `DOWNLOADS_DIR`, el acceso directo del menú
Inicio y la carpeta de datos de WezTerm (`~/.local/share/wezterm`, logs y
sockets del multiplexor). La configuración (`~/.config/wezterm`,
`~/.wezterm.lua`) se **mueve** a `BACKUP_DIR/<timestamp>/`, no se borra.
Nunca se cierran ventanas de WezTerm abiertas: una carpeta todavía en uso es
un WARN, y la siguiente ejecución termina el trabajo. Una copia instalada por
otro medio (winget, scoop, para toda la máquina) solo se reporta, porque
quitarla necesita su propio desinstalador o admin. Usa Windows Terminal en su
lugar: tiene los mismos atajos (ver
[`windows-terminal/README.es.md`](windows-terminal/README.es.md)).

## El wrapper de shell `y` de yazi (`cd` rápido al salir)

`yazi/install.ps1` instala yazi con mise *y* agrega la
[función de shell `y` oficial](https://yazi-rs.github.io/docs/quick-start#shell-wrapper)
a tu perfil de shell: Windows: el `$PROFILE` de pwsh7; Linux: `~/.bashrc`.

Ejecutar `yazi` directamente solo afecta al propio proceso de yazi: navegues
al directorio que navegues, al salir tu shell vuelve siempre exactamente a
donde empezaste. La función `y` lo resuelve pasándole `--cwd-file` a yazi,
leyendo después en qué directorio estabas al salir y haciendo `cd` de tu
shell real hasta ahí; así `y` (en lugar de `yazi`) es la versión de
"navega por ahí y luego quédate de verdad ahí".

Se escribe de forma idempotente entre los marcadores
`# >>> yazi shell wrapper ... >>>` / `# <<< ... <<<`, y una nueva ejecución
reemplaza todo lo que hay entre ellos en lugar de agregar un duplicado. En
Windows va al perfil de todos los hosts de pwsh7
(`$PROFILE.CurrentUserAllHosts`, `Documents\PowerShell\profile.ps1`), así
que `y` también funciona en las terminales de VS Code e IntelliJ; un bloque
que versiones anteriores dejaron en el `$PROFILE` solo de consola se mueve
ahí. En Linux va a `~/.bashrc`. Abre una **terminal nueva** (o
`. $PROFILE.CurrentUserAllHosts` / `source ~/.bashrc`) antes de que `y`
esté disponible.

También activa el plugin zoxide de yazi (`zoxide` y `fzf` vienen de sus
propias etapas, que se ejecutan justo antes de `yazi`), así que `g z` / `Z`
dentro de yazi salta a directorios visitados recientemente. En Windows pone
`YAZI_CONFIG_HOME=~/.config/yazi`, porque si no yazi lee
`%APPDATA%\yazi\config`. Atajos de teclado y cómo verificar la
configuración: [`yazi/README.es.md`](yazi/README.es.md).

## Configurar GitHub CLI (`gh`): login e integración con git

Git siempre se autentica en GitHub a través de `gh`: el `git/gitconfig`
versionado pone `!gh auth git-credential` como credential helper para
`github.com` y `gist.github.com`. Son las mismas entradas que escribiría
`gh auth setup-git`, guardadas en el archivo versionado porque `Sync-DotLink`
vuelve a desplegar `~/.gitconfig` y se perdería todo lo que `setup-git`
hubiera agregado ahí. El único paso manual, una vez por máquina (flujo
interactivo con navegador/código de dispositivo):

```powershell
gh auth login -h github.com -p https -w
```

Comandos, verificaciones y solución de problemas (incluido el error de
Schannel de Windows `CRYPT_E_NO_REVOCATION_CHECK`):
[`gh/README.es.md`](gh/README.es.md).

## LazyVim: se clona una vez y se actualiza en cada ejecución

`neovim/install.ps1` clona [LazyVim/starter](https://github.com/LazyVim/starter)
en `~/.config/nvim` la primera vez, y **conserva su carpeta `.git`** (una
versión anterior de este repo la borraba justo después de clonar, lo que
significaba que solo se podía instalar una vez y nunca actualizar). En cada
ejecución posterior:

- Si existe `~/.config/nvim/.git`, ejecuta `git -C <path> pull --ff-only`
  para ponerlo al día con upstream.
- Si `~/.config/nvim` existe pero no tiene `.git` (un resto de una versión
  anterior de este repo), borra esa carpeta y vuelve a clonar desde cero:
  se repara solo, así que una máquina que ejecutó el comportamiento antiguo
  una vez gana automáticamente la capacidad de actualizarse en su siguiente
  ejecución.

Los ajustes propios de este repo (`neovim/config/lua/config`,
`neovim/config/lua/plugins`) se despliegan con `Sync-DotLink` *después* del
paso de clonar/actualizar, así que siempre quedan encima de cómo sea el
starter actual de LazyVim, no antes de que exista.

## Despliegue de dotfiles: copiados, no enlazados

Ya no hay una pasada central de "enlazar": el `install.ps1` de cada
herramienta llama directamente a `Sync-DotLink` (`lib/common.ps1`) para la
config que le corresponde (p. ej. `git/install.ps1` despliega
`git/gitconfig` -> `~/.gitconfig`). **Copia** el origen sobre el destino;
ver "Por qué no hay herramienta de orquestación externa" arriba para saber
por qué no es un symlink.

Copiar tiene un costo real: **no hay sincronización en vivo**. Con un
symlink, editar un archivo versionado de este repo se ve de inmediato en la
ruta desplegada; una copia es una foto del momento en que `Sync-DotLink` se
ejecutó por última vez para ese archivo. Si editas algo en este repo,
necesitas otra ejecución del bootstrap para que el cambio llegue a
`~/.gitconfig`, etc.

`Sync-DotLink` igualmente protege lo que ya había en un destino antes de
desplegar encima:

- **El destino no existe**: simplemente copia, no hay nada que perder.
- **El destino ya coincide con el origen** (comparado por hash de archivo;
  un árbol de directorios completo si el enlace es una carpeta, como
  `config/lua/config` de neovim): se omite por completo. Esto es lo que
  hace que volver a ejecutar el bootstrap sobre un repo sin cambios sea
  barato y silencioso, en lugar de volver a respaldar y copiar todo cada
  vez.
- **El destino existe y es distinto**: primero se mueve a
  `BACKUP_DIR/<timestamp>/<misma ruta relativa bajo home>` (`BACKUP_DIR` se
  configura en `application.properties`, por defecto `~/.local/backup`), y
  *después* se copia el origen actual encima. Esto también significa que, si
  editas un archivo versionado de este repo y vuelves a ejecutar el
  bootstrap, la versión desplegada anteriormente se respalda antes de que la
  nueva la reemplace: nunca se sobrescribe nada en silencio sin una copia de
  lo que había.

```
~/.local/backup/20260824-153000/.gitconfig
~/.local/backup/20260824-153000/.config/nvim/lua/config
```

## Telemetría y búsqueda de actualizaciones desactivadas

Este repo instala y actualiza cada herramienta (con mise o `install.ps1`),
así que la telemetría y la búsqueda de actualizaciones integradas están
desactivadas: solo agregan llamadas de red y avisos. Verificado contra el
código/la documentación de cada herramienta.

| Herramienta                   | Qué hacía por defecto                                                                                                                 | Se desactiva con                                                                       |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| todas                         | -                                                                                                                                     | `DO_NOT_TRACK=1` (bootstrap, etapa de variables de entorno)                            |
| gh                            | Telemetría en cada comando; búsqueda de releases cada 24 h; búsqueda de actualizaciones de extensiones                                | `GH_TELEMETRY=false`, `GH_NO_UPDATE_NOTIFIER=1`, `GH_NO_EXTENSION_UPDATE_NOTIFIER=1`   |
| azure-cli                     | Telemetría de uso (`core.collect_telemetry`); encuestas. La actualización automática es opcional y se deja desactivada                | `AZURE_CORE_COLLECT_TELEMETRY=false`, `AZURE_OUTPUT_SHOW_SURVEY_MESSAGE=false`         |
| npm (node)                    | Búsqueda diaria de releases de npm con aviso de actualización                                                                         | `NPM_CONFIG_UPDATE_NOTIFIER=false`                                                     |
| lazysql                       | Conteos de uso (inicio, conexión, heartbeat); búsqueda de releases                                                                    | `LAZYSQL_NO_TELEMETRY=1`, `LAZYSQL_NO_UPDATE_CHECK=1`                                  |
| tree-sitter                   | Nada (sin telemetría, sin búsqueda de actualizaciones; solo un servidor HTTP para el playground, ningún cliente saliente, en v0.27.2) | -                                                                                      |
| mise                          | Búsqueda de releases solo en `mise --version` / `mise doctor`                                                                         | `MISE_DISABLE_UPDATE_WARNING=1` (mise 2026.11+; las versiones anteriores la ignoran)   |
| lazygit                       | Búsqueda de releases cada 14 días                                                                                                     | `update.method: never` en `lazygit/config.yml`                                         |
| WezTerm                       | Búsqueda de releases cada 24 h (contra la estable, incorrecta para nightly)                                                           | `config.check_for_updates = false`                                                     |
| RSCode                        | Consulta del feed de releases 30 s después de iniciar y luego cada hora                                                               | `"update.mode": "none"` en `~/.rscode/User/settings.json`                              |
| VS Code                       | Telemetría de uso, experimentos. Su actualizador propio queda encendido: este repo instala VS Code solo si falta, nunca lo actualiza  | `telemetry.telemetryLevel: off`, `workbench.enableExperiments: false` (perfil Default) |
| JetBrains Toolbox             | Estadísticas de uso anónimas. Su autoactualización queda encendida: mantenerse al día y mantener los IDEs es su trabajo               | `"statistics": {"allow": false}` en `%LOCALAPPDATA%\JetBrains\Toolbox\.settings.json`  |
| redhat.java (VS Code, RSCode) | Telemetría de uso de Red Hat (pregunta al primer inicio)                                                                              | `redhat.telemetry.enabled: false`                                                      |
| LazyVim (lazy.nvim)           | `git fetch` de cada plugin al arrancar y cada hora                                                                                    | `checker = { enabled = false }`; usa `:Lazy check` / `:Lazy update`                    |

Sin telemetría ni búsqueda de actualizaciones en: git (portable), fzf,
zoxide, yazi, tmux, atac, kubectl, Azure kubelogin, Node.js, ripgrep, fd,
rumdl (solo `rumdl vscode` busca actualizaciones; nada de aquí lo ejecuta),
Neovim, rustup/cargo, zig, Maven. La telemetría de jdtls
es opcional y está desactivada por defecto. Windows Terminal no tiene un
ajuste propio: sigue el ajuste de datos de diagnóstico de Windows.

Se deja activado a propósito: la actualización del registro de Mason.
Desactivarla impediría que `ensure_installed` encuentre paquetes en una
máquina nueva.

## Toda llamada de red tiene timeout

Cada llamada a `Invoke-WebRequest`/`Invoke-RestMethod` de este repo pasa un
`-TimeoutSec` explícito, y el único lugar donde un subproceso nativo podría
colgarse para siempre (el instalador autoextraíble `.7z.exe` de Git for
Windows) está protegido con `Start-Process -PassThru` + `WaitForExit(<ms>)`
y se mata a la fuerza si no termina a tiempo. Sin esto, una conexión
atascada (sin red, un proxy corporativo, un firewall) colgaría todo el
bootstrap indefinidamente, sin error y sin pista de dónde se quedó, que es
lo que hacía este repo antes de agregar estas protecciones.

## Estructura del repo

Cada carpeta de primer nivel es una herramienta: un `install.ps1` que
instala la herramienta (con mise o una descarga portable) y, si tiene,
despliega sus propios archivos de config con `Sync-DotLink`. No hay ningún
archivo de manifiesto que describa herramientas o dependencias: la tabla de
herramientas al principio de `main.ps1` es el único lugar que lista cada
herramienta, su descripción y sus dependencias duras, en orden de
instalación.

```
prereq.ps1        - Windows: instala pwsh7 (PS 5.1 de serie); no pasa el control
prereq.sh         - Linux: instala pwsh7 (bash); no pasa el control
main.ps1          - el orquestador: tabla de herramientas, menú/-All/-Tool/-List,
                    orden de etapas, logs, resumen
application.properties.sample - plantilla versionada: dirs WINDOWS__/LINUX__, identidad/SSL_VERIFY de GIT__, versiones/JDK locales de JAVA__, ruta local de MAVEN__, atajos de FOLDER__
application.properties        - copia del sample por máquina (en el gitignore)
lib/
  common.ps1      - funciones compartidas (Write-Log, Invoke-Stage, Sync-DotLink,
                    Get-AppConfig, Get-AppConfigValue,
                    Get-BootstrapPaths, Get-LatestGithubAsset,
                    Install-PortableZip/TarGz, Add-UserPath, Set-UserEnvVar,
                    Invoke-ExternalCommand, Get-LocalJdkInfo,
                    Get-LocalMavenInfo, Set-MiseLink)
<tool>/
  install.ps1    - instala la herramienta, despliega su config con Sync-DotLink
  README.md      - guía rápida en inglés (opcional)
  README.es.md   - la misma guía en español
  <config files> - lo que despliegue el install.ps1 de esa herramienta
```

## Agregar una herramienta nueva

1. Crea `<tool>/install.ps1`. Instala el binario (con mise si está en el
   registro: `Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "<tool>")`;
   si no, una descarga portable como `git`/`wezterm`, con ramas
   `$IsWindows`/`$IsLinux` solo donde los dos SO realmente difieren).
   Despliega los archivos de config con `Sync-DotLink -Source ... -Target ... -BackupDir $paths.BackupDir`.
2. Añádela a la tabla de herramientas (`$Catalog`) de `main.ps1`, en orden
   de instalación: nombre, descripción, sus dependencias duras
   (`-Needs @("mise")` si llama a mise) y `-Hard` solo si algo posterior
   realmente no puede funcionar sin ella, como `mise`/`git`.
3. Si quieres poner tus *propios* ajustes encima de un repo clonado (como
   hace este repo con neovim/LazyVim), clónalo/actualízalo primero y después
   llama a `Sync-DotLink` solo para las subcarpetas/archivos que sobrescribes,
   siempre en ese orden, para que el clon exista antes de que tus ajustes
   caigan encima.
4. Si escribes un `<tool>/README.md`, agrega también su traducción
   `<tool>/README.es.md` (ver "Documentación en dos idiomas" más abajo).

## Documentación en dos idiomas

El inglés es el idioma principal: cada `README.md` (y
`neovim/TROUBLESHOOTING.md`) es la fuente de verdad. Al lado hay un
`.es.md` con la misma estructura en español, y la primera línea bajo el
título de cada uno enlaza con el otro idioma. Comandos, nombres de
claves, atajos, rutas y mensajes de log no se traducen: son los que
imprime y espera el código. Si un `.es.md` y su original en inglés no
coinciden, manda el inglés.

## Trampas conocidas

- No vuelvas a nombrar un archivo versionado `mise/config.toml` dentro de
  este repo si lo amplías: el propio `mise` reconoce `mise/config.toml`
  (relativo al directorio actual) como uno de sus nombres de archivo de
  config de proyecto local, así que tener uno en la raíz del repo hace que
  cada invocación de `mise` desde dentro del repo pida "confiar" en él y lo
  cargue como si fuera una config de proyecto. Las versiones de las
  herramientas se fijan en su lugar con el `install.ps1` de cada una
  ejecutando `mise use --global <tool>`, que escribe directamente en la
  config global real de mise (`~/.config/mise/config.toml`): no hace falta
  ninguna config de mise versionada en el repo.
- `git/gitconfig` viene sin `user.name`/`user.email`: la identidad es por
  máquina: pon `GIT__NAME`/`GIT__EMAIL` en `application.properties` y ejecuta
  `pwsh ./main.ps1 -Tool git`, que los escribe en `~/.gitconfig.local`
  (incluido por el `~/.gitconfig` desplegado). No los pongas en el archivo
  versionado.
- Si `main.ps1` se ejecuta directamente con Windows PowerShell 5.1 en lugar
  de `pwsh`, falla de inmediato con un error claro (necesita pwsh7; ver
  `#Requires -Version 7.0` al principio del archivo) en lugar de fallar de
  forma confusa a mitad de camino.
