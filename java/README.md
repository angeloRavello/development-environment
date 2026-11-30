# java

Eclipse Temurin JDKs installed side by side with mise. Which majors and which
one is the default come from `application.properties` (same on both OSes):

```
JAVA__VERSIONS=8,11,17,21,25
JAVA__DEFAULT=25
```

- `JAVA__VERSIONS`: comma-separated Temurin majors (positive integers, spaces
  allowed, duplicates ignored, order irrelevant).
- `JAVA__DEFAULT`: must be one of them. It is the global `mise` default
  (what `java`/`javac` resolve to) and what `JAVA_HOME` points at.
- Both are required; `prereq.ps1`/`prereq.sh` ask for them and `main.ps1`
  validates them. After editing, run `pwsh ./main.ps1 -Tool java`.
- The other versions are there for projects that pin a version in their own
  `mise.toml`.

## JAVA_HOME

`install.ps1` sets the **user** variable `JAVA_HOME` (no admin; Windows
registry / `~/.profile` on Linux) to mise's per-major link for the default,
`~/.local/share/mise/installs/java/temurin-<DEFAULT>`. That entry is a
junction (Windows) / symlink (Linux) mise keeps pointing at the newest patch,
so a patch upgrade never needs a `JAVA_HOME` change. Open a new terminal to
pick it up. If the link is missing, it falls back to the concrete patch
directory (with a warning).

## Dropping a version

Removing a major from `JAVA__VERSIONS` does **not** uninstall it (removing a
whole JDK is destructive). The install log prints a `WARN` listing every
installed major no longer in the list, with the exact commands, e.g.
`mise uninstall java@temurin-17.0.21.1+2`. Run them if you want the space back.
## Versions

| Command | Action |
| --- | --- |
| `java -version` | Global default (`JAVA__DEFAULT`) |
| `mise ls java` | Every installed JDK |
| `mise where java@temurin-17` | Install path of the newest Temurin 17 |
| `mise use java@temurin-17` | Pin Temurin 17 for the current project (writes `mise.toml`) |
| `mise exec java@temurin-11 -- java -version` | Run one command with another JDK |

### Updates: two patches per major

`mise install java@temurin-<N>` always resolves to the newest patch
published. Rerunning `install.ps1` installs a new patch when one ships, and
then keeps only the **two newest patches of each major**:

- the current one (what `temurin-<N>` resolves to), and
- the previous one, as a fallback if the new patch breaks something.

Anything older is removed with `mise uninstall`. A project pinned to an
exact old patch (e.g. `temurin-17.0.20+8`) loses it, so pin to the major
(`temurin-17`) instead.

Do **not** run `mise prune java`. Only the default is in the global config,
so prune would delete every other major entirely.

## Certificates

For corporate proxies or internal CAs that Java must trust.

| Step | Action |
| --- | --- |
| 1 | Copy the certificate(s) into `~/.config/java/certs` (Windows: `%USERPROFILE%\.config\java\certs`) |
| 2 | Run `pwsh java/install.ps1` (or the full bootstrap) |

- Accepted: `.crt`, `.cer`, `.pem`, `.der`, PEM (text) or DER (binary).
  A PEM file with several certificates (root + intermediate) imports each
  one.
- They are imported into the `cacerts` truststore of **every** installed
  JDK, including each new patch installed later. You only add a
  certificate once.
- Alias in the truststore: `devenv-<file name>`, lowercased (plus `-1`,
  `-2`, ... for multi-cert files).
- Sync, not just import:

  | Situation | What happens |
  | --- | --- |
  | New file | Added |
  | File content changed | Replaced |
  | File deleted | Removed from every JDK |
  | Unchanged | Skipped |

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

`neovim/config/lua/plugins/java.lua` discovers the installed Temurin majors
(the `temurin-<N>` links under mise's `installs/java`) and registers each as
a jdtls runtime (`JavaSE-1.8` for 8, `JavaSE-<N>` otherwise), so it follows
the newest patch and whatever `JAVA__VERSIONS` installed. The runtime marked
default is the one `JAVA_HOME` points at, else the highest. jdtls itself runs
on the highest installed major >= 21 (a jdtls requirement; a warning is shown
when there is none) and therefore also trusts these certificates.
