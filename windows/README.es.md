# Windows 11 Pro: ajuste de una estación de trabajo de desarrollo (sin admin)

[English](README.md) · **Español**

Guía rápida para reducir el consumo de recursos en segundo plano y controlar qué se ejecuta, **usando solo ajustes por usuario**. Nada de esto necesita una consola elevada ni consentimiento de UAC: cada paso es la app Configuración, los ajustes propios de una app, o `HKCU`. Investigado el 2026-11-30 contra páginas de Microsoft Learn / Soporte (ver "Fuentes"); verificado en Windows 11 build 10.0.26300 desde una sesión sin elevar.

Convenciones:

- **(managed)** = Directiva de grupo / Intune puede sobrescribirlo o bloquearlo en un equipo corporativo. Si un interruptor está en gris o vuelve a su valor después de reiniciar, es una directiva, no una falla: pregunta a IT en lugar de pelearte con él.
- Las rutas de Configuración son para Windows 11 24H2/25H2 (los nombres de los menús se dejan en inglés, como en la interfaz en inglés). Microsoft mueve las páginas entre versiones; usa el buscador de Configuración si una ruta no coincide.
- Los cambios para toda la máquina (Dev Drive, exclusiones de Defender, rutas largas, hibernación, servicios, Modo de desarrollador, sudo) necesitan admin y quedan fuera de alcance a propósito.

## Guías

| Guía                                                  | Cubre                                                                                                                                                   |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [Ajustes de Windows](system/README.es.md)             | Apps de inicio y en segundo plano, energía, efectos visuales, privacidad, Inicio/barra de tareas/búsqueda, almacenamiento, ajustes de desarrollo, medir |
| [Microsoft Edge](edge/README.es.md)                   | Startup boost, apps en segundo plano, modo de eficiencia, el chat lateral de Teams, pestañas de Edge en Alt+Tab                                         |
| [Microsoft Teams](teams/README.es.md)                 | Arranque automático, efficiency mode, apertura de links, reuniones más livianas                                                                         |
| [OneDrive](onedrive/README.es.md)                     | Evitar que arranque al iniciar sesión                                                                                                                   |
| [WSL2](wsl/README.es.md)                              | Limitar memoria y CPU con `.wslconfig`                                                                                                                  |
| [Cloud PC / Escritorio remoto](cloud-pc/README.es.md) | Reducir el retraso de una sesión remota                                                                                                                 |

## Lista rápida (ordenada por impacto)

