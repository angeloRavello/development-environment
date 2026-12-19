# VS Code profiles — cheat sheet

**English** · [Español](README.es.md)

Optional tool: not in the menu's `A` or `-All`. `pwsh ./main.ps1 -Tool vscode`
installs VS Code only when it is missing (Windows: Microsoft's per-user
setup, no admin; Linux: the official `.tar.gz` in `INSTALL_DIR/vscode`), then
sets up Java/Maven, adds two profiles and turns off Workspace Trust. An existing VS Code is never
reinstalled, and VS Code keeps updating itself. **Close every VS Code window
before running it**: a running VS Code overwrites the profile list, so the
profiles are skipped with a WARN.

## Profiles

| Profile      | Extensions               | What is off                                                                                                                                                     | Use it for                                |
| ------------ | ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------- |
| `Default`    | Yours                    | Nothing (only Workspace Trust and telemetry, see below)                                                                                                         | Everyday work                             |
| `Lite`       | None (its own empty set) | AI (chat, inline suggestions), git, extension update checks, recommendations, minimap, breadcrumbs, task/npm detection, TypeScript type downloads, welcome page | Reading code: starts fast, minimum memory |
| `NoAI-NoGit` | Shared with `Default`    | AI (chat, inline suggestions) and git                                                                                                                           | Normal work without AI or git             |

The settings come from `vscode/settings/lite.json` and
`vscode/settings/no-ai-no-git.json`. Re-running the stage sets those keys
again and leaves your other settings alone. `NoAI-NoGit` starts with a copy
of your `Default` settings (font, theme) when the stage creates it; later
changes in `Default` do not reach it.

## Switch profile

| How                                                                 | Action                                                              |
| ------------------------------------------------------------------- | ------------------------------------------------------------------- |
| `code --profile Lite <folder>`                                      | Open a folder with the `Lite` profile                               |
| `code --profile NoAI-NoGit <folder>`                                | Open a folder with the `NoAI-NoGit` profile                         |
| `code --profile Default <folder>`                                   | Back to your normal profile                                         |
| `Ctrl+Shift+P` > `Profiles: Switch Profile...`                      | Switch the current window                                           |
| Gear icon (bottom left) > `Profiles` > pick one                     | The same, with the mouse                                            |
| `code --profile Lite --disable-extensions <folder>`                 | Even lighter: every extension off for that window                   |

VS Code remembers the profile per folder: open a folder once with
`--profile Lite` and it opens with `Lite` from then on, until you switch it.
The current profile's name shows on the gear icon.

## Java and Maven

The `Default` profile (and so `NoAI-NoGit`, which shares its extensions)
gets Red Hat's Java extension (`redhat.java`, the jdtls language server) plus
Maven, Debugger, Test Runner and Project Manager for Java. The same JDK setup
as Neovim: every mise JDK as a runtime (`java.configuration.runtimes`, the
`JAVA_HOME` one as default), jdtls on the highest JDK >= 21 with a 1G heap
(`JDTLS_XMX` to change it), Maven = mise's `mvn` on PATH, Red Hat telemetry
off. `Lite` has no extensions: Java there is only colors (see below).

jdtls starts in **LightWeight** mode (`java.server.launchMode`): syntax only
(colors, outline, folding, go to symbol in the file), no Maven import, no
build. Opening a folder of microservices costs one small process.

| How                                                              | Action                                                                      |
| ---------------------------------------------------------------- | --------------------------------------------------------------------------- |
| `Ctrl+Shift+P` > `Java: Switch to Standard Mode`                 | Full jdtls now: imports the Maven projects, builds, refactors, debug, tests |
| `{ }` Java icon in the status bar                                | The same, with the mouse                                                    |
| `Ctrl+Shift+P` > `Developer: Reload Window`                      | Back to LightWeight (not verified here)                                     |
| `"java.server.launchMode": "Standard"` in a workspace's settings | That workspace always starts in Standard mode                               |
| `Ctrl+Shift+P` > `Java: Clean Java Language Server Workspace`    | jdtls lost: wipe its cache and re-import                                    |

## Read code without a language server

Coloring does not need jdtls: VS Code colors keywords, strings, comments,
class and method names in their declarations, annotations and types with
its built-in Java grammar. What only a language server adds is semantic
coloring (a field vs a local variable, a static call) and navigation across
files. So:

| Want                                      | Use                                                                 |
| ----------------------------------------- | ------------------------------------------------------------------- |
| Colors only, nothing else running         | `code --profile Lite <folder>`                                      |
| Colors + outline, still light             | `Default` profile, LightWeight (as installed)                       |
| Everything                                | `Default` profile + `Java: Switch to Standard Mode`                 |

## Workspaces: several microservices and repos

A `.code-workspace` file lists folders from anywhere on disk (each one a
root in the Explorer, its own git repo):

```json
{
  "folders": [
    { "path": "ms-customers" },
    { "path": "ms-orders" },
    { "path": "D:/work/shared/common-lib" }
  ],
  "settings": {
    "java.import.exclusions": [
      "**/node_modules/**",
      "**/.metadata/**",
      "**/archetype-resources/**",
      "**/META-INF/maven/**",
      "**/ms-orders/**"
    ]
  }
}
```

Relative paths are relative to the `.code-workspace` file. Open it with
`code <name>.code-workspace` (or `File > Open Workspace from File...`).

| Want                                                   | How                                                                                  |
| ------------------------------------------------------ | ------------------------------------------------------------------------------------ |
| Add a folder from anywhere                             | `File > Add Folder to Workspace...`, then `File > Save Workspace As...`              |
| Take a folder out completely                           | Right-click its root in the Explorer > `Remove Folder from Workspace`                |
| Keep it visible but out of jdtls (Standard mode)       | Add `**/<folder>/**` to `java.import.exclusions` in the workspace's `settings`       |
| Switch between sets of services                        | One `.code-workspace` file per set (e.g. `payments.code-workspace`)                  |

`java.import.exclusions` replaces the default list, so keep its four
default entries (above) when you add yours. In Standard mode jdtls imports
every Maven project of every folder that is not excluded: with many
services, exclude the ones you are not touching.

## Workspace Trust is off

`security.workspace.trust.enabled` is `false` in the `Default` profile's
`settings.json` (an application setting: it applies to every profile). VS Code
no longer asks "Do you trust the authors of the files in this folder?" and
never opens a folder in Restricted Mode. The cost: tasks, debug configs and
extensions run in **any** folder you open, including a repo you just
downloaded. To turn it back on, set it to `true` in `Settings`.

Telemetry is off too (`telemetry.telemetryLevel: off`,
`workbench.enableExperiments: false`, `vscode/settings/default.json`).

## Remove a profile

`Ctrl+Shift+P` > `Profiles: Delete Profile...` and pick it (or Gear icon >
`Profiles`, the profile, `Delete`). Running the stage again recreates it.
