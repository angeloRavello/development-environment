# java

**English** · [Español](README.es.md)

JDKs installed side by side with mise: Eclipse Temurin downloads, or JDKs you
already have on disk. Which majors and which one is the default come from
`application.properties` (same on both OSes):

```
JAVA__VERSIONS=8,11,17,21,25
JAVA__DEFAULT=25
JAVA__LOCAL_PATHS=
```

- `JAVA__VERSIONS`: comma-separated majors (positive integers, spaces
  allowed, duplicates ignored, order irrelevant). The single source of truth:
  a major not in this list is not kept.
- `JAVA__DEFAULT`: must be one of them. It is the global `mise` default
  (what `java`/`javac` resolve to) and what `JAVA_HOME` points at.
- `JAVA__LOCAL_PATHS`: optional, may be empty - see "Local JDKs" below.
- The first two are required; `prereq.ps1`/`prereq.sh` ask for them and
  `main.ps1` validates them. After editing, run `pwsh ./main.ps1 -Tool java`.
- The other versions are there for projects that pin a version in their own
  `mise.toml`.

## JAVA_HOME

`install.ps1` sets the **user** variable `JAVA_HOME` (no admin; Windows
registry / `~/.profile` on Linux) to mise's per-major link for the default:

- downloaded default: `~/.local/share/mise/installs/java/temurin-<DEFAULT>`,
  a junction (Windows) / symlink (Linux) mise keeps pointing at the newest
  patch, so a patch upgrade never needs a `JAVA_HOME` change;
- local default: `~/.local/share/mise/installs/java/local-<DEFAULT>`, the
  link to your directory (the link is used for consistency with the
  downloaded case, so `JAVA_HOME` keeps working if you later move the JDK and
  relink).

Open a new terminal to pick it up. If a downloaded link is missing, it falls
back to the concrete patch directory (with a warning).

## Local JDKs: `JAVA__LOCAL_PATHS`

Use a JDK you already have (company image, vendor build, ...) instead of a
Temurin download.

```
JAVA__LOCAL_PATHS=C:\developmentApps\jdk-21.0.2;C:\developmentApps\jdk-8u402
```

- `;`-separated on both OSes; spaces around items are trimmed, empty items
  ignored. Each item is an absolute path to a JDK home (the folder with
  `bin/java`). `prereq` validates that when you type it.
- The major is detected per path: `release` file (`JAVA_VERSION="1.8.0_402"` is
  8, `"21.0.2"` is 21, `"25"` is 25), else `bin/java -version`.
- That major **must be in `JAVA__VERSIONS`** (otherwise the stage fails before
  installing anything: the list is the single source of truth) and two paths
  may not share a major.
- For that major nothing is downloaded. `mise link --force java@local-<N>
  <path>` registers it (a junction on Windows, a symlink on Linux, under
  `~/.local/share/mise/installs/java/local-<N>`). The link is only
  re-created when it points somewhere else.
- mise never modifies or deletes your directory. `mise uninstall` of a linked
  version removes only the link: checked on a throwaway copy (a fake JDK linked
  as `java@zz-test-99` and uninstalled; the link was gone, the target and its
  files intact).
- Certificates: your JDK's `cacerts` is modified in place (only `devenv-*`
  entries, see Certificates). If the location is read-only the stage logs a
  `WARN` and continues.
- If `JAVA__DEFAULT`'s major is local, `mise use --global java@local-<N>` is
  the default and `JAVA_HOME` is the `local-<N>` link.

## Dropping a version

`install.ps1` frees disk space: after the wanted JDKs are installed/linked, the
default is set and `JAVA_HOME` is written, it uninstalls (`mise uninstall
java@<exact version>`, logged per version):

| What                                                                                             | Why                                                   |
| ------------------------------------------------------------------------------------------------ | ----------------------------------------------------- |
| every `temurin-<N>.*` whose major is not in `JAVA__VERSIONS`                                     | dropped                                               |
| every `temurin-<N>.*` of a major covered by a `JAVA__LOCAL_PATHS` path                           | superseded: you chose the local JDK                   |
| every `local-<N>` link whose major left `JAVA__VERSIONS`, or whose path left `JAVA__LOCAL_PATHS` | stale link (only the link goes, never your directory) |

