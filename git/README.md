# Git

**English** · [Español](README.es.md)

What this repo configures for git, and fixes for the errors it already solves. Values checked against `git/gitconfig`, `git/install.ps1` and Git for Windows 2.49.

## How this repo installs it

- `git/install.ps1`: uses `git` if it is already on PATH; otherwise Windows downloads PortableGit into `WINDOWS__INSTALL_DIR\git` and Linux uses apt.
- `git/gitconfig` is deployed to `~/.gitconfig` by `Sync-DotLink` (the old file goes to the backup dir). Edit the tracked file, not `~/.gitconfig`, then re-run `pwsh ./main.ps1 -Tool git`.
- Per-machine values go to `~/.gitconfig.local` (not tracked), which `~/.gitconfig` includes. `git/install.ps1` writes it.

## Settings

| Key                                    | Value                                                       | Where                              | Why                                                                                                                      |
| -------------------------------------- | ----------------------------------------------------------- | ---------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| `init.defaultBranch`                   | `master`                                                    | `gitconfig`                        | Default branch for new repos                                                                                             |
| `pull.rebase`                          | `false`                                                     | `gitconfig`                        | `git pull` merges                                                                                                        |
| `core.autocrlf`                        | `input`                                                     | `gitconfig`                        | Commit LF, never convert on checkout                                                                                     |
| `core.editor`                          | `nvim`                                                      | `gitconfig`                        | Commit messages in Neovim                                                                                                |
| `core.longpaths`                       | `true`                                                      | `gitconfig`                        | Paths over 260 characters on Windows (Maven `target/`, `node_modules`); no-op on Linux                                   |
| `credential.helper`                    | `cache --timeout=86400`                                     | `gitconfig`                        | Caches credentials for 24 h for non-GitHub hosts                                                                         |
| `credential.https://github.com.helper` | `!gh auth git-credential`                                   | `gitconfig`                        | GitHub (and gist) auth always through the GitHub CLI; see `gh/README.md`                                                 |
| `user.name` / `user.email`             | from `GIT__NAME` / `GIT__EMAIL`                             | `~/.gitconfig.local`               | Per-machine identity from `application.properties`                                                                       |
| `http.schannelCheckRevoke`             | `best-effort`                                               | `~/.gitconfig.local`, Windows only | See troubleshooting below                                                                                                |
| `http.sslVerify`                       | `false` only when `GIT__SSL_VERIFY=false`; absent otherwise | `~/.gitconfig.local`               | Opt-in switch that turns TLS certificate verification OFF for every HTTPS remote; see "Disabling TLS verification" below |

Check where any value comes from:

```powershell
git config --show-origin --get <key>
git config --show-origin --list
```

## Troubleshooting

| Error                                                                                    | Cause                                                                                                                                                                         | Fix                                                                                                                                                                                                                                         |
| ---------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `schannel: next InitializeSecurityContext failed: CRYPT_E_NO_REVOCATION_CHECK` (Windows) | Git for Windows uses Schannel, which checks certificate revocation against the CA's CRL/OCSP servers. A proxy, firewall or no network blocks them and the TLS handshake fails | Already set by `git/install.ps1`: `http.schannelCheckRevoke=best-effort` in `~/.gitconfig.local`. Revocation is still checked when the servers answer; only an unreachable server is ignored. Safer than `false`, which turns the check off |
| Same, before running the git stage                                                       | `~/.gitconfig.local` not written yet                                                                                                                                          | One-off: `git config --global http.schannelCheckRevoke best-effort` (the next git stage replaces `~/.gitconfig`, by then the value is in `.gitconfig.local`)                                                                                |
| `Filename too long` (Windows)                                                            | Path over 260 characters                                                                                                                                                      | `core.longpaths = true` is already in `gitconfig`. Other tools also need the OS flag `LongPathsEnabled` (admin); `main.ps1` reports its state                                                                                               |
| `git push` asks for user/password on GitHub                                              | Not logged in to `gh`, or `~/.gitconfig` is an old copy                                                                                                                       | `gh auth status`; `gh auth login -h github.com -p https -w`; re-run `pwsh ./main.ps1 -Tool git`                                                                                                                                             |
| `Author identity unknown` / wrong author                                                 | `GIT__NAME` / `GIT__EMAIL` missing, or the git stage has not run                                                                                                              | Fill them in `application.properties` (or re-run `prereq`), then `pwsh ./main.ps1 -Tool git`                                                                                                                                                |
| A `git config --global` change disappeared                                               | `~/.gitconfig` is redeployed from `git/gitconfig`                                                                                                                             | Put shared settings in `git/gitconfig`; per-machine ones in `~/.gitconfig.local` (`git config --file ~/.gitconfig.local <key> <value>`)                                                                                                     |

Do not put `http.schannelCheckRevoke = best-effort` in the shared `gitconfig`: it is a Git for Windows value, and upstream git on Linux parses the key as a boolean and exits with "bad boolean config value".

## Disabling TLS verification (`GIT__SSL_VERIFY`)

`GIT__SSL_VERIFY=true|false` in `application.properties` (required, case-insensitive, default `true`; `prereq` asks for it).

- `false`: `git/install.ps1` writes `http.sslVerify = false` to `~/.gitconfig.local` and logs a WARN on every run. Git then accepts ANY certificate for EVERY HTTPS remote, so credentials and code are exposed to man-in-the-middle attacks. The tracked `git/gitconfig` is never touched.
- `true`: the next git stage removes `http.sslVerify` from `~/.gitconfig.local` if present (`git config --file ~/.gitconfig.local --unset-all http.sslVerify`).
- To turn verification back on: set `GIT__SSL_VERIFY=true` in `application.properties` (or answer `true` when `prereq` asks), then `pwsh ./main.ps1 -Tool git`. Check with `git config --show-origin --get http.sslVerify` (no output = default, verification on).
- A key missing from an old `application.properties` is treated as `true` with a WARN; re-run `prereq`.

Safer options first: on Windows, Schannel already uses the Windows certificate store (so a corporate CA installed there just works); otherwise trust the CA with `git config --file ~/.gitconfig.local http.sslCAInfo <ca-bundle.pem>`, or disable verification for one host only with `git config --file ~/.gitconfig.local http.https://host.example/.sslVerify false`.
