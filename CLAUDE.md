# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A dotfiles + machine-bootstrap repo. Two steps (prereq, then `main.ps1`) set up a brand new Windows 11 or Ubuntu/Linux machine with a fixed set of dev tools (all of them or a chosen subset), without ever requiring an administrator/root account.

There is no build, lint, or test suite — this is configuration, not application code. "Testing" a change means running the relevant bootstrap script (or a single tool's `install.ps1`) on a real or scratch machine/VM and confirming the tool installs and configs get deployed. When you can't run a real bootstrap, at minimum parse-check every touched `.ps1` (`[System.Management.Automation.Language.Parser]::ParseFile`) and, where feasible, exercise the changed function against an isolated fixture (temp dir standing in for `$HOME`/the repo) rather than the real environment — this repo's history includes several bugs (a bash `case` backslash-escaping bug, a broken `--force` re-download flag) that were only caught by actually running the code, not by reading it.

## Commands

- **Step 1, fresh machine (Windows, non-admin PowerShell):** `powershell -ExecutionPolicy Bypass -File .\prereq.ps1` — unblocks the repo's `.ps1` files (Mark of the Web), asks for/confirms `application.properties` (interactive), installs pwsh7; it does not install tools and does not hand off. If a script is ever refused: `pwsh -ExecutionPolicy Bypass -File .\main.ps1`.
- **Step 1, fresh machine (Linux):** `bash prereq.sh`
- **Step 2, in a NEW terminal (both OSes):** `pwsh ./main.ps1` (interactive menu), `pwsh ./main.ps1 -All` (everything, non-interactive), `pwsh ./main.ps1 -Tool lazysql` / `-Tool neovim,fonts` (a selection; `pwsh -File` passes `a,b` as one string, `main.ps1` splits it), `pwsh ./main.ps1 -List` (tools + descriptions, then exit).
- **Test one tool in isolation** (fastest inner loop when editing a single `install.ps1`): `pwsh <tool>/install.ps1`, e.g. `pwsh wezterm/install.ps1`
- **Set/refresh the git identity** after editing `GIT__NAME`/`GIT__EMAIL` in `application.properties`: `pwsh ./main.ps1 -Tool git` (writes `~/.gitconfig.local`).
- **Parse-check a script without running it:** `pwsh -Command "[System.Management.Automation.Language.Parser]::ParseFile('<path>', [ref]$null, [ref]$null)"` — any parse errors land in the second `[ref]` output
- Always open a **new terminal** after a bootstrap run before verifying PATH/env var changes — they're written to `HKCU\Environment` / shell profiles, not the current process.

## Git workflow — commit to `master`, no side branches

- **Every change made by an AI agent is committed directly on `master`.** Do not create feature/topic branches, and do not open PRs, unless the user explicitly asks for one in that conversation.
- **If any branch other than `master` exists** (local or remote — check `git branch -a`), stop and ask the user whether it should be integrated into `master` before doing anything else with it. Do not merge, rebase, or delete it on your own, and do not build new commits on top of it.
- **Every commit follows [Conventional Commits](https://www.conventionalcommits.org/):**
  ```
  <type>(<scope>): <subject>

  <body>
  ```
  - `type`: one of `feat`, `fix`, `docs`, `refactor`, `chore`, `perf`, `test`, `build`, `ci`, `style`, `revert`.
  - `scope`: the tool folder or area touched (`neovim`, `lazygit`, `wezterm`, `bootstrap`, ...). Omit it only when a commit genuinely spans the whole repo.
  - `subject`: imperative mood ("add", not "added"/"adds"), lowercase start, no trailing period, header line at most 72 characters.
  - `body`: optional for trivial changes, otherwise required — explain *why* the change was made, not a file-by-file restatement of the diff. Wrap at 72 characters.
  - Breaking changes: `!` after the type/scope (`feat(bootstrap)!: ...`) plus a `BREAKING CHANGE:` footer.
  - One logical change per commit: unrelated changes (e.g. a neovim fix and a new tool) go in separate commits, each with its own docs/README updates.
  - No AI attribution of any kind — no `Co-Authored-By`, no "Generated with" lines.

## No external orchestration tool — this repo used to use rotz, and no longer does

Every script here is PowerShell 7 (`pwsh`), including the orchestration itself: `main.ps1` calls each tool's `install.ps1` directly, in a fixed, explicit, hardcoded order (its tool table) — there is no dependency-manifest file (no `dot.yaml`, no `config.yaml`) and no generic dependency resolver.

This repo previously used [rotz](https://volllly.github.io/rotz) (a Rust dotfile manager) for both installing tools and linking their config files, with a `dot.yaml` per tool. It was removed for two reasons, in this order:
1. **`rotz link` couldn't reliably deploy config files on this repo's actual target machines.** Confirmed by reading rotz's own source (`src/config.rs`, `src/commands/link.rs`): only two `LinkType` variants exist, `Symbolic` and `Hard` — no copy mode. `Symbolic` needs Windows Developer Mode, which needs admin to enable (reproduced: `rotz link` failed with "A required privilege is not held by the client (os error 1314)"). `Hard` fails outright for **file** links the moment the dotfiles repo and `$HOME` are on different drives (confirmed: `New-Item -ItemType HardLink` across `D:\...` → `C:\Users\...` fails with "The system cannot move the file to a different disk drive") — an ordinary setup, not an edge case, since nothing in this repo can assume the dotfiles clone lives on the same drive as the user profile. This is why config deployment is copy-based now — see "Deploying dotfiles" below.
2. Once `link` needed replacing with custom code anyway, `install` was the only thing rotz still did, and that reduces to "run one command per tool, in dependency order" — which this repo now just does directly and explicitly in `main.ps1`, instead of paying for a generic `depends:`-driven resolver (plus its own bootstrap cost — installing rotz itself was a whole stage) to get the same fixed order every run anyway.

**If you're tempted to reintroduce rotz, `dot.yaml`, or `rotz link`/`link_type: Hard`: don't, without first re-solving the admin/cross-drive problem above.** That problem is the entire reason this architecture exists.

## Repo layout

```
prereq.ps1       - Windows step 1 (stock PowerShell 5.1): installs pwsh7, no hand-off
prereq.sh        - Linux step 1 (bash): installs pwsh7, no hand-off
main.ps1         - pwsh7 orchestrator: tool catalog, menu/-All/-Tool/-List, stage order (see below), logging, summary
application.properties.sample - tracked template: WINDOWS__/LINUX__ dirs + GIT__ identity (see below)
application.properties - per-machine config, ONE OS block + GIT__* (GITIGNORED, generated by prereq)
lib/
  common.ps1     - shared functions, see next section
<tool>/          - git, mise, fonts, wezterm, windows-terminal, atac, gh, python, rust, zig, java, fzf, zoxide, yazi, tmux, lazygit, lazysql, neovim
  install.ps1    - installs the tool + deploys its own config via Sync-DotLink
  README.md      - optional: per-tool usage cheat sheet (see below)
  <config files> - whatever that tool's install.ps1 deploys (e.g. git/gitconfig)
windows/         - not a bootstrap stage: no-admin README.md tuning guide + optimize.ps1 (per-user HKCU tweaks, -WhatIf/-Restore)
intellij-idea/   - not a bootstrap stage: README.md tuning guide + disable-plugins.ps1 (edits disabled_plugins.txt, -WhatIf/-Restore)
```

The two standalone folders above are guides plus opt-in scripts the user runs by hand. They are never called by `main.ps1`, they only touch per-user settings, and they back up every value they change to `BACKUP_DIR` so `-Restore` can undo it. Admin-only steps stay documented, not scripted.

### Per-tool usage docs: `<tool>/README.md`

Each tool folder may carry a `README.md` with basic usage notes for that tool — mainly the shortcuts/commands that are easy to forget. These are **required** and must stay current:
- `windows-terminal/README.md`, `wezterm/README.md`, `tmux/README.md` — every keybinding this repo configures for that tool, plus the tool defaults it overrides or unbinds.
- `neovim/README.md` — basic LazyVim usage, focused on the commands (`:Lazy`, `:Mason`, ...) and keyboard shortcuts that are easy to forget, plus every shortcut this repo's own config adds.

When the user asks for documentation of another tool, add a `<tool>/README.md` following the same rules. Rules:
- Short cheat-sheet format: one section per area, a `| Key | Action |` (or `| Command | Action |`) table each. Not a tutorial.
- Document what is actually configured, verified against the installed plugin source or this repo's config — never from memory.
- When a change to a tool's config adds, removes, or changes a shortcut or default, update that tool's `README.md` in the same commit.
- It is documentation only: never deployed by `Sync-DotLink`.

`lib/common.ps1` functions, all used by `main.ps1` and/or per-tool `install.ps1`:
- `Write-Log` — the standard log line (see below).
- `Invoke-Stage` — runs a named scriptblock, logs start/finish/elapsed via `Write-Log`, `-ContinueOnError` swallows a throw into a logged `ERROR` + `$false` return instead of propagating.
- `Get-BootstrapPaths` / `Resolve-ConfiguredPath` — resolve `application.properties` (`Get-AppConfig`/`Get-AppConfigValue` read it; see below).
- `Get-LatestGithubAsset`, `Install-PortableZip`, `Install-PortableTarGz` — GitHub release download helpers.
- `Add-UserPath`, `Set-UserEnvVar` — persist PATH/env vars, branching on `$IsWindows`/`$IsLinux` (registry vs. `~/.profile`/`~/.bashrc`).
- `Test-DotLinkUpToDate`, `Sync-DotLink` — config deployment (see "Deploying dotfiles" below).
- `Invoke-ExternalCommand` — runs a real external program (mise, git, apt-get, ...) with `STARTING`/`FINISHED` log boundaries around its untouched output.

## Bootstrap flow — one ordered tool table in `main.ps1`

1. `prereq.ps1`/`prereq.sh` (prereq.ps1 first unblocks every repo `.ps1`), configure `application.properties` interactively (see below) and install pwsh7. They do **not** hand off: they log "open a NEW terminal and run `pwsh ./main.ps1`" (PATH changes only reach new terminals anyway).
2. `main.ps1` (pwsh7, both OSes). Entry modes: `-All` (everything, non-interactive), `-Tool <names>` (comma/space separated, case-insensitive, unknown name throws listing valid ones; mutually exclusive with `-All`), `-List` (print and exit), no params → numbered menu (`A` all, numbers like `3,5 7`, `Q` quit; invalid input re-prompts; refuses with a message pointing at `-All`/`-Tool` when `[Environment]::UserInteractive` is false or stdin is redirected).
3. **`$Catalog` is the single source of truth**: ordered `New-CatalogEntry` rows (name, folder, description, `-Needs` hard deps, `-Platform`, `-Hard`). Canonical order: `mise`, `git`, `fonts`, `wezterm`, `windows-terminal`, `atac`, `gh`, `python`, `rust`, `zig`, `java`, `fzf`, `zoxide`, `yazi`, `tmux`, `lazygit`, `lazysql`, `neovim`. `Needs` was verified per `install.ps1`: every mise-installed tool needs `mise` (atac, gh, python, rust, zig, java, fzf, zoxide, yazi, tmux, lazygit, lazysql, neovim); `neovim` and `tmux` (clones TPM/plugins) also need `git`; `fonts`, `wezterm`, `windows-terminal`, `git`, `mise` need neither.
4. `Get-InstallPlan` turns the selection into the run list, in canonical order: selected tools plus every dependency not selected **and not already resolvable via `Get-Command`** (so `-Tool lazysql` on a machine with mise runs only lazysql). `-All`/`A` is just "select everything".
5. Execution via `Invoke-Stage` for every step: first always **environment variables** (`$env:DOTFILES`, `DO_NOT_TRACK`; Windows-only `XDG_*`), then each planned tool. Tools marked `-Hard` (`mise`, `git`) run without `-ContinueOnError`, so a failure throws and aborts the run, and the command must resolve on PATH afterwards (else it throws); everything else runs with `-ContinueOnError`. `windows-terminal` no-ops on Linux; `tmux` no-ops on Windows (no native build — WezTerm's own multiplexer covers Windows).
6. Summary: per-stage `OK`/`FAILED` plus total elapsed, from the `$results` collected by each stage.

Adding a tool: add a `New-CatalogEntry` row in install order (after whatever it needs, `-Needs` listing hard deps). Give it `-Hard` only if its failure would make everything after it pointless (like mise/git) — hard tools abort the run.
## Standard log format — every script, no exceptions

```
[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message
```
`Write-Log -Tag "<tag>" -Level "INFO|WARN|ERROR" -Message "..."` in every pwsh7 script (default `-Level INFO`, default `-Tag "common"` — always pass an explicit `-Tag` matching the tool/script, e.g. `"git"`, `"neovim"`, `"bootstrap"`). Millisecond timestamps are load-bearing: they're what let you compute the gap between two log lines after a hang to see exactly where the time went, which is the whole point of this format (there's no other progress/timing UI in this repo). `prereq.ps1` and `prereq.sh` each carry their own tiny duplicate `Write-Log`/`log()` (can't dot-source `lib/common.ps1` — see "pwsh7 boundary" below) using the identical format string. **Any new script or `Write-Host` call added to this repo must go through `Write-Log`, not bare `Write-Host`** — the one exception is `Invoke-ExternalCommand`'s pass-through of a real external program's own stdout/stderr, which must stay completely untouched (no prefix, no timestamp) so its own progress bars/spinners still render.

## pwsh7 boundary: `prereq.ps1`/`prereq.sh` vs. everything else

`prereq.ps1` (Windows, stock PowerShell 5.1) and `prereq.sh` (Linux, bash), both at the repo root, are the only scripts not written against pwsh7 — their entire job is installing pwsh7 itself, which can't be done by a pwsh7 script. They deliberately do **not** dot-source `lib/common.ps1` (it uses `$IsWindows`/`$IsLinux`, which don't exist under Windows PowerShell 5.1) and carry their own small, intentionally duplicated copies of: the standard log function, `application.properties` parsing/resolution plus the whole interactive configuration flow described in the next section (`Resolve-ConfiguredPathWindows`/`Read-ConfigSettings`/`New-ConfigText` in `prereq.ps1`, `resolve_configured_path`/`ask_setting`/`write_config` in `prereq.sh`; the generated file's header/comments are duplicated in both), and portable-zip/tarball download+extract logic. Prompt text (questions, the settings table) is plain `Write-Host`/`printf` to stderr — an inherent exception to the "everything through Write-Log" rule; every message (warnings, rejections, results) still goes through the own `Write-Log`/`log()`. `prereq.ps1` must stay Windows PowerShell 5.1-compatible (no `??`, ternary, multi-arg `Join-Path`; write files with `[System.IO.File]::WriteAllText` + `UTF8Encoding($false)`, since `Set-Content -Encoding UTF8` adds a BOM on 5.1). This is the one deliberate piece of duplication in the repo — everything past pwsh7 installation lives in exactly one place. `main.ps1` itself starts with `#Requires -Version 7.0` plus an explicit version check that throws a clear error if invoked under 5.1 directly, so skipping `prereq.ps1`/`prereq.sh` (or running it with `powershell` instead of `pwsh`) fails fast instead of confusingly.

## `application.properties` / `application.properties.sample`: WINDOWS__ / LINUX__ / GIT__ keys

`application.properties` lives at the repo root, is **per machine and gitignored** (it holds personal data: the git identity); the tracked `application.properties.sample` is the reference documenting BOTH OS blocks, with generic defaults relative to home (`.local/downloads`, `.local/opt`, `.local/backup`), empty `GIT__NAME`/`GIT__EMAIL`, and absolute-path examples commented out. The real file holds **exactly one OS block** (`WINDOWS__*` on Windows, `LINUX__*` on Linux) plus `GIT__*`, generated by prereq with a short header (never copied from the sample). Readers: `Get-AppConfig` (`lib/common.ps1`, pwsh7, repo root = parent of `$PSScriptRoot`; `Get-AppConfigValue -Key`; `Get-BootstrapPaths` is built on it — it still copies the sample if the file is missing, which yields a both-blocks/empty-git file that `Test-AppConfigComplete` then rejects) and the two prereq scripts' own hand-rolled copies (PowerShell 5.1 and bash). Never put machine-specific values in the sample, and never track `application.properties`.

**Interactive configuration (prereq.ps1 / prereq.sh, identical UX).** Interactive = PS 5.1 `[Environment]::UserInteractive -and -not [Console]::IsInputRedirected`, bash `[ -t 0 ]`; test hook `DEVENV_FORCE_INTERACTIVE=1` (both scripts) forces it so answers can be piped — keep it, tests depend on it. Five required keys for the current OS: `<OS>__DOWNLOADS_DIR/INSTALL_DIR/BACKUP_DIR`, `GIT__NAME`, `GIT__EMAIL`; **all must be non-empty** (email must contain `@`). Missing file → ask all five (default in brackets: sample for paths, `git config --global` for git; Enter accepts it, an empty answer with no default re-asks), then generate. Existing file → missing/empty/invalid keys are asked first, then the resolved settings are shown with `Use these settings? [Y/n/e]` (`n` aborts, exit 1, nothing installed/written; `e` re-asks all with current values as defaults). Path validation: relative or absolute-for-this-OS (other OS's shape rejected with a message), then the dir is created and a temp file written/removed to prove it is writable (no admin/sudo); failures re-prompt. **The file is always rebuilt from the known keys** (`New-ConfigText`/`write_config`: header + this OS's block + GIT block), never edited in place, so the result is exactly one OS block; other-OS/unknown keys are announced with a WARN and dropped when saved (interactive; on `Y` too). Non-interactive: no prompts; a missing file is generated with the sample's defaults (git empty), an existing file is left untouched (WARN if it has other-OS/unknown keys), and the script **fails** listing the missing/empty keys — so a first non-interactive run fails by design. Resolution of INSTALL_DIR/DOWNLOADS_DIR happens AFTER the prompts, so pwsh7 is downloaded/installed with the confirmed values. `main.ps1` calls `Test-AppConfigComplete` (`lib/common.ps1`) before doing anything (after `-List`): it throws listing missing/empty keys of the current OS block + `GIT__*` and only WARNs about the other OS's keys. `git/install.ps1`'s empty-value WARN is therefore unreachable via `main.ps1`; keep it as a defensive check. Gotchas found while testing: `tr -d '[:space:]='` also deletes newlines (merged key list) — use `tr -d ' \t\r='`; stdin piping into `powershell.exe` works with `[Console]::In.ReadLine()`, and EOF must throw/exit rather than loop.

**prereq.ps1 also unblocks scripts first:** `Get-ChildItem -Recurse -Filter *.ps1` (excluding `.git`) → `Unblock-File` for each file that has a `Zone.Identifier` stream, logging how many (a repo zip-downloaded from the web would otherwise be refused by the `RemoteSigned` policy prereq sets). No admin needed.

Plain `KEY=value` text (not YAML/PSD1), `#` comments, no quoting — read by those three different runtimes. Keys use a double-underscore section separator: `WINDOWS__DOWNLOADS_DIR`/`WINDOWS__INSTALL_DIR`/`WINDOWS__BACKUP_DIR`, the same three under `LINUX__`, and `GIT__NAME`/`GIT__EMAIL`. Each OS reads only its own section; a missing/empty key for the running OS (or empty `GIT__*`) is an error naming the key. If you add a new key, update the sample and all three parsers.

Each directory value is either relative to `$HOME`/`%USERPROFILE%` (joined at runtime) or an **absolute path** (e.g. `WINDOWS__DOWNLOADS_DIR=D:\tools\download`), resolved by `Resolve-ConfiguredPath` (`lib/common.ps1`) / the prereq scripts' equivalents. An absolute value shaped for the *other* OS than its section (a `/...` path under `WINDOWS__`, a drive letter under `LINUX__`) throws a clear error naming the key, rather than silently mangling the path. **Bash gotcha found and fixed while building this**: an unquoted `\\` in a `case` glob pattern matches two literal backslashes, not one — matching a single-backslash Windows path requires a quoted `'\'` in the pattern (`[A-Za-z]:'\'*`), not `\\`.

**Git identity flow:** `git/gitconfig` has no `[user]` section; it has `[include] path = ~/.gitconfig.local`. `git/install.ps1` (`Set-GitIdentity`, after git is installed and `gitconfig` is synced) reads `GIT__NAME`/`GIT__EMAIL` and writes them to `~/.gitconfig.local` with the installed git (`git config --file`), logging `SET` or `OK` per key and rewriting only on difference. Empty/missing values → a WARN to fill them in and re-run `pwsh ./main.ps1 -Tool git`; empty values are never written and no other key in that file is touched.

**Long paths check (Windows):** right after the environment stage `main.ps1` runs `Test-WindowsLongPaths`, which only *reads* `HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem` `LongPathsEnabled` (no admin needed) and logs OK or a WARN with the exact elevated command. The repo never writes it (admin); git copes through `core.longpaths` in `git/gitconfig`.

`Install-PortableZip`/`Install-PortableTarGz` take `-DownloadsDir`/`-DestDir` derived from this — no script hardcodes `.local/opt/<tool>` or a temp path. Every install script resolves its executable dynamically from inside its own `INSTALL_DIR` subfolder (`Get-ChildItem -Recurse` for the binary name) rather than assuming an exact archive layout.

Two exceptions to `INSTALL_DIR`: mise on Linux is installed by mise's own official installer (`curl https://mise.run | sh`), which picks `~/.local/bin/mise` on its own; and mise's *internal* data (installed toolchains, shims) lives under `~/.local/share/mise/...`, mise's own convention. Because mise's own binary doesn't live at a fixed path (Windows: wherever it lands under `<INSTALL_DIR>/mise`), `main.ps1` verifies `mise` via `Get-Command mise` after `mise/install.ps1` runs, instead of hardcoding a second guess that could drift out of sync.

## Deploying dotfiles: `Sync-DotLink`, copy-based, called per-tool

No central "link" pass. Each tool's `install.ps1` calls `Sync-DotLink -Source <path> -Target "~/..." -BackupDir $paths.BackupDir` directly for whatever config it owns (e.g. `git/install.ps1` → `git/gitconfig` → `~/.gitconfig`; `neovim/install.ps1` → two folders; `wezterm`/`yazi` → their own files). It **copies**, not symlinks — see "No external orchestration tool" above for the admin/cross-drive reasoning that ruled out real links.

For each call: **target missing** → copy, nothing to back up. **Target already matches source** (`Test-DotLinkUpToDate` — file hash, or full recursive per-file hash comparison for a directory link like neovim's `config/lua/config`) → skip entirely, so re-running the bootstrap on an unchanged repo doesn't churn out fresh backups/copies every time. **Target exists and differs** → `Move-Item` to `<BackupDir>/<timestamp>/<relative path under home>` first, then `Copy-Item -Recurse -Force` the source over the now-clear path — this also means editing a tracked file and re-running the bootstrap backs up the previously-deployed version before replacing it, so nothing is ever silently overwritten.

**Cost of copying vs. symlinking, worth remembering when debugging "why didn't my edit show up":** no live sync. A copy is a snapshot from whenever `Sync-DotLink` last ran for it — editing a tracked file in this repo needs another `install.ps1` run (or a manual `Sync-DotLink` call) to reach the deployed path.

## LazyVim: clone once, `git pull` on every re-run — keep `.git`

`neovim/install.ps1` clones [LazyVim/starter](https://github.com/LazyVim/starter) into `~/.config/nvim` and **keeps `.git`** (an earlier version of this repo deleted it right after cloning specifically to detach from upstream, which meant it could only ever be cloned once — the current version deliberately reverses that so it can be kept in sync). Logic: `.git` present → `git -C <path> pull --ff-only`; `.git` absent but the directory exists (leftover from the old delete-`.git` behavior) → remove and re-clone fresh (self-healing migration); neither → clone fresh. `Sync-DotLink` for this repo's own `config/lua/config`/`lua/plugins` overrides always runs *after* the clone/pull, never before, so they land on top of whatever LazyVim's starter currently looks like.

Hidden files (`neovim/config/lua/plugins/snacks.lua`): the snacks explorer and the `files`/`grep` pickers show dotfiles by default (`hidden = true`); gitignored files stay hidden (`ignored` untouched) so `node_modules`/`target` don't flood the tree — toggle with `H`/`I` in the explorer, `<a-h>`/`<a-i>` in pickers.

Markdown (`neovim/config/lua/plugins/markdown.lua`): markdownlint-cli2 *diagnostics* are off by default and toggled with `<leader>uM` (`vim.g.markdownlint`, read by a LazyVim-specific nvim-lint `condition`); *formatting* (`markdownlint-cli2 --fix` through conform) always runs. Both use the deployed `.markdownlint-cli2.yaml` via `--config`. The conform `condition` override is load-bearing: LazyVim's markdown extra only runs that formatter when markdownlint diagnostics already exist, so without it, turning the linter off would silently turn formatting off too.

## Keybindings: one layered scheme across Windows Terminal, WezTerm and tmux

Same letters everywhere, different modifier per layer: the terminal layer (`windows-terminal/install.ps1`, `wezterm/wezterm.lua`) uses `Ctrl+Shift+<letter>`; tmux (`tmux/tmux.conf`) uses `Alt+Shift+<letter>` with `bind -n` (no prefix) — never plain `Alt+<letter>`, which LazyVim/snacks use (`Alt+J/K` move line, `Alt+N/P` references, `Alt+H/P/W/D` in pickers) while none of them use `Alt+Shift+<letter>`. Letters only, never symbols. **No `Ctrl+Alt+<key>` bindings** in either terminal: the user types on the US-International layout, Windows reports `AltGr` as `Ctrl+Alt`, and `AltGr+P`/digits/comma/`Shift+'` type `ö ¡ ² ³ ¤ € ¼ ½ ¾ ‘ ç ¨` — Windows Terminal unbinds its own `Ctrl+Alt+1…9`/`Ctrl+Alt+,` defaults and WezTerm disables its `Ctrl+Alt+"` splits for this reason (check new keys with `ToUnicodeEx` against layout `00020409`). Actions: `D`/`S` split right/down, `H`/`L` previous/next pane in order (not left/right: Windows Terminal passes a directional move with no pane on that side through to the shell, which typed the letter), `J`/`K` pane below/above, `Z` zoom, `W` close pane, `T` new tab/window, `P` command palette, `O` profile menu/launcher (terminals only); resize is `Ctrl+Shift+arrows` / `Alt+Shift+arrows`; next/previous tab is `N`/`B` in both layers (`P` is taken by the palette; tmux can't use Tab because Windows owns `Alt+Tab`), with `Ctrl+Tab`/`Ctrl+Shift+Tab` kept as extras in the terminals. Change a binding in all three places (plus their READMEs) or not at all.

- Windows Terminal unbinds its Alt-based defaults (`"id": "unbound"` in `keybindings`) so tmux's `Alt+Shift` layer reaches tmux, including over SSH. The script owns a fixed set of keys: it drops every existing binding for them and re-adds its own, so re-runs never duplicate entries and the rest of the user's bindings are kept.
- tmux's palette is `sainnhe/tmux-fzf` under TPM; `tmux/install.ps1` clones both into `~/.config/tmux/plugins` (clone-or-pull, no interactive `prefix + I`); `fzf` comes from its own `fzf` stage, which runs before `tmux`. `tmux.conf` falls back to `command-prompt` when fzf or the plugin is missing.

## WezTerm is pinned to nightly — the one tool-specific exception

Every other portable tool in this repo installs the latest stable release. `wezterm/install.ps1` deliberately always installs the **nightly** build instead, on both OSes — scoped to wezterm only.

Two `lib/common.ps1` helpers have optional params for exactly this, unused by every other call site (`git`, `mise`):
- `Get-LatestGithubAsset -Tag "nightly"` fetches `/releases/tags/nightly` instead of `/releases/latest` — required because WezTerm's nightly is marked `"prerelease": true`, which `/releases/latest` always excludes.
- `Install-PortableZip -Force` always re-downloads even if a same-named file is cached — required because WezTerm's nightly assets keep the same filename forever while the contents change on every build.

`wezterm/install.ps1` also never short-circuits on "already installed" — it always re-checks/re-downloads/re-extracts. It ends with `Assert-WeztermNightly`, which **fails the stage** unless (1) the extracted binary reports the nightly version embedded in the zip's inner folder name (Linux: whatever the downloaded AppImage reports) and (2) a **new** shell resolves `wezterm` to that binary — `Resolve-CommandOnNewShell` (`lib/common.ps1`) walks machine PATH then user PATH from the registry, not this process's `$env:Path`. This exists because a 2024 stable in the old `~/.local/opt/wezterm` sat earlier on PATH and silently won while every run "succeeded"; the script now also deletes that legacy folder and its PATH entries when `INSTALL_DIR` points elsewhere. A machine-PATH copy can't be fixed without admin — the error names it. On Linux there's no apt-repo branch at all (even with sudo) — WezTerm's apt repo only ships stable builds — so it's always the nightly AppImage (pinned to `Ubuntu20.04` for broad forward-compatibility).

## Core invariant: no hardcoded paths, no admin/sudo

Every install path in this repo is derived from `$env:USERPROFILE`/`$HOME`, never a hardcoded drive letter or absolute path, so it behaves the same whether Windows puts user profiles on `C:` or `D:`:
- Portable tool downloads/installs: `DOWNLOADS_DIR`/`INSTALL_DIR` from the current OS section of `application.properties` — defaults to `~/.local/downloads` and `~/.local/opt/<tool>`
- mise's own data: `~/.local/share/mise`, `~/.local/bin` (Linux mise binary only) — mise's own convention, not ours
- Config files: `~/.config/<tool>/...` on both OSes

PATH changes on Windows go to the **user** registry hive (`HKCU\Environment`) only, never machine-wide PATH. Any new install script must preserve this — no admin/sudo dependency anywhere it's technically avoidable.

`git` and `wezterm` are fetched directly from GitHub Releases as portable zips/AppImage/self-extracting archives (verified against `github.com/jdx/mise/registry/*.toml` to confirm they aren't in mise's registry) rather than via mise, with `$IsWindows`/`$IsLinux` branches inside a single `install.ps1` (`git` has an apt branch on Linux; `wezterm` does not — see above). `python`/`rust`/`zig` install via a plain `Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "<tool>")` one-liner install.ps1 — genuinely OS-agnostic, nothing else to do. `neovim` and `yazi` both need more than the mise install itself: `neovim` clones/updates LazyVim (see above), `yazi` adds the `y` shell wrapper. `tmux` is a mise install plus a `Sync-DotLink` of its config, but **Linux only** — it `return`s early on Windows (no native tmux build; WezTerm's built-in multiplexer covers Windows). Its install.ps1 also moves any pre-existing `~/.tmux.conf` into `BackupDir`, since tmux 3.1+ reads `~/.config/tmux/tmux.conf` in preference and a leftover would just be dead config. `java` needs multiple JDK versions side-by-side (see below).

`fonts` installs JetBrainsMono Nerd Font per-user (Windows: `%LOCALAPPDATA%\Microsoft\Windows\Fonts` + `HKCU\...\Fonts` registration; Linux: `~/.local/share/fonts` + `fc-cache`) and runs before `wezterm`/`windows-terminal`, which select it by family name (`JetBrainsMono Nerd Font`). Without it LazyVim's icons render as boxes/garbage — the font is drawn by the terminal on the *Windows* side even when nvim runs on Linux over SSH/WSL, so a Linux-only bootstrap doesn't fix a Windows Terminal window. `windows-terminal/install.ps1` sets it in `profiles.defaults.font.face` (every profile, incl. WSL/SSH ones) only when the .ttf is actually on disk, since WT errors on a missing face.

### Java: multiple JDKs side-by-side

`java/install.ps1` installs Eclipse Temurin 8, 11, 17, 21, and 25 via `mise install java@temurin-<N>`, then runs `mise use --global java@temurin-25` last so 25 is what `java`/`javac` resolve to with no extra config. The other four stay installed on disk under mise's install dir. `temurin-<N>` is a prefix resolved against the **remote** list, so every new patch release gets installed next to the old ones (it's only a no-op when the newest patch is already there). The script then keeps the **two newest patches per major** (current + previous as a fallback) and `mise uninstall`s the rest, sorting digit groups numerically. **Never use `mise prune java`** for this: only temurin-25 is referenced in the global config, so prune would delete 8/11/17/21 entirely.

Certificates: every `.crt`/`.cer`/`.pem`/`.der` in `~/.config/java/certs` (per-machine, deliberately outside the repo; created empty on first run) is imported into the `cacerts` of **every** installed JDK with that JDK's own `keytool` (`lib/security/cacerts`, or `jre/lib/security/cacerts` on JDK 8 — always `-keystore <path>`, since JDK 8's keytool lacks `-cacerts`). Aliases are `devenv-<file name>` (`-<n>` per cert in a multi-cert PEM), and only `devenv-*` aliases are ever touched: added if missing, replaced if the SHA-256 differs, deleted when the file is removed, skipped when unchanged. `keytool -list` runs with `-J-Duser.language=en` because keytool localizes "Alias name:". Verified with a self-signed cert trusted by the default `TrustManager` on all five JVMs. Temurin specifically, not mise's generic `openjdk-<N>` shorthand — confirmed via `mise ls-remote java`/`mise latest java@temurin-<N>` that all five short-form version strings resolve to a real patch release before switching to this. If the set of versions or the default ever changes, edit the `$versions`/`$default` variables at the top of the script.

`neovim/config/lua/plugins/java.lua` mirrors this on the editor side and must be kept in sync with `java/install.ps1`: it registers all five JDKs as jdtls runtimes (resolved with `mise where`, never hardcoded), runs jdtls itself on Temurin 25 with a bounded heap (`JDTLS_XMX` env var, default `1G`), and hashes the root path into the jdtls workspace name. Debugging and the Java test runner need the `dap.core` extra imported in `config/lazy.lua` — LazyVim's java extra only wires them up when `nvim-dap` is present. Lombok (javaagent) and annotation processors like MapStruct (jdtls's bundled m2e-apt, driven by the pom's `<annotationProcessorPaths>`) need no extra config — verified against a Lombok + MapStruct fixture project.

Opening a folder that contains a `pom.xml` (`nvim .`, `nvim <dir>`, or a later global `:cd`) imports the Maven project immediately, without waiting for a `.java` buffer: `config/autocmds.lua` loads the project's first `.java` file (standard layout first, skipping `target`/`build`/dot-dirs) into a hidden, unlisted buffer, which fires the java extra's own `FileType` attach — so there's still exactly one jdtls config, the extra's plus `plugins/java.lua`. Don't replace this with a direct `require("jdtls").start_or_attach()` call; that would need a second copy of the extra's config.

Inside a pom (`pom.xml`, or a downloaded `*.pom`, which `config/maven.lua` registers as `xml`), buffer-local `gd`/`gf` jump to: the `<module>` under the cursor's pom.xml; the `<parent>` pom (`relativePath`, default `../pom.xml`); the pom of the enclosing `<dependency>`/`<plugin>`/`<extension>` — the reactor module's own pom.xml if it's part of the build, else `~/.m2/repository/.../<a>-<v>.pom` (versions resolved from `<properties>` up the parent chain; unresolvable/BOM-managed versions offer every downloaded version via `vim.ui.select`). It's plain text matching — no XML language server is installed — and falls back to normal `gd`/`gf` (or LSP definition, if one is ever attached) when the cursor isn't on one of those elements.

## Every network call has a timeout — this is load-bearing

Every `Invoke-WebRequest`/`Invoke-RestMethod` call passes an explicit `-TimeoutSec`. The one place a native subprocess could hang forever — Git for Windows' self-extracting `.7z.exe` — is guarded with `Start-Process -PassThru` + `$proc.WaitForExit(<ms>)`, force-killed via `Stop-Process` if it doesn't finish in time. This exists because the bootstrap used to hang indefinitely on a stalled connection (offline, corporate proxy, firewall) with zero error output. **Any new download added to this repo must follow the same pattern.**

## Adding a new tool

1. Create `<tool>/install.ps1`: install the binary via a mise one-liner (`mise use --global <tool>` if it has a registry short name; `mise use --global github:<owner>/<repo>` also works for a tool that isn't registry-listed but ships prebuilt GitHub release binaries mise's generic `github:` backend can auto-detect — see `atac/install.ps1`; prefer `aqua:<owner>/<repo>` over `github:` when `mise latest aqua:<owner>/<repo>` resolves, because the aqua package maps the exact asset per OS and verifies its checksum — see `lazysql/install.ps1`), otherwise a portable download with `$IsWindows`/`$IsLinux` branches only where the OSes genuinely differ (see `git`/`wezterm`, needed because neither ships assets mise's backend can pick automatically). Then `Sync-DotLink` any config files it owns.
2. Turn off its telemetry and built-in update checks (this repo owns every tool's version), verified against the tool's source/docs **at the installed version** — `main` can document a setting the installed release doesn't have yet (happened with mise's `disable_update_warning`). Prefer an env var set in its own `install.ps1` via `Set-UserEnvVar`; otherwise a deployed config file. Add a row to README.md's "Telemetry and update checks are off" table.
3. Add it to the `$Catalog` table in `main.ps1`, in install order, with `-Needs` for its hard dependencies (see "Bootstrap flow"); `-Hard` only if something later genuinely can't work without it — like `mise`/`git`.
4. If cloning a config repo (LazyVim pattern): clone/update first, `Sync-DotLink` your own overrides after, same order every time.

## Gotchas

- **Never commit a tracked `mise/config.toml` at the repo root.** `mise` recognizes `mise/config.toml` (relative to cwd) as one of its own local-project config file names, so a repo-tracked one makes every `mise` invocation from inside this repo prompt to "trust" and load it as a project config. Tool versions are pinned instead by each tool's `install.ps1` running `mise use --global <tool>`, which writes straight to mise's real global config (`~/.config/mise/config.toml`).
- `git/gitconfig` ships without `user.name`/`user.email`: the identity is per machine and lives in `GIT__NAME`/`GIT__EMAIL` of `application.properties`; `git/install.ps1` writes it to `~/.gitconfig.local`, which the tracked config includes. Never put it back in the tracked file. Editing `application.properties` alone changes nothing until you re-run `pwsh ./main.ps1 -Tool git`.
- `gh/install.ps1` only installs the binary — `gh auth login` (interactive browser/device-code flow) and, if needed, `gh auth setup-git` (wires `gh` in as git's credential helper so HTTPS `push`/`pull` authenticate through it) are manual per-machine steps, same spirit as `user.name`/`user.email` above — see README.md's "Configuring GitHub CLI" section.
- **yazi on Windows reads `%APPDATA%\yazi\config`, not `~/.config/yazi`**, unless `YAZI_CONFIG_HOME` is set (confirmed with `yazi --debug`, "Config" section). `yazi/install.ps1` sets `YAZI_CONFIG_HOME=~/.config/yazi` (Windows only — Linux already defaults there) and moves any leftover `%APPDATA%\yazi\config` into `BackupDir`. Before this, every file it deployed was silently ignored on Windows. `yazi/init.lua` enables the built-in zoxide plugin's `update_db`, and `zoxide`/`fzf` have their own stages (`zoxide/`, `fzf/`) that run before `yazi`, so `g z`/`Z` jumps work on both OSes. Install them only through mise: a second copy (e.g. winget) just shadows or duplicates the mise shim on PATH.
- `mise/install.ps1` shells out to `bash -c "curl ... | sh"` on Linux for mise's own official installer — this is the one intentional exception to "everything is pwsh", since it's the vendor-documented install method, not custom logic worth reimplementing.
- There is no `dot.yaml`, no `config.yaml`, no `depends:` resolution — if you find yourself wanting to declare a dependency between tools, express it as `-Needs` plus ordering in `main.ps1`'s `$Catalog` instead (see "Bootstrap flow" above).
- **Never build a filesystem path with string interpolation and a literal `/` or `\`.** Always use `Join-Path` (it takes more than two segments via `-AdditionalChildPath`, e.g. `Join-Path $paths.InstallDir "git" "cmd" "git.exe"`). Every path-bearing variable in this repo (`$PSScriptRoot`, `$HomeDir`, anything from `Get-BootstrapPaths`) already carries the current OS's separator, so splicing in `"$dir/child"` produces a mixed `D:\tools\apps/wezterm`-style path on Windows — this exact bug shipped in `common.ps1`/every `install.ps1`'s dot-source line and was only caught by reading raw log output. The one place a literal `"~/relative/path"` string with forward slashes is still correct as a *call-site* convention is `Sync-DotLink -Target` — `Sync-DotLink` itself normalizes it via `Join-Path` before touching disk, so don't "fix" call sites that pass `"~/..."` into it.
