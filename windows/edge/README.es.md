# Microsoft Edge: más liviano en una computadora de pocos recursos

[English](README.md) · **Español**

Ajustes de Edge por usuario, sin admin. Volver al [índice de la guía de Windows](../README.es.md).
Los nombres cambian entre versiones de Edge; usa el buscador de
`edge://settings` si una ruta no coincide. **(managed)** = tu empresa puede
ponerlo o bloquearlo: revisa `edge://policy` para ver qué ajustes están
gestionados.

## 1. Evitar que corra en segundo plano

| Ajuste                     | Cómo                                                                                                           | Efecto                                                                    |
| -------------------------- | -------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| Startup boost              | `edge://settings/system` > "Startup boost" Off                                                                 | Sin él, Edge no mantiene un proceso mínimo vivo después de iniciar sesión |
| Apps en segundo plano      | `edge://settings/system` > "Continue running background extensions and apps when Microsoft Edge is closed" Off | Nada de Edge queda en memoria después de cerrarlo. (managed)              |
| Arranque al iniciar sesión | Settings > Apps > Startup > Microsoft Edge Off, o `optimize.ps1 -DisableStartup <name>` (sección 5)            | Solo existe si Edge se registró para abrirse al iniciar sesión            |

## 2. Usar menos memoria mientras corre

| Ajuste                  | Cómo                                                                                                 | Efecto                                                                                           |
| ----------------------- | ---------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| Modo de eficiencia      | `edge://settings/system` > Performance > Efficiency mode On                                          | Duerme antes las pestañas inactivas y reduce el trabajo en segundo plano                         |
| Pestañas suspendidas    | `edge://settings/system` > Performance > "Save resources with sleeping tabs" On, el tiempo más corto | El predeterminado es 2 horas. Con Efficiency mode activado, Edge usa su propio tiempo, más corto |
| Barra lateral y Copilot | `edge://settings/sidebar`: desactiva "Always show sidebar" y las apps que no uses                    | (managed)                                                                                        |
| Extensiones             | `edge://extensions`: quita las que no uses                                                           | Cada una corre en su propio proceso                                                              |
| Medir                   | Shift+Esc en Edge (Browser task manager)                                                             | Muestra qué pestaña o extensión usa la memoria                                                   |

## 3. Links desde Teams (el chat lateral)

Los links de un chat de Teams se abren en Edge con ese chat de Teams al lado
de la página, en la barra lateral de Edge: una segunda copia de la
conversación, con su propia memoria.

| Ajuste                             | Cómo                                                                                                                             | Efecto                                                                                                            |
| ---------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Sin chat de Teams al lado del link | `edge://settings/sidebar` > App and notification settings > Teams > "Automatically open Teams chat context in the side pane" Off | Los links se siguen abriendo en Edge, sin el chat lateral. El interruptor de Outlook en la misma página es aparte |
| Quitar Teams de la barra lateral   | Clic derecho en su ícono en la barra lateral de Edge > Hide from sidebar                                                         | Solo oculta el ícono                                                                                              |
| Abrir links en otro navegador      | Del lado de Teams: ver [Teams](../teams/README.es.md#3-links)                                                                    |                                                                                                                   |

## 4. Pestañas de Edge en Alt+Tab

| Ajuste              | Cómo                                                                                                                                                                         | Efecto                                                         |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------- |
| No mostrar pestañas | Settings > System > Multitasking > "Show tabs from apps when snapping or pressing Alt+Tab": Don't show tabs. **Ajuste `EdgeTabsAltTab`** (`pwsh ./main.ps1 -Tool edge-tabs`) | Alt+Tab y Snap Assist listan ventanas, no cada pestaña de Edge |

## 5. Qué puede hacer un script

| Ajuste                                                       | ¿Se puede con script? | Cómo / por qué no                                                                                                                                                     |
| ------------------------------------------------------------ | --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Arranque al iniciar sesión                                   | Sí                    | Es una entrada `MicrosoftEdgeAutoLaunch_<id>` en tu clave `Run`. Obtén el nombre exacto con `pwsh windows/optimize.ps1 -ListStartup` y luego `-DisableStartup <name>` |
| Pestañas de Edge en Alt+Tab                                  | Sí                    | Ajuste `EdgeTabsAltTab`                                                                                                                                               |
| Todo lo de las secciones 1 a 3 que vive en `edge://settings` | No                    | Ver abajo                                                                                                                                                             |

Edge guarda estos ajustes en dos lugares, y ninguno sirve para un script sin
admin:

- **Directivas** (`HKCU\Software\Policies\Microsoft\Edge`, p. ej.
  `StartupBoostEnabled`, `HubsSidebarEnabled`): la forma documentada por
  Microsoft de ponerlos desde fuera. Pero Windows le da a un usuario estándar
  acceso de solo lectura a `HKCU\Software\Policies`, y en un equipo de la
  empresa esa clave es de Intune o de Group Policy.
- **Los archivos propios de Edge** (`Preferences` y `Local State` en el
  perfil de Edge): internos, sin documentar y reescritos por Edge, y los
  navegadores basados en Chromium protegen parte de ellos con un hash, así
  que los valores editados pueden volver atrás.

Verificación de solo lectura de lo primero en tu máquina (no escribe nada):

```powershell
$k = try { [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Policies', $true) } catch { $null }
if ($k) { $k.Dispose(); 'writable' } else { 'not writable (normal for a standard user)' }
```
