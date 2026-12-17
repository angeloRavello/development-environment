# yazi

**English** · [Español](README.es.md)

Cheat sheet for what this repo configures on top of yazi's defaults, plus
how to verify the setup. Config lives in `~/.config/yazi` on both OSes.

## Shell

| Command                | Action                                                                           |
| ---------------------- | -------------------------------------------------------------------------------- |
| `y`                    | Open yazi; on quit, the shell `cd`s to the last directory you were in            |
| `yazi`                 | Open yazi; on quit, the shell stays where it was                                 |
| `y gz`                 | Pick a recent directory (zoxide + fzf) and open yazi there. `Esc` opens nothing  |
| `y g1` … `y g9`        | Open yazi in your `FOLDER__SHORTCUTS` folder 1 … 9                               |
| `y ge`, `y gw`, `y gC` | Open yazi in any other `g` jump of the table below (Desktop, Downloads, a drive) |

`y <keys>` accepts every jump of the `g` menu below as one word without the
space: `g z` inside yazi is `y gz` in the shell. The list is built from the
deployed `keymap.toml`, so both always match. Case matters (`y gC` is the
C: drive). Only a single argument that is not an existing path counts: with
a folder named `gz` in the current directory, `y gz` opens that folder, and
`y <path>` still opens yazi in any path.

## Jump to a directory (`g` menu)

Press `g` and wait to see the full menu. `g h`, `g c`, `g d`, `g t`,
`g <Space>`, `g f` and `g g` are yazi defaults. The rest come from this
repo.

| Key               | Action                                                                                                             |
| ----------------- | ------------------------------------------------------------------------------------------------------------------ |
| `g z`             | Recent directories (zoxide + fzf): type to filter, `Enter` to jump, `Esc` to cancel                                |
| `Z`               | Same as `g z` (yazi default)                                                                                       |
| `z`               | fzf over files and folders under the current directory (yazi default)                                              |
| `g e`             | `~/Desktop`                                                                                                        |
| `g w`             | `~/Downloads`                                                                                                      |
| `g h`             | `~` (default)                                                                                                      |
| `g c`             | `~/.config` (default)                                                                                              |
| `g d`             | `~/Downloads` (default)                                                                                            |
| `g <Space>`       | Type a path to `cd` into (default)                                                                                 |
| `g C`, `g D`, ... | Windows only: root of each fixed drive (uppercase letter, generated at install time)                               |
| `g 1` .. `g 9`    | The folders listed in `FOLDER__SHORTCUTS` (`application.properties`), in order; the label is `Go to <folder name>` |
| `H` / `L`         | Back / forward in this session's directory history (default)                                                       |

### Custom folder shortcuts: `FOLDER__SHORTCUTS`

Optional key in `application.properties`: up to 9 folders, `;`-separated,
each an absolute path for the current OS or starting with `~` (your home
folder). Spaces in a path are fine, no quoting needed.

```
FOLDER__SHORTCUTS=~/projects;D:\work\my notes
```

`yazi/install.ps1` writes each one into the deployed `keymap.toml` as
`g <n>` -> `cd "<path>"` (forward slashes, so Windows backslashes are not
read as escapes). Rules:

- A folder that does not exist is skipped with a WARN. Numbering stays
  contiguous among the usable ones, so the second usable folder is always
  `g 2`.
- Only 9 are used; the rest are ignored with a WARN.
- `g 1`..`g 9` do not clash with any yazi default (`g g`, `g h`, `g c`,
  `g d`, `g <Space>`, `g f`, checked against yazi 26.5.6).
- The keymap is rebuilt from the tracked file on every run, so re-running
  never duplicates entries. To change the list, edit the key and run
  `pwsh ./main.ps1 -Tool yazi`.

### How the recent-directories list is built

`init.lua` turns on the `update_db` option of yazi's built-in zoxide
plugin. Every directory you enter **inside yazi** is recorded with
`zoxide add`. `cd` in the shell does not record anything, because zoxide's
shell hook is not installed. The list is ranked by frecency (frequency plus
recency) and persists across sessions. On Windows the fzf list has no
preview pane; that preview only exists on Unix in the plugin.

