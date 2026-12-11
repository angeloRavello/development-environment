# Neovim — troubleshooting a broken install

**English** · [Español](TROUBLESHOOTING.es.md)

Errors at startup show up as notifications and disappear after a few
seconds. Nothing is lost: every one of them is kept in a history or a log.
Work through the steps in order and stop at the first one that shows the
problem.

## 1. Read the messages that disappeared

| Key / command                 | Shows                                                                                 |
| ----------------------------- | ------------------------------------------------------------------------------------- |
| `<leader>n`                   | Notification history (snacks): every popup since startup, with level and time         |
| `<leader>snh` / `<leader>snl` | Noice message history / only the last message                                         |
| `<leader>sna`                 | Every message Noice has seen, including the ones it hid                               |
| `:messages`                   | Neovim's own message list (`:messages clear` to empty it)                             |
| `:Lazy`                       | Plugin manager: red entries failed to install or load; press `L` for the update log   |
| `:Mason`                      | Tool installer (LSP servers, formatters): failed packages are listed with their error |

Copy the first ERROR you find: later errors are often consequences of it.

## 2. Run the health checks

| Command                             | Checks                                                                                         |
| ----------------------------------- | ---------------------------------------------------------------------------------------------- |
| `:LazyHealth`                       | Plugins, plus every plugin's own checks                                                        |
| `:checkhealth`                      | Everything (slow)                                                                              |
| `:checkhealth vim.lsp` (`:LspInfo`) | Which language servers attached to the current buffer, and why not                             |
| `:checkhealth mason`                | Tools Mason needs on PATH (`git`, `curl`, `tar`, `unzip`/`7z`, `node`/`npm`, `java`, `python`) |
| `:checkhealth nvim-treesitter`      | `tree-sitter` CLI and C compiler (see the main README)                                         |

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

| File          | Written by                                  | Open with                                        |
| ------------- | ------------------------------------------- | ------------------------------------------------ |
| `nvim.log`    | Neovim itself (crashes, RPC errors)         | `:e` on the path                                 |
| `lsp.log`     | Language servers (jdtls, pyright, lua-ls)   | `:LspLog`                                        |
| `mason.log`   | Mason downloads and installs                | `:MasonLog`                                      |
| `conform.log` | Formatters (markdownlint-cli2, stylua, ...) | `:ConformInfo` shows its path and the last lines |

## 5. Known causes on a new machine

| Symptom                                                                                    | Cause                                                                                                                                   | Fix                                                                                                                                                                                                    |
| ------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Mason: `markdownlint-cli2`, `pyright` or `markdown-toc` fail; `npm` not found              | These three are npm packages, and Mason uses the `npm` on PATH                                                                          | `pwsh ./main.ps1 -Tool node` (also pulled in by `-Tool neovim` when no `node` is found), open a new terminal, reopen nvim: Mason retries missing packages at startup, or run `:MasonInstall <package>` |
| `tree-sitter-cli not found` / `program not found` (cl.exe)                                 | No tree-sitter CLI or C compiler                                                                                                        | `pwsh ./main.ps1 -Tool tree-sitter,zig,neovim` (see "Treesitter parsers" in README.md)                                                                                                                 |
| jdtls never starts in Java files                                                           | No JDK >= 21 installed through mise                                                                                                     | `pwsh ./main.ps1 -Tool java`; check with `:checkhealth vim.lsp`                                                                                                                                        |
| Grep/find files pickers fail (`<leader>/`)                                                 | `rg` (ripgrep) or `fd` not on PATH                                                                                                      | `pwsh ./main.ps1 -Tool ripgrep,fd` (also pulled in by `-Tool neovim`), then a new terminal                                                                                                             |
| Old behaviour or errors that were already fixed                                            | Another `nvim` comes first on PATH (scoop, winget)                                                                                      | `Get-Command nvim -All` lists every copy; uninstall the ones not under mise                                                                                                                            |
| Config changes in the repo do nothing                                                      | Configs are copied, not linked                                                                                                          | Re-run `pwsh ./main.ps1 -Tool neovim`                                                                                                                                                                  |
| Plugins half-installed after a network drop                                                | Interrupted git clone                                                                                                                   | Step 3                                                                                                                                                                                                 |
| Mason: `failed to spawn process` `cmd="wget"` `ENOENT`                                     | Not the real error: Mason tries `curl`, then `wget` (not on Windows), then PowerShell's `Invoke-WebRequest`, and shows the last failure | `:MasonLog`: the `curl` error just before is the real one (usually the `.curlrc` row below)                                                                                                            |
| `Error during download` from `treesitter/install` (Windows), `CRYPT_E_NO_REVOCATION_CHECK` | Windows' `curl.exe` cannot reach the certificate revocation server (proxy, SSL inspection)                                              | `pwsh ./main.ps1 -Tool neovim` (the environment stage writes `ssl-revoke-best-effort` to `%USERPROFILE%\.curlrc`), then `:TSUpdate`                                                                    |
| Other treesitter errors (`Could not rename temp: EPERM`, `Lock file ... appears stale`)    | See step 6                                                                                                                              | Step 6                                                                                                                                                                                                 |

