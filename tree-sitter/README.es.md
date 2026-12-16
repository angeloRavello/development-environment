# tree-sitter

[English](README.md) · **Español**

La CLI de [tree-sitter](https://github.com/tree-sitter/tree-sitter). Aquí
existe por un único motivo: nvim-treesitter de LazyVim (rama `main`) compila
los parsers en local con `tree-sitter build` y requiere `tree-sitter-cli`
>= 0.26.1 (el paquete de npm no sirve). Rara vez la ejecutarás a mano.

## Cómo la instala este repo

- `mise use --global tree-sitter` (`install.ps1`, Windows y Linux). El
  registro la asocia a `aqua:tree-sitter/tree-sitter`. Vuelve a ejecutar el
  script para actualizarla.
- Sin archivos de config, sin variables de entorno.
- Telemetría y búsqueda de actualizaciones: ninguna. Revisado en
  `crates/cli` en v0.27.2: sin código de analítica ni búsqueda de releases
  (el único código HTTP es un servidor local para el playground).
- También hace falta un compilador de C para compilar los parsers. Si no hay
  ninguno en el PATH, Neovim recurre a un wrapper de zig; ver
  `neovim/README.es.md` ("Parsers de Treesitter").

## Comandos

| Comando                                       | Acción                                                 |
| --------------------------------------------- | ------------------------------------------------------ |
| `tree-sitter --version`                       | Muestra la versión instalada                           |
| `tree-sitter build -o <out.so> <grammar dir>` | Compila una gramática (lo que ejecuta nvim-treesitter) |
| `tree-sitter parse <file>`                    | Analiza un archivo (necesita gramáticas configuradas)  |

## Solución de problemas (dentro de Neovim)

| Comando                        | Acción                                                            |
| ------------------------------ | ----------------------------------------------------------------- |
| `:checkhealth nvim-treesitter` | Muestra si faltan `tree-sitter-cli`, el compilador, `tar`, `curl` |
| `:TSInstall <lang>`            | Compila e instala un parser                                       |
| `:TSUpdate`                    | Actualiza todos los parsers instalados                            |
