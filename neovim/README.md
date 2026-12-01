# Neovim (LazyVim) — cheat sheet

Quick reference for the shortcuts that are easy to forget. `<leader>` is `Space`.
Lost? Press `<leader>` and wait — which-key lists every follow-up key.

## Commands to remember

| Command | Action |
| --- | --- |
| `:Lazy` (`<leader>l`) | Plugin manager: update, sync, profile |
| `:LazyExtras` | Enable/disable LazyVim extras |
| `:Mason` (`<leader>cm`) | Install/update LSP servers, formatters, linters |
| `:LazyHealth` / `:checkhealth` | Diagnose a broken setup |
| `:LazyFormatInfo` | Which formatter runs for the current buffer |
| `:LazyRoot` | Show the detected project root |

## Files, buffers and search

| Key | Action |
| --- | --- |
| `<leader><space>` / `<leader>ff` | Find files (project root) |
| `<leader>fF` | Find files (cwd) |
| `<leader>fr` | Recent files |
| `<leader>,` | Open buffers |
| `<leader>/` / `<leader>sg` | Grep (project root) |
| `<leader>sw` | Grep word under cursor / selection |
| `<leader>sr` | Search and replace across files (grug-far) |
| `<leader>sk` | Search keymaps |
| `<leader>sR` | Resume last picker |
| `<leader>:` | Command history |
| `<S-h>` / `<S-l>` | Previous / next buffer |
| ``<leader>` `` | Switch to the other (alternate) buffer |
| `<leader>bd` / `<leader>bo` | Delete buffer / delete all other buffers |

## Code (LSP)

| Key | Action |
| --- | --- |
| `gd` / `gr` | Go to definition / references |
| `gI` / `gy` / `gD` | Go to implementation / type definition / declaration |
| `K` / `gK` | Hover docs / signature help |
| `<leader>ca` | Code action |
| `<leader>cr` | Rename symbol |
| `<leader>cf` | Format buffer or selection |
| `<leader>cd` | Line diagnostics |
| `]d` / `[d` | Next / previous diagnostic |
| `<leader>xx` | Diagnostics list (Trouble) |
| `<leader>ss` | Symbols in file |
| `<leader>cl` | LSP info |

## Editing

| Key | Action |
| --- | --- |
| `s` / `S` | Flash jump / Flash treesitter selection |
| `gcc` / `gc` | Toggle comment (line / motion or selection) |
| `<A-j>` / `<A-k>` | Move line or selection down / up |

## Windows, terminal and git

| Key | Action |
| --- | --- |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Move between windows |
| `<leader>-` / `<leader>\|` | Split window below / right |
| `<leader>wd` | Close window |
| `<leader>wm` | Zoom window (toggle) |
| `<c-/>` | Toggle floating terminal (project root) |
| `<leader>gg` | Lazygit |
| `<leader>gb` | Git blame current line |
| `<leader>qs` | Restore session for this directory |
| `<leader>qq` | Quit all |

## Toggles (`<leader>u`)

| Key | Action |
| --- | --- |
| `<leader>uf` | Auto-format on save |
| `<leader>uw` | Line wrap |
| `<leader>us` | Spelling |
| `<leader>ud` | Diagnostics |
| `<leader>uh` | Inlay hints |
| `<leader>uz` | Zen mode |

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
| `<leader>um` | Toggle render-markdown (rendered tables/headings vs raw text) |
| `<leader>uw` | Toggle wrap (markdown buffers start with wrap off so table rows don't break) |
| `zl` / `zh` | Scroll right / left through a wide table |
| `<leader>cv` | Open the current file in Inlyne (GPU viewer, detached; live-reloads on write) - markdown buffers only |

Rendering (`plugins/markdown.lua`): tables are drawn with rounded borders and stay rendered in every mode, including the cursor line (render-markdown `render_modes = true`, anti-conceal off).

Also set there: headings get an icon and a full-width background; code blocks get a thin border plus the language icon and name; checkboxes are rendered as icons (LazyVim's markdown extra turns this off, so it is re-enabled); callouts use the defaults.

Images (`snacks.image`, enabled): WezTerm cannot draw images inline, so the image under the cursor opens in a floating preview (`doc.inline = false`, `doc.float = true`). Non-PNG formats need `magick` (ImageMagick) on PATH; this repo does not install it (`mise registry imagemagick` only lists `aqua:ImageMagick/ImageMagick` and a conda package). `:checkhealth snacks` shows image support and whether `magick` is found.

## Maven (`pom.xml`)

| Key | Action |
| --- | --- |
| `gd` / `gf` | Jump to the `<module>`, `<parent>` or dependency/plugin pom under the cursor |
