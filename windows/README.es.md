# Windows 11 Pro: ajuste de una estación de trabajo de desarrollo (sin admin)

[English](README.md) · **Español**

Guía rápida para reducir el consumo de recursos en segundo plano y controlar qué se ejecuta, **usando solo ajustes por usuario**. Nada de esto necesita una consola elevada ni consentimiento de UAC: cada paso es la app Configuración, los ajustes propios de una app, o `HKCU`. Investigado el 2026-11-30 contra páginas de Microsoft Learn / Soporte (ver "Fuentes"); verificado en Windows 11 build 10.0.26300 desde una sesión sin elevar.

Convenciones:

- **(managed)** = Directiva de grupo / Intune puede sobrescribirlo o bloquearlo en un equipo corporativo. Si un interruptor está en gris o vuelve a su valor después de reiniciar, es una directiva, no una falla: pregunta a IT en lugar de pelearte con él.
- Las rutas de Configuración son para Windows 11 24H2/25H2 (los nombres de los menús se dejan en inglés, como en la interfaz en inglés). Microsoft mueve las páginas entre versiones; usa el buscador de Configuración si una ruta no coincide.
- Los cambios para toda la máquina (Dev Drive, exclusiones de Defender, rutas largas, hibernación, servicios, Modo de desarrollador, sudo) necesitan admin y quedan fuera de alcance a propósito.

## Script: `optimize.ps1`

Aplica los ajustes de registro por usuario de abajo, de forma idempotente. Solo escribe bajo `HKCU` (cada clave verificada como escribible sin elevación). Se ejecuta por sí solo, o desde `main.ps1` como dos entradas opcionales de "Other installs" (nunca forman parte de `-All` ni de la `A` del menú):

| Entrada de main.ps1 | Ejecuta |
| --- | --- |
| `windows-optimize` (`pwsh ./main.ps1 -Tool windows-optimize`) | `optimize.ps1`: todos los ajustes de la tabla de abajo |
| `edge-tabs` (`pwsh ./main.ps1 -Tool edge-tabs`) | `optimize.ps1 -Tweak EdgeTabsAltTab`: solo el ajuste de Edge |

 Cada valor que cambia se guarda antes en `<WINDOWS__BACKUP_DIR>/<timestamp>/windows-optimize.json` (el directorio de respaldos de `application.properties`).

| Comando | Acción |
| --- | --- |
| `pwsh windows/optimize.ps1 -WhatIf` | Vista previa, no cambia nada |
| `pwsh windows/optimize.ps1` | Aplica los ajustes |
| `pwsh windows/optimize.ps1 -Tweak EdgeTabsAltTab,FileExtensions` | Aplica solo estos ajustes (nombres de la columna Ajuste de abajo) |
| `pwsh windows/optimize.ps1 -ListStartup` | Lista las entradas de inicio de sesión y su estado |
| `pwsh windows/optimize.ps1 -DisableStartup OneDrive,Steam` | Desactiva entradas de inicio, el mismo interruptor que Settings > Apps > Startup |
| `pwsh windows/optimize.ps1 -Restore <file>.json` | Restaura exactamente los valores anteriores |

### Qué hace cada ajuste

Todos los valores viven bajo `HKCU\Software\Microsoft\Windows\CurrentVersion` (abreviado `CV`). Cada uno es la forma en el registro de un interruptor de Configuración, así que también puedes verificarlo o deshacerlo ahí. Cierra sesión y vuelve a entrar después (o reinicia el Explorador) para que se apliquen los cambios de Inicio y del Explorador.

