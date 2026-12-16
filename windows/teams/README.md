# Microsoft Teams: lighter on a low-resource PC

**English** · [Español](README.es.md)

Per-user settings for new Teams, no admin. Back to the [Windows guide index](../README.md).
Labels vary between Teams versions. **(managed)** = your company can set or
lock it, mostly for work accounts.

## 1. Stop it from starting on its own

| Setting               | How                                                                       | Notes                                                        |
| --------------------- | ------------------------------------------------------------------------- | ------------------------------------------------------------ |
| Windows startup entry | Settings > Apps > Startup > Microsoft Teams Off                           | Work and personal Teams may appear as two entries. (managed) |
| Teams' own auto-start | Teams > Settings > General > "Auto-start Teams" Off                       | The same switch as the line above, seen from Teams           |
| Quit when closed      | Teams > Settings > General > "On close, keep the application running" Off | Otherwise closing the window leaves it running in the tray   |

## 2. Efficiency mode, always

| Setting         | How                                                                        | Notes                                                                                                                                                                                                                          |
| --------------- | -------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Efficiency mode | Teams > Settings > General > Efficiency mode: "Always use efficiency mode" | The options are "Never use efficiency mode", "Always use efficiency mode" and "Use only when resources are low" (default). "Always" reduces CPU and memory use all the time, not only when Teams detects a low-resource device |

Re-check it after reinstalling Teams or moving to a new Cloud PC: it is a
per-user Teams setting that starts at the default again.

## 3. Links

| Setting                            | How                                                                               | Notes                                                                   |
| ---------------------------------- | --------------------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| Open links in your default browser | Teams > Settings > Files and links > "Link open preference": your default browser | Also changes Outlook: the choice is shared between both apps. (managed) |
| Keep Edge, without the side chat   | See [Edge](../edge/README.md#3-links-from-teams-the-side-chat)                    | Links open in Edge without a second copy of the chat                    |

## 4. Lighter meetings

| Setting            | How                                 | Why                                   |
| ------------------ | ----------------------------------- | ------------------------------------- |
| Background effects | Off when you do not need them       | They use CPU and GPU all meeting long |
| Incoming video     | Turn it off when you do not need it | Less decoding and less network        |

New Teams has no "Disable GPU hardware acceleration" option; the
`desktop-config.json` edits found online are for classic Teams.

## 5. What a script can do

| Setting                          | Scriptable?                                      | How / why not                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| -------------------------------- | ------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Auto-start                       | No, by choice: use the manual steps in section 1 | New Teams is a packaged app: its auto-start is a startup task, not a `Run` entry, so `optimize.ps1 -DisableStartup` does not see it. The per-user switch is the `State` value under `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MSTeams_8wekyb3d8bbwe\TeamsTfwStartupTask` (2 = enabled). This is documented by the community, not by Microsoft, and cannot be tested from this repo, so it is left manual |
| Efficiency mode, links, meetings | No                                               | Teams keeps them in its own settings files, undocumented and rewritten by Teams; no policy for them applies per user                                                                                                                                                                                                                                                                                                                                                  |

Read-only check of the startup task value (writes nothing):

```powershell
Get-ItemProperty 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MSTeams_8wekyb3d8bbwe\TeamsTfwStartupTask' -Name State -ErrorAction SilentlyContinue
```
