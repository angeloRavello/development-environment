# Neovim (LazyVim) — cheat sheet

**English** · [Español](README.es.md)

Quick reference for the shortcuts that are easy to forget. `<leader>` is `Space`.
Lost? Press `<leader>` and wait — which-key lists every follow-up key.
Errors at startup, or a broken install: see [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Commands to remember

| Command                        | Action                                          |
| ------------------------------ | ----------------------------------------------- |
| `:Lazy` (`<leader>l`)          | Plugin manager: update, sync, profile           |
| `:LazyExtras`                  | Enable/disable LazyVim extras                   |
| `:Mason` (`<leader>cm`)        | Install/update LSP servers, formatters, linters |
| `:LazyHealth` / `:checkhealth` | Diagnose a broken setup                         |
| `:LazyFormatInfo`              | Which formatter runs for the current buffer     |
| `:LazyRoot`                    | Show the detected project root                  |

## Files, buffers and search

| Key                              | Action                                     |
| -------------------------------- | ------------------------------------------ |
| `<leader><space>` / `<leader>ff` | Find files (project root)                  |
| `<leader>fF`                     | Find files (cwd)                           |
| `<leader>fr`                     | Recent files                               |
| `<leader>,`                      | Open buffers                               |
| `<leader>/` / `<leader>sg`       | Grep (project root)                        |
| `<leader>sw`                     | Grep word under cursor / selection         |
| `<leader>sr`                     | Search and replace across files (grug-far) |
| `<leader>sk`                     | Search keymaps                             |
| `<leader>sR`                     | Resume last picker                         |
| `<leader>:`                      | Command history                            |
| `<S-h>` / `<S-l>`                | Previous / next buffer                     |
| ``<leader>` ``                   | Switch to the other (alternate) buffer     |
| `<leader>bd` / `<leader>bo`      | Delete buffer / delete all other buffers   |

## Code (LSP)

| Key                | Action                                               |
| ------------------ | ---------------------------------------------------- |
| `gd` / `gr`        | Go to definition / references                        |
| `gI` / `gy` / `gD` | Go to implementation / type definition / declaration |
| `K` / `gK`         | Hover docs / signature help                          |
| `<leader>ca`       | Code action                                          |
| `<leader>cr`       | Rename symbol                                        |
| `<leader>cf`       | Format buffer or selection                           |
| `<leader>cd`       | Line diagnostics                                     |
| `]d` / `[d`        | Next / previous diagnostic                           |
| `<leader>xx`       | Diagnostics list (Trouble)                           |
| `<leader>ss`       | Symbols in file                                      |
| `<leader>cl`       | LSP info                                             |

## Editing

| Key               | Action                                      |
| ----------------- | ------------------------------------------- |
| `s` / `S`         | Flash jump / Flash treesitter selection     |
| `gcc` / `gc`      | Toggle comment (line / motion or selection) |
| `<A-j>` / `<A-k>` | Move line or selection down / up            |

## Copy and paste

LazyVim links nvim's registers to the Windows clipboard
(`clipboard = "unnamedplus"`), so `y` copies straight to the clipboard and `p`
pastes from it. `Ctrl+C` does not copy in nvim: in normal mode it does nothing
useful, in insert mode it works like `Esc`. In a SSH session the link is off,
so use the terminal selection below.

| Key                                       | Action                                                               |
| ----------------------------------------- | -------------------------------------------------------------------- |
| `v` / `V` / `Ctrl+V`                      | Start a selection: characters / whole lines / a block                |
| Mouse drag                                | Also starts a `v` selection (mouse support is on)                    |
| `y`                                       | Copy the selection to the Windows clipboard                          |
| `yy` / `yiw` / `yip`                      | Copy the line / the word / the paragraph, no selection needed        |
| `p` / `P`                                 | Paste after / before the cursor                                      |
| `Ctrl+Shift+V` (terminal)                 | Paste in insert mode, as typed text                                  |
| `Shift` + mouse drag, then `Ctrl+Shift+C` | Terminal selection, outside nvim: copies the text as shown on screen |

`y` copies the real file content (the markdown source, with `#`, `|` and
backticks). The terminal selection copies what is drawn, including the
rendered icons, table borders and wrapped lines, so prefer `y`.

## Updating everything

Each layer is updated on its own; there is no single command for all of them.
In this order:

