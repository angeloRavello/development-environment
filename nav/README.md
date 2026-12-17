# nav

**English** · [Español](README.es.md)

A fast folder navigator for Windows Terminal, the same in PowerShell 7 and
cmd, without Clink: `t` opens one fzf screen with your shortcut folders, the
subfolders of the current folder, the drives and your recent folders.
Plus zoxide's `z`/`zi`, a recent-folders history fed by every folder change, and small cmd aliases.
Windows only (the `nav` stage no-ops on Linux).

## Keys inside `t`

| Key                                | Action                                                     |
| ---------------------------------- | ---------------------------------------------------------- |
| `Up` / `Down`                      | Move                                                       |
| type text                          | Filter the whole list                                      |
| `Enter` / double-click             | Open the folder (any entry) and list it                    |
| `Backspace` (empty filter) or `..` | Go up one folder                                           |
| `Esc` / `Ctrl+Q`                   | Leave, the shell changes to the folder shown in the header |
| `Ctrl+C`                           | Leave without changing folder                              |

The header shows the current folder and the keys. Sections, in order,
alternating the default text color and a soft blue:

| Section           | Content                                             |
| ----------------- | --------------------------------------------------- |
| `-- shortcuts --` | your shortcut folders; hidden when there are none   |
| `-- folders --`   | `..` and the subfolders, ending in `\` (soft blue)  |
| `-- drives --`    | every other drive, as `[D:]`                        |
| `-- recent --`    | recent folders (soft blue, full path, newest first) |

Without shortcuts the list starts directly with the folders. The filter
clears on every reload. Folders only, no preview. Hidden/system folders (like `AppData`) are
not listed: `for /d` skips them; type the path with `cd` instead.

To change drive, type `[` and its letter (`[d`) and press `Enter`.

### Shortcut folders

They are the `FOLDER__SHORTCUTS` folders of `application.properties`, the same
ones yazi opens with `g 1`..`g 9`:

```properties
FOLDER__SHORTCUTS=~/projects;D:\work\my notes
```

After editing the key: `pwsh ./main.ps1 -Tool nav,yazi`. `nav/install.ps1`
writes them to `~/.config/nav/shortcuts.txt`; a folder that does not exist is
hidden until it does. Drives need no setup: they are read each time `t` starts.

## Commands and aliases

| Command      | PowerShell 7                               | cmd (Windows Terminal "cmd" profile)  |
| ------------ | ------------------------------------------ | ------------------------------------- |
| `t`          | navigator (function in `nav.ps1`)          | navigator (`t.cmd`)                   |
| `z <words>`  | zoxide jump (official init)                | zoxide jump (`z.cmd`)                 |
| `z` alone    | home folder                                | home folder                           |
| `zi [words]` | pick with fzf (zoxide)                     | pick with fzf (`zi.cmd`)              |
| `cd <dir>`   | built-in; recorded by the prompt hook      | doskey -> `nav-cd.cmd` (`/d` implied) |
| `..`         | - (use `cd ..`)                            | doskey: up one folder                 |
| `ll`         | -                                          | doskey: `dir /a /o:gn`                |
| `e`          | -                                          | doskey: `explorer .`                  |
| `pw7`        | new tab: PowerShell 7, same folder         | same                                  |
| `pw5`        | new tab: Windows PowerShell 5, same folder | same                                  |

Every folder change (`t`, `cd`, `z`, `zi`, `..`) feeds zoxide (`zoxide add`)
and puts the folder first in the recent-folders file. In cmd `cd` also
changes drive (`cd D:\x` works like `cd /d D:\x`).

## Recent folders file

`%USERPROFILE%\.local\state\nav\recent-dirs.txt` (override with the
`NAV_RECENT` env var). UTF-8 without BOM, one folder per line, newest first,
no duplicates (case-insensitive), at most 30 entries. Folders that no longer
exist are dropped on the next write and never shown by `t`. Only the folder
you end up in is recorded, not the ones you pass through inside `t`. The
folder a new tab starts in is not recorded.

## Files

| File (repo `nav/`)   | Deployed to             | Role                                                        |
| -------------------- | ----------------------- | ----------------------------------------------------------- |
| `t.cmd`              | `~/.local/bin`          | runs fzf; `/print` prints the folder (pwsh) instead of `cd` |
| `nav-list.cmd`       | `~/.local/bin`          | builds the list on every reload (cmd built-ins only)        |
| `nav-hook.cmd`       | `~/.local/bin`          | cmd side of the recording: `zoxide add` + recents file      |
| `nav-cd.cmd`         | `~/.local/bin`          | the `cd`/`chdir`/`..` that doskey maps to                   |
| `z.cmd`, `zi.cmd`    | `~/.local/bin`          | zoxide for cmd (zoxide has no cmd init)                     |
| `pw5.cmd`, `pw7.cmd` | `~/.local/bin`          | `wt -w 0 new-tab -p <profile> -d <current folder>`          |
| `cmd-init.cmd`       | `~/.local/bin`          | loaded by the WT cmd profile: prompt, doskey, UTF-8         |
| `nav.ps1`            | `~/.config/nav/nav.ps1` | pwsh: zoxide init, `t`, prompt hook (recents + OSC 9;9)     |

`nav/install.ps1` copies them (`Sync-DotLink`), adds `~/.local/bin` to the
user PATH and writes this block into `$PROFILE.CurrentUserAllHosts`
(the profile is backed up to `BACKUP_DIR` first when the block changes):

```powershell
# >>> nav (managed by development-environment/nav) >>>
$navProfile = Join-Path $HOME ".config" "nav" "nav.ps1"
if (Test-Path -LiteralPath $navProfile) { . $navProfile }
# <<< nav (managed by development-environment/nav) <<<
```

cmd has no profile file and this repo sets **no registry AutoRun**: the
`cmd` profile of Windows Terminal (written by `windows-terminal/install.ps1`,
also the default profile) starts
`%SystemRoot%\System32\cmd.exe /k "%USERPROFILE%\.local\bin\cmd-init.cmd"`.
A `cmd.exe` started any other way is plain cmd (`t`, `z`, `zi`, `pw5`, `pw7`
still work there, since they are on PATH; the aliases and the `cd` recording
do not).

## Install, verify, update

fzf and zoxide come from mise (`mise registry fzf` -> `aqua:junegunn/fzf`,
`mise registry zoxide` -> `aqua:ajeetdsouza/zoxide`). `-Tool nav` installs
mise/fzf/zoxide first when they are missing:

```powershell
pwsh ./main.ps1 -Tool nav                 # or: -Tool mise,fzf,zoxide,nav,windows-terminal
```

The `mise` stage puts mise itself under `INSTALL_DIR\mise` and its shims
folder on the user PATH, which is what makes `fzf`/`zoxide` work in cmd
(cmd cannot run `mise activate`):
`%USERPROFILE%\.local\share\mise\shims` (this repo sets `XDG_DATA_HOME`, so
not mise's Windows default `%LOCALAPPDATA%\mise\shims`). Without this repo:
`winget install jdx.mise` (winget lags behind releases and disables
`mise self-update`; upgrade with `winget upgrade jdx.mise`), then
`mise use -g fzf zoxide` and add the shims folder to the user PATH.

Open a **new** terminal, then:

| Check                | cmd                          | PowerShell 7              |
| -------------------- | ---------------------------- | ------------------------- |
| shims on PATH        | `echo %PATH%`                | `$env:Path -split ';'`    |
| fzf / zoxide resolve | `where fzf` / `where zoxide` | `Get-Command fzf, zoxide` |
| versions             | `fzf --version`              | `zoxide --version`        |
| nav scripts on PATH  | `where t.cmd`                | `Get-Command t, t.cmd`    |

Update: `mise up fzf zoxide` (or `pwsh ./main.ps1 -Tool fzf,zoxide`);
mise itself: `pwsh ./main.ps1 -Tool mise` (winget install:
`winget upgrade jdx.mise`). After editing anything in `nav/`:
`pwsh ./main.ps1 -Tool nav`.

## Performance

Every `Enter`/`Backspace` in `t` is one fzf `reload`, which starts one
`cmd.exe` running `nav-list.cmd` (built-ins only: `for /d`, `echo`, no
external programs). Starting `pwsh` for the same job costs a few hundred ms
per reload, `cmd.exe` tens of ms, so the list is built in cmd for both
shells. Measure on your machine (PowerShell 7, in a folder with subfolders):

```powershell
Measure-Command { cmd /c nav-list.cmd | Out-Null }                    # one t reload
Measure-Command { pwsh -NoProfile -Command 'Get-ChildItem -Directory' } # same with pwsh
Measure-Command { zoxide add $PWD }                                   # per cd
```

The PowerShell side records in-process from the prompt (no extra process
besides zoxide's own `zoxide add`).

## Limits in cmd without Clink

- doskey macros only expand when they are the **first word of a typed line**:
  `cd x & dir` works, `dir & cd x` uses the built-in `cd` (not recorded), and
  so do batch files and `for` loops.
- cmd has no prompt hook: a folder change that does not go through
  `cd`/`chdir`/`..`/`t`/`z`/`zi` (e.g. `pushd`, `popd`, `C:` alone) is not
  recorded. The prompt still shows the path and tells Windows Terminal
  (OSC 9;9), because that only uses `$P`.
- `cd` paths are passed as typed: quote paths with `&`, `(`, `)` or `^`
  (`cd "a&b"`), as plain cmd requires anyway.
- `t` runs fzf full screen: fzf on Windows reads non-ASCII input only
  without `--height` (fzf CHANGELOG 0.54.2).

## Windows Terminal

| Key / command                     | Action                                                      |
| --------------------------------- | ----------------------------------------------------------- |
| `Ctrl+Shift+T`                    | new tab with the default profile (`cmd`)                    |
| `Ctrl+Shift+O`                    | profile menu (cmd, PowerShell 7, Windows PowerShell, ...)   |
| `pw7` / `pw5`                     | new tab with PowerShell 7 / Windows PowerShell, same folder |
| `Ctrl+Shift+P` -> "Duplicate tab" | new tab in the same folder (both shells send OSC 9;9)       |

Details and every key: [`../windows-terminal/README.md`](../windows-terminal/README.md).

## Test steps

Run each in a `cmd` tab and in a PowerShell 7 tab:

1. **Spaces:** `mkdir "%TEMP%\nav test\sub dir"` (pwsh:
   `mkdir "$env:TEMP\nav test\sub dir"`), `cd` to `%TEMP%`, `t`, open
   `nav test\`, then `sub dir\`, `Esc`: the prompt shows `...\nav test\sub dir`.
   `t` again: it is first under `-- recent --`; `z sub` jumps back.
2. **Drive change** (needs a second drive, e.g. `D:`): from `C:`, `cd D:\`
   then `cd C:\Windows` (cmd: no `/d` needed); `t` from `D:\`, pick a recent
   on `C:`, `Esc`: the drive changes too. `pw7` from `D:\` opens on `D:\`.
3. **Recents that no longer exist:** visit `%TEMP%\nav test\sub dir`, leave
   it, `rmdir /s /q "%TEMP%\nav test"`, run `t`: it is not listed; after the
   next `cd` it is also gone from `recent-dirs.txt`.
4. **Cancel:** `t`, move into a subfolder, `Ctrl+C`: still in the starting
   folder. `Esc` instead: in the subfolder.
5. **Up:** `t`, `Backspace` with an empty filter goes up; on `C:\` it stays.