| Ajuste | Valor de registro (se pone a) | Qué hace | Cómo ayuda |
| --- | --- | --- | --- |
| `AdvertisingId` | `CV\AdvertisingInfo` `Enabled` (0) | Desactiva el identificador de publicidad (Settings > Privacy & security > General) | Las apps ya no pueden construir un perfil publicitario tuyo entre apps |
| `TailoredExperiences` | `CV\Privacy` `TailoredExperiencesWithDiagnosticDataEnabled` (0) | Sin consejos, anuncios ni ofertas personalizados a partir de tus datos de diagnóstico | Menos contenido promocional y menos uso de tus datos |
| `Transparency` | `CV\Themes\Personalize` `EnableTransparency` (0) | Desactiva los efectos de transparencia acrílico/desenfoque | Menos trabajo de composición de GPU/CPU; la interfaz se nota algo más ágil, sobre todo en laptops y GPUs integradas |
| `RecentFiles` | `CV\Explorer\Advanced` `Start_TrackDocs` (0) | Sin archivos abiertos recientemente en Inicio, en la página principal del Explorador ni en las jump lists | Menos rastreo y desorden; ya no se muestran rutas de archivos antiguas |
| `StartRecommendations` | `CV\Explorer\Advanced` `Start_IrisRecommendations` (0) | Sin consejos, accesos directos ni apps nuevas en la zona "Recommended" de Inicio | Menú Inicio más limpio, menos promociones |
| `AccountNotifications` | `CV\Explorer\Advanced` `Start_AccountNotifications` (0) | Sin avisos de la cuenta Microsoft (respaldo, inicio de sesión) en el menú de perfil de Inicio | Menos interrupciones |
| `FileExtensions` | `CV\Explorer\Advanced` `HideFileExt` (0) | El Explorador muestra las extensiones de archivo (`.ps1`, `.exe`, `.json`) | Siempre ves el tipo real del archivo: más seguro, e imprescindible para desarrollar |
| `HiddenFiles` | `CV\Explorer\Advanced` `Hidden` (1) | El Explorador muestra archivos y carpetas ocultos (`.git`, `.config`, `AppData`) | Los dotfiles y carpetas de config se ven sin cambiar de vista |
| `EdgeTabsAltTab` | `CV\Explorer\Advanced` `MultiTaskingAltTabFilter` (3) | Alt+Tab y Snap Assist listan solo las ventanas abiertas, no cada pestaña de Edge (Settings > System > Multitasking: "Don't show tabs") | Alt+Tab se mantiene corto y cambia de app, no de pestaña del navegador |
| `MinimizeAnimation` | `HKCU\Control Panel\Desktop\WindowMetrics` `MinAnimate` ("0", valor de texto) | Sin animación al minimizar o maximizar una ventana; se aplica después de cerrar sesión y volver a entrar | Cambios de estado de ventana instantáneos. Por Escritorio remoto cada cuadro animado se codifica y se envía, así que esto también reduce tráfico y retraso visible |
| `TaskbarAnimations` | `CV\Explorer\Advanced` `TaskbarAnimations` (0) | Sin animaciones de la barra de tareas (botones que entran deslizándose, miniaturas que aparecen con fundido) | Barra de tareas más ágil; menos cuadros que enviar en una sesión remota |
| `TipsNotifications` | `CV\ContentDeliveryManager` `SubscribedContent-338389Enabled` (0) | Sin notificaciones de "consejos y sugerencias" | Menos interrupciones y popups promocionales |
| `StartSuggestions` | `CV\ContentDeliveryManager` `SystemPaneSuggestionsEnabled` (0) | Sin sugerencias de apps (apps promocionadas) en Inicio | Menú Inicio más limpio, sin anuncios |

`EdgeTabsAltTab`: el significado de `3` viene de documentación de la comunidad (Winaero, ElevenForum), no de Microsoft. Después de aplicarlo, verifica que Settings > System > Multitasking muestra "Don't show tabs".

Widgets no está en el script: Windows bloquea las escrituras sin elevar en su valor de registro (`TaskbarDa`). Usa el interruptor de Configuración (sección 5). `core.longpaths` para Git está en el `git/gitconfig` de este repo.

## Lista rápida (ordenada por impacto)

