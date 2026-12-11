# Inlyne

[English](README.md) · **Español**

Visor de markdown renderizado por GPU (sin navegador). Abre una ventana por
archivo y la recarga en vivo cuando el archivo cambia.

## Instalación y config

| Elemento            | Valor                                                                                                          |
| ------------------- | -------------------------------------------------------------------------------------------------------------- |
| Instalación         | `mise use --global github:Inlyne-Project/inlyne` (`pwsh main.ps1 -Tool inlyne`)                                |
| Config (Windows)    | `%APPDATA%\inlyne\inlyne.toml` (no respeta `XDG_CONFIG_HOME`)                                                  |
| Config (Linux)      | `~/.config/inlyne/inlyne.toml`                                                                                 |
| Origen de la config | `inlyne/inlyne.toml` en este repo: `theme = "Auto"`, `page-width = 900`; todo lo demás es el default de Inlyne |

Si editas el archivo del repo, hay que volver a ejecutar `inlyne/install.ps1`
para desplegarlo de nuevo.

## CLI

| Comando                                             | Acción                                   |
| --------------------------------------------------- | ---------------------------------------- |
| `inlyne view <FILE>` (o `inlyne <FILE>`)            | Abre un archivo markdown                 |
| `inlyne view <FILE> -t dark`                        | Fuerza el tema (`auto`, `dark`, `light`) |
| `inlyne view <FILE> -w 700`                         | Ancho máximo de página en píxeles        |
| `inlyne view <FILE> -c <config>`                    | Usa otro archivo de config               |
| `inlyne view <FILE> -s 1.5`                         | Factor de escala                         |
| `inlyne view <FILE> --win-size 1000x800` / `-p x,y` | Tamaño / posición de la ventana          |
| `inlyne config open`                                | Abre el archivo de config en tu editor   |

## Teclas (defaults, Inlyne v0.5.3)

| Tecla                                 | Acción                                                                   |
| ------------------------------------- | ------------------------------------------------------------------------ |
| `j` / `Down`, `k` / `Up`              | Desplazar abajo / arriba                                                 |
| `PageDown` / `PageUp`                 | Página abajo / arriba                                                    |
| `Home` / `gg`, `End` / `G`            | Principio / final                                                        |
| `y`, `Ctrl+C`                         | Copiar la selección                                                      |
| `Ctrl+=` / `Ctrl+-`                   | Acercar / alejar                                                         |
| `Alt+Right` / `bn`, `Alt+Left` / `bp` | Archivo siguiente / anterior del historial (después de seguir un enlace) |
| `Esc`, `q`, `ZZ`, `ZQ`                | Salir                                                                    |

Verificado contra `src/keybindings/defaults.rs` e `inlyne.default.toml` en
la etiqueta `v0.5.3`.

## Neovim

`<leader>cv` en un búfer markdown abre el archivo en Inlyne (desacoplado).

## Telemetría

Ninguna: no hay telemetría ni búsqueda de actualizaciones en el código. El
único uso de red es descargar las imágenes remotas referenciadas por el
markdown.

## Linux

Necesita las librerías de ejecución de fontconfig, xkbcommon y wayland o
X11 (presentes en un Ubuntu de escritorio). `install.ps1` no las instala
(sin sudo).
