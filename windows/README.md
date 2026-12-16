# Windows 11 Pro: developer workstation tuning (no admin)

**English** · [Español](README.es.md)

Cheat sheet for cutting background resource usage and getting control over what runs, **using only per-user settings**. Nothing here needs an elevated prompt or UAC consent: every step is the Settings app, an app's own settings, or `HKCU`. Researched 2026-11-30 against Microsoft Learn / Support pages (see "Sources"); checked on Windows 11 build 10.0.26300 from a non-elevated session.

Conventions:

- **(managed)** = Group Policy / Intune can override or lock it on a corporate machine. If a toggle is greyed out or reverts after a reboot, that is policy, not a bug: ask IT instead of fighting it.
- Settings paths are for Windows 11 24H2/25H2. Microsoft moves pages between releases; use the Settings search box if a path is off.
- Machine-wide changes (Dev Drive, Defender exclusions, long paths, hibernation, services, Developer Mode, sudo) need admin and are deliberately out of scope.

## Guides

| Guide                                           | Covers                                                                                                                    |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| [Windows settings](system/README.md)            | Startup and background apps, power, visual effects, privacy, Start/taskbar/search, storage, developer settings, measuring |
| [Microsoft Edge](edge/README.md)                | Startup boost, background apps, efficiency mode, the Teams side chat, Edge tabs in Alt+Tab                                |
| [Microsoft Teams](teams/README.md)              | Auto-start, efficiency mode, link opening, lighter meetings                                                               |
| [OneDrive](onedrive/README.md)                  | Stop it from starting at sign-in                                                                                          |
| [WSL2](wsl/README.md)                           | Cap memory and CPU with `.wslconfig`                                                                                      |
| [Cloud PC / Remote Desktop](cloud-pc/README.md) | Reduce the delay of a remote session                                                                                      |

## Quick checklist (ordered by impact)