1. Mide primero: Administrador de tareas > Startup apps y Processes, ordenado por Memoria/CPU/Disco. Arregla los peores, no todo.
2. Desactiva las apps de inicio que no necesitas: Settings > Apps > Startup (o `optimize.ps1 -DisableStartup`).
3. Evita que OneDrive, Teams y Edge arranquen solos o se ejecuten en segundo plano (sección 8); sin chat de Teams al lado en Edge, Efficiency mode activado en Edge y en Teams (sección 11).
4. Pon los permisos de segundo plano por app en Never para las apps de las que no necesitas notificaciones.
5. Pon el Power mode en Best performance cuando esté conectado a la corriente: Settings > System > Power & battery.
6. Desactiva los efectos de transparencia y de animación: Settings > Accessibility > Visual effects.
7. Indexación de búsqueda: mantén el modo Classic; excluye las carpetas de desarrollo (`node_modules`, `target`, `.git`, `.m2`, `.gradle`).
8. Privacidad: datos de diagnóstico opcionales desactivados, experiencias personalizadas desactivadas, identificador de publicidad desactivado, sugerencias/consejos desactivados. (managed)
9. Desactiva las recomendaciones del menú Inicio, Widgets y los destacados de búsqueda.
10. Muestra las extensiones de archivo y los archivos ocultos; Windows Terminal como terminal predeterminada.
11. WSL2 (si lo usas): limita `memory` / `processors` en `%UserProfile%\.wslconfig`.
12. Libera disco: activa el Sensor de almacenamiento; vacía `%TEMP%`.
13. Revisa tus propias entradas de inicio automático con Autoruns (basta con verlas); desactívalas, no las borres.
14. Deja en paz el archivo de paginación, SysMain, Windows Search, Windows Update y Defender (ver "Qué no hacer").

## 1. Apps de inicio y apps en segundo plano

| Ajuste | Dónde | Por qué |
| --- | --- | --- |
| Interruptor de apps de inicio | Settings > Apps > Startup (ordenar por Status / Startup impact) | Apps que se lanzan al iniciar sesión. Escribe `HKCU\...\Explorer\StartupApproved`, el mismo interruptor que usa `optimize.ps1 -DisableStartup` |
| Apps de inicio (Administrador de tareas) | Ctrl+Shift+Esc > Startup apps > Disable | La misma lista más "Startup impact": High = CPU > 1 s o disco > 3 MB al arrancar |
| Carpeta Inicio del usuario | `shell:startup` en Win+R | Los accesos directos de aquí no siempre aparecen en Configuración; borra o mueve los que no quieras |
| Permiso de segundo plano por app | Settings > System > Power & battery > Battery usage > app "..." > Manage background activity: Always / Power optimized (default) / Never | Evita que una app de la Store/empaquetada se ejecute o se despierte cuando está cerrada. Las apps de escritorio (Win32) no aparecen aquí: usa los ajustes propios de la app |
| Lo mismo, desde la lista de apps | Settings > Apps > Installed apps > app "..." > Advanced options > Background apps permissions | El mismo interruptor; solo aparece en las apps que lo admiten |
| Tus tareas programadas | `taskschd.msc` > Task Scheduler Library: tareas creadas por apps para tu usuario (actualizadores de fabricantes) | Clic derecho > Disable funciona en las tareas que se ejecutan como tú. Las tareas bajo `\Microsoft\Windows` o de otros usuarios necesitan admin: déjalas |

Notas:

- (managed) Los agentes corporativos (VPN, EDR, respaldos, gestión) arrancan desde servicios/tareas; déjalos.
- Regla general: desactiva lanzadores, actualizadores, clientes de chat, clientes de almacenamiento en la nube, utilidades de GPU/RGB y apps "ayudantes". Conserva los drivers de audio/touchpad/seguridad y tu gestor de contraseñas.
- Volver a activar es un solo interruptor, así que desactivar sale barato para probar. Cierra sesión/vuelve a entrar y mide otra vez.

```powershell
# Solo lectura: qué arranca al iniciar sesión con tu usuario
pwsh windows/optimize.ps1 -ListStartup
Get-ChildItem ([Environment]::GetFolderPath('Startup'))
```

## 2. Energía