Safety rails:

- Only names starting `temurin-` or `local-` are ever touched. A JDK mise got
  from elsewhere (e.g. `zulu-17...`) stays.
- Whatever the default resolves to is never in the list.
- Nothing is uninstalled if an install/link failed (the stage stops first).
- One failed uninstall is a `WARN`; the rest continue. Run the printed command
  by hand.
- A major that returns to `JAVA__VERSIONS` is simply downloaded again.

The plan is the pure function `Get-JavaUninstallPlan` in `install.ps1`.
## Versions

| Command                                      | Action                                                      |
| -------------------------------------------- | ----------------------------------------------------------- |
| `java -version`                              | Global default (`JAVA__DEFAULT`)                            |
| `mise ls java`                               | Every installed JDK                                         |
| `mise where java@temurin-17`                 | Install path of the newest Temurin 17                       |
| `mise use java@temurin-17`                   | Pin Temurin 17 for the current project (writes `mise.toml`) |
| `mise exec java@temurin-11 -- java -version` | Run one command with another JDK                            |

### Updates: two patches per major

`mise install java@temurin-<N>` always resolves to the newest patch
published. Rerunning `install.ps1` installs a new patch when one ships, and
then keeps only the **two newest patches of each major**:

- the current one (what `temurin-<N>` resolves to), and
- the previous one, as a fallback if the new patch breaks something.

Anything older is removed with `mise uninstall`. (Majors covered by a local JDK are not downloaded, so this does not apply to them.) A project pinned to an
exact old patch (e.g. `temurin-17.0.20+8`) loses it, so pin to the major
(`temurin-17`) instead.

Do **not** run `mise prune java`. Only the default is in the global config,
so prune would delete every other major entirely. `install.ps1` does its own
targeted uninstalls instead (see "Dropping a version").

## Certificates

For corporate proxies or internal CAs that Java must trust.

| Step | Action                                                                                            |
| ---- | ------------------------------------------------------------------------------------------------- |
| 1    | Copy the certificate(s) into `~/.config/java/certs` (Windows: `%USERPROFILE%\.config\java\certs`) |
| 2    | Run `pwsh java/install.ps1` (or the full bootstrap)                                               |

- Accepted: `.crt`, `.cer`, `.pem`, `.der`, PEM (text) or DER (binary).
  A PEM file with several certificates (root + intermediate) imports each
  one.
- They are imported into the `cacerts` truststore of **every** installed
  JDK, including each new patch installed later. You only add a
  certificate once.
- Alias in the truststore: `devenv-<file name>`, lowercased (plus `-1`,
  `-2`, ... for multi-cert files).
- Sync, not just import:

  | Situation            | What happens           |
  | -------------------- | ---------------------- |
  | New file             | Added                  |
  | File content changed | Replaced               |
  | File deleted         | Removed from every JDK |
  | Unchanged            | Skipped                |

- Only `devenv-*` entries are touched. The certificates the JDK ships with
  are never modified.
- The folder is per machine and lives outside this repo on purpose.
  Certificates belong to the machine, not to the dotfiles. It is created
  empty on the first run.

### Check that a JDK has a certificate

```
keytool -list -alias devenv-<file name> -cacerts -storepass changeit
```

`-cacerts` works on JDK 9+. On JDK 8 use
`-keystore "$(mise where java@temurin-8)/jre/lib/security/cacerts"`.
The install log also prints, per JDK:
`Certs in <version>: added N, replaced N, removed N, unchanged N`.

## Neovim

`neovim/config/lua/plugins/java.lua` discovers the installed JDKs under mise's
`installs/java`: the `temurin-<N>` links and the `local-<N>` links of
`JAVA__LOCAL_PATHS`. Each major is registered as a jdtls runtime
(`JavaSE-1.8` for 8, `JavaSE-<N>` otherwise). If a major has both, the
`local-<N>` one wins (it is what you chose). The runtime marked default is the
one `JAVA_HOME` points at, else the highest. jdtls itself runs on the highest
installed major >= 21, local ones included (a jdtls requirement; a warning is
shown when there is none), and therefore also trusts these certificates.