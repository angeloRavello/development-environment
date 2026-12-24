# development-environment

**English** · [Español](README.es.md)

Dotfiles + bootstrap repo. Two steps set up a brand new Windows 11 or
Ubuntu/Linux machine with the tools below (all of them, or just the ones
you pick) - no administrator/root account
required anywhere it's technically possible to avoid one.

**Pure PowerShell, no external orchestration tool.** Every script in this
repo (past the very first prerequisite step) is PowerShell 7 (`pwsh`), and
runs unmodified on both Windows and Linux. `main.ps1` *is*
the orchestrator - it calls each tool's own `install.ps1` directly, in a
fixed, explicit order, with no external dependency-resolution tool
involved. (This repo used to use [rotz](https://volllly.github.io/rotz)
for that; it was removed - see "Why no external tool" below.)

## What gets installed

| Tool                    | How                                                                                                                                                                                                                                                                                                                                                                                                                    | Windows                                                        | Linux                                           |
| ----------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------- | ----------------------------------------------- |
| `git`                   | portable download, no admin                                                                                                                                                                                                                                                                                                                                                                                            | `PortableGit-*-64-bit.7z.exe` from git-for-windows             | `apt` (sudo) or manual if no sudo               |
| `mise`                  | portable zip / official installer                                                                                                                                                                                                                                                                                                                                                                                      | `mise-*-windows-x64.zip`                                       | `curl https://mise.run \| sh`                   |
| `fonts`                 | JetBrainsMono Nerd Font from `ryanoasis/nerd-fonts` releases, **per-user** (no admin) - needed for Neovim/LazyVim icons; set as the default font in Windows Terminal and WezTerm                                                                                                                                                                                                                                       | `%LOCALAPPDATA%\Microsoft\Windows\Fonts` + `HKCU` registration | `~/.local/share/fonts` + `fc-cache`             |
| `wezterm`               | portable download, **always nightly** (see below); removed instead when `CORPORATE__RESTRICTED=true`                                                                                                                                                                                                                                                                                                                   | `WezTerm-windows-nightly.zip`                                  | portable `.AppImage`, nightly (no apt, no sudo) |
| `atac`                  | `mise use --global github:Julien-cpsn/ATAC` (mise's generic GitHub-release backend, no registry entry needed)                                                                                                                                                                                                                                                                                                          | via mise                                                       | via mise                                        |
| `gh` (GitHub CLI)       | `mise use --global github:cli/cli` (same generic backend, no registry entry needed)                                                                                                                                                                                                                                                                                                                                    | via mise                                                       | via mise                                        |
| `python`, `rust`, `zig` | `mise use --global <tool>`                                                                                                                                                                                                                                                                                                                                                                                             | via mise                                                       | via mise                                        |
| `java`                  | `mise install` the Eclipse Temurin majors listed in `JAVA__VERSIONS` (default 8, 11, 17, 21, 25) side-by-side, or `mise link` a JDK you already have (`JAVA__LOCAL_PATHS`); `JAVA__DEFAULT` set as `mise use --global` default and as the `JAVA_HOME` user variable; keeps 2 patches per major; uninstalls dropped/superseded JDKs; imports `~/.config/java/certs` into every JDK - [`java/README.md`](java/README.md) | via mise                                                       | via mise                                        |
| `maven`                 | `mise use --global maven@latest` (keeps only the newest), or `mise link` an existing Maven (`MAVEN__LOCAL_PATH`) - [`maven/README.md`](maven/README.md)                                                                                                                                                                                                                                                                | via mise                                                       | via mise                                        |
| `fzf`                   | `mise use --global fzf` (fuzzy finder; used by yazi's `g z` and tmux's palette) - [`fzf/README.md`](fzf/README.md)                                                                                                                                                                                                                                                                                                     | via mise                                                       | via mise                                        |
| `zoxide`                | `mise use --global zoxide` (recent-directory jumps: yazi, and `z`/`zi` through nav on Windows) - [`zoxide/README.md`](zoxide/README.md)                                                                                                                                                                                                                                                                                | via mise                                                       | via mise                                        |
| `yazi`                  | `mise use --global yazi` + config + `y` shell wrapper (see below)                                                                                                                                                                                                                                                                                                                                                      | via mise                                                       | via mise                                        |
| `nav`                   | Folder navigator `t` (fzf: subfolders + recent folders), `z`/`zi`, recent-folders history, cmd aliases and prompt, `pw5`/`pw7`; scripts to `~/.local/bin` + a `$PROFILE` block - [`nav/README.md`](nav/README.md)                                                                                                                                                                                                      | copied scripts                                                 | n/a (no-op)                                     |
| `lazygit`               | `mise use --global lazygit` (used by LazyVim's `<leader>gg`)                                                                                                                                                                                                                                                                                                                                                           | via mise                                                       | via mise                                        |
| `lazysql`               | `mise use --global aqua:jorgerojas26/lazysql` (terminal SQL client) - [`lazysql/README.md`](lazysql/README.md)                                                                                                                                                                                                                                                                                                         | via mise                                                       | via mise                                        |
| `tmux`                  | `mise use --global tmux` (registry: `aqua:tmux/tmux-builds`) + config. **Linux only** - no native Windows build; WezTerm's own multiplexer covers that                                                                                                                                                                                                                                                                 | n/a (no-op)                                                    | via mise                                        |
| `tree-sitter`           | `mise use --global tree-sitter` (registry: `aqua:tree-sitter/tree-sitter`); nvim-treesitter builds parsers with it - [`tree-sitter/README.md`](tree-sitter/README.md)                                                                                                                                                                                                                                                  | via mise                                                       | via mise                                        |
| `node`                  | `mise use --global node@lts` (Mason installs `markdownlint-cli2`, `pyright`, `markdown-toc` with npm)                                                                                                                                                                                                                                                                                                                  | via mise                                                       | via mise                                        |
| `ripgrep`               | `mise use --global ripgrep` (`rg`, Neovim's grep pickers and grug-far)                                                                                                                                                                                                                                                                                                                                                 | via mise                                                       | via mise                                        |
| `fd`                    | `mise use --global fd` (Neovim's file pickers)                                                                                                                                                                                                                                                                                                                                                                         | via mise                                                       | via mise                                        |
| `rumdl`                 | `mise use --global rumdl` (aligns markdown tables: `<leader>cT` in Neovim, `rumdl fmt` in this repo)                                                                                                                                                                                                                                                                                                                   | via mise                                                       | via mise                                        |
| `neovim` + `LazyVim`    | `mise use --global neovim` + clone/update [LazyVim/starter](https://github.com/LazyVim/starter) (see below)                                                                                                                                                                                                                                                                                                            | via mise                                                       | via mise                                        |
| `azure-cli` (optional)  | `mise use --global azure-cli` (portable release, bundled Python) - login/proxy/certificate guide in [`azure-cli/README.md`](azure-cli/README.md)                                                                                                                                                                                                                                                                       | via mise                                                       | via mise                                        |
| `kubectl` (optional)    | `mise use --global kubectl` + `azure-kubelogin` (AKS Entra ID login) - [`kubectl/README.md`](kubectl/README.md)                                                                                                                                                                                                                                                                                                        | via mise                                                       | via mise                                        |
| `rscode` (optional)     | `mise use --global github:rokartur/rscode` (VS Code ported to Rust/GPUI; update/reinstall/remove in [`rscode/README.md`](rscode/README.md))                                                                                                                                                                                                                                                                            | via mise                                                       | via mise                                        |
| `vscode` (optional)     | Installed only if missing (Windows per-user setup, Linux `.tar.gz`) + profiles `Lite` / `NoAI-NoGit` + Workspace Trust off - [`vscode/README.md`](vscode/README.md)                                                                                                                                                                                                                                                    | `%LOCALAPPDATA%\Programs\Microsoft VS Code`                    | `INSTALL_DIR/vscode`                            |
| `toolbox` (optional)    | JetBrains Toolbox App, Windows only, installed only if missing (SHA-256-checked per-user setup) + anonymous statistics off - [`toolbox/README.md`](toolbox/README.md)                                                                                                                                                                                                                                                  | `%LOCALAPPDATA%\JetBrains\Toolbox`                             | -                                               |

**Optional tools** (`azure-cli`, `kubectl`, `rscode`, `vscode`, and on Windows `toolbox` / `windows-optimize` /
`edge-tabs`, see [`windows/README.md`](windows/README.md)) are not part of `-All` nor of
the menu's `A`. The menu lists them under a separate "Other installs"
heading (pick them by number), and `-Tool azure-cli,kubectl` installs them
directly. `-List` shows them separately too.

`git` and `wezterm` are **not** in mise's tool registry (verified against
`github.com/jdx/mise/registry/*.toml`), so those two are fetched directly
from their GitHub Releases as portable zips/AppImage/self-extracting
archives instead - no winget/scoop/apt dependency, no admin.

PowerShell 7 itself is installed by the prerequisite step below, before
anything else in this table.

## Bootstrapping a new machine

Two steps: **(1) prereq** installs PowerShell 7, **(2) `main.ps1`** installs
the tools you choose.

```powershell
# Windows 11, from a normal (non-admin) PowerShell prompt
git clone <this-repo-url> $env:USERPROFILE\development-environment  # or copy the folder over
cd $env:USERPROFILE\development-environment
powershell -ExecutionPolicy Bypass -File .\prereq.ps1
```

```bash
# Ubuntu/Linux
git clone <this-repo-url> ~/development-environment  # or copy the folder over
cd ~/development-environment
bash prereq.sh
```

`prereq.ps1` first removes the "downloaded from the internet" mark
(`Zone.Identifier`, Mark of the Web) from every `.ps1` in the repo - a repo
copied as a zip would otherwise be refused by the `RemoteSigned` policy it
sets - and logs how many files it unblocked. It then asks for your
configuration (see below). If a script is ever refused anyway, run it with
the policy bypassed: `pwsh -ExecutionPolicy Bypass -File .\main.ps1`.

If Windows still refuses a script as "not digitally signed" (for example
because the repo was copied as a zip and you run a script before
`prereq.ps1`), unblock every file in the repo by hand - no admin needed;
replace the path with wherever your copy lives:

```powershell
Get-ChildItem -Path "$env:USERPROFILE\development-environment" -Recurse -File |
    Unblock-File
```

Then open a **new terminal** (so the updated PATH is picked up) and, from
the repo root:

```
pwsh ./main.ps1                  # interactive menu: pick tools by number
pwsh ./main.ps1 -All             # everything, non-interactive
pwsh ./main.ps1 -Tool lazysql    # one tool (dependencies are added if missing)
pwsh ./main.ps1 -Tool neovim,fonts   # several tools (comma-separated)
pwsh ./main.ps1 -List            # print the tools and exit
pwsh ./main.ps1 -Tool azure-cli,kubectl   # optional tools: only installed this way
```

The menu lists every tool with a number; type `A` for all, numbers
separated by commas/spaces (e.g. `3,5 7`) for specific tools, or `Q` to
quit. Invalid input just asks again. With no terminal attached (CI, piped
input) the menu refuses to run and tells you to use `-All` or `-Tool`.

Since git itself might not exist yet on a fresh machine, you can also just
copy this folder onto the new machine (USB drive, `scp`, cloud sync, etc.)
and run the prerequisite script from there - `main.ps1` installs git for
you (see "What actually runs" below).

### `application.properties`: per-machine configuration

Where downloads/installs/backups land, and your git identity, are
configured in `application.properties` at the repo root. It is **per
machine and gitignored** (it holds personal data); the tracked
`application.properties.sample` holds safe defaults relative to your home
folder and documents both OS blocks as a reference. **`prereq.ps1` /
`prereq.sh` configure it interactively**, and the file they write holds
only YOUR OS block (`WINDOWS__*` on Windows, `LINUX__*` on Linux) plus
`GIT__*` and `JAVA__*`, with a short header:

- **File missing:** they ask, for this OS, `DOWNLOADS_DIR`, `INSTALL_DIR`,
  `BACKUP_DIR`, then `GIT__NAME`, `GIT__EMAIL` and `GIT__SSL_VERIFY`, then `JAVA__VERSIONS`/
  `JAVA__DEFAULT`. The default is shown in brackets (the sample's value for
  paths and Java; `git config --global` for the git identity when git exists)
  and Enter accepts it.
- **File present:** any missing/empty/invalid required key is asked first;
  then the resolved absolute paths and git identity are printed with
  `Use these settings? [Y/n/e]` - `Y`/Enter continues, `n` aborts cleanly
  (nothing installed, file untouched), `e` re-asks every value with the
  current ones as defaults. Whenever the file is saved it is rebuilt from the
  known keys, so the other OS's block (and any unknown key) is removed - the
  scripts say so before doing it.
- **Every value is required.** Paths must be non-empty; a path is either
  relative to home or absolute *for this OS* (the other OS's shape is
  rejected and re-asked), and must be creatable and writable (no admin/sudo;
  it is created and a temp file written/removed to prove it). `GIT__NAME`
  cannot be empty and `GIT__EMAIL` must contain `@`. `GIT__SSL_VERIFY` must be
  `true` or `false` (any case, stored lowercase; default `true`, and answering
  `false` prints a man-in-the-middle warning). `JAVA__VERSIONS` is a
  comma-separated list of positive integers (spaces tolerated, duplicates
  dropped) and `JAVA__DEFAULT` must be one of them; invalid answers are re-asked.
- **Non-interactive** (no terminal, piped input, CI): no questions. A missing
  file is generated with the sample's defaults, and the script **fails**
  listing the keys still empty - the git identity is empty in the sample, so
  a first non-interactive run fails by design; fill in
  `application.properties` and re-run. An existing file is left untouched
  (with a warning if it still has the other OS's keys).
- `main.ps1` refuses to run until this OS's block, `GIT__*` and `JAVA__*` are complete
  (so a hand-edited file can't skip the checks); other-OS keys only produce a
  warning there.

See "Where downloads and installs land" below.

Every line printed follows the same format:
```
[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message
```
The millisecond timestamp is the point: if a run ever hangs or fails, look
at the last line printed and the gap since the one before it - that tells
you exactly which stage was running and how long it had already been
running for. See "Standard log format" below for the full story, including
`Invoke-Stage`, which is what actually produces the per-stage
start/finish/elapsed lines.

### What actually runs, in order

1. **`prereq.ps1`** (Windows, under the stock PowerShell 5.1 that ships
   with Windows - nothing else is guaranteed to exist yet) or
   **`prereq.sh`** (Linux, under plain bash). Its only job: install
   PowerShell 7 (`pwsh`) portably, no admin/sudo, if it isn't already on
   PATH, unblock the repo's `.ps1` files (Windows) and ask for / confirm
   `application.properties` (see above). It does not
   install any tool and does not hand off - you open a new terminal and run
   `main.ps1`. This is the *one* deliberately duplicated piece of logic in
   the repo - see "Why PowerShell 7 for everything" below for why.
2. **`main.ps1`**, the *only* script from this point on, on both OSes. The
   tools live in one ordered table at its top; whatever you select runs in
   this canonical order:
   1. Environment variables (always first): `$env:DOTFILES` (persisted)
      and, on Windows only, `XDG_CONFIG_HOME`/`XDG_DATA_HOME`/
      `XDG_CACHE_HOME`/`XDG_STATE_HOME` so tools resolve config from
      `~/.config/<tool>` the same way they do by default on Linux. Also on
      Windows: `ssl-revoke-best-effort` in `%USERPROFILE%\.curlrc`, so
      Windows' `curl.exe` does not fail with `CRYPT_E_NO_REVOCATION_CHECK`
      behind a proxy or SSL inspection (the same fix git gets with
      `http.schannelCheckRevoke`). An existing `.curlrc` is kept; only that
      line is added.
   2. **mise** - a *hard* dependency: atac/gh/python/rust/zig/java/maven/
      fzf/zoxide/yazi/nav/tmux/lazygit/lazysql/tree-sitter/rumdl/neovim all need it. If this stage
      fails, the whole run aborts immediately instead of limping through
      stages that can't possibly work without it.
   3. **git** - also hard: neovim (and tmux's plugins) need `git` on PATH
      to clone/update.
   4. **fonts, wezterm, windows-terminal, atac, gh, python, rust, zig, java,
      maven, fzf, zoxide, yazi, nav, tmux, lazygit, lazysql, tree-sitter, node, ripgrep, fd, rumdl, neovim**, in that order -
      *soft* stages: a failure here is logged and the run keeps going,
      since none of these block each other. `windows-terminal` and `nav` no-op on
      Linux and `tmux` no-ops on Windows (no native build - WezTerm's own
      multiplexer covers it there). `neovim` is last because it needs both
      hard tools above.
   5. A final summary: every stage name with `OK`/`FAILED`, and the total
      elapsed time.

   With `-All` (or `A` in the menu) every tool runs. With a selection, only
   the selected tools run - plus **mise and/or git first, as hard stages,
   when the selection needs them and they aren't already on PATH**
   (`-Tool lazysql` on a machine that already has mise installs only
   lazysql; on a bare machine it installs mise, then lazysql). Selecting
   `mise` or `git` yourself always runs them.

Open a **new terminal** afterwards so PATH/env var changes take effect.
## Why no external orchestration tool

This repo used to run every tool's install command through
[rotz](https://volllly.github.io/rotz), a dotfile manager, with each tool
folder carrying a `dot.yaml` describing its `installs:`/`links:`/`depends:`.
It was removed:

- **`rotz link` couldn't reliably deploy config files here.** Confirmed by
  reading rotz's own source (`src/config.rs`, `src/commands/link.rs`):
  its only two link modes are `Symbolic` (needs Windows Developer Mode,
  which itself needs an admin session to turn on - reproduced the actual
  failure: `rotz link` erroring "A required privilege is not held by the
  client (os error 1314)") and `Hard` (hard links for files fail outright
  the moment the dotfiles repo and `$HOME` are on different drives, e.g.
  `D:\...\development-environment` vs `C:\Users\...` - an ordinary setup,
  not an edge case). Neither is guaranteed available, so dotfiles are now
  deployed by **copying** instead - see "Deploying dotfiles" below.
- Once `link` needed replacing, `install` was the only thing left rotz was
  doing, and that's just "run a command per tool, in dependency order" -
  easy enough to do directly in `main.ps1` with an explicit, hardcoded
  order (see "What actually runs" above) instead of a generic
  `depends:`-driven resolver. One less moving part, one less thing to
  install before the actual tools can start installing.

## Why PowerShell 7 for everything

This repo used to carry an `install.ps1` **and** an `install.sh` per tool.
That meant every fix had to be written twice, in two different shell
dialects with different error-handling and quoting rules - easy for the
two to quietly drift out of sync (which is exactly what happened and part
of why this repo keeps getting simplified).

PowerShell 7 (`pwsh`) runs natively on Linux as well as Windows, and this
repo already installs it as one of its own tools. So instead of
introducing a brand new language (e.g. Python) to unify things, every
`install.ps1` in this repo is a single pwsh7 script with `$IsWindows`/
`$IsLinux` branches only where the underlying OS genuinely differs (the
Windows registry vs. `~/.profile` for persisting PATH/env vars, `apt` vs.
a portable zip for a given tool, etc.) - one file, one place to fix
things, instead of two.

The only place this doesn't fully apply is the prerequisite step
(`prereq.ps1` / `prereq.sh`): pwsh7 itself has to be installed by
*something*, and that something can't be a pwsh7 script, so it's a small,
intentionally duplicated, self-contained "download and extract pwsh7"
block (with its own tiny copy of the standard log function) in native
PowerShell 5.1 (Windows) and bash (Linux). Everything past that point
lives in exactly one place.

## Standard log format

Every script in this repo logs the same way:
```
[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message
```
- **Timestamp**, millisecond resolution - lets you compute exactly how
  long any gap between two lines took, which is the main tool for finding
  a hang or a slow step after the fact.
- **LEVEL** - `INFO`/`WARN`/`ERROR`, padded to a fixed width so lines stay
  aligned.
- **tag** - which script/stage produced the line (`bootstrap`, `mise`,
  `git`, `external`, ...).

`Write-Log` (`lib/common.ps1`) is the function behind this for every
pwsh7 script. `main.ps1` additionally wraps every stage in
`Invoke-Stage`, which logs a start line, an end line with elapsed time,
and - on failure - an `ERROR` line with elapsed time too, so you always
know both which stage was running and how long it had been running for.
`Invoke-ExternalCommand` (also `common.ps1`) does the same for a call to a
real external program (mise, git, apt-get, ...), bracketing its raw
output with `STARTING`/`FINISHED` log lines so it's unambiguous which
console output is this repo's own and which belongs to the program itself.

`prereq.ps1` and `prereq.sh` each carry their own tiny copy of this same
log function (see "Why PowerShell 7 for everything" above for why they
can't share `common.ps1`), so the format is consistent from the very first
line the bootstrap ever prints.

## Where downloads and installs land, and your git identity (`application.properties`)

Configured in one place - `application.properties` at the repo root (per
machine, gitignored, written by `prereq.ps1`/`prereq.sh` from your answers;
the tracked `application.properties.sample` is the reference with both OS
blocks, the real file keeps only yours) - instead of hardcoded per
tool. Plain `KEY=value` lines with `#` comments; keys use a double
underscore as the section separator. The sample looks like this:

```
WINDOWS__DOWNLOADS_DIR=.local/downloads   # where downloaded archives are saved
WINDOWS__INSTALL_DIR=.local/opt           # where they get extracted to, one folder per tool
WINDOWS__BACKUP_DIR=.local/backup         # where replaced config files are moved to
LINUX__DOWNLOADS_DIR=.local/downloads
LINUX__INSTALL_DIR=.local/opt
LINUX__BACKUP_DIR=.local/backup
GIT__NAME=                                # git identity, used on both OSes
GIT__EMAIL=
GIT__SSL_VERIFY=true                      # false = git does NOT verify TLS certificates (insecure, see below)
JAVA__VERSIONS=8,11,17,21,25                 # Temurin majors java/install.ps1 installs, both OSes
JAVA__DEFAULT=25                              # system default (java/javac, JAVA_HOME); must be in the list
JAVA__LOCAL_PATHS=                            # OPTIONAL, may be empty: existing JDK homes, ";"-separated
MAVEN__LOCAL_PATH=                            # OPTIONAL, may be empty: an existing Maven home
FOLDER__SHORTCUTS=                            # OPTIONAL, may be empty: up to 9 folders for yazi's g 1..g 9 and nav's t, ";"-separated
CORPORATE__RESTRICTED=                        # OPTIONAL, may be empty (= false): true on a corporate machine, WezTerm is removed instead of installed
```

Each OS reads only its own section (`WINDOWS__*` on Windows, `LINUX__*` on
Linux; `GIT__*`, `JAVA__*`, `MAVEN__*`, `FOLDER__*` and `CORPORATE__*` on both). Each directory value can be **relative** (joined
with `$HOME`/`%USERPROFILE%`, as above) or an **absolute path**, e.g.:

```
WINDOWS__DOWNLOADS_DIR=D:\tools\download
LINUX__DOWNLOADS_DIR=/opt/tools/download
```

Windows and Linux paths are never interchangeable: an absolute `WINDOWS__`
value must be Windows-shaped (drive letter or UNC) and a `LINUX__` value
must not have a drive letter. A wrong-shaped value, or a missing/empty key
for the running OS, makes every script that reads these
(`Get-BootstrapPaths` in `lib/common.ps1`, and `prereq.ps1`/`prereq.sh` by
hand) fail immediately with a clear message naming the key, instead of
silently mangling the path.

**Git identity.** The tracked `git/gitconfig` has no `[user]` section; it
includes `~/.gitconfig.local` instead. `git/install.ps1` writes
`GIT__NAME`/`GIT__EMAIL` there (only when they differ, never touching other
keys in that file, never writing empty values). Both are required (prereq
asks for them and `main.ps1` refuses to run with them empty); to change them
later edit `application.properties` (or re-run prereq and choose `e`) and
re-run `pwsh ./main.ps1 -Tool git`.

**Git TLS verification.** `GIT__SSL_VERIFY` (`true`/`false`, required) controls
`http.sslVerify` in `~/.gitconfig.local`. `false` turns certificate
verification OFF for every HTTPS remote (man-in-the-middle risk; a WARN is
logged on every git stage run); `true` removes the override again. Prefer the
system certificate store, `http.sslCAInfo` or a per-host override - see
`git/README.md`.

**Java versions.** `JAVA__VERSIONS` (comma-separated Temurin majors) and
`JAVA__DEFAULT` (one of them) tell `java/install.ps1` what to install and
which JDK is the default; it also sets the `JAVA_HOME` user variable to
mise's `temurin-<DEFAULT>` link. Both are required. After changing them re-run
`pwsh ./main.ps1 -Tool java` (see [`java/README.md`](java/README.md)).
Dropping a major from the list **uninstalls** its Temurin JDKs on that run
(never the default; only `temurin-*`/`local-*` names are touched).

**Local JDK / Maven (optional keys).** `JAVA__LOCAL_PATHS` (`;`-separated
JDK homes, each major must be in `JAVA__VERSIONS`) and `MAVEN__LOCAL_PATH` (one
Maven home) let you use installs you already have: they are linked into mise
(`mise link`, a junction/symlink; your directory is never changed) instead of
downloaded, and the Temurin download of a covered major is uninstalled. These
are the **only keys that may be empty or absent** (everything else is
required). `prereq` asks for them (Enter = empty = download; `-` clears an
existing value) and rejects paths that do not exist or lack `bin/java(.exe)` /
`bin/mvn(.cmd)`. Details: [`java/README.md`](java/README.md),
[`maven/README.md`](maven/README.md).

**yazi shortcuts (optional key).** `FOLDER__SHORTCUTS` is a third key that may be
empty or absent: up to 9 folders, `;`-separated, each an absolute path for the
OS or starting with `~` (home), e.g. `~/projects;D:\work\my notes`. The
yazi stage turns them into `g 1` .. `g 9` jumps (`Go to <folder name>`).
`prereq` only checks the *shape* of each path; a folder that does not exist
is skipped with a WARN when the yazi stage runs, and the numbers stay
contiguous. On Windows the folder navigator `t` lists the same folders. After
changing it, re-run `pwsh ./main.ps1 -Tool yazi,nav`. Details:
[`yazi/README.md`](yazi/README.md), [`nav/README.md`](nav/README.md#shortcut-folders).

**Corporate machine (optional key).** `CORPORATE__RESTRICTED` is a fourth key
that may be empty or absent (= `false`). Set it to `true` on a corporate
machine whose antivirus/EDR or restricted permissions get in the way: the
`wezterm` stage (picked in the menu, `-Tool wezterm` or `-All`) then installs
nothing and **removes** WezTerm instead - see
[WezTerm on a corporate machine](#wezterm-on-a-corporate-machine).
`prereq` asks for it once (`true`, `false` or Enter = empty; `-` clears) and
rejects anything else.
In practice:

- **`DOWNLOADS_DIR`** ends up holding the raw `.zip`/`.tar.gz`/self-extracting
  `.exe` for every portable tool (mise, git, wezterm, pwsh7 itself) exactly
  as downloaded from GitHub Releases. Files here are **kept, not deleted**
  after extraction - a re-run that finds the same filename already there
  skips the download entirely (GitHub release asset names virtually always
  embed the version, so this is a meaningful cache, not just a debugging
  convenience).
- **`INSTALL_DIR`** (the current OS's `INSTALL_DIR`) ends up holding one subfolder per tool -
  `<INSTALL_DIR>/git`, `<INSTALL_DIR>/wezterm`, `<INSTALL_DIR>/mise`,
  `<INSTALL_DIR>/pwsh7` - each the full extracted contents of that tool's
  archive. Every install script resolves its executable from inside its
  own subfolder here (searching for it if the archive nests things) and
  adds that subfolder to PATH - nothing gets copied out into a separate
  `bin` directory.

Two exceptions, both called out in the scripts themselves: mise on Linux
is installed by mise's own official installer script, which picks its own
location (`~/.local/bin/mise`); and mise's *own* internal data (installed
toolchains, shims) lives under `~/.local/share/mise/...`, mise's own
convention, unrelated to `INSTALL_DIR`.

**Windows long paths.** On Windows, `main.ps1` reads (never writes)
`HKLM\SYSTEM\CurrentControlSet\Control\FileSystem\LongPathsEnabled` right
after the environment stage and logs OK or a WARN. Git already copes via
`core.longpaths` in `git/gitconfig`; enabling long paths OS-wide needs
admin, so the repo never does it - from an elevated PowerShell run
`New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force`.

## WezTerm is pinned to nightly (the one exception)

Every other portable tool in this repo installs the latest **stable**
release. WezTerm is the deliberate exception: `wezterm/install.ps1` always
fetches the **nightly** build instead, on both Windows and Linux.

- WezTerm's nightly is tagged `nightly` on GitHub and marked as a
  **prerelease** - the usual `/releases/latest` API endpoint would never
  return it. `Get-LatestGithubAsset` takes an optional `-Tag` parameter
  for exactly this; only `wezterm/install.ps1` passes `-Tag "nightly"`.
- The same tag gets **overwritten** continuously, and the asset filenames
  never change even though the contents do - so `Install-PortableZip`
  takes an optional `-Force` switch (only `wezterm/install.ps1` passes it)
  to always re-download over whatever's cached, instead of assuming a
  same-named file means "already have the latest" like every other tool
  here does.
- `wezterm/install.ps1` also never short-circuits on "already installed" -
  it always re-checks and re-installs on every bootstrap run.
- On Linux there's no apt-repo path at all, even with sudo: WezTerm's apt
  repo only carries stable builds. The AppImage path is pinned to the
  Ubuntu 20.04 build for broad forward-compatibility (older-glibc builds
  generally still run fine on newer distros).
- **The install fails unless you actually end up on nightly.** It checks
  that the installed binary reports the nightly version it just
  downloaded, and that a **new** terminal resolves `wezterm` to it (machine
  PATH first, then user PATH). Any other copy that would win (an old
  stable, winget, scoop) fails the `wezterm` stage with its path in the
  error. The old `~/.local/opt/wezterm` location is removed automatically.
  A copy on the machine PATH needs admin to remove.

### WezTerm on a corporate machine

With `CORPORATE__RESTRICTED=true` in `application.properties`, the `wezterm`
stage logs a WARN, installs nothing, and removes what it finds in your user
folders: `<INSTALL_DIR>/wezterm` and the old `~/.local/opt/wezterm` (plus
their user PATH entries), cached `WezTerm-*` downloads in `DOWNLOADS_DIR`,
the Start Menu shortcut, and WezTerm's data folder (`~/.local/share/wezterm`,
logs and mux sockets). The config (`~/.config/wezterm`, `~/.wezterm.lua`) is
**moved** to `BACKUP_DIR/<timestamp>/`, not deleted. Running WezTerm windows
are never closed: a folder still in use is a WARN, and the next run finishes
the job. A copy installed elsewhere (winget, scoop, machine-wide) is only
reported, since removing it needs its own uninstaller or admin. Use Windows
Terminal instead: it has the same keybindings (see
[`windows-terminal/README.md`](windows-terminal/README.md)).

## yazi's `y` shell wrapper (quick `cd` on quit)

`yazi/install.ps1` installs yazi via mise *and* adds the
[official `y` shell wrapper function](https://yazi-rs.github.io/docs/quick-start#shell-wrapper)
to your shell profile - Windows: pwsh7's `$PROFILE`; Linux: `~/.bashrc`.

Running `yazi` directly only ever affects yazi's own process: whatever
directory you end up browsing to, quitting always drops your shell back
exactly where you started. The `y` function works around that by passing
`--cwd-file` to yazi, reading back whatever directory you were in when you
quit, and `cd`-ing your actual shell there - so `y` (instead of `yazi`) is
the "browse around, then actually land there" version.

This is written idempotently between `# >>> yazi shell wrapper ... >>>` /
`# <<< ... <<<` markers, and a re-run replaces everything between them
instead of appending a duplicate. On Windows it goes into pwsh7's
all-hosts profile (`$PROFILE.CurrentUserAllHosts`,
`Documents\PowerShell\profile.ps1`), so `y` also works in the VS Code and
IntelliJ terminals; a block left in the console-only `$PROFILE` by older
versions is moved there. On Linux it goes into `~/.bashrc`. Open a **new
terminal** (or `. $PROFILE.CurrentUserAllHosts` / `source ~/.bashrc`)
before `y` is available.

It also enables yazi's zoxide plugin (`zoxide` and `fzf` come from their
own stages, which run right before `yazi`), so `g z` / `Z` inside yazi jumps back to recently visited
directories. On Windows it sets `YAZI_CONFIG_HOME=~/.config/yazi`, since
yazi otherwise reads `%APPDATA%\yazi\config`. Key bindings and how to
verify the setup: [`yazi/README.md`](yazi/README.md).

## Configuring GitHub CLI (`gh`): login and git integration

Git always authenticates to GitHub through `gh`: the tracked
`git/gitconfig` sets `!gh auth git-credential` as the credential helper for
`github.com` and `gist.github.com`. These are the entries `gh auth setup-git`
would write, kept in the tracked file because `Sync-DotLink` redeploys
`~/.gitconfig` and would drop anything `setup-git` added there. The only
manual step, once per machine (interactive browser/device-code flow):

```powershell
gh auth login -h github.com -p https -w
```

Commands, checks and troubleshooting (including the Windows Schannel
`CRYPT_E_NO_REVOCATION_CHECK` error): [`gh/README.md`](gh/README.md).

## LazyVim: cloned once, updated on every re-run

`neovim/install.ps1` clones [LazyVim/starter](https://github.com/LazyVim/starter)
into `~/.config/nvim` the first time, and **keeps its `.git` folder** (an
earlier version of this repo deleted it right after cloning, which meant
it could only ever be installed once and never updated). On every
subsequent run:

- If `~/.config/nvim/.git` exists, it runs `git -C <path> pull --ff-only`
  to bring it up to date with upstream.
- If `~/.config/nvim` exists but has no `.git` (a leftover from an older
  version of this repo), it removes that folder and re-clones fresh -
  self-healing, so a machine that ran the old behavior once
  automatically gets update capability on its next run.

This repo's own overrides (`neovim/config/lua/config`, `neovim/config/lua/plugins`)
are deployed with `Sync-DotLink` *after* the clone/update step, so they
always land on top of whatever LazyVim's current starter looks like, not
before it exists.

## Deploying dotfiles: copied, not symlinked

There's no central "link" pass anymore - each tool's `install.ps1` calls
`Sync-DotLink` (`lib/common.ps1`) directly for whatever config it
owns (e.g. `git/install.ps1` deploys `git/gitconfig` -> `~/.gitconfig`).
It **copies** the source onto the target - see "Why no external
orchestration tool" above for why not a symlink.

Copying has one real cost: **no live sync**. A symlink means editing a
tracked file in this repo immediately shows up at the deployed path; a
copy is a snapshot from whenever `Sync-DotLink` last ran for it. Edit
something in this repo and you need another bootstrap run for the change
to reach `~/.gitconfig` etc.

`Sync-DotLink` still protects whatever was already at a target before
deploying over it:

- **Target doesn't exist** - just copy, nothing to lose.
- **Target already matches the source** (compared by file hash - a whole
  directory tree if the link is a folder, like neovim's `config/lua/config`)
  - skip entirely. This is what keeps re-running the bootstrap on an
  unchanged repo cheap and quiet instead of re-backing-up and re-copying
  everything every single time.
- **Target exists and differs** - move it to
  `BACKUP_DIR/<timestamp>/<same relative path under home>` (`BACKUP_DIR`
  is configured in `application.properties`, default `~/.local/backup`) first,
  *then* copy the current source over it. This also means: if you edit a
  tracked file in this repo and re-run the bootstrap, the previously
  deployed version gets backed up before being replaced by the new one -
  nothing is ever silently overwritten without a copy of what was there
  before.

```
~/.local/backup/20260824-153000/.gitconfig
~/.local/backup/20260824-153000/.config/nvim/lua/config
```

## Telemetry and update checks are off

Every tool is installed and upgraded by this repo (mise or `install.ps1`),
so telemetry and built-in update checks are turned off: they only add
network calls and notices. Checked against each tool's own source/docs.

| Tool                          | What it did by default                                                                                                    | Turned off with                                                                         |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| all                           | -                                                                                                                         | `DO_NOT_TRACK=1` (bootstrap, environment variables stage)                               |
| gh                            | Telemetry on every command; release check every 24h; extension update check                                               | `GH_TELEMETRY=false`, `GH_NO_UPDATE_NOTIFIER=1`, `GH_NO_EXTENSION_UPDATE_NOTIFIER=1`    |
| azure-cli                     | Usage telemetry (`core.collect_telemetry`); survey prompts. Auto-upgrade is opt-in, left off                              | `AZURE_CORE_COLLECT_TELEMETRY=false`, `AZURE_OUTPUT_SHOW_SURVEY_MESSAGE=false`          |
| npm (node)                    | Daily npm release check with an upgrade notice                                                                            | `NPM_CONFIG_UPDATE_NOTIFIER=false`                                                      |
| lazysql                       | Usage counts (start, connection, heartbeat); release check                                                                | `LAZYSQL_NO_TELEMETRY=1`, `LAZYSQL_NO_UPDATE_CHECK=1`                                   |
| tree-sitter                   | Nothing (no telemetry, no update check; only an HTTP server for the playground, no outbound client, at v0.27.2)           | -                                                                                       |
| mise                          | Release check on `mise --version` / `mise doctor` only                                                                    | `MISE_DISABLE_UPDATE_WARNING=1` (mise 2026.11+; older versions ignore it)               |
| lazygit                       | Release check every 14 days                                                                                               | `update.method: never` in `lazygit/config.yml`                                          |
| WezTerm                       | Release check every 24h (against stable, wrong for nightly)                                                               | `config.check_for_updates = false`                                                      |
| RSCode                        | Release feed check 30 s after start, then hourly                                                                          | `"update.mode": "none"` in `~/.rscode/User/settings.json`                               |
| VS Code                       | Usage telemetry, experiments. Its own updater is left on: this repo installs VS Code only when missing, never upgrades it | `telemetry.telemetryLevel: off`, `workbench.enableExperiments: false` (Default profile) |
| JetBrains Toolbox             | Anonymous usage statistics. Its self-update is left on: keeping itself and the IDEs current is its job                    | `"statistics": {"allow": false}` in `%LOCALAPPDATA%\JetBrains\Toolbox\.settings.json`   |
| redhat.java (VS Code, RSCode) | Red Hat usage telemetry (asks on first start)                                                                             | `redhat.telemetry.enabled: false`                                                       |
| LazyVim (lazy.nvim)           | `git fetch` of every plugin at startup and hourly                                                                         | `checker = { enabled = false }`; use `:Lazy check` / `:Lazy update`                     |

No telemetry or update check found in: git (portable), fzf, zoxide, yazi,
tmux, atac, kubectl, Azure kubelogin, Node.js, ripgrep, fd, rumdl (only `rumdl vscode` checks for updates; nothing here runs it), Neovim, rustup/cargo, zig, Maven. jdtls telemetry is opt-in and off by
default. Windows Terminal has no app-level setting: it follows the Windows
diagnostic data setting.

Deliberately left on: Mason's registry refresh. Turning it off would stop
`ensure_installed` from finding packages on a fresh machine.

## Every network call has a timeout

Every `Invoke-WebRequest`/`Invoke-RestMethod` call in this repo passes an
explicit `-TimeoutSec`, and the one place a native subprocess could hang
forever (Git for Windows' self-extracting `.7z.exe` installer) is guarded
with `Start-Process -PassThru` + `WaitForExit(<ms>)` and force-killed if it
doesn't finish in time. Without this, a stalled connection (offline, a
corporate proxy, a firewall) would hang the whole bootstrap indefinitely
with no error and no indication of where it got stuck - which is what this
repo used to do before these guards were added.

## Repo layout

Each top-level folder is one tool: an `install.ps1` that installs the tool
(via mise, or a portable download) and, if it has any, deploys its own
config files via `Sync-DotLink`. There is no manifest file describing
tools or dependencies - the tool table at the top of `main.ps1` is the
single place that lists every tool, its description and its hard
dependencies, in install order.

```
prereq.ps1        - Windows: installs pwsh7 (stock PS 5.1); no hand-off
prereq.sh         - Linux: installs pwsh7 (bash); no hand-off
main.ps1          - the orchestrator: tool table, menu/-All/-Tool/-List,
                    stage order, logging, summary
application.properties.sample - tracked template: WINDOWS__/LINUX__ dirs, GIT__ identity/SSL_VERIFY, JAVA__ versions/local JDKs, MAVEN__ local path, FOLDER__ shortcuts
application.properties        - per-machine copy of the sample (gitignored)
lib/
  common.ps1      - shared functions (Write-Log, Invoke-Stage, Sync-DotLink,
                    Get-AppConfig, Get-AppConfigValue,
                    Get-BootstrapPaths, Get-LatestGithubAsset,
                    Install-PortableZip/TarGz, Add-UserPath, Set-UserEnvVar,
                    Invoke-ExternalCommand, Get-LocalJdkInfo,
                    Get-LocalMavenInfo, Set-MiseLink)
<tool>/
  install.ps1    - installs the tool, deploys its config via Sync-DotLink
  README.md      - optional English cheat sheet
  README.es.md   - the same cheat sheet in Spanish
  <config files> - whatever that tool's install.ps1 deploys
```

## Adding a new tool

1. Create `<tool>/install.ps1`. Install the binary (mise if it's in the
   registry - `Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "<tool>")`
   - otherwise a portable download like `git`/`wezterm`, with
   `$IsWindows`/`$IsLinux` branches only where the two OSes genuinely
   differ). Deploy any config files with `Sync-DotLink -Source ... -Target ... -BackupDir $paths.BackupDir`.
2. Add it to the tool table (`$Catalog`) in `main.ps1`, in install order:
   name, description, its hard dependencies (`-Needs @("mise")` if it
   calls mise) and `-Hard` only if something later genuinely can't work
   without it, like `mise`/`git`.
3. If you want to layer your *own* overrides on top of a cloned repo (like
   this repo does for neovim/LazyVim), clone/update it first, then call
   `Sync-DotLink` for just the subfolders/files you're overriding -
   always in that order, so the clone exists before your overrides land
   on top of it.
4. If you write a `<tool>/README.md`, add its translation
   `<tool>/README.es.md` too (see "Documentation in two languages" below).

## Documentation in two languages

English is the primary language: every `README.md` (and
`neovim/TROUBLESHOOTING.md`) is the source of truth. Next to it sits a
`.es.md` with the same structure in Spanish, and the first line under each
title links to the other language. Commands, key names, shortcuts, paths
and log messages are not translated: they are what the code prints and
expects. If a `.es.md` and its English original disagree, the English one
wins.

## Gotchas

- Don't name a tracked file `mise/config.toml` inside this repo again if
  you extend it - `mise` itself recognizes `mise/config.toml` (relative to
  the current directory) as one of its own local-project config file
  names, so having one at the repo root makes every `mise` invocation from
  inside this repo prompt to "trust" and load it as if it were a project
  config. Tool versions are pinned instead by each tool's `install.ps1`
  running `mise use --global <tool>`, which writes straight to mise's real
  global config (`~/.config/mise/config.toml`) - no repo-tracked mise
  config needed.
- `git/gitconfig` ships without `user.name`/`user.email` - the identity is
  per machine: set `GIT__NAME`/`GIT__EMAIL` in `application.properties` and
  run `pwsh ./main.ps1 -Tool git`, which writes them to `~/.gitconfig.local`
  (included by the deployed `~/.gitconfig`). Don't put them in the tracked
  file.
- If `main.ps1` is run directly under Windows PowerShell 5.1 instead
  of `pwsh`, it fails immediately with a clear error (it
  requires pwsh7 - see `#Requires -Version 7.0` at the top of the file)
  rather than failing confusingly partway through.