| Ajuste | Dónde | Por qué |
| --- | --- | --- |
| Power mode | Settings > System > Power & battery > Power mode ("Plugged in" y "On battery" por separado): Best power efficiency / Balanced / Best performance | Best performance con el equipo conectado a la corriente evita la limitación agresiva de CPU durante builds/indexación. Por defecto es Balanced. En gris = hay un plan de energía personalizado activo (cambiar de plan puede necesitar admin; déjalo) |
| Tiempos de suspensión/pantalla | Settings > System > Power & battery > Screen, sleep & hibernate timeouts | Evita que la suspensión interrumpa los builds |
| Utilidades del fabricante | MyASUS / Armoury Crate / Dell / Lenovo Vantage | Pueden sobrescribir tu Power mode; míralo ahí si vuelve a cambiar solo |

## 3. Efectos visuales y animaciones

| Ajuste | Dónde | Por qué |
| --- | --- | --- |
| Efectos de transparencia | Settings > Accessibility > Visual effects > Transparency effects (también en `optimize.ps1`) | Quita la composición acrílico/desenfoque; pequeño ahorro de GPU/CPU |
| Efectos de animación | Settings > Accessibility > Visual effects > Animation effects Off | Quita las animaciones de ventanas/menús; la interfaz se nota más ágil |
| Diálogo clásico de rendimiento | `SystemPropertiesPerformance.exe` > Adjust for best performance (o Custom: conserva "Smooth edges of screen fonts" y "Show thumbnails instead of icons") | Ajuste por usuario, sin admin |

En una máquina con mucha RAM la ganancia es pequeña: hazlo por agilidad. Mantén el suavizado de fuentes activado.

## 4. Privacidad y telemetría

| Ajuste | Dónde | Por qué |
| --- | --- | --- |
| Datos de diagnóstico opcionales | Settings > Privacy & security > Diagnostics & feedback > "Send optional diagnostic data" Off | "Required" es el mínimo en Pro ("off" solo existe en Enterprise/Education). Desactiva también "Improve inking and typing" y pon "Feedback frequency" en Never. (managed) |
| Borrar los datos de diagnóstico | la misma página > Delete diagnostic data | Limpia lo que se envió |
| Experiencias personalizadas | la misma página > Tailored experiences Off (también en `optimize.ps1`) | Evita consejos/anuncios personalizados a partir de los datos de diagnóstico |
| Identificador de publicidad | Settings > Privacy & security > General > personalized ads Off (también en `optimize.ps1`) | Evita el perfil publicitario entre apps |
| Historial de actividad | Settings > Privacy & security > Activity history, si existe en tu build | No está en todos los builds. (managed) |
| Copilot | Settings > Apps > Installed apps > Copilot > Uninstall; desanclarlo de la barra de tareas | Una app empaquetada normal por usuario en 24H2/25H2 |
| Recall | Solo en PCs Copilot+: Settings > Privacy & security > Recall & snapshots > "Save snapshots" Off | En otro hardware no hay nada que desactivar. Quitar el componente necesita admin: fuera de alcance |

## 5. Inicio, barra de tareas, notificaciones, búsqueda