Typical flow from a new pane: `y gz` (or `y` → `g z`) → pick → `q`. The
shell is now in that directory.

## Changes made in this setup

1. **`YAZI_CONFIG_HOME` (Windows only).** With this variable unset, yazi on
   Windows reads `%APPDATA%\yazi\config`, so the files this repo deployed to
   `~/.config/yazi` were ignored. `install.ps1` now sets
   `YAZI_CONFIG_HOME=%USERPROFILE%\.config\yazi` as a user variable
   (`HKCU\Environment`, no admin). Linux already reads `~/.config/yazi`.
2. **Old AppData config backed up.** If `%APPDATA%\yazi\config` exists, it
   is moved to `<WINDOWS__BACKUP_DIR>/<timestamp>/AppData-yazi-config`. yazi's
   `state` folder next to it is not touched. The hand-made jumps that lived
   there were migrated into `keymap.toml`:
   - `g e` (Desktop) and `g w` (Downloads) are unchanged.
   - `g h` is already a yazi default.
   - The drive jumps `g c` → `C:\` and `g d` → `D:\` are now **`g C` /
     `g D`** (uppercase). They are generated for whatever fixed drives the
     machine has. Lowercase `g c` / `g d` are back to yazi's defaults
     (`~/.config`, `~/Downloads`).
3. **zoxide and fzf** are installed with `mise use --global` on both OSes,
   by their own stages ([`../zoxide`](../zoxide/README.md),
   [`../fzf`](../fzf/README.md)), which run before `yazi`. Install them only
   through mise: a winget/apt copy just duplicates the mise one on PATH.
4. **`init.lua`** (new, deployed to `~/.config/yazi/init.lua`) enables
   zoxide's `update_db`.
5. **`keymap.toml`** adds `g z`, `g e` and `g w`.
6. **`y` takes a jump as argument** (`y gz`, `y g1`, ...). `install.ps1`
   reads the `g` jumps from the deployed keymap and writes them into the
   `y` function, so re-run `pwsh ./main.ps1 -Tool yazi` after changing
   `FOLDER__SHORTCUTS` and open a new terminal.

## How to test

Run these from a **new terminal** after the install, because
`YAZI_CONFIG_HOME` and PATH changes only reach new processes.

1. Install (dependencies first, same order as `main.ps1`):
   ```
   pwsh fzf/install.ps1
   pwsh zoxide/install.ps1
   pwsh yazi/install.ps1
   ```
   On Windows the yazi log should show
   `Set-UserEnvVar: YAZI_CONFIG_HOME=...` and, on the first run only,
   `Moving legacy ...AppData\Roaming\yazi\config`.
2. Open a new terminal and check the config path:
   ```
   yazi --debug
   ```
   In the `Config` section, `Init`, `Yazi`, `Keymap` and `Theme` must
   point to `~/.config/yazi/...` and show a size in chars, not
   `cannot find the file`. Under `Variables`, `YAZI_CONFIG_HOME` must be set
   on Windows.
3. Check the binaries:
   ```
   zoxide --version
   fzf --version
   ```
4. Fill the history: run `y` and enter two or three different folders,
   then quit with `q`. Check that they were recorded:
   ```
   zoxide query -l
   ```
5. Jump: open a new pane, run `y`, press `g z`. fzf should list those
   folders. Pick one and press `Enter`, then press `q`. The shell prompt
   should now be in that folder.
6. With an empty history, `g z` shows "No directory history found". That is
   expected on a fresh machine until step 4 has been done.
7. Windows only: press `g` and check that `g C` / `g D` (one per fixed
   drive), `g e` and `g w` appear in the menu.
8. If `FOLDER__SHORTCUTS` is set, press `g` and check that `g 1`.. appear, and
   that each one jumps to its folder.

To undo the Windows config-path change, delete the `YAZI_CONFIG_HOME` user
variable and restore the backup folder to `%APPDATA%\yazi\config`.