## 6. Treesitter parsers: diagnose and fix

A parser (`ninja.so`, `lua.so`, ...) is compiled **once** and loaded from
disk afterwards. A parser that failed is not installed, so LazyVim tries it
again **every time nvim starts**: the same errors come back on every start
until one install finishes. Follow the steps in order.

### 6.1 Find the error

`:TSLog` only keeps the current nvim session, in memory: it is empty after a
restart, and empty when nothing was installed (then nothing is missing). To
see an error, trigger the install in the same session first: run
`:TSInstall! <lang>`, wait until it ends, then `:TSLog` (the messages are
also in `<leader>sna` and `:messages`). Find the error here:

| Error                                                                              | Cause                                                                                    | Go to                                     |
| ---------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- | ----------------------------------------- |
| `Error during download` (`CRYPT_E_NO_REVOCATION_CHECK`, `SSL certificate problem`) | Windows' `curl.exe` behind a proxy or SSL inspection                                     | `.curlrc` row in step 5, then 6.4         |
| `Error during tarball extraction`                                                  | Truncated download, or the antivirus blocked `tar`                                       | 6.3, 6.4                                  |
| `Could not rename temp: EPERM: operation not permitted`                            | The antivirus still holds the extracted files, or a folder from a failed attempt is left | 6.3, 6.4                                  |
| `Error during "tree-sitter build"` ... `Lock file '...' appears stale`             | An earlier build was killed halfway and left its lock file                               | 6.2, 6.3, 6.4                             |
| `Error during "tree-sitter build"` ... `program not found` / compiler errors       | No C compiler, or the antivirus blocks `zig cc`                                          | `tree-sitter-cli not found` row in step 5 |
| `Error during parser installation`                                                 | Another nvim is using the old parser                                                     | Close every nvim, then 6.4                |

### 6.2 Check which `tree-sitter` nvim uses

Inside nvim:

```vim
:lua =vim.fn.exepath("tree-sitter")
```

- A path with `mise`: the one this repo installs. Go on to 6.3.
- A path with `mason\bin`: LazyVim installed its own copy with Mason
  (it does that when it finds no `tree-sitter` on PATH), and Mason puts it
  first on nvim's PATH. In `:Mason`, put the cursor on `tree-sitter-cli`
  and press `X`. Then open a new terminal and check
  `tree-sitter --version`.

Why the lock file stays: since tree-sitter 0.27 the lock is a normal file
that `tree-sitter build` deletes when it ends. A build that is killed (nvim
closed, compiler stopped by the antivirus) leaves it behind, and the next
build waits 30 seconds for it, then fails.

### 6.3 Clean up

1. Close **every** nvim.
2. Check that no build is still running (if one is, wait for it):

   ```powershell
   Get-Process tree-sitter, zig -ErrorAction SilentlyContinue
   ```

3. Delete the leftovers of the failed install (here `ninja`; use `*` for
   every parser):

   ```powershell
   Remove-Item -Recurse -Force "$HOME\.cache\nvim\tree-sitter-ninja*"
   ```