| Ajuste | Dónde | Por qué |
| --- | --- | --- |
| Recomendaciones de Inicio | Settings > Personalization > Start: "Show recommended files...", "Show recently added apps", "Show account-related notifications" Off (también en `optimize.ps1`) | Menos desorden y rastreo en Inicio |
| Widgets | Settings > Personalization > Taskbar > Widgets Off | El host de Widgets (WebView2) se ejecuta en segundo plano cuando está activado. Solo desde Configuración: el valor de registro está protegido contra escritura |
| Consejos y sugerencias | Settings > System > Notifications > Additional settings: desmarca la experiencia de bienvenida, "Suggest ways to get the most out of Windows", "Get tips and suggestions" (también en `optimize.ps1`) | Quita promociones en las notificaciones y en Configuración |
| Pestañas de Edge en Alt+Tab | Settings > System > Multitasking > "Show tabs from apps when snapping or pressing Alt+Tab": Don't show tabs (también en `optimize.ps1`) | Si no, cada pestaña de Edge aparece como una ventana propia en Alt+Tab y Snap Assist |
| Destacados de búsqueda | Settings > Privacy & security > Search permissions > "Show search highlights" Off | Quita el contenido diario de Bing del cuadro de búsqueda. (managed) |
| Modo de indexación | Settings > Privacy & security > Searching Windows > Find My Files: Classic | Enhanced indexa todo el PC, incluidos los árboles de desarrollo |
| Excluir carpetas de desarrollo | la misma página > Excluded folders > Add an excluded folder | Mantén `node_modules`, `target`, `.git`, `.m2`, `.gradle` y la salida de los builds fuera del índice. Si en tu build esto muestra alguna vez un aviso de UAC, sáltalo: el modo Classic ya deja fuera del índice los árboles de desarrollo de `D:\` |

`fd`, `rg` y los pickers de Neovim no usan el índice de Windows, así que excluir las carpetas de desarrollo no cuesta nada.

Resultados web en Inicio: Microsoft solo documenta directivas para todo el equipo (admin). Los valores de registro por usuario de la comunidad (`BingSearchEnabled`, `DisableSearchBoxSuggestions`) no están documentados y puede que los builds actuales los ignoren, así que aquí no se recomiendan.

## 6. Almacenamiento

| Ajuste | Dónde | Por qué |
| --- | --- | --- |
| Sensor de almacenamiento | Settings > System > Storage > Storage Sense On; define la frecuencia de ejecución, la antigüedad de la Papelera y la de Descargas | Limpia automáticamente los archivos temporales y la Papelera de tu usuario. (managed) |
| Archivos temporales | Settings > System > Storage > Temporary files / Cleanup recommendations | Revisa antes de borrar |
| `%TEMP%` | `Remove-Item $env:TEMP\* -Recurse -Force -ErrorAction SilentlyContinue` | Seguro con las apps cerradas; los archivos bloqueados se omiten |

## 7. Ajustes de desarrollo (por usuario)

| Ajuste | Dónde | Por qué |
| --- | --- | --- |
| Opciones del Explorador | Explorador > View > Show > File name extensions, Hidden items (también en `optimize.ps1`) | Ver extensiones y dotfiles |
| Windows Terminal como predeterminada | Windows Terminal > Settings > Startup > Default terminal application | Las apps de consola se abren en Terminal en lugar de conhost |
| Perfil de terminal (WezTerm) | Ver `wezterm/` y `windows-terminal/` en este repo | Los atajos y las fuentes los gestiona este repo |
| Rutas largas en Git | `core.longpaths = true` en el `git/gitconfig` de este repo | Git maneja por sí mismo rutas profundas de Maven/`node_modules`, sin el flag del SO para toda la máquina |
| Límites de recursos de WSL2 | `%UserProfile%\.wslconfig`, después `wsl --shutdown` | Valores por defecto: `memory` = 50 % de la RAM, `processors` = todos, `swap` = 25 % de la RAM |

Ejemplo de `.wslconfig` (unidades `GB`/`MB`):

```ini
[wsl2]
memory=8GB
processors=4
swap=2GB

[experimental]
autoMemoryReclaim=gradual
sparseVhd=true
```

`autoMemoryReclaim` y `sparseVhd` están bajo `[experimental]` en la documentación actual. Docker Desktop con el backend WSL2 también usa este archivo.

## 8. OneDrive, Edge, Teams: evitar que arranquen solos sin desinstalarlos

| App | Cómo (por usuario) | Notas |
| --- | --- | --- |
| OneDrive | Settings > Apps > Startup > OneDrive Off, o OneDrive > Settings > Sync and backup > Advanced settings > "Start OneDrive automatically..." Off | La sincronización se pausa cuando no está en ejecución. (managed) |
| Startup boost de Edge | `edge://settings/system` > "Startup boost" Off | Mantiene un proceso mínimo de Edge vivo después de iniciar sesión |
| Apps en segundo plano de Edge | `edge://settings/system` > "Continue running background extensions and apps when Microsoft Edge is closed" Off | Verifica la etiqueta exacta en tu build. (managed) |
| Teams (nuevo) | Settings > Apps > Startup > Microsoft Teams Off; también Teams > Settings > General > "Auto-start Teams" Off | Teams de trabajo y personal pueden aparecer como dos entradas. (managed) para cuentas de trabajo |
| Otros lanzadores | La misma lista de inicio, o la opción "iniciar al iniciar sesión" de la propia app | Spotify, Discord, Steam, Adobe, Docker Desktop |

