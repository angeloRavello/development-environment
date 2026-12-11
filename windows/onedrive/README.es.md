# OneDrive: evitar que arranque solo sin desinstalarlo

[English](README.md) · **Español**

Por usuario, sin admin. Volver al [índice de la guía de Windows](../README.es.md).
**(managed)** = tu empresa puede ponerlo o bloquearlo.

| Ajuste                       | Cómo                                                                                                                     | Notas                                                       |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------- |
| Entrada de inicio de Windows | Settings > Apps > Startup > OneDrive Off                                                                                 | La sincronización se pausa mientras no corre. (managed)     |
| Opción propia de OneDrive    | OneDrive > Settings > Sync and backup > Advanced settings > "Start OneDrive automatically when I sign in to Windows" Off | El mismo interruptor, visto desde OneDrive                  |
| Con script                   | `pwsh windows/optimize.ps1 -ListStartup` y luego `-DisableStartup OneDrive`                                              | OneDrive es una entrada `Run` normal; `-Restore` lo deshace |

Ábrelo a mano (menú Inicio > OneDrive) cuando necesites sincronizar.
