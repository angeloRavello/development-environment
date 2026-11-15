# Neovim (LazyVim) — cheat sheet

Quick reference for the shortcuts that are easy to forget. `<leader>` is `Space`.

## File explorer (`<leader>e`)

| Key | Action |
| --- | --- |
| `<leader>e` | Open explorer at project root |
| `<leader>E` | Open explorer at current working directory |
| `H` | Toggle hidden files (dotfiles) — **shown by default** |
| `I` | Toggle gitignored files (`node_modules`, `target`, ...) — hidden by default |

## Pickers (find files / grep)

| Key | Action |
| --- | --- |
| `<a-h>` | Toggle hidden files inside the picker — **shown by default** |
| `<a-i>` | Toggle gitignored files inside the picker |

Defaults live in `config/lua/plugins/snacks.lua`.

## Markdown

| Key | Action |
| --- | --- |
| `<leader>uM` | Toggle markdownlint diagnostics (formatting always runs) |

## Maven (`pom.xml`)

| Key | Action |
| --- | --- |
| `gd` / `gf` | Jump to the `<module>`, `<parent>` or dependency/plugin pom under the cursor |