1. Measure first: Task Manager > Startup apps and Processes, sorted by Memory/CPU/Disk. Fix the top offenders, not everything ([Measuring](system/README.md#8-measuring)).
2. Disable unneeded startup apps: Settings > Apps > Startup (or `optimize.ps1 -DisableStartup`).
3. Stop [OneDrive](onedrive/README.md), [Teams](teams/README.md) and [Edge](edge/README.md) from auto-starting or running in the background; no Teams side chat in Edge, efficiency mode on in Edge and Teams.
4. Set per-app background permissions to Never for apps you do not need notifications from ([Windows settings](system/README.md#1-startup-apps-and-background-apps)).
5. Set Power mode to Best performance when plugged in: Settings > System > Power & battery.
6. Run `pwsh ./main.ps1 -Tool windows-optimize` (the tweak table below): transparency, animations, privacy, Start suggestions, file extensions, hidden files.
7. Search indexing: keep Classic mode; exclude dev folders (`node_modules`, `target`, `.git`, `.m2`, `.gradle`).
8. Optional diagnostic data off. (managed)
9. Turn off Widgets and search highlights: the script cannot ([Windows settings](system/README.md#5-start-taskbar-notifications-search)).
10. Windows Terminal as default terminal.
11. WSL2 (if used): cap `memory` / `processors` ([WSL2](wsl/README.md)).
12. Free disk: Storage Sense on; clear `%TEMP%`.
13. Review your own autostart entries with Autoruns (view-only is enough); disable, do not delete.
14. Leave the page file, SysMain, Windows Search, Windows Update and Defender alone (see "Do not do").

## Script: `optimize.ps1`

Applies the per-user registry tweaks below, idempotently. It only writes under `HKCU` (each key verified writable without elevation). It runs standalone, or from `main.ps1` as two optional "Other installs" entries (never part of `-All` or the menu's `A`):

| main.ps1 entry                                                | Runs                                                      |
| ------------------------------------------------------------- | --------------------------------------------------------- |
| `windows-optimize` (`pwsh ./main.ps1 -Tool windows-optimize`) | `optimize.ps1`: every tweak in the table below            |
| `edge-tabs` (`pwsh ./main.ps1 -Tool edge-tabs`)               | `optimize.ps1 -Tweak EdgeTabsAltTab`: only the Edge tweak |

 Every value it changes is saved first to `<WINDOWS__BACKUP_DIR>/<timestamp>/windows-optimize.json` (the backup dir from `application.properties`).

| Command                                                          | Action                                                            |
| ---------------------------------------------------------------- | ----------------------------------------------------------------- |
| `pwsh windows/optimize.ps1 -WhatIf`                              | Preview, change nothing                                           |
| `pwsh windows/optimize.ps1`                                      | Apply the tweaks                                                  |
| `pwsh windows/optimize.ps1 -Tweak EdgeTabsAltTab,FileExtensions` | Apply only these tweaks (names from the Tweak column below)       |
| `pwsh windows/optimize.ps1 -ListStartup`                         | List sign-in startup entries and their state                      |
| `pwsh windows/optimize.ps1 -DisableStartup OneDrive,Steam`       | Disable startup entries, same switch as Settings > Apps > Startup |
| `pwsh windows/optimize.ps1 -Restore <file>.json`                 | Put back the exact previous values                                |

### What each tweak does

All values live under `HKCU\Software\Microsoft\Windows\CurrentVersion` (abbreviated `CV`). Each one is the registry form of a Settings toggle, so you can also check or undo it there. Sign out and back in afterwards (or restart Explorer) for the Start and Explorer changes to apply.

| Tweak                  | Registry value (set to)                                                   | What it does                                                                                                             | How it helps                                                                                                                          |
| ---------------------- | ------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------- |
| `AdvertisingId`        | `CV\AdvertisingInfo` `Enabled` (0)                                        | Turns off the advertising ID (Settings > Privacy & security > General)                                                   | Apps can no longer build a cross-app ad profile of you                                                                                |
| `TailoredExperiences`  | `CV\Privacy` `TailoredExperiencesWithDiagnosticDataEnabled` (0)           | No tips, ads and offers personalised from your diagnostic data                                                           | Less promotional content and less use of your data                                                                                    |
| `Transparency`         | `CV\Themes\Personalize` `EnableTransparency` (0)                          | Turns off acrylic/blur transparency effects                                                                              | Less GPU/CPU compositing work; the UI feels a bit snappier, mostly on laptops and integrated GPUs                                     |
| `RecentFiles`          | `CV\Explorer\Advanced` `Start_TrackDocs` (0)                              | No recently opened files in Start, Explorer's Home and jump lists                                                        | Less tracking and clutter; old file paths are no longer shown                                                                         |
| `StartRecommendations` | `CV\Explorer\Advanced` `Start_IrisRecommendations` (0)                    | No tips, shortcuts and new apps in Start's "Recommended" area                                                            | Cleaner Start menu, fewer promotions                                                                                                  |
| `AccountNotifications` | `CV\Explorer\Advanced` `Start_AccountNotifications` (0)                   | No Microsoft account nags (backup, sign-in) on Start's profile menu                                                      | Fewer interruptions                                                                                                                   |
| `FileExtensions`       | `CV\Explorer\Advanced` `HideFileExt` (0)                                  | Explorer shows file extensions (`.ps1`, `.exe`, `.json`)                                                                 | You always see the real file type: safer, and essential for development                                                               |
| `HiddenFiles`          | `CV\Explorer\Advanced` `Hidden` (1)                                       | Explorer shows hidden files and folders (`.git`, `.config`, `AppData`)                                                   | Dotfiles and config folders are visible without changing views                                                                        |
| `EdgeTabsAltTab`       | `CV\Explorer\Advanced` `MultiTaskingAltTabFilter` (3)                     | Alt+Tab and Snap Assist list only open windows, not every Edge tab (Settings > System > Multitasking: "Don't show tabs") | Alt+Tab stays short and switches apps, not browser tabs                                                                               |
| `MinimizeAnimation`    | `HKCU\Control Panel\Desktop\WindowMetrics` `MinAnimate` ("0", text value) | No animation when a window is minimized or maximized; applies after signing out and back in                              | Instant window state changes. Over Remote Desktop every animated frame is encoded and sent, so this also cuts traffic and visible lag |
| `TaskbarAnimations`    | `CV\Explorer\Advanced` `TaskbarAnimations` (0)                            | No taskbar animations (button slide-ins, thumbnail fades)                                                                | Snappier taskbar; fewer frames to send in a remote session                                                                            |
| `TipsNotifications`    | `CV\ContentDeliveryManager` `SubscribedContent-338389Enabled` (0)         | No "tips and suggestions" notifications                                                                                  | Fewer interruptions and promotional pop-ups                                                                                           |
| `StartSuggestions`     | `CV\ContentDeliveryManager` `SystemPaneSuggestionsEnabled` (0)            | No app suggestions (promoted apps) in Start                                                                              | Cleaner Start menu, no ads                                                                                                            |

`EdgeTabsAltTab`: the meaning of `3` comes from community documentation (Winaero, ElevenForum), not from Microsoft. After applying it, check that Settings > System > Multitasking shows "Don't show tabs".

Widgets is not in the script: Windows blocks non-elevated writes to its registry value (`TaskbarDa`). Use the Settings toggle ([Windows settings](system/README.md#5-start-taskbar-notifications-search)). `core.longpaths` for Git is in this repo's `git/gitconfig`.

### What the script cannot do

Settings inside Edge and Teams (efficiency mode, the Teams side chat, sleeping tabs) are not scriptable without admin: see "What a script can do" in [Edge](edge/README.md#5-what-a-script-can-do) and [Teams](teams/README.md#5-what-a-script-can-do). Edge's and OneDrive's sign-in entries are normal `Run` entries, so `-DisableStartup` handles them; new Teams uses a startup task, which it does not handle: turn that one off by hand.

## Do not do

- **Do not run "debloat" or "tweak" scripts** that mass-remove apps, edit dozens of registry keys or block telemetry hosts. They break Windows Update, Store or Defender and are often reverted by updates.
- **Do not try to disable Windows Update, Defender, Firewall, SmartScreen or UAC** to "save resources".
- **Do not change the page file**; leave it system managed.
- **Do not run registry "cleaners", "RAM optimizers" or "booster" suites.**
- **Do not uninstall Edge or WebView2**: Widgets, Teams, Office and many dev tools depend on them. Stop auto-start instead.
- **Do not hand-edit policy-managed values on a corporate laptop**; they revert or flag the device.

## Sources

Read in full (fetched):

- https://learn.microsoft.com/en-us/windows/wsl/wsl-config
- https://learn.microsoft.com/en-us/windows/client-management/manage-recall
- https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization
- https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-search
- https://learn.microsoft.com/en-us/sysinternals/downloads/autoruns
- https://support.microsoft.com/en-us/windows/configure-startup-applications-in-windows-115a420a-0bff-4a6f-90e0-1934c844e473
- https://support.microsoft.com/en-us/topic/4f32dffe-b97c-40e8-a790-3ca10373a1ef (Manage background activity for apps in Windows)
- https://support.microsoft.com/en-us/windows/manage-drive-space-with-storage-sense-654f6ada-7bfc-45e5-966b-e24aded96ad5
- https://support.microsoft.com/en-us/windows/search-indexing-in-windows-10-da061c83-af6b-095c-0f7a-4dfecda4d15a
- https://support.microsoft.com/en-us/edge/get-help-with-startup-boost

From search results only (secondary):

- https://support.microsoft.com/en-au/windows/power-settings-in-windows-11-0d6a2b6b-2e87-4611-9980-ac9ea2175734 (Power mode)
- https://support.microsoft.com/en-us/topic/b0e1a1c1-bd62-462c-9ed5-5938b9c649f0 (Web links from Outlook emails and Teams chats open in Microsoft Edge)
- https://support.microsoft.com/en-us/edge/learn-about-performance-features-in-microsoft-edge (Efficiency mode, sleeping tabs)
- https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/hubssidebarenabled (`HubsSidebarEnabled` policy)
- https://learn.microsoft.com/en-us/answers/questions/4417715/how-to-disable-gpu-hardware-acceleration-in-the-ne (no GPU acceleration toggle in new Teams)
- https://support.microsoft.com/en-us/office/change-settings-in-teams-b506e8f1-1a96-4cf1-8c6b-b6ed4f424bc7 (Teams Efficiency mode: Settings > General)
- https://github.com/plinklabs/Anchor/issues/405 (standard users get read-only access to `HKCU\Software\Policies`)
- https://jpassing.com/2021/08/09/using-registry-based-group-policies-in-applications/ (same: the Policies key is not writable without admin)
- Local checks on Windows 11 10.0.26300, non-elevated: registry values, write access to every key `optimize.ps1` touches.