## 9. Medir

| Herramienta | Cómo | Uso |
| --- | --- | --- |
| Administrador de tareas | Ctrl+Shift+Esc > Processes / Startup apps / Performance | Primera mirada; ordena por Memoria, CPU, Disco |
| Monitor de recursos | `resmon` | Actividad de disco, red y archivos por proceso |
| Autoruns (Sysinternals) | Ejecuta `autoruns.exe` sin elevar; Options > Hide Microsoft Entries | La lista más completa de ubicaciones de inicio automático. Desmarcar las entradas de tu propio usuario funciona; las entradas de toda la máquina necesitan admin: déjalas |
| Process Explorer (Sysinternals) | `procexp` | Árbol de procesos, qué proceso tiene bloqueado un archivo |

```powershell
# Los que más memoria consumen (working set, MB)
Get-Process | Sort-Object WS -Descending | Select-Object -First 15 Name, Id, @{n='WS_MB';e={[int]($_.WS/1MB)}}, @{n='CPU_s';e={[int]$_.CPU}}

# Agrupados por nombre (muchos procesos hijos de navegador/IDE)
Get-Process | Group-Object Name | ForEach-Object { [pscustomobject]@{Name=$_.Name; Count=$_.Count; WS_MB=[int](($_.Group | Measure-Object WS -Sum).Sum/1MB)} } | Sort-Object WS_MB -Descending | Select-Object -First 15
```

## 10. Cloud PC / Escritorio remoto: reducir el retraso

Por Escritorio remoto (Windows 365 Cloud PC, Azure Virtual Desktop) la pantalla se codifica en la máquina remota y se transmite a la tuya. El retraso tiene dos orígenes: la **red** (tiempo de ida y vuelta, TCP en lugar de UDP), que ningún ajuste del Cloud PC arregla, y **cuánto de la pantalla cambia** (animaciones, desplazamiento suave), que sí puedes reducir.

**1. Mide primero** (durante una sesión, en la máquina DESDE la que te conectas):

| Qué | Dónde | Bien / mal |
| --- | --- | --- |
| Transporte | Windows App: barra de conexión arriba de la sesión > Connection information | UDP es bueno. TCP agrega latencia, sobre todo con pérdida de paquetes. UDP (RDP Shortpath) depende de la red y de IT, no de ti |
| Tiempo de ida y vuelta | El mismo panel | Por debajo de unos 100 ms va bien. Mucho más alto significa distancia o red: pregunta a IT si la región del Cloud PC está cerca de ti |
| VPN | Tu propia máquina | Una VPN corporativa de túnel completo envía el tráfico de Escritorio remoto a través de ella y agrega latencia. Microsoft recomienda excluir el tráfico de Windows 365 / Azure Virtual Desktop de la VPN (split tunnel): pregunta a IT |

**2. En la máquina desde la que te conectas:**

| Ajuste | Por qué |
| --- | --- |
| Usa la Windows App (escritorio), no el cliente de navegador | El cliente de navegador no puede usar UDP |
| Red cableada, o Wi-Fi de 5 GHz cerca del punto de acceso | La pérdida de paquetes perjudica más que el ancho de banda |
| Un monitor, resolución normal | Cada píxel extra se codifica y se transmite: dos monitores 4K cuestan mucho más que una pantalla 1080p |

**3. Dentro del Cloud PC** (por usuario, sin admin):

| Ajuste | Cómo |
| --- | --- |
| Animaciones desactivadas | `pwsh ./main.ps1 -Tool windows-optimize` dentro del Cloud PC: `Transparency`, `MinimizeAnimation`, `TaskbarAnimations` (ver la tabla de ajustes). También Settings > Accessibility > Visual effects > Animation effects Off |
| Contenido de la ventana al arrastrar | Se deja ACTIVADO a propósito: desactivado solo ves un contorno y no notas que la ventana se mueve |
| Fondo de color sólido | Settings > Personalization > Background > Solid color: una foto hay que volver a transmitirla cada vez que queda al descubierto |
| Neovim | Desactiva por sí solo sus animaciones (desplazamiento suave) en una sesión RDP o SSH: ver `neovim/README.es.md` |
| WezTerm | Ejecuta sus animaciones a 1 fps en una sesión RDP: ver `wezterm/README.es.md` |

