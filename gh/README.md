# GitHub CLI (`gh`)

**English** · [Español](README.es.md)

Cheat sheet for authentication. Commands checked against `gh --help` at the installed version (2.100.0).

## How this repo wires it

- `gh/install.ps1` installs `gh` with mise and turns off its telemetry and update notices (`GH_TELEMETRY=false`, `GH_NO_UPDATE_NOTIFIER=1`, `GH_NO_EXTENSION_UPDATE_NOTIFIER=1`).
- `git/gitconfig` makes **git always authenticate to GitHub through gh**: `credential.https://github.com.helper` and `credential.https://gist.github.com.helper` are `!gh auth git-credential`. These are the same entries `gh auth setup-git` writes. They are tracked because `~/.gitconfig` is redeployed by `Sync-DotLink`, which would drop anything `setup-git` added there. Do not run `gh auth setup-git`; there is nothing left for it to do.
- The empty `helper =` line before it clears the generic `cache` helper for GitHub only. Other hosts still use `cache`.
- The token lives in the OS keyring (Windows Credential Manager, or the Linux keyring), not in a file.

## One-time per machine

```powershell
gh auth login -h github.com -p https -w
```

`-w` opens the browser (device code flow). Then check:

```powershell
gh auth status
git config --show-origin --get-all credential.https://github.com.helper
```

The second command must show `!gh auth git-credential` from `~/.gitconfig`.

## Authentication

| Command                                   | Action                                                                     |
| ----------------------------------------- | -------------------------------------------------------------------------- |
| `gh auth login -h github.com -p https -w` | Log in through the browser, git over HTTPS                                 |
| `gh auth status`                          | Active account, scopes, where the token is stored                          |
| `gh auth refresh -s <scope>`              | Add a scope, e.g. `read:packages`, `delete_repo`                           |
| `gh auth switch`                          | Switch the active account (several logged-in accounts)                     |
| `gh auth token`                           | Print the token (for tools that need it, e.g. `GH_TOKEN=$(gh auth token)`) |
| `gh auth logout`                          | Remove the stored token                                                    |

## Troubleshooting

| Symptom                                               | Fix                                                                                                                                                                                                                                                                                        |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `git push` asks for a username/password               | `gh auth status` (log in again); check the helper with the `git config` command above. Re-run `pwsh ./main.ps1 -Tool git` if `~/.gitconfig` is an old copy                                                                                                                                 |
| `remote: Permission denied` / missing scope           | `gh auth refresh -s repo` (or the scope named in the error)                                                                                                                                                                                                                                |
| `schannel: ... CRYPT_E_NO_REVOCATION_CHECK` (Windows) | Git cannot reach the certificate revocation servers (proxy, firewall, offline). `git/install.ps1` sets `http.schannelCheckRevoke=best-effort` in `~/.gitconfig.local`: revocation is still checked when the servers answer. Check with `git config --show-origin http.schannelCheckRevoke` |