1. Mide primero: Administrador de tareas > Startup apps y Processes, ordenado por Memoria/CPU/Disco. Arregla los peores, no todo ([Medir](system/README.es.md#8-medir)).
2. Desactiva las apps de inicio que no necesitas: Settings > Apps > Startup (o `optimize.ps1 -DisableStartup`).
3. Evita que [OneDrive](onedrive/README.es.md), [Teams](teams/README.es.md) y [Edge](edge/README.es.md) arranquen solos o se ejecuten en segundo plano; sin chat de Teams al lado en Edge, modo de eficiencia activado en Edge y en Teams.
4. Pon los permisos de segundo plano por app en Never para las apps de las que no necesitas notificaciones ([Ajustes de Windows](system/README.es.md#1-apps-de-inicio-y-apps-en-segundo-plano)).
5. Pon el Power mode en Best performance cuando esté conectado a la corriente: Settings > System > Power & battery.
6. Ejecuta `pwsh ./main.ps1 -Tool windows-optimize` (la tabla de ajustes de abajo): transparencia, animaciones, privacidad, sugerencias de Inicio, extensiones de archivo, archivos ocultos.
7. Indexación de búsqueda: mantén el modo Classic; excluye las carpetas de desarrollo (`node_modules`, `target`, `.git`, `.m2`, `.gradle`).
8. Datos de diagnóstico opcionales desactivados. (managed)
9. Desactiva Widgets y los destacados de búsqueda: el script no puede ([Ajustes de Windows](system/README.es.md#5-inicio-barra-de-tareas-notificaciones-búsqueda)).
10. Windows Terminal como terminal predeterminada.
11. WSL2 (si lo usas): limita `memory` / `processors` ([WSL2](wsl/README.es.md)).
12. Libera disco: activa el Sensor de almacenamiento; vacía `%TEMP%`.
13. Revisa tus propias entradas de inicio automático con Autoruns (basta con verlas); desactívalas, no las borres.
14. Deja en paz el archivo de paginación, SysMain, Windows Search, Windows Update y Defender (ver "Qué no hacer").

## Script: `optimize.ps1`

Aplica los ajustes de registro por usuario de abajo, de forma idempotente. Solo escribe bajo `HKCU` (cada clave verificada como escribible sin elevación). Se ejecuta por sí solo, o desde `main.ps1` como dos entradas opcionales de "Other installs" (nunca forman parte de `-All` ni de la `A` del menú):

| Entrada de main.ps1                                           | Ejecuta                                                      |
| ------------------------------------------------------------- | ------------------------------------------------------------ |
| `windows-optimize` (`pwsh ./main.ps1 -Tool windows-optimize`) | `optimize.ps1`: todos los ajustes de la tabla de abajo       |
| `edge-tabs` (`pwsh ./main.ps1 -Tool edge-tabs`)               | `optimize.ps1 -Tweak EdgeTabsAltTab`: solo el ajuste de Edge |

 Cada valor que cambia se guarda antes en `<WINDOWS__BACKUP_DIR>/<timestamp>/windows-optimize.json` (el directorio de respaldos de `application.properties`).

| Comando                                                          | Acción                                                                           |
| ---------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| `pwsh windows/optimize.ps1 -WhatIf`                              | Vista previa, no cambia nada                                                     |
| `pwsh windows/optimize.ps1`                                      | Aplica los ajustes                                                               |
| `pwsh windows/optimize.ps1 -Tweak EdgeTabsAltTab,FileExtensions` | Aplica solo estos ajustes (nombres de la columna Ajuste de abajo)                |
| `pwsh windows/optimize.ps1 -ListStartup`                         | Lista las entradas de inicio de sesión y su estado                               |
| `pwsh windows/optimize.ps1 -DisableStartup OneDrive,Steam`       | Desactiva entradas de inicio, el mismo interruptor que Settings > Apps > Startup |
| `pwsh windows/optimize.ps1 -Restore <file>.json`                 | Restaura exactamente los valores anteriores                                      |

### Qué hace cada ajuste

Todos los valores viven bajo `HKCU\Software\Microsoft\Windows\CurrentVersion` (abreviado `CV`). Cada uno es la forma en el registro de un interruptor de Configuración, así que también puedes verificarlo o deshacerlo ahí. Cierra sesión y vuelve a entrar después (o reinicia el Explorador) para que se apliquen los cambios de Inicio y del Explorador.

| Ajuste                 | Valor de registro (se pone a)                                                 | Qué hace                                                                                                                               | Cómo ayuda                                                                                                                                                         |
| ---------------------- | ----------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `AdvertisingId`        | `CV\AdvertisingInfo` `Enabled` (0)                                            | Desactiva el identificador de publicidad (Settings > Privacy & security > General)                                                     | Las apps ya no pueden construir un perfil publicitario tuyo entre apps                                                                                             |
| `TailoredExperiences`  | `CV\Privacy` `TailoredExperiencesWithDiagnosticDataEnabled` (0)               | Sin consejos, anuncios ni ofertas personalizados a partir de tus datos de diagnóstico                                                  | Menos contenido promocional y menos uso de tus datos                                                                                                               |
| `Transparency`         | `CV\Themes\Personalize` `EnableTransparency` (0)                              | Desactiva los efectos de transparencia acrílico/desenfoque                                                                             | Menos trabajo de composición de GPU/CPU; la interfaz se nota algo más ágil, sobre todo en laptops y GPUs integradas                                                |
| `RecentFiles`          | `CV\Explorer\Advanced` `Start_TrackDocs` (0)                                  | Sin archivos abiertos recientemente en Inicio, en la página principal del Explorador ni en las jump lists                              | Menos rastreo y desorden; ya no se muestran rutas de archivos antiguas                                                                                             |
| `StartRecommendations` | `CV\Explorer\Advanced` `Start_IrisRecommendations` (0)                        | Sin consejos, accesos directos ni apps nuevas en la zona "Recommended" de Inicio                                                       | Menú Inicio más limpio, menos promociones                                                                                                                          |
| `AccountNotifications` | `CV\Explorer\Advanced` `Start_AccountNotifications` (0)                       | Sin avisos de la cuenta Microsoft (respaldo, inicio de sesión) en el menú de perfil de Inicio                                          | Menos interrupciones                                                                                                                                               |
| `FileExtensions`       | `CV\Explorer\Advanced` `HideFileExt` (0)                                      | El Explorador muestra las extensiones de archivo (`.ps1`, `.exe`, `.json`)                                                             | Siempre ves el tipo real del archivo: más seguro, e imprescindible para desarrollar                                                                                |
| `HiddenFiles`          | `CV\Explorer\Advanced` `Hidden` (1)                                           | El Explorador muestra archivos y carpetas ocultos (`.git`, `.config`, `AppData`)                                                       | Los dotfiles y carpetas de config se ven sin cambiar de vista                                                                                                      |
| `EdgeTabsAltTab`       | `CV\Explorer\Advanced` `MultiTaskingAltTabFilter` (3)                         | Alt+Tab y Snap Assist listan solo las ventanas abiertas, no cada pestaña de Edge (Settings > System > Multitasking: "Don't show tabs") | Alt+Tab se mantiene corto y cambia de app, no de pestaña del navegador                                                                                             |
| `MinimizeAnimation`    | `HKCU\Control Panel\Desktop\WindowMetrics` `MinAnimate` ("0", valor de texto) | Sin animación al minimizar o maximizar una ventana; se aplica después de cerrar sesión y volver a entrar                               | Cambios de estado de ventana instantáneos. Por Escritorio remoto cada cuadro animado se codifica y se envía, así que esto también reduce tráfico y retraso visible |
| `TaskbarAnimations`    | `CV\Explorer\Advanced` `TaskbarAnimations` (0)                                | Sin animaciones de la barra de tareas (botones que entran deslizándose, miniaturas que aparecen con fundido)                           | Barra de tareas más ágil; menos cuadros que enviar en una sesión remota                                                                                            |
| `TipsNotifications`    | `CV\ContentDeliveryManager` `SubscribedContent-338389Enabled` (0)             | Sin notificaciones de "consejos y sugerencias"                                                                                         | Menos interrupciones y popups promocionales                                                                                                                        |
| `StartSuggestions`     | `CV\ContentDeliveryManager` `SystemPaneSuggestionsEnabled` (0)                | Sin sugerencias de apps (apps promocionadas) en Inicio                                                                                 | Menú Inicio más limpio, sin anuncios                                                                                                                               |

`EdgeTabsAltTab`: el significado de `3` viene de documentación de la comunidad (Winaero, ElevenForum), no de Microsoft. Después de aplicarlo, verifica que Settings > System > Multitasking muestra "Don't show tabs".

Widgets no está en el script: Windows bloquea las escrituras sin elevar en su valor de registro (`TaskbarDa`). Usa el interruptor de Configuración ([Ajustes de Windows](system/README.es.md#5-inicio-barra-de-tareas-notificaciones-búsqueda)). `core.longpaths` para Git está en el `git/gitconfig` de este repo.

### Lo que el script no puede hacer

Los ajustes dentro de Edge y Teams (modo de eficiencia, el chat lateral de Teams, pestañas suspendidas) no se pueden poner con un script sin admin: ver "Qué puede hacer un script" en [Edge](edge/README.es.md#5-qué-puede-hacer-un-script) y [Teams](teams/README.es.md#5-qué-puede-hacer-un-script). Las entradas de inicio de Edge y OneDrive son entradas `Run` normales, así que `-DisableStartup` las maneja; el Teams nuevo usa una tarea de inicio, que no maneja: desactívala a mano.

## Qué no hacer

- **No ejecutes scripts de "debloat" o "tweak"** que quitan apps en masa, editan decenas de claves de registro o bloquean los hosts de telemetría. Rompen Windows Update, la Store o Defender, y las actualizaciones suelen revertirlos.
- **No intentes desactivar Windows Update, Defender, el Firewall, SmartScreen o UAC** para "ahorrar recursos".
- **No cambies el archivo de paginación**; déjalo administrado por el sistema.
- **No ejecutes "limpiadores" de registro, "optimizadores de RAM" ni paquetes "booster".**
- **No desinstales Edge ni WebView2**: Widgets, Teams, Office y muchas herramientas de desarrollo dependen de ellos. Evita que arranquen solos en su lugar.
- **No edites a mano valores gestionados por directiva en un laptop corporativo**; vuelven a su valor o marcan el dispositivo.

## Fuentes

Leídas completas (descargadas):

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

Solo desde resultados de búsqueda (secundarias):

- https://support.microsoft.com/en-au/windows/power-settings-in-windows-11-0d6a2b6b-2e87-4611-9980-ac9ea2175734 (Power mode)
- https://support.microsoft.com/en-us/topic/b0e1a1c1-bd62-462c-9ed5-5938b9c649f0 (Web links from Outlook emails and Teams chats open in Microsoft Edge)
- https://support.microsoft.com/en-us/edge/learn-about-performance-features-in-microsoft-edge (Efficiency mode, sleeping tabs)
- https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/hubssidebarenabled (`HubsSidebarEnabled` policy)
- https://learn.microsoft.com/en-us/answers/questions/4417715/how-to-disable-gpu-hardware-acceleration-in-the-ne (no GPU acceleration toggle in new Teams)
- https://support.microsoft.com/en-us/office/change-settings-in-teams-b506e8f1-1a96-4cf1-8c6b-b6ed4f424bc7 (Teams Efficiency mode: Settings > General)
- https://github.com/plinklabs/Anchor/issues/405 (los usuarios estándar tienen acceso de solo lectura a `HKCU\Software\Policies`)
- https://jpassing.com/2021/08/09/using-registry-based-group-policies-in-applications/ (lo mismo: la clave Policies no se puede escribir sin admin)
- Verificaciones locales en Windows 11 10.0.26300, sin elevar: valores de registro, acceso de escritura a cada clave que toca `optimize.ps1`.
