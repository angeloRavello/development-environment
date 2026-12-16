# Microsoft Edge: lighter on a low-resource PC

**English** · [Español](README.es.md)

Per-user Edge settings, no admin. Back to the [Windows guide index](../README.md).
Labels change between Edge versions; use the search box in `edge://settings`
if a path is off. **(managed)** = your company can set or lock it: check
`edge://policy` to see which settings are managed.

## 1. Stop it from running in the background

| Setting                | How                                                                                                            | Effect                                                               |
| ---------------------- | -------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------- |
| Startup boost          | `edge://settings/system` > "Startup boost" Off                                                                 | Without it, Edge does not keep a minimal process alive after sign-in |
| Background apps        | `edge://settings/system` > "Continue running background extensions and apps when Microsoft Edge is closed" Off | Nothing of Edge stays in memory after you close it. (managed)        |
| Auto-launch at sign-in | Settings > Apps > Startup > Microsoft Edge Off, or `optimize.ps1 -DisableStartup <name>` (section 5)           | Only present when Edge registered itself to open at sign-in          |

## 2. Use less memory while it runs

| Setting             | How                                                                                               | Effect                                                                         |
| ------------------- | ------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| Efficiency mode     | `edge://settings/system` > Performance > Efficiency mode On                                       | Sleeps inactive tabs sooner and reduces background work                        |
| Sleeping tabs       | `edge://settings/system` > Performance > "Save resources with sleeping tabs" On, shortest timeout | Default is 2 hours. With Efficiency mode on, Edge uses its own shorter timeout |
| Sidebar and Copilot | `edge://settings/sidebar`: turn off "Always show sidebar" and the apps you do not use             | (managed)                                                                      |
| Extensions          | `edge://extensions`: remove what you do not use                                                   | Each one runs its own process                                                  |
| Measure             | Shift+Esc in Edge (Browser task manager)                                                          | Shows which tab or extension uses the memory                                   |

## 3. Links from Teams (the side chat)

Links clicked in a Teams chat open in Edge with that Teams chat beside the
page, in Edge's sidebar: a second copy of the conversation, with its own
memory.

| Setting                       | How                                                                                                                              | Effect                                                                                           |
| ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| No Teams chat beside the link | `edge://settings/sidebar` > App and notification settings > Teams > "Automatically open Teams chat context in the side pane" Off | Links still open in Edge, without the side chat. The Outlook toggle on the same page is separate |
| Remove Teams from the sidebar | Right-click its icon in Edge's sidebar > Hide from sidebar                                                                       | Only hides the icon                                                                              |
| Open links in another browser | Teams side: see [Teams](../teams/README.md#3-links)                                                                              |                                                                                                  |

## 4. Edge tabs in Alt+Tab

| Setting         | How                                                                                                                                                                         | Effect                                                   |
| --------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------- |
| Don't show tabs | Settings > System > Multitasking > "Show tabs from apps when snapping or pressing Alt+Tab": Don't show tabs. **Tweak `EdgeTabsAltTab`** (`pwsh ./main.ps1 -Tool edge-tabs`) | Alt+Tab and Snap Assist list windows, not every Edge tab |

## 5. What a script can do

| Setting                                                       | Scriptable? | How / why not                                                                                                                                                   |
| ------------------------------------------------------------- | ----------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Auto-launch at sign-in                                        | Yes         | It is a `MicrosoftEdgeAutoLaunch_<id>` entry in your `Run` key. Get the exact name with `pwsh windows/optimize.ps1 -ListStartup`, then `-DisableStartup <name>` |
| Edge tabs in Alt+Tab                                          | Yes         | Tweak `EdgeTabsAltTab`                                                                                                                                          |
| Everything in sections 1 to 3 that lives in `edge://settings` | No          | See below                                                                                                                                                       |

Edge has two places for these settings, and neither works for a script
without admin:

- **Policies** (`HKCU\Software\Policies\Microsoft\Edge`, e.g.
  `StartupBoostEnabled`, `HubsSidebarEnabled`): Microsoft's documented way
  to set them from outside. But Windows gives a standard user read-only
  access to `HKCU\Software\Policies`, and on a company machine Intune or
  Group Policy owns that key.
- **Edge's own files** (`Preferences` and `Local State` in the Edge profile):
  internal, undocumented and rewritten by Edge, and Chromium-based browsers
  protect part of them with a hash, so edited values can be reset.

Read-only check of the first one on your machine (writes nothing):

```powershell
$k = try { [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Policies', $true) } catch { $null }
if ($k) { $k.Dispose(); 'writable' } else { 'not writable (normal for a standard user)' }
```
