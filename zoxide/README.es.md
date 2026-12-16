# zoxide

[English](README.md) · **Español**

[zoxide](https://github.com/ajeetdsouza/zoxide) es un "`cd` más listo".
Mantiene una base de datos de directorios ordenados por **frecencia**
(frecuencia más lo reciente que es la visita). En lugar de escribir una ruta
completa, escribes un fragmento y salta a la mejor coincidencia, o te deja
elegir de una lista.

## Cómo lo usa este repo

- Se instala con `mise use --global zoxide` (`install.ps1`, Windows y
  Linux). Volver a ejecutarlo no hace nada salvo que haya una release más
  nueva.
- **Windows: hook de shell con la etapa `nav`.** PowerShell 7 ejecuta el
  `zoxide init powershell` oficial (desde `~/.config/nav/nav.ps1`, que carga
  `$PROFILE`), así que existen `z` / `zi` y se registra cada cambio de
  carpeta. cmd no tiene init de zoxide: en su lugar, `z.cmd` / `zi.cmd` y el
  `cd` de doskey de nav llaman a `zoxide add`. Ver
  [`../nav/README.es.md`](../nav/README.es.md).
- **Linux: sin hook de shell.** `~/.bashrc` no recibe `zoxide init`, así que
  bash no tiene `z` / `zi` y un `cd` no registra nada.
- yazi también alimenta la base de datos: `yazi/init.lua` activa el
  `update_db` del plugin zoxide, que ejecuta `zoxide add <dir>` en cada
  directorio al que entras dentro de yazi.
- Salta desde yazi con `g z` o `Z`. Ver
  [`../yazi/README.es.md`](../yazi/README.es.md).

## Dentro de yazi (`g z` / `Z`)

La lista se abre en fzf con coincidencia `--exact`. Las teclas están en
[`../fzf/README.es.md`](../fzf/README.es.md).

| Tecla            | Acción                                        |
| ---------------- | --------------------------------------------- |
| escribir texto   | Filtra la lista (subcadena exacta, no difusa) |
| `Enter`          | Salta al directorio seleccionado              |
| `Esc` / `Ctrl+C` | Cancelar                                      |

Con la base de datos vacía, yazi muestra "No directory history found".
Navega primero por algunas carpetas en yazi.

## Línea de comandos

Los comandos funcionan desde cualquier shell, incluso sin el hook (`z` / `zi`:
Windows, ver nav).

| Comando                   | Acción                                                    |
| ------------------------- | --------------------------------------------------------- |
| `zoxide query -l`         | Lista todos los directorios registrados, el mejor primero |
| `zoxide query -ls`        | Lo mismo, con puntuaciones                                |
| `zoxide query <words>`    | Imprime la mejor coincidencia para esas palabras          |
| `zoxide query -i`         | Elige un directorio con fzf y lo imprime                  |
| `cd (zoxide query -i)`    | pwsh: elige y hace `cd` ahí                               |
| `cd "$(zoxide query -i)"` | bash: elige y hace `cd` ahí                               |
| `zoxide add <path>`       | Agrega un directorio o sube su puntuación                 |
| `zoxide remove <path>`    | Quita un directorio de la base de datos                   |
| `zoxide edit`             | Edita la base de datos de forma interactiva               |

## Variables de entorno útiles

De `zoxide --help`. Este repo no define ninguna.

| Variable           | Efecto                                                                    |
| ------------------ | ------------------------------------------------------------------------- |
| `_ZO_DATA_DIR`     | Dónde se guarda la base de datos                                          |
| `_ZO_EXCLUDE_DIRS` | Patrones glob de directorios que nunca se registran                       |
| `_ZO_MAXAGE`       | Edad total a partir de la cual se empiezan a borrar las entradas antiguas |
| `_ZO_FZF_OPTS`     | Flags para fzf (el plugin de yazi pone los suyos)                         |
