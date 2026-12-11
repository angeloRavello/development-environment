# Neovim — troubleshooting a broken install

**English** · [Español](TROUBLESHOOTING.es.md)

Errors at startup show up as notifications and disappear after a few
seconds. Nothing is lost: every one of them is kept in a history or a log.
Work through the steps in order and stop at the first one that shows the
problem.

## 1. Read the messages that disappeared

| Key / command | Shows |
| --- | --- |
| `<leader>n` | Notification history (snacks): every popup since startup, with level and time |
| `<leader>snh` / `<leader>snl` | Noice message history / only the last message |
| `<leader>sna` | Every message Noice has seen, including the ones it hid |
| `:messages` | Neovim's own message list (`:messages clear` to empty it) |
| `:Lazy` | Plugin manager: red entries failed to install or load; press `L` for the update log |
| `:Mason` | Tool installer (LSP servers, formatters): failed packages are listed with their error |

Copy the first ERROR you find: later errors are often consequences of it.

## 2. Run the health checks

| Command | Checks |
| --- | --- |
| `:LazyHealth` | Plugins, plus every plugin's own checks |
| `:checkhealth` | Everything (slow) |
| `:checkhealth vim.lsp` (`:LspInfo`) | Which language servers attached to the current buffer, and why not |
| `:checkhealth mason` | Tools Mason needs on PATH (`git`, `curl`, `tar`, `unzip`/`7z`, `node`/`npm`, `java`, `python`) |
| `:checkhealth nvim-treesitter` | `tree-sitter` CLI and C compiler (see the main README) |

Export the full report to a file, for comparing machines or sharing it:

```powershell
nvim --headless "+checkhealth" "+w! $HOME/nvim-health.txt" +qa
```

Then search the file for `ERROR`. When it runs headless, some errors are
expected and harmless: `setup did not run`, `vim.ui.input`/`vim.ui.select`
not set to Snacks, `kitty graphics protocol`, `is not ready` (no UI), and
`Tool not found: 'gs'` / `'mmdc'` (optional PDF and Mermaid previews in
snacks.image).

## 3. Reinstall the plugins and show the errors in the terminal

```powershell
nvim --headless "+Lazy! sync" +qa
```

This prints every clone/build error straight to the console, without any
popups. A plugin folder ending in `.cloning` (under `<data>/lazy`, see
step 6) is a clone that was interrupted: delete it and run the command again.

## 4. Logs on disk

`:lua =vim.fn.stdpath("log")` prints the folder (with this repo's XDG
variables on Windows it is `~/.local/state/nvim-data`).

| File | Written by | Open with |
| --- | --- | --- |
| `nvim.log` | Neovim itself (crashes, RPC errors) | `:e` on the path |
| `lsp.log` | Language servers (jdtls, pyright, lua-ls) | `:LspLog` |
| `mason.log` | Mason downloads and installs | `:MasonLog` |
| `conform.log` | Formatters (markdownlint-cli2, stylua, ...) | `:ConformInfo` shows its path and the last lines |

## 5. Known causes on a new machine

| Symptom | Cause | Fix |
| --- | --- | --- |
| Mason: `markdownlint-cli2`, `pyright` or `markdown-toc` fail; `npm` not found | These three are npm packages, and Mason uses the `npm` on PATH | `pwsh ./main.ps1 -Tool node` (also pulled in by `-Tool neovim` when no `node` is found), open a new terminal, reopen nvim: Mason retries missing packages at startup, or run `:MasonInstall <package>` |
| `tree-sitter-cli not found` / `program not found` (cl.exe) | No tree-sitter CLI or C compiler | `pwsh ./main.ps1 -Tool tree-sitter,zig,neovim` (see "Treesitter parsers" in README.md) |
| jdtls never starts in Java files | No JDK >= 21 installed through mise | `pwsh ./main.ps1 -Tool java`; check with `:checkhealth vim.lsp` |
| Grep/find files pickers fail (`<leader>/`) | `rg` (ripgrep) or `fd` not on PATH | `pwsh ./main.ps1 -Tool ripgrep,fd` (also pulled in by `-Tool neovim`), then a new terminal |
| Old behaviour or errors that were already fixed | Another `nvim` comes first on PATH (scoop, winget) | `Get-Command nvim -All` lists every copy; uninstall the ones not under mise |
| Config changes in the repo do nothing | Configs are copied, not linked | Re-run `pwsh ./main.ps1 -Tool neovim` |
| Plugins half-installed after a network drop | Interrupted git clone | Step 3 |
| `Error during download` from `treesitter/install` (Windows), `CRYPT_E_NO_REVOCATION_CHECK` | Windows' `curl.exe` cannot reach the certificate revocation server (proxy, SSL inspection) | `pwsh ./main.ps1 -Tool neovim` (the environment stage writes `ssl-revoke-best-effort` to `%USERPROFILE%\.curlrc`), then `:TSUpdate` |

## 6. Install side and clean reset

1. Re-run only this stage and read its log lines:
   `pwsh ./main.ps1 -Tool neovim`. Every line has a timestamp. A failed
   stage ends with `[ERROR] [neovim]` and is shown as `FAILED` in the
   summary.
2. Check what is actually used: `nvim --version` and `Get-Command nvim -All`.
3. Clean reset (keeps your config, re-downloads plugins and Mason tools):
   close nvim, then rename the data and state folders and start nvim again.
   Rename, don't delete, so you can go back.

```powershell
nvim --headless "+lua io.write(vim.fn.stdpath('data') .. '\n' .. vim.fn.stdpath('state'))" +qa
# rename both printed folders, e.g.:
Rename-Item "$HOME\.local\share\nvim-data" "nvim-data.bak"
Rename-Item "$HOME\.local\state\nvim-data" "nvim-data.bak"
```
