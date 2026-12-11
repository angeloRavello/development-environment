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
not set to Snacks, `kitty graphics protocol`, `is not ready` (no UI). Everything under
`Snacks.image` is expected too, headless or not: this config turns image
previews off (`setup {disabled}`), but the check still looks for
kitty/wezterm/ghostty, `magick`, `gs`, `pdflatex` and `mmdc`, none of which
is needed.

## 3. Reinstall the plugins and show the errors in the terminal

```powershell
nvim --headless "+Lazy! sync" +qa
```

This prints every clone/build error straight to the console, without any
popups. A plugin folder ending in `.cloning` (under `<data>/lazy`, see
step 8) is a clone that was interrupted: delete it and run the command again.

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
| Mason: `failed to spawn process` `cmd="wget"` `ENOENT` | Not the real error: Mason tries `curl`, then `wget` (not on Windows), then PowerShell's `Invoke-WebRequest`, and shows the last failure | `:MasonLog`: the `curl` error just before is the real one (usually the `.curlrc` row below) |
| `Error during download` from `treesitter/install` (Windows), `CRYPT_E_NO_REVOCATION_CHECK` | Windows' `curl.exe` cannot reach the certificate revocation server (proxy, SSL inspection) | `pwsh ./main.ps1 -Tool neovim` (the environment stage writes `ssl-revoke-best-effort` to `%USERPROFILE%\.curlrc`), then `:TSUpdate` |
| Other treesitter errors (`Could not rename temp: EPERM`, `Lock file ... appears stale`) | See step 6 | Step 6 |

## 6. Treesitter parsers: diagnose and fix

nvim-treesitter installs each parser (`:TSInstall <lang>`, `:TSUpdate`, or
automatically when LazyVim needs one) in five steps. The error names the
step that failed, so find it in this table:

| Step | What happens | Error | Cause | Fix |
| --- | --- | --- | --- | --- |
| 1. Download | `curl` saves `tree-sitter-<lang>.tar.gz` in the cache folder | `Error during download` (`CRYPT_E_NO_REVOCATION_CHECK`, `SSL certificate problem`) | Windows' `curl.exe` behind a proxy or SSL inspection | `.curlrc` row in step 5 |
| 2. Extract | `tar` unpacks it into `<cache>/tree-sitter-<lang>-tmp` | `Error during tarball extraction` | Truncated download, or the antivirus blocked `tar` | Retry; if it repeats, look for a block in the antivirus console |
| 3. Rename | The extracted folder is renamed to `<cache>/tree-sitter-<lang>` | `Could not rename temp: EPERM: operation not permitted` | The antivirus is still scanning the new files (it holds them open), or a `tree-sitter-<lang>` folder from a failed attempt could not be deleted | Reset below; if it always fails, ask IT for an antivirus exclusion of `<cache>` |
| 4. Compile | `tree-sitter build` compiles `parser.so`, holding a lock file while it runs | `Error during "tree-sitter build"` ... `Lock file '...' appears stale` | An earlier build was killed halfway (nvim closed, the antivirus killed the compiler), and its lock file stayed behind; the next build waits 30 seconds for it, then gives up | Delete the lock files (below) |
| 4. Compile | Same | `Error during "tree-sitter build"` ... `program not found` / compiler errors | No C compiler, or the antivirus blocks `zig cc` | `tree-sitter-cli not found` row in step 5 |
| 5. Install | `parser.so` is copied to `<data>/site/parser/<lang>.so` | `Error during parser installation` | The old parser is in use by another nvim | Close every nvim and retry |

`<cache>` is `stdpath("cache")` and `<data>` is `stdpath("data")`. With this
repo's XDG variables on Windows they are `~\.cache\nvim-data` and
`~\.local\share\nvim-data`; print them with
`:lua =vim.fn.stdpath("cache")`.

### Diagnose

| Command | Shows |
| --- | --- |
| `:TSLog` | Every install step with its error. Old errors stay in it: only read the lines from your last attempt |
| `:checkhealth nvim-treesitter` | `tree-sitter` CLI version, C compiler, and the list of installed parsers |
| `:TSInstall! <lang>` | Reinstalls one parser even if it is already there (`!` = force); watch the messages |
| `Get-Process tree-sitter, zig -ErrorAction SilentlyContinue` | A build that is still running (then a lock file is not stale: wait) |

If an error comes back right after a reset, something stops the build every
time. With CrowdStrike, that is the usual suspect: the block is recorded on
the antivirus side, so ask IT for the event of `tree-sitter.exe`, `zig.exe`,
`curl.exe` or `tar.exe` at that time.

### Reset a parser

Close **every** nvim first (each one can hold parsers and lock files), then:

```powershell
# Leftovers of failed installs (here: ninja; use * for every parser)
Remove-Item -Recurse -Force "$HOME\.cache\nvim-data\tree-sitter-ninja*"
# Stale lock files: the exact folder is in the error message; usually one of these
Remove-Item -Recurse -Force "$env:LOCALAPPDATA\tree-sitter\lock" -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force "$HOME\.cache\tree-sitter\lock" -ErrorAction SilentlyContinue
```

If `Remove-Item` says the file is in use, the antivirus still holds it: wait
a minute and try again. Then open nvim, run `:TSInstall! ninja`, and wait
until it says `Language installed` before closing nvim.

## 7. Is it fixed?

Logs and histories keep old errors, so an error in them does not mean the
problem is still there. Check the current state instead:

| Area | Check | Fixed when |
| --- | --- | --- |
| Everything | `:checkhealth` (computed now, not read from a log) | No `ERROR` outside the expected ones listed in step 2 |
| Treesitter | `:TSInstall! <lang>`, then `:checkhealth nvim-treesitter` | `Language installed` and the parser is listed |
| Mason | In `:Mason`, `X` (uninstall) then `i` (install) on a package | It shows as installed; `:MasonLog` has no new error with the current time |
| curl | `curl.exe -fsSI https://github.com` in PowerShell | It prints `HTTP/...` headers, no error |
| Startup | Restart nvim, then `<leader>n` | No new error notifications |

## 8. Install side and clean reset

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
