# Windows 11 Pro: developer workstation tuning

Cheat sheet for cutting background resource usage and getting control over what runs, without breaking Windows Update, Defender or system integrity. Researched 2026-11-30 against Microsoft Learn / Support pages (see "Sources"); checked on Windows 11 build 10.0.26300.

Conventions:

- **(admin)** = needs an elevated prompt / UAC consent. Everything else is per-user (Settings app or `HKCU`).
- **(managed)** = Group Policy / Intune / Defender for Endpoint can override or lock it on a corporate machine. If a toggle is greyed out or reverts after a reboot, that is policy, not a bug: ask IT instead of fighting it.
- Settings paths are for Windows 11 24H2/25H2. Microsoft moves pages between releases; use the Settings search box if a path is off.
- Registry tweaks below are not an API contract. Prefer the Settings UI when one exists; use the snippets for repeatable setups.

## Script: `optimize.ps1` (per-user, no admin)

Applies the per-user registry tweaks marked below, idempotently. It is standalone, not a bootstrap stage. Every value it changes is saved first to `<BACKUP_DIR>/<timestamp>/windows-optimize.json`.

| Command | Action |
| --- | --- |
| `pwsh windows/optimize.ps1 -WhatIf` | Preview, change nothing |
| `pwsh windows/optimize.ps1` | Apply the tweaks |
| `pwsh windows/optimize.ps1 -ListStartup` | List sign-in startup entries and their state |
| `pwsh windows/optimize.ps1 -DisableStartup OneDrive,Steam` | Disable startup entries, same switch as Settings > Apps > Startup |
| `pwsh windows/optimize.ps1 -Restore <file>.json` | Put back the exact previous values |

It sets: Advertising ID off, Tailored experiences off, Transparency off, no recent files / recommendations / account notifications in Start, Widgets off, file extensions and hidden files shown, tips and suggestions off. Sign out and back in afterwards.

Everything marked (admin) below stays manual on purpose. `core.longpaths` for Git is in this repo's `git/gitconfig`.

## Quick checklist (ordered by impact)

1. Measure first: Task Manager > Startup apps and Processes, sorted by Memory/CPU/Disk. Fix the top offenders, not everything.
2. Disable unneeded startup apps: Settings > Apps > Startup (and Task Manager > Startup apps).
3. Put source, build output and package caches on a Dev Drive (ReFS) so Defender runs in performance mode instead of excluding folders. (admin to create)
4. Do not add broad Defender exclusions; if you must, exclude narrow folders, never processes like `java.exe` or `node.exe`. (admin) (managed)
5. Set Power mode to Best performance when plugged in: Settings > System > Power & battery.
6. Stop OneDrive, Teams and Edge from auto-starting / running in the background (per-user, no uninstall).
7. Set per-app background permissions to Never for apps you do not need notifications from.
8. Turn off Transparency effects and Animation effects: Settings > Accessibility > Visual effects.
9. Search indexing: keep Classic mode; remove dev folders (`node_modules`, `target`, `.git`, `.m2`, `.gradle`) from the indexed locations.
10. Privacy: Diagnostics & feedback to Required only, tailored experiences off, advertising ID off, suggestions/tips off. (managed)
11. Disable Start menu recommendations, Widgets, web results in Start search.
12. Enable Developer-friendly Explorer options (extensions, hidden files) and Windows Terminal as default terminal.
13. Enable Win32 long paths (Maven and `node_modules` produce deep paths). Git's own `core.longpaths` is already in `git/gitconfig`. (admin for the registry part)
14. WSL2 (if used): cap `memory` / `processors` in `%UserProfile%\.wslconfig`.
15. Free disk: Storage Sense on; consider `powercfg /h off` only if you never hibernate and do not need Fast Startup. (admin)
16. Review scheduled tasks and the full autostart surface with Autoruns (Sysinternals); disable, do not delete.
17. Leave the page file, SysMain, Windows Search, Windows Update and Defender services alone (see "Do not do").

## 1. Startup apps and background apps

