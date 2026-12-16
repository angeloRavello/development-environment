# OneDrive: stop auto-start without uninstalling

**English** · [Español](README.es.md)

Per-user, no admin. Back to the [Windows guide index](../README.md).
**(managed)** = your company can set or lock it.

| Setting               | How                                                                                                                      | Notes                                                  |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------ |
| Windows startup entry | Settings > Apps > Startup > OneDrive Off                                                                                 | Sync pauses while it is not running. (managed)         |
| OneDrive's own option | OneDrive > Settings > Sync and backup > Advanced settings > "Start OneDrive automatically when I sign in to Windows" Off | The same switch, seen from OneDrive                    |
| By script             | `pwsh windows/optimize.ps1 -ListStartup`, then `-DisableStartup OneDrive`                                                | OneDrive is a normal `Run` entry; `-Restore` undoes it |

Start it by hand (Start menu > OneDrive) when you need to sync.
