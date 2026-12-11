# Windows 11 Pro: developer workstation tuning (no admin)

**English** · [Español](README.es.md)

Cheat sheet for cutting background resource usage and getting control over what runs, **using only per-user settings**. Nothing here needs an elevated prompt or UAC consent: every step is the Settings app, an app's own settings, or `HKCU`. Researched 2026-11-30 against Microsoft Learn / Support pages (see "Sources"); checked on Windows 11 build 10.0.26300 from a non-elevated session.

Conventions:

- **(managed)** = Group Policy / Intune can override or lock it on a corporate machine. If a toggle is greyed out or reverts after a reboot, that is policy, not a bug: ask IT instead of fighting it.
- Settings paths are for Windows 11 24H2/25H2. Microsoft moves pages between releases; use the Settings search box if a path is off.
- Machine-wide changes (Dev Drive, Defender exclusions, long paths, hibernation, services, Developer Mode, sudo) need admin and are deliberately out of scope.

## Script: `optimize.ps1`

Applies the per-user registry tweaks below, idempotently. It only writes under `HKCU` (each key verified writable without elevation). It runs standalone, or from `main.ps1` as two optional "Other installs" entries (never part of `-All` or the menu's `A`):

| main.ps1 entry | Runs |
| --- | --- |
| `windows-optimize` (`pwsh ./main.ps1 -Tool windows-optimize`) | `optimize.ps1`: every tweak in the table below |
| `edge-tabs` (`pwsh ./main.ps1 -Tool edge-tabs`) | `optimize.ps1 -Tweak EdgeTabsAltTab`: only the Edge tweak |

 Every value it changes is saved first to `<WINDOWS__BACKUP_DIR>/<timestamp>/windows-optimize.json` (the backup dir from `application.properties`).

| Command | Action |
| --- | --- |
| `pwsh windows/optimize.ps1 -WhatIf` | Preview, change nothing |
| `pwsh windows/optimize.ps1` | Apply the tweaks |
| `pwsh windows/optimize.ps1 -Tweak EdgeTabsAltTab,FileExtensions` | Apply only these tweaks (names from the Tweak column below) |
| `pwsh windows/optimize.ps1 -ListStartup` | List sign-in startup entries and their state |
| `pwsh windows/optimize.ps1 -DisableStartup OneDrive,Steam` | Disable startup entries, same switch as Settings > Apps > Startup |
| `pwsh windows/optimize.ps1 -Restore <file>.json` | Put back the exact previous values |

### What each tweak does

All values live under `HKCU\Software\Microsoft\Windows\CurrentVersion` (abbreviated `CV`). Each one is the registry form of a Settings toggle, so you can also check or undo it there. Sign out and back in afterwards (or restart Explorer) for the Start and Explorer changes to apply.

| Tweak | Registry value (set to) | What it does | How it helps |
| --- | --- | --- | --- |
| `AdvertisingId` | `CV\AdvertisingInfo` `Enabled` (0) | Turns off the advertising ID (Settings > Privacy & security > General) | Apps can no longer build a cross-app ad profile of you |
| `TailoredExperiences` | `CV\Privacy` `TailoredExperiencesWithDiagnosticDataEnabled` (0) | No tips, ads and offers personalised from your diagnostic data | Less promotional content and less use of your data |
| `Transparency` | `CV\Themes\Personalize` `EnableTransparency` (0) | Turns off acrylic/blur transparency effects | Less GPU/CPU compositing work; the UI feels a bit snappier, mostly on laptops and integrated GPUs |
| `RecentFiles` | `CV\Explorer\Advanced` `Start_TrackDocs` (0) | No recently opened files in Start, Explorer's Home and jump lists | Less tracking and clutter; old file paths are no longer shown |
| `StartRecommendations` | `CV\Explorer\Advanced` `Start_IrisRecommendations` (0) | No tips, shortcuts and new apps in Start's "Recommended" area | Cleaner Start menu, fewer promotions |
| `AccountNotifications` | `CV\Explorer\Advanced` `Start_AccountNotifications` (0) | No Microsoft account nags (backup, sign-in) on Start's profile menu | Fewer interruptions |
| `FileExtensions` | `CV\Explorer\Advanced` `HideFileExt` (0) | Explorer shows file extensions (`.ps1`, `.exe`, `.json`) | You always see the real file type: safer, and essential for development |
| `HiddenFiles` | `CV\Explorer\Advanced` `Hidden` (1) | Explorer shows hidden files and folders (`.git`, `.config`, `AppData`) | Dotfiles and config folders are visible without changing views |
| `EdgeTabsAltTab` | `CV\Explorer\Advanced` `MultiTaskingAltTabFilter` (3) | Alt+Tab and Snap Assist list only open windows, not every Edge tab (Settings > System > Multitasking: "Don't show tabs") | Alt+Tab stays short and switches apps, not browser tabs |
| `MinimizeAnimation` | `HKCU\Control Panel\Desktop\WindowMetrics` `MinAnimate` ("0", text value) | No animation when a window is minimized or maximized; applies after signing out and back in | Instant window state changes. Over Remote Desktop every animated frame is encoded and sent, so this also cuts traffic and visible lag |
| `TaskbarAnimations` | `CV\Explorer\Advanced` `TaskbarAnimations` (0) | No taskbar animations (button slide-ins, thumbnail fades) | Snappier taskbar; fewer frames to send in a remote session |
| `TipsNotifications` | `CV\ContentDeliveryManager` `SubscribedContent-338389Enabled` (0) | No "tips and suggestions" notifications | Fewer interruptions and promotional pop-ups |
| `StartSuggestions` | `CV\ContentDeliveryManager` `SystemPaneSuggestionsEnabled` (0) | No app suggestions (promoted apps) in Start | Cleaner Start menu, no ads |

`EdgeTabsAltTab`: the meaning of `3` comes from community documentation (Winaero, ElevenForum), not from Microsoft. After applying it, check that Settings > System > Multitasking shows "Don't show tabs".

Widgets is not in the script: Windows blocks non-elevated writes to its registry value (`TaskbarDa`). Use the Settings toggle (section 5). `core.longpaths` for Git is in this repo's `git/gitconfig`.

## Quick checklist (ordered by impact)

1. Measure first: Task Manager > Startup apps and Processes, sorted by Memory/CPU/Disk. Fix the top offenders, not everything.
2. Disable unneeded startup apps: Settings > Apps > Startup (or `optimize.ps1 -DisableStartup`).
3. Stop OneDrive, Teams and Edge from auto-starting or running in the background (section 8); no Teams side chat in Edge, Efficiency mode on in Edge and Teams (section 11).
4. Set per-app background permissions to Never for apps you do not need notifications from.
5. Set Power mode to Best performance when plugged in: Settings > System > Power & battery.
6. Turn off Transparency effects and Animation effects: Settings > Accessibility > Visual effects.
7. Search indexing: keep Classic mode; exclude dev folders (`node_modules`, `target`, `.git`, `.m2`, `.gradle`).
8. Privacy: optional diagnostic data off, tailored experiences off, advertising ID off, suggestions/tips off. (managed)
9. Disable Start menu recommendations, Widgets, search highlights.
10. Show file extensions and hidden files; Windows Terminal as default terminal.
11. WSL2 (if used): cap `memory` / `processors` in `%UserProfile%\.wslconfig`.
12. Free disk: Storage Sense on; clear `%TEMP%`.
13. Review your own autostart entries with Autoruns (view-only is enough); disable, do not delete.
14. Leave the page file, SysMain, Windows Search, Windows Update and Defender alone (see "Do not do").

## 1. Startup apps and background apps

| Setting | Where | Why |
| --- | --- | --- |
| Startup apps toggle | Settings > Apps > Startup (sort by Status / Startup impact) | Apps launching at sign-in. Writes `HKCU\...\Explorer\StartupApproved`, the same switch `optimize.ps1 -DisableStartup` uses |
| Startup apps (Task Manager) | Ctrl+Shift+Esc > Startup apps > Disable | Same list plus "Startup impact": High = CPU > 1 s or disk > 3 MB at boot |
| Per-user Startup folder | `shell:startup` in Win+R | Shortcuts here are not always shown in Settings; delete or move the ones you do not want |
| Per-app background permission | Settings > System > Power & battery > Battery usage > app "..." > Manage background activity: Always / Power optimized (default) / Never | Stops a Store/packaged app from running or waking when closed. Desktop (Win32) apps do not appear here: use the app's own settings |
| Same, from the app list | Settings > Apps > Installed apps > app "..." > Advanced options > Background apps permissions | Same switch; only shown for apps that support it |
| Your scheduled tasks | `taskschd.msc` > Task Scheduler Library: tasks created by apps for your user (vendor updaters) | Right-click > Disable works for tasks running as you. Tasks under `\Microsoft\Windows` or for other users need admin: leave them |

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

| Setting | Where | Why |
| --- | --- | --- |
| Power mode | Settings > System > Power & battery > Power mode ("Plugged in" and "On battery" separately): Best power efficiency / Balanced / Best performance | Best performance when plugged in stops aggressive CPU throttling during builds/indexing. Default is Balanced. Greyed out = a custom power plan is active (changing plans may need admin; leave it) |
| Sleep/screen timeouts | Settings > System > Power & battery > Screen, sleep & hibernate timeouts | Avoid builds being interrupted by sleep |
| OEM utilities | MyASUS / Armoury Crate / Dell / Lenovo Vantage | May overwrite your Power mode; check there if it keeps reverting |

## 3. Visual effects and animations

| Setting | Where | Why |
| --- | --- | --- |
| Transparency effects | Settings > Accessibility > Visual effects > Transparency effects (also in `optimize.ps1`) | Removes acrylic/blur compositing; small GPU/CPU saving |
| Animation effects | Settings > Accessibility > Visual effects > Animation effects Off | Cuts window/menu animations; UI feels snappier |
| Classic performance dialog | `SystemPropertiesPerformance.exe` > Adjust for best performance (or Custom: keep "Smooth edges of screen fonts" and "Show thumbnails instead of icons") | Per-user setting, no admin |

On a machine with plenty of RAM the gain is small: do it for snappiness. Keep font smoothing on.

## 4. Privacy and telemetry

| Setting | Where | Why |
| --- | --- | --- |
| Optional diagnostic data | Settings > Privacy & security > Diagnostics & feedback > "Send optional diagnostic data" Off | "Required" is the floor on Pro ("off" exists only on Enterprise/Education). Also turn off "Improve inking and typing" and set "Feedback frequency" to Never. (managed) |
| Delete diagnostic data | same page > Delete diagnostic data | Cleans what was sent |
| Tailored experiences | same page > Tailored experiences Off (also in `optimize.ps1`) | Stops tips/ads personalised from diagnostic data |
| Advertising ID | Settings > Privacy & security > General > personalized ads Off (also in `optimize.ps1`) | Stops cross-app ad profile |
| Activity history | Settings > Privacy & security > Activity history, if present on your build | Not on every build. (managed) |
| Copilot | Settings > Apps > Installed apps > Copilot > Uninstall; unpin from the taskbar | An ordinary per-user packaged app on 24H2/25H2 |
| Recall | Only on Copilot+ PCs: Settings > Privacy & security > Recall & snapshots > "Save snapshots" Off | On other hardware there is nothing to turn off. Removing the component needs admin: out of scope |

## 5. Start, taskbar, notifications, search

| Setting | Where | Why |
| --- | --- | --- |
| Start recommendations | Settings > Personalization > Start: "Show recommended files...", "Show recently added apps", "Show account-related notifications" Off (also in `optimize.ps1`) | Less clutter and tracking in Start |
| Widgets | Settings > Personalization > Taskbar > Widgets Off | The Widgets host (WebView2) runs in the background when on. Settings only: the registry value is write-protected |
| Tips and suggestions | Settings > System > Notifications > Additional settings: untick the welcome experience, "Suggest ways to get the most out of Windows", "Get tips and suggestions" (also in `optimize.ps1`) | Cuts promos in notifications and Settings |
| Edge tabs in Alt+Tab | Settings > System > Multitasking > "Show tabs from apps when snapping or pressing Alt+Tab": Don't show tabs (also in `optimize.ps1`) | Each Edge tab otherwise appears as its own window in Alt+Tab and Snap Assist |
| Search highlights | Settings > Privacy & security > Search permissions > "Show search highlights" Off | Removes daily Bing content in the search box. (managed) |
| Search indexing mode | Settings > Privacy & security > Searching Windows > Find My Files: Classic | Enhanced indexes the whole PC, including dev trees |
| Exclude dev folders | same page > Excluded folders > Add an excluded folder | Keep `node_modules`, `target`, `.git`, `.m2`, `.gradle` and build output out of the index. If this ever shows a UAC prompt on your build, skip it: Classic mode already leaves `D:\` dev trees out of the index |

`fd`, `rg` and Neovim pickers do not use the Windows index, so excluding dev folders costs nothing.

Web results in Start: Microsoft documents only device-wide policies for this (admin). Community per-user registry values (`BingSearchEnabled`, `DisableSearchBoxSuggestions`) are undocumented and may be ignored by current builds, so they are not recommended here.

## 6. Storage

| Setting | Where | Why |
| --- | --- | --- |
| Storage Sense | Settings > System > Storage > Storage Sense On; set run frequency, Recycle Bin age, Downloads age | Auto-clears temp files and Recycle Bin for your user. (managed) |
| Temporary files | Settings > System > Storage > Temporary files / Cleanup recommendations | Review before deleting |
| `%TEMP%` | `Remove-Item $env:TEMP\* -Recurse -Force -ErrorAction SilentlyContinue` | Safe with apps closed; locked files are skipped |

## 7. Developer settings (per-user)

| Setting | Where | Why |
| --- | --- | --- |
| File Explorer options | Explorer > View > Show > File name extensions, Hidden items (also in `optimize.ps1`) | See extensions and dotfiles |
| Windows Terminal as default | Windows Terminal > Settings > Startup > Default terminal application | Console apps open in Terminal instead of conhost |
| Terminal profile (WezTerm) | See `wezterm/` and `windows-terminal/` in this repo | Keybindings and fonts are managed by this repo |
| Git long paths | `core.longpaths = true` in this repo's `git/gitconfig` | Git handles deep Maven/`node_modules` paths on its own, without the machine-wide OS flag |
| WSL2 resource caps | `%UserProfile%\.wslconfig`, then `wsl --shutdown` | Defaults: `memory` = 50% of RAM, `processors` = all, `swap` = 25% of RAM |

`.wslconfig` example (units `GB`/`MB`):

```ini
[wsl2]
memory=8GB
processors=4
swap=2GB

[experimental]
autoMemoryReclaim=gradual
sparseVhd=true
```

`autoMemoryReclaim` and `sparseVhd` live under `[experimental]` in the current doc. Docker Desktop with the WSL2 backend uses this file too.

## 8. OneDrive, Edge, Teams: stop auto-start without uninstalling

| App | How (per-user) | Notes |
| --- | --- | --- |
| OneDrive | Settings > Apps > Startup > OneDrive Off, or OneDrive > Settings > Sync and backup > Advanced settings > "Start OneDrive automatically..." Off | Sync pauses when it is not running. (managed) |
| Edge Startup boost | `edge://settings/system` > "Startup boost" Off | Keeps a minimal Edge process alive after sign-in |
| Edge background apps | `edge://settings/system` > "Continue running background extensions and apps when Microsoft Edge is closed" Off | Check the exact label on your build. (managed) |
| Teams (new) | Settings > Apps > Startup > Microsoft Teams Off; also Teams > Settings > General > "Auto-start Teams" Off | Work and personal Teams may appear as two entries. (managed) for work accounts |
| Other launchers | Same Startup list, or the app's own "start on sign-in" option | Spotify, Discord, Steam, Adobe, Docker Desktop |

## 9. Measuring

| Tool | How | Use |
| --- | --- | --- |
| Task Manager | Ctrl+Shift+Esc > Processes / Startup apps / Performance | First look; sort by Memory, CPU, Disk |
| Resource Monitor | `resmon` | Per-process disk, network and file activity |
| Autoruns (Sysinternals) | Run `autoruns.exe` without elevation; Options > Hide Microsoft Entries | Most complete list of autostart locations. Unchecking your own user's entries works; machine-wide entries need admin: leave them |
| Process Explorer (Sysinternals) | `procexp` | Process tree, which process locks a file |

```powershell
# Top memory consumers (working set, MB)
Get-Process | Sort-Object WS -Descending | Select-Object -First 15 Name, Id, @{n='WS_MB';e={[int]($_.WS/1MB)}}, @{n='CPU_s';e={[int]$_.CPU}}

# Grouped by name (many browser/IDE child processes)
Get-Process | Group-Object Name | ForEach-Object { [pscustomobject]@{Name=$_.Name; Count=$_.Count; WS_MB=[int](($_.Group | Measure-Object WS -Sum).Sum/1MB)} } | Sort-Object WS_MB -Descending | Select-Object -First 15
```

## 10. Cloud PC / Remote Desktop: reduce the delay

Over Remote Desktop (Windows 365 Cloud PC, Azure Virtual Desktop) the screen is encoded on the remote machine and streamed to yours. Lag has two sources: the **network** (round-trip time, TCP instead of UDP), which no setting on the Cloud PC fixes, and **how much of the screen changes** (animations, smooth scrolling), which you can reduce.

**1. Measure first** (during a session, on the machine you connect FROM):

| What | Where | Good / bad |
| --- | --- | --- |
| Transport | Windows App: connection bar at the top of the session > Connection information | UDP is good. TCP adds latency, especially with packet loss. UDP (RDP Shortpath) depends on the network and on IT, not on you |
| Round-trip time | Same panel | Under about 100 ms feels fine. Much higher means distance or network: ask IT whether the Cloud PC region is close to you |
| VPN | Your own machine | A full-tunnel corporate VPN sends the Remote Desktop traffic through it and adds latency. Microsoft recommends excluding Windows 365 / Azure Virtual Desktop traffic from the VPN (split tunnel): ask IT |

**2. On the machine you connect from:**

| Setting | Why |
| --- | --- |
| Use the Windows App (desktop), not the browser client | The browser client cannot use UDP |
| Wired network, or 5 GHz Wi-Fi close to the access point | Packet loss hurts more than raw bandwidth |
| One monitor, normal resolution | Every extra pixel is encoded and streamed: two 4K monitors cost far more than one 1080p screen |

**3. Inside the Cloud PC** (per user, no admin):

| Setting | How |
| --- | --- |
| Animations off | `pwsh ./main.ps1 -Tool windows-optimize` inside the Cloud PC: `Transparency`, `MinimizeAnimation`, `TaskbarAnimations` (see the tweak table). Also Settings > Accessibility > Visual effects > Animation effects Off |
| Window contents while dragging | Deliberately left ON: with it off you only see an outline and cannot tell the window is moving |
| Solid-colour background | Settings > Personalization > Background > Solid color: a photo has to be streamed again whenever it is uncovered |
| Neovim | Turns its animations (smooth scrolling) off by itself in an RDP or SSH session: see `neovim/README.md` |
| WezTerm | Runs its animations at 1 fps in an RDP session: see `wezterm/README.md` |

## 11. Teams and Edge: lighter on a low-resource PC

Links clicked in a Teams chat open in Edge with that Teams chat beside the page in Edge's sidebar: a second copy of the conversation, with its own memory. Turn that off, then trim Edge. All per user, no admin.

**Links from Teams (the side chat):**

| Setting | How | Effect |
| --- | --- | --- |
| No Teams chat beside the link | `edge://settings/sidebar` > App and notification settings > Teams > "Automatically open Teams chat context in the side pane" Off | Links still open in Edge, without the side chat. The Outlook toggle on the same page is separate |
| Open links in your default browser | Teams > Settings > Files and links > "Link open preference": your default browser | Also changes Outlook: the choice is shared between both apps. (managed) |
| Remove Teams from the sidebar | Right-click its icon in Edge's sidebar > Hide from sidebar | Only hides the icon |

**Edge:**

| Setting | How | Effect |
| --- | --- | --- |
| Efficiency mode | `edge://settings/system` > Performance > Efficiency mode On | Sleeps inactive tabs sooner and reduces background work |
| Sleeping tabs | `edge://settings/system` > Performance > "Save resources with sleeping tabs" On, shortest timeout | Default is 2 hours. With Efficiency mode on, Edge uses its own shorter timeout |
| Startup boost, background apps | Section 8 | Without them, nothing of Edge stays in memory after you close it |
| Sidebar and Copilot | `edge://settings/sidebar`: turn off "Always show sidebar" and the apps you do not use | Labels change between Edge versions. (managed) |
| Extensions | `edge://extensions`: remove what you do not use | Each one runs its own process |
| Measure | Shift+Esc in Edge (Browser task manager) | Shows which tab or extension uses the memory |

**Teams:**

| Setting | How | Why |
| --- | --- | --- |
| Close it when you are not using it | Teams > Settings > General: "Auto-start Teams" Off and "On close, keep the application running" Off (section 8) | Labels vary by version. Otherwise it keeps running in the tray |
| Efficiency mode, always | Teams > Settings > General > Efficiency mode: "Always use efficiency mode" | Reduces CPU and memory use all the time, not only when Teams detects a low-resource device. Re-check it after reinstalling Teams or moving to a new Cloud PC: it is a per-user Teams setting, no script can set it |
| Lighter meetings | Turn off background effects and incoming video when you do not need them | Background effects use CPU and GPU all meeting long |

**Why there is no script:** Edge reads these settings as policies from `HKCU\Software\Policies\Microsoft\Edge` (for example `HubsSidebarEnabled`), a key reserved for Group Policy/Intune that a standard user normally cannot write; and the user-side values live in Edge's `Preferences` file and Teams' own settings files, which the apps rewrite and whose format changes between versions. New Teams no longer has the "Disable GPU hardware acceleration" option; the `desktop-config.json` edits found online are for classic Teams.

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
- Local checks on Windows 11 10.0.26300, non-elevated: registry values, write access to every key `optimize.ps1` touches.