| Setting | Where | Why | Admin? |
| --- | --- | --- | --- |
| Startup apps toggle | Settings > Apps > Startup (sort by Status / Startup impact) | Apps launching at sign-in; the chevron next to an app shows advanced options | No |
| Startup apps (Task Manager) | Right-click Start > Task Manager > Startup apps > Disable | Same list plus "Startup impact": High = CPU > 1 s or disk > 3 MB at boot | No |
| Apps missing from the list | `shell:startup` (per-user) in Win+R; `shell:common startup` (all users) | Shortcuts in the Startup folders are not always shown in Settings | Common folder: yes |
| Per-app background permission | Settings > System > Power & battery > Battery usage > app "..." > Manage background activity > "Let this app run in the background": Always / Power optimized (default) / Never | Stops a Store/packaged app from running or waking when closed. Desktop (Win32) apps do not appear here: use the app's own settings | No |
| Same, from the app list | Settings > Apps > Installed apps > app "..." > Advanced options > Background apps permissions | Same switch; only shown for apps that support it (Microsoft's page only documents the Battery usage route) | No |
| Scheduled tasks | `taskschd.msc` > Task Scheduler Library; or Autoruns > Scheduled Tasks tab | Vendor updaters (Adobe, Google, Java, GPU tools) run as tasks, not startup entries | Disabling tasks under `\Microsoft\Windows` or in other users' contexts: yes |

Notes:

- (managed) Corporate agents (VPN, EDR, backup, management) start from services/tasks; disabling them is usually blocked or reverted. Leave them.
- Rule of thumb: disable launchers, updaters, chat clients, cloud-storage clients, GPU/RGB utilities, "helper" apps. Keep audio/touchpad/security drivers and your password manager.
- Re-enabling is a single toggle, so disabling is cheap to test. Reboot and re-measure.

### Per-user: list what starts at sign-in

```powershell
# Per-user and machine Run keys + startup folder (read-only)
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue |
  Select-Object * -ExcludeProperty PS*
Get-ChildItem ([Environment]::GetFolderPath('Startup'))
Get-CimInstance Win32_StartupCommand | Select-Object Name, Command, Location, User
```

## 2. Microsoft Defender and Dev Drive

Dev Drive is a ReFS volume that Microsoft Defender scans in **performance mode** (asynchronous: "open now, scan later") instead of synchronous real-time scanning. Microsoft states it gives significantly better protection than folder exclusions, which skip scanning entirely.

| Item | Detail |
| --- | --- |
| Requirements | Windows 11 build 22621.2338+, 8 GB RAM minimum (16 GB recommended), 50 GB minimum volume, all editions, local admin to create |
| Create (GUI) (admin) | Settings > System > Storage > Advanced Storage Settings > Disks & volumes > Create dev drive. Options: new VHD/VHDX, shrink an existing volume, or use unallocated space |
| Create (CLI) (admin) | `Format-Volume -DriveLetter X -DevDrive` or `Format X: /DevDrv /Q`. **Destroys all data on that volume**; an existing volume cannot be converted in place |
| VHDX vs partition | Partition: slightly faster, less flexible. VHDX (recommended format; dynamically expanding is the recommended type): resizable, movable, backed up as a file, hosted per-user. Not supported on removable disks |
| Trust | Created volumes are trusted automatically. Check: `fsutil devdrv query D:`. Trust again after moving a VHD to another machine: `fsutil devdrv trust D:` (admin) |
| Performance mode needs | Volume trusted + Defender real-time protection ON + Defender as primary AV (platform 4.18.2303.8+). Verify in Windows Security > Virus & threat protection > Manage settings > Dev Drive protection > "See volumes" |
| Enforce / policy (managed) | Group Policy "Configure performance mode status" (Real-time Protection), Intune `PerformanceModeStatus`, or `Set-MpPreference -PerformanceModeStatus Enabled` (admin). Note: `Get-MpPreference` reports 1 = enabled, the reverse of the Intune value (0 = enabled) |
| Corporate | Dev Drive itself can be disabled by "Dev Drive security policy"; third-party AV does not get performance mode |

What to put on it (per Microsoft): source repos, package caches, build output, temp folders. Not: installed apps/SDKs (keep JDKs, mise, IntelliJ, Node on C:).

Fit for this stack (D: here is a 420 GB NTFS volume, so a Dev Drive means a new VHDX or a shrunk partition; nothing converts in place):

| What | Moves to Dev Drive via | Notes |
| --- | --- | --- |
| Git repos, Maven `target/`, `node_modules/` | Clone/work under the Dev Drive | Biggest win: many small files |
| Maven local repo | `~/.m2/settings.xml` `<localRepository>` (per-user), or `-Dmaven.repo.local` in `MAVEN_OPTS` | Microsoft's example uses `setx /M` (machine-wide, admin); plain `setx` (no `/M`) is per-user |
| npm cache | `npm_config_cache` | Per-user `setx` works |
| Cargo | `CARGO_HOME` | Keep installed toolchains on C: (rustup/mise) |
| Gradle | `GRADLE_USER_HOME` | Only if used |
| IntelliJ system/cache dir | `idea.system.path` in `idea.properties` | Not in Microsoft's doc; IntelliJ-specific, verify in your IDE version |
| WSL projects | no benefit | WSL files should live in the Linux filesystem; Dev Drive does not speed WSL access. WSL `metadata` mount option is unsupported on ReFS |

Redirecting `%TEMP%`/`%TMP%` to a Dev Drive requires allowing the `WinSetupMon` filter (Windows upgrade); Microsoft flags side effects. Skip it unless needed.

Extra filters: only antivirus filters attach to a Dev Drive by default. Tools that need more (Process Monitor, Docker `bindFlt, wcifs`, Resource Monitor disk file names `FileInfo`) need `fsutil devdrv setfiltersallowed "..."` (admin). If Resource Monitor or Process Monitor shows nothing for the Dev Drive, this is why.

### Exclusions (use sparingly)

| Setting | Where | Why / risk | Admin? |
| --- | --- | --- | --- |
| Folder exclusion | Windows Security > Virus & threat protection > Manage settings > Add or remove exclusions | Skips scanning of that folder entirely. Microsoft: "every exclusion is a protection gap"; use only to fix a specific measured problem | Yes (managed) |
| Process exclusion | same | Skips every file the process opens (a malicious payload run by an excluded `java.exe` is never scanned). Do not exclude interpreters/runtimes | Yes (managed) |
| Measure first | Defender "Performance Analyzer" (`New-MpPerformanceRecording` / `Get-MpPerformanceReport`) | Shows which paths/processes actually cost scan time before you exclude anything | Yes |

Group Policy/Intune exclusions take precedence over and are merged with local ones; local changes may be blocked. Contextual exclusions (restricted to a process or scan type) are narrower but only configurable through PowerShell/policy, not the Windows Security UI. If a Dev Drive is not an option, an exclusion for one build-output folder is a smaller risk than excluding a process or a whole `D:\work`.

## 3. Power

| Setting | Where | Why | Admin? |
| --- | --- | --- | --- |
| Power mode | Settings > System > Power & battery > Power mode (set "Plugged in" and "On battery" separately): Best power efficiency / Balanced / Best performance | Best performance when plugged in stops aggressive CPU throttling during builds/indexing. Default is Balanced. Greyed out = a custom power plan is active; pick Balanced in Control Panel > Power Options first | No |
| Sleep/screen timeouts | Settings > System > Power & battery > Screen, sleep & hibernate timeouts | Avoid builds being interrupted by sleep | No |
| OEM utilities | MyASUS / Armoury Crate / Dell / Lenovo Vantage | May overwrite your Power mode ("power mode synchronization"); check there if it keeps reverting | No (managed) |

USB selective suspend / PCIe Link State Power Management: only touch them if you see a concrete problem (USB device dropouts, external SSD disconnects, high PCIe latency). Control Panel > Power Options > Change plan settings > Change advanced power settings. Not a general speed-up; skip by default.

## 4. Visual effects and animations

| Setting | Where | Why | Admin? |
| --- | --- | --- | --- |
| Transparency effects | Settings > Personalization > Colors, or Settings > Accessibility > Visual effects > Transparency effects | Removes acrylic/blur compositing; small GPU/CPU saving, mostly noticeable on weak GPUs/RDP | No |
| Animation effects | Settings > Accessibility > Visual effects > Animation effects (Off) | Cuts window/menu animations; makes UI feel snappier | No |
| Classic performance dialog | `SystemPropertiesPerformance.exe` > Adjust for best performance (or Custom: keep "Smooth edges of screen fonts" and "Show thumbnails instead of icons") | Per-user; stores a profile in `HKCU` | No |
| Group Policy | User Configuration > Administrative Templates > Windows Components > File Explorer > "Turn off common control and window animations" (`TurnOffSPIAnimations`) | Policy form of the same | (managed) |

On a modern machine (this one: 64 GB RAM) the gain from effects is small. Do it for snappiness, not because it is a big resource win. Keep font smoothing on, otherwise text looks bad on high-DPI screens.

```powershell
# Per-user: transparency off (registry form of the Settings toggle; verified present on this build)
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name EnableTransparency -Type DWord -Value 0
# Sign out/in or restart explorer to be sure it applies: Stop-Process -Name explorer
```

## 5. Privacy, telemetry, suggestions, Copilot/Recall, search

| Setting | Where | Why | Admin? |
| --- | --- | --- | --- |
| Diagnostic data = Required only | Settings > Privacy & security > Diagnostics & feedback > "Send optional diagnostic data" Off | Required (Basic) is the floor on Pro. "Diagnostic data off" exists only on Enterprise/Education/Server. Also turn off "Improve inking and typing", "Tailored experiences", and set "Feedback frequency" to Never | No (managed: `AllowTelemetry` policy overrides; the stricter value wins) |
| Delete diagnostic data | same page > Delete diagnostic data | Cleans what was sent | No |
| Advertising ID | Settings > Privacy & security > General > "Let apps show me personalized ads by using my advertising ID" Off | Stops cross-app ad profile | No |
| Tailored experiences | Settings > Privacy & security > Diagnostics & feedback > Tailored experiences Off | Stops tips/ads personalised from diagnostic data | No |
| Activity history | Settings > Privacy & security > Activity history (only present on some builds/with Timeline-era features) | Verify it exists on your build; policy `EnableActivityFeed` governs it | No (managed) |
| Suggestions, tips, welcome experience | Settings > System > Notifications > Additional settings: untick "Show the Windows welcome experience...", "Suggest ways to get the most out of Windows...", "Get tips and suggestions when using Windows" | Cuts promos in notifications and Settings | No |
| Start menu recommendations | Settings > Personalization > Start: turn off "Show recommended files in Start, recent files in File Explorer...", "Show recently added apps", "Show account-related notifications" | Less indexing/ads in Start | No |
| Widgets | Settings > Personalization > Taskbar > Widgets Off | Widgets host (`WebView2`) runs in the background when on. Registry `TaskbarDa` exists here (=0) but can be write-protected on recent builds; prefer the UI | No (managed) |
| Search highlights | Settings > Privacy & security > Search permissions > More settings > "Show search highlights" Off | Removes daily doodles/Bing content in the search box. Policy `AllowSearchHighlights` (device) | No (managed) |
| Web results in Start search | See "Bing/web results" below | Sends typed queries to Bing | No/(managed) |
| Copilot (app) | Settings > Apps > Installed apps > Copilot > Uninstall; unpin from taskbar (Settings > Personalization > Taskbar) | It is an ordinary packaged app on 24H2/25H2. Admin-managed removal exists as policy `RemoveMicrosoftCopilotApp` (build KB5083769+, conditions apply: reportedly only if not user-installed and unused for 28 days; reinstall remains possible) | Policy: (managed) |
| Recall | Only exists on Copilot+ PCs (40+ TOPS NPU, 16 GB RAM). Settings > Privacy & security > Recall & snapshots > "Save snapshots" Off; remove the component: `Disable-WindowsOptionalFeature -Online -FeatureName Recall -Remove` (admin). Policies: `AllowRecallEnablement`, `DisableAIDataAnalysis` | On non-Copilot+ hardware there is nothing to disable. Opt-in and off by default for users; removed by default on commercially managed devices | Remove: yes. (managed) |

### Bing/web results in Start search (verify on your build)

```powershell
# Value found on this machine under the Policies key (set by someone earlier); effect on Win11 24H2+ Start is NOT confirmed
# by Microsoft documentation: it is the policy behind "Turn off display of recent search entries in the File Explorer search box".
Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' -Name DisableSearchBoxSuggestions -ErrorAction SilentlyContinue

# Community-reported alternative for Start web results (not in Microsoft docs; value absent by default here):
# Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name BingSearchEnabled -Type DWord -Value 0
```

Microsoft documents only `DoNotUseWebResults` (device-scope, Enterprise/Education, policy `ConnectedSearchUseWeb`) for web results. Per-user registry hacks may stop working with any update; test by typing a query in Start. In the EEA, web results in Start are controlled in Settings and off in many setups.

### Search indexing

| Setting | Where | Why | Admin? |
| --- | --- | --- | --- |
| Classic vs Enhanced | Settings > Privacy & security > Searching Windows > Find My Files: Classic (Documents, Pictures, Music, Desktop) vs Enhanced (whole PC) | Classic is lighter. Enhanced indexes everything, including dev trees: more CPU/disk | No (policy `AllowFindMyFiles` can disable it) |
| Exclude folders | Settings > Privacy & security > Searching Windows > Excluded folders > Add an excluded folder (also Indexing Options > Modify) | Keep `node_modules`, `target`, `.git`, `.m2`, `.gradle` and build output out of the index | No |
| Do not disable `WSearch` | Services | Start menu and Explorer search depend on it; excluding folders is enough | - |

Tools like `fd`/`rg`/Neovim pickers do not use the Windows index, so you lose nothing by keeping dev folders out of it.

## 6. Services (short and safe)

| Service | Verdict | Evidence |
| --- | --- | --- |
| SysMain (Superfetch) | Leave on by default. Optional to disable on a fast NVMe + plenty of RAM if you measured high disk/CPU from `svchost` hosting it | Sources conflict: guides say disabling on SSD is harmless; a 2026-10 benchmark article found no meaningful speed gain on typical PCs. Microsoft has no official "disable it on SSD" guidance. Rather than debating it, measure: if Task Manager shows no SysMain-related disk/CPU spike, there is nothing to fix. Disable with `sc config SysMain start=disabled` (admin) and revert with `start=auto` |
| Windows Search (`WSearch`) | Leave on; tune the index instead | See section 5 |
| Connected User Experiences and Telemetry (`DiagTrack`) | Leave on. Reduce via Diagnostics settings / policy | Required diagnostic data is the supported floor; Windows Update diagnostics rely on it |
| Windows Update, Defender (`WinDefend`, `WdFilter`), Windows Firewall, Cryptographic Services, RPC, DCOM, Event Log, Plug and Play | Never disable | Platform integrity/security |
| Hyper-V / Virtual Machine Platform / WSL | Leave if you use WSL2, Docker, Android emulators, VBS | WSL2 runs on the Hyper-V platform |
| Developer Mode SSH services ("SSH Server Broker/Proxy") | Off unless deploying to this PC | Enabled only by Device discovery under For developers |

If you want a service gone, set it to Manual (`sc config <name> start=demand`) rather than Disabled, so dependent features still start it on demand. Needs admin.

## 7. Storage

| Setting | Where | Why | Admin? |
| --- | --- | --- | --- |
| Storage Sense | Settings > System > Storage > Storage Sense On; configure run frequency, Recycle Bin age, Downloads age (untouched by default), OneDrive "online-only after N days" | Auto-clears temp files and Recycle Bin. Only manages the system drive; per-user; runs only when signed in and online > 10 min | No (managed) |
| Cleanup recommendations | Settings > System > Storage > Cleanup recommendations / Temporary files | Review before deleting; leave "Windows Update Cleanup" to Windows | No |
| `%TEMP%` | `Remove-Item $env:TEMP\* -Recurse -Force -ErrorAction SilentlyContinue` | Per-user temp is safe to clear when apps are closed (locked files are skipped) | No |
| Disable hibernation | `powercfg /h off` (admin) | Deletes `hiberfil.sys` (roughly RAM-sized, so about 64 GB here, though Windows may reserve less by default) and turns off Fast Startup and hybrid sleep. Microsoft warns of possible data loss on power loss while hybrid sleep is on. Re-enable: `powercfg /h on`. Smaller alternative: `powercfg /h /type reduced` (keeps Fast Startup, no full hibernate) | Yes |
| Page file | Leave on "System managed size" (Advanced system settings > Performance > Advanced > Virtual memory) | See "Do not do" | Changing: yes |

Fast Startup is a partial hibernate of the kernel session: it can leave stale driver/network state and skips a clean boot ("Shut down" does not fully restart). A real restart always gives a clean state. Developers who see odd state after shutdown/boot should use Restart or disable Fast Startup (Control Panel > Power Options > Choose what the power buttons do; admin).

## 8. Developer-specific

| Setting | Where | Why | Admin? |
| --- | --- | --- | --- |
| For developers (25H2+) | Settings > System > Advanced > "For developers" section (before 25H2: Settings > System > For developers) | One page for Developer Mode, Terminal, sudo, File Explorer options | - |
| Developer Mode | same > Developer Mode On | Needed for MSIX/UWP side-loading, debugging and (historically) unprivileged symlinks. **Not needed** for Java/Node/Rust/Go. Microsoft says to skip it for ordinary use. Installs a Developer Mode package and may enable SSH services only with Device discovery | Yes (managed) |
| Sudo for Windows | same > Enable sudo (24H2+); modes: `forceNewWindow` (default, recommended), `disableInput`, `normal`; `sudo config --enable <mode>` | Elevate a single command without an elevated terminal. Matches this repo's "no admin by default" idea, but each use still triggers UAC. Inline modes are an escalation-of-privilege risk | Enabling in Settings: yes |
| Long paths (OS) | `LongPathsEnabled=1` at `HKLM\SYSTEM\CurrentControlSet\Control\FileSystem` or GP "Enable Win32 long paths" (Computer Configuration > Administrative Templates > System > Filesystem) | Removes the 260-char `MAX_PATH` limit, but only for apps that declare `longPathAware`. May need a reboot | Yes (managed) |
| Long paths (Git) | `core.longpaths = true`, already in this repo's `git/gitconfig` | Git for Windows needs its own opt-in even with the OS flag | No |
| Git fscache | `core.fscache` | Already `true` in `C:/Program Files/Git/etc/gitconfig` on this machine, nothing to do | No |
| File Explorer options | Settings > System > Advanced > For developers > File Explorer (show file extensions, hidden/system files, full path in title bar), or Explorer > View > Show | Seeing extensions and dotfiles is basic hygiene | No |
| Windows Terminal as default | Settings > System > Advanced > For developers > Terminal > Windows Terminal; or Windows Terminal > Settings > Startup > Default terminal application | Console apps open in Terminal instead of conhost | No |
| Terminal profile (WezTerm) | See `wezterm/` and `windows-terminal/` in this repo | Keybindings and fonts are managed by this repo | No |
| WSL2 resource caps | `%UserProfile%\.wslconfig`, then `wsl --shutdown` | Defaults: `memory` = 50% of RAM, `processors` = all, `swap` = 25% of RAM | No |

```powershell
# Per-user: Explorer shows file extensions and hidden files (these values are already set this way on this machine)
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-ItemProperty $adv -Name HideFileExt -Type DWord -Value 0
Set-ItemProperty $adv -Name Hidden -Type DWord -Value 1
Stop-Process -Name explorer   # Explorer restarts itself; or sign out/in

# Long paths (admin, elevated prompt) -- Microsoft's documented command
New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force
```

`.wslconfig` example (Microsoft doc syntax; paths need escaped backslashes; units `GB`/`MB`):

```ini
[wsl2]
memory=8GB
processors=4
swap=2GB

[experimental]
autoMemoryReclaim=gradual
sparseVhd=true
```

`autoMemoryReclaim` and `sparseVhd` live under `[experimental]` in the current doc (`autoMemoryReclaim` default `dropCache`, `sparseVhd` default `false`). WSL Settings in the Start menu edits the same file. Docker Desktop with the WSL2 backend uses this file too.

## 9. Measuring

| Tool | How | Use |
| --- | --- | --- |
| Task Manager | Ctrl+Shift+Esc > Processes / Startup apps / Performance | First look; sort by Memory, CPU, Disk. Startup impact column |
| Resource Monitor | `resmon` > CPU / Memory / Disk / Network | Per-process disk and file activity. Needs the `FileInfo` filter to show file names for a Dev Drive |
| PowerShell | see below | Scriptable snapshots |
| Autoruns (Sysinternals) | Run `autoruns.exe`; Options > Hide Microsoft Entries; use the Logon, Services, Scheduled Tasks, Explorer tabs; uncheck to disable (do not delete). CLI: `autorunsc -a * -m -c` | Most complete list of auto-start locations; can check signatures and VirusTotal; User menu shows other accounts. Viewing: no admin. Changing services/tasks/other users: admin |
| Process Explorer (Sysinternals) | `procexp` | Process tree, handles/DLLs, which process locks a file; replaces Task Manager for deep dives |
| Windows Performance Recorder | `wpr` / Windows Performance Analyzer | Boot/sign-in traces when you need hard numbers (needs `FileInfo` on a Dev Drive) |

```powershell
# Top memory consumers (working set, MB)
Get-Process | Sort-Object WS -Descending | Select-Object -First 15 Name, Id, @{n='WS_MB';e={[int]($_.WS/1MB)}}, @{n='CPU_s';e={[int]$_.CPU}}

# Group by name (many Chrome/Edge/IntelliJ child processes)
Get-Process | Group-Object Name | ForEach-Object { [pscustomobject]@{Name=$_.Name; Count=$_.Count; WS_MB=[int](($_.Group | Measure-Object WS -Sum).Sum/1MB)} } | Sort-Object WS_MB -Descending | Select-Object -First 15

# Services that auto-start and are running
Get-Service | Where-Object { $_.StartType -eq 'Automatic' -and $_.Status -eq 'Running' } | Sort-Object DisplayName | Select-Object Name, DisplayName
```

## 10. OneDrive, Edge, Teams: stop auto-start without uninstalling

| App | How (per-user) | Notes |
| --- | --- | --- |
| OneDrive | Settings > Apps > Startup > OneDrive Off. Or OneDrive tray icon > Settings > Sync and backup > Advanced settings > "Start OneDrive automatically when I sign in to Windows" Off. Here the entry is `HKCU\...\Run\OneDrive` = `OneDrive.exe /background` | Leaves the app installed; sync pauses when it is not running. Known folder backup (Desktop/Documents) may keep files in OneDrive: pause sync before turning it off. (managed) by Intune/GPO that silently signs in or forces startup |
| Edge Startup boost | Edge > `edge://settings/system/manageSystem` > "Startup boost" Off | Keeps a minimal Edge process alive after sign-in to speed launching |
| Edge background running | Edge > `edge://settings/system` > "Continue running background extensions and apps when Microsoft Edge is closed" Off | Exact label could not be confirmed against current Edge builds: check the page. Policies: `StartupBoostEnabled`, `BackgroundModeEnabled` (managed) |
| Teams (new) | Settings > Apps > Startup > Microsoft Teams Off; also Teams > Settings > General > "Auto-start Teams" Off | May appear twice: "Microsoft Teams" and "Microsoft Teams (personal)", each has its own toggle. Disabling the Chat taskbar item stops the personal client reinstalling. (managed) for work accounts |
| Other chat/updater launchers | Same Startup list | Spotify, Discord, Steam, Adobe, Docker Desktop (set "Start when you sign in" off in its settings) |

## Do not do

- **Do not run "debloat" or "tweak" scripts** that mass-delete Appx packages, edit dozens of registry keys, block telemetry hosts or replace Windows Update. They break Windows Update, Store, Defender or servicing and are often reverted by cumulative updates.
- **Do not disable Windows Update, Defender, Firewall, Tamper Protection, SmartScreen or UAC** to "save resources". Their cost is small compared to what they prevent. Use Dev Drive performance mode instead.
- **Do not add `C:\`, `D:\`, `%USERPROFILE%`, `.java`/`.class`/`.jar` extension exclusions or process exclusions for `java.exe`, `node.exe`, `cargo.exe`, `mvn`, `git.exe`, shells.** They remove scanning for everything those processes touch.
- **Do not disable the page file** (or set it tiny). Windows and many apps (including JVMs, browsers) rely on commit charge and crash dumps need it; with 64 GB of RAM it still helps. Leave System managed size.
- **Do not run registry "cleaners", "RAM optimizers" or third-party "booster" suites.** They do not speed anything up and can break things.
- **Do not disable services in bulk** (e.g. "services to disable for gaming/dev" lists), do not delete `SoftwareDistribution`/`WinSxS` by hand, and do not use `DISM /ResetBase` casually (it removes the ability to uninstall updates).
- **Do not turn off hibernation or Fast Startup just because a guide says so**; it frees disk space only. Also stops hybrid sleep (Microsoft warns of possible data loss on power loss).
- **Do not set `Prefetch/Superfetch` registry values, "ReadyBoost", "TCP optimizer" or MTU tweaks.** No supported benefit on current hardware.
- **Do not enable Developer Mode, device discovery or Device Portal "just in case"**: they open ports/services you do not need for Java/Node/Rust work.
- **Do not hand-edit Group Policy-managed values on a corporate laptop**; they will revert or flag the device. Ask IT for an exception (e.g. Dev Drive allowed, specific Defender exclusion).
- **Do not delete OneDrive, Edge or WebView2** to save RAM: Edge/WebView2 are dependencies of Widgets, Teams, Office and many dev tools. Stop their auto-start instead.

## Unverified / version-dependent (re-check before relying)

- `HKCU\Software\Policies\Microsoft\Windows\Explorer\DisableSearchBoxSuggestions`: no Microsoft doc found for it in Windows 11 Start; community reports conflict. It is present (=1) on this machine, but whether Start honors it is unconfirmed.
- Activity history page and exact wording of some Privacy toggles move between 24H2/25H2/26H1 builds.
- `RemoveMicrosoftCopilotApp`: coverage only from news sources; edition (Pro vs Enterprise/Education) support is inconsistent between sources.
- Edge "Continue running background extensions..." label: confirm in `edge://settings/system`.
- IntelliJ `idea.system.path` redirect and any automatic Defender-exclusion prompts: not covered by the Microsoft sources used here.
- `TaskbarDa` (Widgets) registry write may be blocked on recent builds; use the Settings toggle.

## Sources

Read in full (fetched):

- https://learn.microsoft.com/en-us/windows/dev-drive/
- https://learn.microsoft.com/en-us/defender-endpoint/microsoft-defender-endpoint-antivirus-performance-mode
- https://learn.microsoft.com/en-us/defender-endpoint/microsoft-defender-antivirus-exclusions-overview (fetched via the `configure-extension-file-exclusions-microsoft-defender-antivirus` URL, which redirects here)
- https://learn.microsoft.com/en-us/windows/wsl/wsl-config
- https://learn.microsoft.com/en-us/windows/win32/fileio/maximum-file-path-limitation
- https://learn.microsoft.com/en-us/windows/advanced-settings/developer-mode
- https://learn.microsoft.com/en-us/windows/advanced-settings/sudo/
- https://learn.microsoft.com/en-us/windows/client-management/manage-recall
- https://learn.microsoft.com/en-us/windows/configuration/windows-spotlight/
- https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-search
- https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-explorer
- https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization
- https://learn.microsoft.com/en-us/troubleshoot/windows-client/setup-upgrade-and-drivers/disable-and-re-enable-hibernation
- https://learn.microsoft.com/en-us/sysinternals/downloads/autoruns
- https://support.microsoft.com/en-us/windows/configure-startup-applications-in-windows-115a420a-0bff-4a6f-90e0-1934c844e473
- https://support.microsoft.com/en-us/topic/4f32dffe-b97c-40e8-a790-3ca10373a1ef (Manage background activity for apps in Windows)
- https://support.microsoft.com/en-us/windows/manage-drive-space-with-storage-sense-654f6ada-7bfc-45e5-966b-e24aded96ad5
- https://support.microsoft.com/en-us/windows/search-indexing-in-windows-10-da061c83-af6b-095c-0f7a-4dfecda4d15a
- https://support.microsoft.com/en-us/edge/get-help-with-startup-boost

Used via search results only (snippets, not read in full; treat as secondary):

- https://support.microsoft.com/en-au/windows/power-settings-in-windows-11-0d6a2b6b-2e87-4611-9980-ac9ea2175734 (Power mode)
- https://learn.microsoft.com/DeployEdge/microsoft-edge-browser-policies/startupboostenabled and `.../backgroundmodeenabled` (Edge policies)
- https://www.windowslatest.com/2026/10/26/everyone-says-disabling-sysmain-speeds-up-windows-11-so-i-benchmarked-it-on-two-pcs-k4l9/ (SysMain benchmark)
- https://techcommunity.microsoft.com/blog/windows-itpro-blog/policy-based-removal-of-pre-installed-microsoft-store-apps/4463835 and news coverage of `RemoveMicrosoftCopilotApp`
- https://woshub.com/disable-web-search-windows-start-menu/ and https://www.winhelponline.com/blog/disable-explorer-search-box-suggestions-windows-7/ (community: `DisableSearchBoxSuggestions`, `BingSearchEnabled`)
- Local checks on this machine (Windows 11 10.0.26300): registry values, `powercfg /a`, services, `git config --show-origin`.