| Command                                        | Updates                                                                                                     |
| ---------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| `pwsh ./main.ps1 -Tool neovim` (in PowerShell) | The `nvim` binary (mise), the LazyVim starter (`git pull`) and this repo's config                           |
| `:Lazy sync` (or `S` inside `:Lazy`)           | Every plugin, LazyVim itself included: installs missing, updates, removes unused                            |
| `:TSUpdate`                                    | Treesitter parsers. `:Lazy sync` already runs it when nvim-treesitter itself is updated                     |
| `:MasonUpdate`, then `U` inside `:Mason`       | `:MasonUpdate` only refreshes the package list; `U` updates every outdated LSP server, formatter and linter |

After updating, restart nvim and run the final check in
[TROUBLESHOOTING.md](TROUBLESHOOTING.md#9-final-check-validate-the-whole-install).

## Windows, terminal and git

| Key                                   | Action                                  |
| ------------------------------------- | --------------------------------------- |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Move between windows                    |
| `<leader>-` / `<leader>\|`            | Split window below / right              |
| `<leader>wd`                          | Close window                            |
| `<leader>wm`                          | Zoom window (toggle)                    |
| `<c-/>`                               | Toggle floating terminal (project root) |
| `<leader>gg`                          | Lazygit                                 |
| `<leader>gb`                          | Git blame current line                  |
| `<leader>qs`                          | Restore session for this directory      |
| `<leader>qq`                          | Quit all                                |

## Toggles (`<leader>u`)

| Key          | Action                                                          |
| ------------ | --------------------------------------------------------------- |
| `<leader>uf` | Auto-format on save                                             |
| `<leader>uw` | Line wrap                                                       |
| `<leader>us` | Spelling (**off by default**, also in markdown and git commits) |
| `<leader>ud` | Diagnostics                                                     |
| `<leader>uh` | Inlay hints                                                     |
| `<leader>uz` | Zen mode                                                        |
| `<leader>ua` | Animations (smooth scrolling and others)                        |

Remote sessions: when Neovim starts inside Remote Desktop / a Cloud PC
(`SESSIONNAME` starts with `RDP`) or over SSH (`SSH_CONNECTION` set),
`lua/config/options.lua` sets `vim.g.snacks_animate = false`, so scrolling and
other animations are instant instead of streaming every frame. `<leader>ua`
turns them back on for that session.

## File explorer (`<leader>e`)

| Key         | Action                                                                                                   |
| ----------- | -------------------------------------------------------------------------------------------------------- |
| `<leader>e` | Open explorer at project root                                                                            |
| `<leader>E` | Open explorer at current working directory                                                               |
| `H`         | Toggle hidden files (dotfiles) — **shown by default**                                                    |
| `I`         | Toggle gitignored files (`application.properties`, `node_modules`, `target`, ...) — **shown by default** |

## Pickers (find files / grep)

| Key     | Action                                                                                              |
| ------- | --------------------------------------------------------------------------------------------------- |
| `<a-h>` | Toggle hidden files inside the picker — **shown by default**                                        |
| `<a-i>` | Toggle gitignored files inside the picker — **shown by default** (`.git` itself is always left out) |

Defaults live in `config/lua/plugins/snacks.lua`.

## Markdown

| Key          | Action                                                                                                                                                                                                                                                                                                                                                                                                         |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `<leader>uM` | Toggle markdown diagnostics, **off by default**: markdownlint (style rules) and marksman (broken links and anchors, duplicate headings). While off, the explorer shows no warning triangles for `.md` files. Formatting always runs                                                                                                                                                                            |
| `<leader>um` | Toggle render-markdown, **off by default** (files open as raw text with every character shown: backticks, `**`, so aligned tables line up)                                                                                                                                                                                                                                                                     |
| `<leader>uw` | Toggle wrap (markdown buffers start with wrap off so table rows don't break)                                                                                                                                                                                                                                                                                                                                   |
| `zl` / `zh`  | Scroll right / left through a wide table                                                                                                                                                                                                                                                                                                                                                                       |
| `<leader>cp` | Preview in the web browser (markdown-preview.nvim, from LazyVim's markdown extra), live while you edit; again to stop. Markdown buffers only. Windows: opens as a new tab in the browser that is already open (first running of Edge, Chrome, Firefox, Brave, Vivaldi, Opera; none open = Edge), started directly, not through `cmd.exe`; the URL is also shown in a notification. If nothing opens, see below |
| `<leader>cT` | Align every table in the file (pipes in one column; nothing else changes). On demand only, never on save. Needs `rumdl` (`pwsh ./main.ps1 -Tool rumdl`); undo with `u`                                                                                                                                                                                                                                         |

All three are off by default and toggle for the whole session: `<leader>uM` (diagnostics), `<leader>um` (rendering), `<leader>us` (spelling, current window only). To start with diagnostics on, add `vim.g.markdown_diagnostics = true` to `config/lua/config/options.lua`. Spelling checks English only (`spelllang = en`), so Spanish text shows up as errors.

Rendering (`plugins/markdown.lua`), when on: tables are drawn with rounded borders and stay rendered in every mode, including the cursor line (render-markdown `render_modes = true`, anti-conceal off).

Also set there: headings get an icon and a full-width background; code blocks get a thin border plus the language icon and name; checkboxes are rendered as icons (LazyVim's markdown extra turns this off, so it is re-enabled); callouts use the defaults.

Web preview (`<leader>cp`) does nothing: copy the URL from the notification (`<leader>n` lists past ones) into the browser. If the page loads, only starting the browser failed: the open browser's path was not found in App Paths (`reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe" /ve`, `HKCU` for per-user installs), Edge was not found either, and the default browser could not be opened. If no URL appears at all, the preview server did not start (the plugin reports nothing; `:echo mkdp#rpc#get_server_status()` prints `-1`). The server runs with `node` from the plugin's `app` folder (`<nvim data>/lazy/markdown-preview.nvim/app`), which needs its npm packages: `:Lazy build markdown-preview.nvim` installs them (`npm install --omit=dev`, needs `npm` on PATH: `pwsh ./main.ps1 -Tool node`). `Cannot find module 'tslib'` in `:messages` means that build has not run (`:checkhealth mkdp` still says OK in that case). This repo replaces the plugin's own build, which runs `app/install.cmd` (`PowerShell -ExecutionPolicy Bypass` plus `Invoke-Expression`, downloading an unsigned server `.exe`): CrowdStrike blocked it. The new build also deletes that `.exe` (`app/bin`) if an older build left it, since the plugin would prefer it over `node`. The plugin has not been updated since 2023.

Links to other files in the browser preview (the `English · Español` switcher, `../java/README.md`, ...) open a `404` page: the preview server only serves the buffer being previewed, not the repo. Open the other file in Neovim instead (`gf` with the cursor on the link's path) and press `<leader>cp` again; switching buffers closes the previous preview (the plugin's default `mkdp_auto_close = 1`).

Images (`snacks.image`) are **off**: this setup is for reading code and text, so nothing loads for images, PDFs, LaTeX or Mermaid. `:checkhealth snacks` still lists missing image tools (kitty/wezterm/ghostty, `magick`, `gs`, `pdflatex`, `mmdc`) under "Snacks.image": ignore them.

## Maven (`pom.xml`)

| Key         | Action                                                                       |
| ----------- | ---------------------------------------------------------------------------- |
| `gd` / `gf` | Jump to the `<module>`, `<parent>` or dependency/plugin pom under the cursor |

## Treesitter parsers

LazyVim uses nvim-treesitter's `main` branch: it downloads each grammar and
compiles it locally. Requirements (checked by `:checkhealth nvim-treesitter`):
`tar`, `curl`, `tree-sitter-cli` >= 0.26.1 (installed by this repo's
`tree-sitter` stage, not npm) and a C compiler.

| Command                        | Action                                                            |
| ------------------------------ | ----------------------------------------------------------------- |
| `:checkhealth nvim-treesitter` | Verify the requirements above                                     |
| `:TSInstall <lang>`            | Compile and install a parser                                      |
| `:TSUpdate`                    | Update installed parsers                                          |
| `:TSUninstall <lang>`          | Remove a parser (fails on Windows if it is loaded; restart first) |

How the C compiler is chosen (`lua/config/options.lua`): if `CC` is set, it
wins. Otherwise, if `cl`, `gcc`, `cc` or `clang` is on PATH, nothing is
done. Otherwise, if `zig` is on PATH, `CC` is set to `~/.config/nvim/bin/zig-cc.cmd`
(Windows) or `zig-cc` (Linux), a wrapper that drops the
`--target=x86_64-pc-windows-msvc` the tree-sitter CLI passes (zig cannot
parse it). This is set inside Neovim only, never as a global variable.