4. Delete the lock files. The exact folder is in the error message; it is
   usually one of these:

   ```powershell
   Remove-Item -Recurse -Force "$env:LOCALAPPDATA\tree-sitter\lock" -ErrorAction SilentlyContinue
   Remove-Item -Recurse -Force "$HOME\.cache\tree-sitter\lock" -ErrorAction SilentlyContinue
   ```

If `Remove-Item` says a file is in use, the antivirus still holds it: wait a
minute and run it again.

### 6.4 Reinstall and verify

1. Open nvim and run `:TSInstall! ninja` (`!` = reinstall even if present).
2. Wait for `Language installed`. Do not close nvim before that.
3. Run `:checkhealth nvim-treesitter`: the parser is in the list.
4. Close nvim and open it again: no treesitter message appears.

### 6.5 If it keeps failing

The same error right after a clean-up means something stops the install
every time. On a corporate machine that is usually the antivirus
(CrowdStrike): ask IT for the block event of `tree-sitter.exe`, `zig.exe`,
`curl.exe` or `tar.exe` at that time, or for an exclusion of
`~\.cache\nvim` (`:lua =vim.fn.stdpath("cache")` prints it).

## 7. Is it fixed?

Logs and histories keep old errors, so an error in them does not mean the
problem is still there. Check the current state instead:

| Area       | Check                                                        | Fixed when                                                                |
| ---------- | ------------------------------------------------------------ | ------------------------------------------------------------------------- |
| Everything | `:checkhealth` (computed now, not read from a log)           | No `ERROR` outside the expected ones listed in step 2                     |
| Treesitter | `:TSInstall! <lang>`, then `:checkhealth nvim-treesitter`    | `Language installed` and the parser is listed                             |
| Mason      | In `:Mason`, `X` (uninstall) then `i` (install) on a package | It shows as installed; `:MasonLog` has no new error with the current time |
| curl       | `curl.exe -fsSI https://github.com` in PowerShell            | It prints `HTTP/...` headers, no error                                    |
| Startup    | Restart nvim, then `<leader>n`                               | No new error notifications                                                |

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

## 9. Final check: validate the whole install

Run this after a first install, or after fixing anything above. Go in
order; every row must give the expected result.

**In a new PowerShell terminal** (PATH changes only reach new terminals):

| Check                               | Expected                                                        |
| ----------------------------------- | --------------------------------------------------------------- |
| `Get-Command nvim -All`             | One `nvim`, under mise                                          |
| `nvim --version`                    | `NVIM v0.11.2` or newer (LazyVim requirement)                   |
| `tree-sitter --version`             | A version (needed to compile parsers)                           |
| `zig version`                       | A version (C compiler for parsers, when there is no `gcc`/`cl`) |
| `node --version`                    | A version (Mason's npm packages)                                |
| `rg --version` / `fd --version`     | A version each (file and text search)                           |
| `git --version`                     | A version (plugin installs and updates)                         |
| `curl.exe -fsSI https://github.com` | `HTTP/...` headers, no error                                    |

**In nvim:**

1. Open nvim and wait until nothing is installing any more: `:Lazy` has no
   plugin in red, and `:Mason` shows nothing under "Installing" and no
   failed package.
2. `:lua =vim.fn.exepath("tree-sitter")`: the path contains `mise`, not
   `mason\bin` (step 6.2).
3. `:checkhealth nvim-treesitter`: no `ERROR`, and the parsers are listed.
4. `:checkhealth`: no `ERROR` outside the expected ones listed in step 2.
5. Close nvim and open it again, twice: no notification appears, and
   `<leader>n` has no error.

**Use it** (each one exercises a different part):

| Do                             | Expected                                                        |
| ------------------------------ | --------------------------------------------------------------- |
| Open a `.lua` file             | Colored syntax (treesitter); `:LspInfo` shows `lua_ls` attached |
| `<leader>ff`                   | File picker lists the files of the folder                       |
| `<leader>/`                    | Text search finds matches (ripgrep)                             |
| Open a `.md` file              | Headings, tables and code blocks rendered                       |
| `<leader>cf` in a changed file | The file is formatted, no error                                 |

All rows as expected: the install is complete. Any row that fails points at
the step to read: tools on PATH at step 5, plugins at steps 1 and 3, Mason
at steps 4 and 5, parsers at step 6.
