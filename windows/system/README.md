# Windows settings: startup, power, privacy, search, storage

**English** · [Español](README.es.md)

Per-user Windows settings, no admin. Back to the [Windows guide index](../README.md).
Rows marked **tweak `Name`** are also applied by `optimize.ps1` (see the
[tweak table](../README.md#what-each-tweak-does)); the Settings path is listed
so you can check or undo them by hand.

## 1. Startup apps and background apps

| Setting                       | Where                                                                                                                                    | Why                                                                                                                                |
| ----------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| Startup apps toggle           | Settings > Apps > Startup (sort by Status / Startup impact)                                                                              | Apps launching at sign-in. Writes `HKCU\...\Explorer\StartupApproved`, the same switch `optimize.ps1 -DisableStartup` uses         |
| Startup apps (Task Manager)   | Ctrl+Shift+Esc > Startup apps > Disable                                                                                                  | Same list plus "Startup impact": High = CPU > 1 s or disk > 3 MB at boot                                                           |
| Per-user Startup folder       | `shell:startup` in Win+R                                                                                                                 | Shortcuts here are not always shown in Settings; delete or move the ones you do not want                                           |
| Per-app background permission | Settings > System > Power & battery > Battery usage > app "..." > Manage background activity: Always / Power optimized (default) / Never | Stops a Store/packaged app from running or waking when closed. Desktop (Win32) apps do not appear here: use the app's own settings |
| Same, from the app list       | Settings > Apps > Installed apps > app "..." > Advanced options > Background apps permissions                                            | Same switch; only shown for apps that support it                                                                                   |
| Your scheduled tasks          | `taskschd.msc` > Task Scheduler Library: tasks created by apps for your user (vendor updaters)                                           | Right-click > Disable works for tasks running as you. Tasks under `\Microsoft\Windows` or for other users need admin: leave them   |
| Other launchers               | Same Startup list, or the app's own "start on sign-in" option                                                                            | Spotify, Discord, Steam, Adobe, Docker Desktop. Edge, Teams and OneDrive: see their own guides                                     |

Notes:

- (managed) Corporate agents (VPN, EDR, backup, management) start from services/tasks; leave them.
- Rule of thumb: disable launchers, updaters, chat clients, cloud-storage clients, GPU/RGB utilities, "helper" apps. Keep audio/touchpad/security drivers and your password manager.
- Re-enabling is a single toggle, so disabling is cheap to test. Sign out/in and re-measure.

```powershell
# Read-only: what starts at sign-in for your user
pwsh windows/optimize.ps1 -ListStartup
Get-ChildItem ([Environment]::GetFolderPath('Startup'))
```

## 2. Power

| Setting               | Where                                                                                                                                            | Why                                                                                                                                                                                                |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Power mode            | Settings > System > Power & battery > Power mode ("Plugged in" and "On battery" separately): Best power efficiency / Balanced / Best performance | Best performance when plugged in stops aggressive CPU throttling during builds/indexing. Default is Balanced. Greyed out = a custom power plan is active (changing plans may need admin; leave it) |
| Sleep/screen timeouts | Settings > System > Power & battery > Screen, sleep & hibernate timeouts                                                                         | Avoid builds being interrupted by sleep                                                                                                                                                            |
| OEM utilities         | MyASUS / Armoury Crate / Dell / Lenovo Vantage                                                                                                   | May overwrite your Power mode; check there if it keeps reverting                                                                                                                                   |

## 3. Visual effects and animations

| Setting                    | Where                                                                                                                                                   | Why                                                    |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------ |
| Transparency effects       | Settings > Accessibility > Visual effects > Transparency effects. **Tweak `Transparency`**                                                              | Removes acrylic/blur compositing; small GPU/CPU saving |
| Animation effects          | Settings > Accessibility > Visual effects > Animation effects Off                                                                                       | Cuts window/menu animations; UI feels snappier         |
| Classic performance dialog | `SystemPropertiesPerformance.exe` > Adjust for best performance (or Custom: keep "Smooth edges of screen fonts" and "Show thumbnails instead of icons") | Per-user setting, no admin                             |

On a machine with plenty of RAM the gain is small: do it for snappiness. Keep font smoothing on.

## 4. Privacy and telemetry

| Setting                  | Where                                                                                           | Why                                                                                                                                                                    |
| ------------------------ | ----------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Optional diagnostic data | Settings > Privacy & security > Diagnostics & feedback > "Send optional diagnostic data" Off    | "Required" is the floor on Pro ("off" exists only on Enterprise/Education). Also turn off "Improve inking and typing" and set "Feedback frequency" to Never. (managed) |
| Delete diagnostic data   | same page > Delete diagnostic data                                                              | Cleans what was sent                                                                                                                                                   |
| Tailored experiences     | same page > Tailored experiences Off. **Tweak `TailoredExperiences`**                           | Stops tips/ads personalised from diagnostic data                                                                                                                       |
| Advertising ID           | Settings > Privacy & security > General > personalized ads Off. **Tweak `AdvertisingId`**       | Stops cross-app ad profile                                                                                                                                             |
| Activity history         | Settings > Privacy & security > Activity history, if present on your build                      | Not on every build. (managed)                                                                                                                                          |
| Copilot                  | Settings > Apps > Installed apps > Copilot > Uninstall; unpin from the taskbar                  | An ordinary per-user packaged app on 24H2/25H2                                                                                                                         |
| Recall                   | Only on Copilot+ PCs: Settings > Privacy & security > Recall & snapshots > "Save snapshots" Off | On other hardware there is nothing to turn off. Removing the component needs admin: out of scope                                                                       |

## 5. Start, taskbar, notifications, search

| Setting               | Where                                                                                                                                                                                                                               | Why                                                                                                                                                                                                             |
| --------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Start recommendations | Settings > Personalization > Start: "Show recommended files...", "Show recently added apps", "Show account-related notifications" Off. **Tweaks `RecentFiles`, `StartRecommendations`, `AccountNotifications`, `StartSuggestions`** | Less clutter and tracking in Start                                                                                                                                                                              |
| Widgets               | Settings > Personalization > Taskbar > Widgets Off                                                                                                                                                                                  | The Widgets host (WebView2) runs in the background when on. Settings only: the registry value is write-protected                                                                                                |
| Tips and suggestions  | Settings > System > Notifications > Additional settings: untick the welcome experience, "Suggest ways to get the most out of Windows", "Get tips and suggestions". **Tweak `TipsNotifications`**                                    | Cuts promos in notifications and Settings                                                                                                                                                                       |
| Taskbar animations    | **Tweak `TaskbarAnimations`** (no Settings page of its own)                                                                                                                                                                         | Snappier taskbar                                                                                                                                                                                                |
| Search highlights     | Settings > Privacy & security > Search permissions > "Show search highlights" Off                                                                                                                                                   | Removes daily Bing content in the search box. (managed)                                                                                                                                                         |
| Search indexing mode  | Settings > Privacy & security > Searching Windows > Find My Files: Classic                                                                                                                                                          | Enhanced indexes the whole PC, including dev trees                                                                                                                                                              |
| Exclude dev folders   | same page > Excluded folders > Add an excluded folder                                                                                                                                                                               | Keep `node_modules`, `target`, `.git`, `.m2`, `.gradle` and build output out of the index. If this ever shows a UAC prompt on your build, skip it: Classic mode already leaves `D:\` dev trees out of the index |

`fd`, `rg` and Neovim pickers do not use the Windows index, so excluding dev folders costs nothing.

Web results in Start: Microsoft documents only device-wide policies for this (admin). Community per-user registry values (`BingSearchEnabled`, `DisableSearchBoxSuggestions`) are undocumented and may be ignored by current builds, so they are not recommended here.

## 6. Storage

| Setting         | Where                                                                                             | Why                                                             |
| --------------- | ------------------------------------------------------------------------------------------------- | --------------------------------------------------------------- |
| Storage Sense   | Settings > System > Storage > Storage Sense On; set run frequency, Recycle Bin age, Downloads age | Auto-clears temp files and Recycle Bin for your user. (managed) |
| Temporary files | Settings > System > Storage > Temporary files / Cleanup recommendations                           | Review before deleting                                          |
| `%TEMP%`        | `Remove-Item $env:TEMP\* -Recurse -Force -ErrorAction SilentlyContinue`                           | Safe with apps closed; locked files are skipped                 |

## 7. Developer settings

| Setting                     | Where                                                                                                   | Why                                                                                      |
| --------------------------- | ------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| File Explorer options       | Explorer > View > Show > File name extensions, Hidden items. **Tweaks `FileExtensions`, `HiddenFiles`** | See extensions and dotfiles                                                              |
| Windows Terminal as default | Windows Terminal > Settings > Startup > Default terminal application                                    | Console apps open in Terminal instead of conhost                                         |
| Terminal profile            | See `wezterm/` and `windows-terminal/` in this repo                                                     | Keybindings and fonts are managed by this repo                                           |
| Git long paths              | `core.longpaths = true` in this repo's `git/gitconfig`                                                  | Git handles deep Maven/`node_modules` paths on its own, without the machine-wide OS flag |
| WSL2 resource caps          | See [WSL](../wsl/README.md)                                                                             | Caps WSL's memory and CPUs                                                               |

## 8. Measuring

| Tool                            | How                                                                    | Use                                                                                                                              |
| ------------------------------- | ---------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| Task Manager                    | Ctrl+Shift+Esc > Processes / Startup apps / Performance                | First look; sort by Memory, CPU, Disk                                                                                            |
| Resource Monitor                | `resmon`                                                               | Per-process disk, network and file activity                                                                                      |
| Autoruns (Sysinternals)         | Run `autoruns.exe` without elevation; Options > Hide Microsoft Entries | Most complete list of autostart locations. Unchecking your own user's entries works; machine-wide entries need admin: leave them |
| Process Explorer (Sysinternals) | `procexp`                                                              | Process tree, which process locks a file                                                                                         |

```powershell
# Top memory consumers (working set, MB)
Get-Process | Sort-Object WS -Descending | Select-Object -First 15 Name, Id, @{n='WS_MB';e={[int]($_.WS/1MB)}}, @{n='CPU_s';e={[int]$_.CPU}}

# Grouped by name (many browser/IDE child processes)
Get-Process | Group-Object Name | ForEach-Object { [pscustomobject]@{Name=$_.Name; Count=$_.Count; WS_MB=[int](($_.Group | Measure-Object WS -Sum).Sum/1MB)} } | Sort-Object WS_MB -Descending | Select-Object -First 15
```
