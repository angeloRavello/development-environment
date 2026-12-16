# maven

**English** · [Español](README.es.md)

Apache Maven, installed with mise or taken from a copy you already have.
Maven needs a JDK (`JAVA_HOME` or `java` on PATH): `main.ps1` runs the `java`
stage first.

## How it is installed

| `MAVEN__LOCAL_PATH` | What `maven/install.ps1` does                                                                                                                                                                                                          |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| empty (default)     | `mise use --global maven@latest` (registry `maven` = `aqua:apache/maven`). Then keeps only the newest mise-installed Maven and `mise uninstall`s older ones                                                                            |
| a Maven home        | validates `bin/mvn.cmd` (Windows) / `bin/mvn` (Linux), reads the version from `lib/maven-core-<version>.jar` (fallback: `mvn -v`), then `mise link --force maven@local-<version> <path>` and `mise use --global maven@local-<version>` |

`MAVEN__LOCAL_PATH` lives in `application.properties`. It is optional (the
only keys besides `JAVA__LOCAL_PATHS` that may be empty) and takes ONE
absolute path:

```
MAVEN__LOCAL_PATH=C:\developmentApps\apache-maven-3.9.9
```

- The link is a junction (Windows) / symlink (Linux) at
  `~/.local/share/mise/installs/maven/local-<version>`. It is only re-created
  when it points somewhere else, so re-runs are no-ops.
- `mise` never changes or deletes your Maven directory. `mise uninstall` of a
  linked version removes only the link (verified on a throwaway copy).
- After any change run `pwsh ./main.ps1 -Tool maven`. What is no longer
  wanted is uninstalled, after the wanted version is in place and set as the
  global default:

  | Situation  | Uninstalled                                                                                               |
  | ---------- | --------------------------------------------------------------------------------------------------------- |
  | empty path | every mise-installed Maven except the newest, and every `local-*` link left from an earlier path          |
  | path set   | every mise-installed Maven (the download is dead weight), and every `local-*` link except the current one |

  A failure on one version is a `WARN`; the rest continue. Not `mise prune
  maven`.
- Needs a JDK to verify: the last step runs `mvn -v` and only `WARN`s if there
  is none yet.

## Telemetry and update checks

Maven has no telemetry and no update check, so there is nothing to turn off.

## Commands

Verified against `mvn --help` of 3.9.9.

| Command                                     | Action                                                                  |
| ------------------------------------------- | ----------------------------------------------------------------------- |
| `mvn -v`                                    | Maven, Java and OS versions, and Maven home                             |
| `mvn -o <goal>`                             | Offline: never touch the network (fails if something is not in `~/.m2`) |
| `mvn -U <goal>`                             | Force a check for updated releases and snapshots                        |
| `mvn -pl <module> -am <goal>`               | Build one module plus the modules it depends on                         |
| `mvn -rf :<module> <goal>`                  | Resume the reactor from a module                                        |
| `mvn -T 4 <goal>` / `-T 1C`                 | Parallel build (4 threads / 1 per core)                                 |
| `mvn -DskipTests package`                   | Skip running tests (they are still compiled)                            |
| `mvn -P<profile> <goal>`                    | Activate a profile                                                      |
| `mvn -q <goal>` / `-X <goal>` / `-e <goal>` | Quiet / debug / full stack traces                                       |
| `mvn -s <file> <goal>`                      | Use another user `settings.xml` (`-gs` for the global one)              |
| `mvn dependency:tree`                       | Dependency tree (add `-Dincludes=<groupId>:<artifactId>` to filter)     |
| `mvn versions:display-dependency-updates`   | Newer versions of the dependencies                                      |
| `mvn versions:display-plugin-updates`       | Newer versions of the plugins                                           |
| `mvn help:effective-pom`                    | The pom after inheritance and profiles                                  |

## Where things live

| What                                                | Where                                                        |
| --------------------------------------------------- | ------------------------------------------------------------ |
| Local repository (downloaded artifacts)             | `~/.m2/repository` (Windows: `%USERPROFILE%\.m2\repository`) |
| User settings (mirrors, servers, proxies, profiles) | `~/.m2/settings.xml`                                         |
| Global settings                                     | `<maven home>/conf/settings.xml`                             |
| Active Maven home                                   | `mise where maven`                                           |

For a corporate proxy or internal CA, certificates go to Java, not Maven: see
[`java/README.md`](../java/README.md#certificates).