## 11. Teams y Edge: más livianos en una computadora de pocos recursos

Los links de un chat de Teams se abren en Edge con ese chat de Teams al lado de la página, en la barra lateral de Edge: una segunda copia de la conversación, con su propia memoria. Desactiva eso y después aligera Edge. Todo por usuario, sin admin.

**Links desde Teams (el chat lateral):**

| Ajuste | Cómo | Efecto |
| --- | --- | --- |
| Sin chat de Teams al lado del link | `edge://settings/sidebar` > App and notification settings > Teams > "Automatically open Teams chat context in the side pane" Off | Los links se siguen abriendo en Edge, sin el chat lateral. El interruptor de Outlook en la misma página es aparte |
| Abrir links en tu navegador predeterminado | Teams > Settings > Files and links > "Link open preference": tu navegador predeterminado | También cambia Outlook: la elección se comparte entre las dos apps. (managed) |
| Quitar Teams de la barra lateral | Clic derecho en su ícono en la barra lateral de Edge > Hide from sidebar | Solo oculta el ícono |

**Edge:**

| Ajuste | Cómo | Efecto |
| --- | --- | --- |
| Modo de eficiencia | `edge://settings/system` > Performance > Efficiency mode On | Duerme antes las pestañas inactivas y reduce el trabajo en segundo plano |
| Pestañas suspendidas | `edge://settings/system` > Performance > "Save resources with sleeping tabs" On, el tiempo más corto | El predeterminado es 2 horas. Con Efficiency mode activado, Edge usa su propio tiempo, más corto |
| Startup boost, apps en segundo plano | Sección 8 | Sin ellos, nada de Edge queda en memoria después de cerrarlo |
| Barra lateral y Copilot | `edge://settings/sidebar`: desactiva "Always show sidebar" y las apps que no uses | Los nombres cambian entre versiones de Edge. (managed) |
| Extensiones | `edge://extensions`: quita las que no uses | Cada una corre en su propio proceso |
| Medir | Shift+Esc en Edge (Browser task manager) | Muestra qué pestaña o extensión usa la memoria |

**Teams:**

| Ajuste | Cómo | Por qué |
| --- | --- | --- |
| Ciérralo cuando no lo uses | Teams > Settings > General: "Auto-start Teams" Off y "On close, keep the application running" Off (sección 8) | Los nombres varían según la versión. Si no, sigue corriendo en la bandeja |
| Efficiency mode, siempre | Teams > Settings > General > Efficiency mode: "Always use efficiency mode" | Reduce el uso de CPU y memoria todo el tiempo, no solo cuando Teams detecta un equipo de pocos recursos. Vuelve a revisarlo después de reinstalar Teams o al pasar a una Cloud PC nueva: es un ajuste de Teams por usuario, ningún script puede ponerlo |
| Reuniones más livianas | Desactiva los efectos de fondo y el video entrante cuando no los necesites | Los efectos de fondo usan CPU y GPU toda la reunión |

**Por qué no hay script:** Edge lee estos ajustes como directivas desde `HKCU\Software\Policies\Microsoft\Edge` (por ejemplo `HubsSidebarEnabled`), una clave reservada para Group Policy/Intune que un usuario estándar normalmente no puede escribir; y los valores del lado del usuario viven en el archivo `Preferences` de Edge y en los archivos de configuración propios de Teams, que las apps reescriben y cuyo formato cambia entre versiones. El Teams nuevo ya no tiene la opción "Disable GPU hardware acceleration"; las ediciones de `desktop-config.json` que circulan en internet son para el Teams clásico.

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
- Verificaciones locales en Windows 11 10.0.26300, sin elevar: valores de registro, acceso de escritura a cada clave que toca `optimize.ps1`.
