# zoxide

**English** · [Español](README.es.md)

[zoxide](https://github.com/ajeetdsouza/zoxide) is a "smarter `cd`". It
keeps a database of directories ranked by **frecency** (how often plus how
recently you visit them). Instead of typing a full path you type a fragment
and it jumps to the best match, or lets you pick from a list.

## How this repo uses it

- Installed with `mise use --global zoxide` (`install.ps1`, Windows and
  Linux). Rerunning it is a no-op unless a newer release exists.
- **No shell hook.** `zoxide init` is not added to `$PROFILE` / `~/.bashrc`,
  so the shell has no `z` / `zi` commands and a shell `cd` records nothing.
- The database is fed **only from yazi**: `yazi/init.lua` enables the
  zoxide plugin's `update_db`, which runs `zoxide add <dir>` on every
  directory you enter inside yazi.
- Jump from yazi with `g z` or `Z`. See [`../yazi/README.md`](../yazi/README.md).

## Inside yazi (`g z` / `Z`)

The list opens in fzf with `--exact` matching. Keys are in
[`../fzf/README.md`](../fzf/README.md).

| Key              | Action                                       |
| ---------------- | -------------------------------------------- |
| type text        | Filter the list (exact substring, not fuzzy) |
| `Enter`          | Jump to the selected directory               |
| `Esc` / `Ctrl+C` | Cancel                                       |

With an empty database yazi shows "No directory history found". Browse a
few folders in yazi first.

## Command line

The commands work from any shell, even without the hook.

| Command                   | Action                                    |
| ------------------------- | ----------------------------------------- |
| `zoxide query -l`         | List all recorded directories, best first |
| `zoxide query -ls`        | Same, with scores                         |
| `zoxide query <words>`    | Print the best match for those words      |
| `zoxide query -i`         | Pick a directory with fzf and print it    |
| `cd (zoxide query -i)`    | pwsh: pick and `cd` there                 |
| `cd "$(zoxide query -i)"` | bash: pick and `cd` there                 |
| `zoxide add <path>`       | Add a directory or bump its rank          |
| `zoxide remove <path>`    | Remove a directory from the database      |
| `zoxide edit`             | Edit the database interactively           |

## Useful environment variables

From `zoxide --help`. None are set by this repo.

| Variable           | Effect                                                |
| ------------------ | ----------------------------------------------------- |
| `_ZO_DATA_DIR`     | Where the database is stored                          |
| `_ZO_EXCLUDE_DIRS` | Directory globs never recorded                        |
| `_ZO_MAXAGE`       | Total age after which old entries start being deleted |
| `_ZO_FZF_OPTS`     | Flags for fzf (yazi's plugin sets its own)            |
