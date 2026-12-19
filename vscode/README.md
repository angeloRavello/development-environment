# VS Code profiles — cheat sheet

**English** · [Español](README.es.md)

Optional tool: not in the menu's `A` or `-All`. `pwsh ./main.ps1 -Tool vscode`
installs VS Code only when it is missing (Windows: Microsoft's per-user
setup, no admin; Linux: the official `.tar.gz` in `INSTALL_DIR/vscode`), then
adds two profiles and turns off Workspace Trust. An existing VS Code is never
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
