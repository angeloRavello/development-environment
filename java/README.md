# java

Eclipse Temurin JDK 8, 11, 17, 21 and 25 installed side by side with mise.
25 is the global default. The rest are there for projects that pin a
version in their own `mise.toml`.

## Versions

| Command | Action |
| --- | --- |
| `java -version` | Global default (Temurin 25) |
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

Do **not** run `mise prune java`. Only `temurin-25` is in the global
config, so prune would delete 8, 11, 17 and 21 entirely.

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

`neovim/config/lua/plugins/java.lua` registers all five JDKs as jdtls
runtimes with `mise where`, so it always follows the newest patch. jdtls
itself runs on Temurin 25 and therefore also trusts these certificates.
