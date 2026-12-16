# Ajustes de Windows: inicio, energía, privacidad, búsqueda, almacenamiento

[English](README.md) · **Español**

Ajustes de Windows por usuario, sin admin. Volver al [índice de la guía de Windows](../README.es.md).
Las filas marcadas con **ajuste `Name`** también las aplica `optimize.ps1` (ver
la [tabla de ajustes](../README.es.md#qué-hace-cada-ajuste)); se indica la
ruta de Configuración para que puedas verificarlas o deshacerlas a mano.

## 1. Apps de inicio y apps en segundo plano

| Ajuste                                   | Dónde                                                                                                                                    | Por qué                                                                                                                                                                     |
| ---------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Interruptor de apps de inicio            | Settings > Apps > Startup (ordenar por Status / Startup impact)                                                                          | Apps que se lanzan al iniciar sesión. Escribe `HKCU\...\Explorer\StartupApproved`, el mismo interruptor que usa `optimize.ps1 -DisableStartup`                              |
| Apps de inicio (Administrador de tareas) | Ctrl+Shift+Esc > Startup apps > Disable                                                                                                  | La misma lista más "Startup impact": High = CPU > 1 s o disco > 3 MB al arrancar                                                                                            |
| Carpeta Inicio del usuario               | `shell:startup` en Win+R                                                                                                                 | Los accesos directos de aquí no siempre aparecen en Configuración; borra o mueve los que no quieras                                                                         |
| Permiso de segundo plano por app         | Settings > System > Power & battery > Battery usage > app "..." > Manage background activity: Always / Power optimized (default) / Never | Evita que una app de la Store/empaquetada se ejecute o se despierte cuando está cerrada. Las apps de escritorio (Win32) no aparecen aquí: usa los ajustes propios de la app |
| Lo mismo, desde la lista de apps         | Settings > Apps > Installed apps > app "..." > Advanced options > Background apps permissions                                            | El mismo interruptor; solo aparece en las apps que lo admiten                                                                                                               |
| Tus tareas programadas                   | `taskschd.msc` > Task Scheduler Library: tareas creadas por apps para tu usuario (actualizadores de fabricantes)                         | Clic derecho > Disable funciona en las tareas que se ejecutan como tú. Las tareas bajo `\Microsoft\Windows` o de otros usuarios necesitan admin: déjalas                    |
| Otros lanzadores                         | La misma lista de inicio, o la opción "iniciar al iniciar sesión" de la propia app                                                       | Spotify, Discord, Steam, Adobe, Docker Desktop. Edge, Teams y OneDrive: ver sus propias guías                                                                               |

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

| Ajuste                         | Dónde                                                                                                                                            | Por qué                                                                                                                                                                                                                                               |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Power mode                     | Settings > System > Power & battery > Power mode ("Plugged in" y "On battery" por separado): Best power efficiency / Balanced / Best performance | Best performance con el equipo conectado a la corriente evita la limitación agresiva de CPU durante builds/indexación. Por defecto es Balanced. En gris = hay un plan de energía personalizado activo (cambiar de plan puede necesitar admin; déjalo) |
| Tiempos de suspensión/pantalla | Settings > System > Power & battery > Screen, sleep & hibernate timeouts                                                                         | Evita que la suspensión interrumpa los builds                                                                                                                                                                                                         |
| Utilidades del fabricante      | MyASUS / Armoury Crate / Dell / Lenovo Vantage                                                                                                   | Pueden sobrescribir tu Power mode; míralo ahí si vuelve a cambiar solo                                                                                                                                                                                |

## 3. Efectos visuales y animaciones

| Ajuste                         | Dónde                                                                                                                                                    | Por qué                                                               |
| ------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| Efectos de transparencia       | Settings > Accessibility > Visual effects > Transparency effects. **Ajuste `Transparency`**                                                              | Quita la composición acrílico/desenfoque; pequeño ahorro de GPU/CPU   |
| Efectos de animación           | Settings > Accessibility > Visual effects > Animation effects Off                                                                                        | Quita las animaciones de ventanas/menús; la interfaz se nota más ágil |
| Diálogo clásico de rendimiento | `SystemPropertiesPerformance.exe` > Adjust for best performance (o Custom: conserva "Smooth edges of screen fonts" y "Show thumbnails instead of icons") | Ajuste por usuario, sin admin                                         |

En una máquina con mucha RAM la ganancia es pequeña: hazlo por agilidad. Mantén el suavizado de fuentes activado.

## 4. Privacidad y telemetría

| Ajuste                          | Dónde                                                                                           | Por qué                                                                                                                                                                  |
| ------------------------------- | ----------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Datos de diagnóstico opcionales | Settings > Privacy & security > Diagnostics & feedback > "Send optional diagnostic data" Off    | "Required" es el mínimo en Pro ("off" solo existe en Enterprise/Education). Desactiva también "Improve inking and typing" y pon "Feedback frequency" en Never. (managed) |
| Borrar los datos de diagnóstico | la misma página > Delete diagnostic data                                                        | Limpia lo que se envió                                                                                                                                                   |
| Experiencias personalizadas     | la misma página > Tailored experiences Off. **Ajuste `TailoredExperiences`**                    | Evita consejos/anuncios personalizados a partir de los datos de diagnóstico                                                                                              |
| Identificador de publicidad     | Settings > Privacy & security > General > personalized ads Off. **Ajuste `AdvertisingId`**      | Evita el perfil publicitario entre apps                                                                                                                                  |
| Historial de actividad          | Settings > Privacy & security > Activity history, si existe en tu build                         | No está en todos los builds. (managed)                                                                                                                                   |
| Copilot                         | Settings > Apps > Installed apps > Copilot > Uninstall; desanclarlo de la barra de tareas       | Una app empaquetada normal por usuario en 24H2/25H2                                                                                                                      |
| Recall                          | Solo en PCs Copilot+: Settings > Privacy & security > Recall & snapshots > "Save snapshots" Off | En otro hardware no hay nada que desactivar. Quitar el componente necesita admin: fuera de alcance                                                                       |

## 5. Inicio, barra de tareas, notificaciones, búsqueda

| Ajuste                            | Dónde                                                                                                                                                                                                                                | Por qué                                                                                                                                                                                                                                            |
| --------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Recomendaciones de Inicio         | Settings > Personalization > Start: "Show recommended files...", "Show recently added apps", "Show account-related notifications" Off. **Ajustes `RecentFiles`, `StartRecommendations`, `AccountNotifications`, `StartSuggestions`** | Menos desorden y rastreo en Inicio                                                                                                                                                                                                                 |
| Widgets                           | Settings > Personalization > Taskbar > Widgets Off                                                                                                                                                                                   | El host de Widgets (WebView2) se ejecuta en segundo plano cuando está activado. Solo desde Configuración: el valor de registro está protegido contra escritura                                                                                     |
| Consejos y sugerencias            | Settings > System > Notifications > Additional settings: desmarca la experiencia de bienvenida, "Suggest ways to get the most out of Windows", "Get tips and suggestions". **Ajuste `TipsNotifications`**                            | Quita promociones en las notificaciones y en Configuración                                                                                                                                                                                         |
| Animaciones de la barra de tareas | **Ajuste `TaskbarAnimations`** (no tiene página propia en Configuración)                                                                                                                                                             | Barra de tareas más ágil                                                                                                                                                                                                                           |
| Destacados de búsqueda            | Settings > Privacy & security > Search permissions > "Show search highlights" Off                                                                                                                                                    | Quita el contenido diario de Bing del cuadro de búsqueda. (managed)                                                                                                                                                                                |
| Modo de indexación                | Settings > Privacy & security > Searching Windows > Find My Files: Classic                                                                                                                                                           | Enhanced indexa todo el PC, incluidos los árboles de desarrollo                                                                                                                                                                                    |
| Excluir carpetas de desarrollo    | la misma página > Excluded folders > Add an excluded folder                                                                                                                                                                          | Mantén `node_modules`, `target`, `.git`, `.m2`, `.gradle` y la salida de los builds fuera del índice. Si en tu build esto muestra alguna vez un aviso de UAC, sáltalo: el modo Classic ya deja fuera del índice los árboles de desarrollo de `D:\` |

`fd`, `rg` y los pickers de Neovim no usan el índice de Windows, así que excluir las carpetas de desarrollo no cuesta nada.

Resultados web en Inicio: Microsoft solo documenta directivas para todo el equipo (admin). Los valores de registro por usuario de la comunidad (`BingSearchEnabled`, `DisableSearchBoxSuggestions`) no están documentados y puede que los builds actuales los ignoren, así que aquí no se recomiendan.

## 6. Almacenamiento

| Ajuste                   | Dónde                                                                                                                             | Por qué                                                                               |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| Sensor de almacenamiento | Settings > System > Storage > Storage Sense On; define la frecuencia de ejecución, la antigüedad de la Papelera y la de Descargas | Limpia automáticamente los archivos temporales y la Papelera de tu usuario. (managed) |
| Archivos temporales      | Settings > System > Storage > Temporary files / Cleanup recommendations                                                           | Revisa antes de borrar                                                                |
| `%TEMP%`                 | `Remove-Item $env:TEMP\* -Recurse -Force -ErrorAction SilentlyContinue`                                                           | Seguro con las apps cerradas; los archivos bloqueados se omiten                       |

## 7. Ajustes de desarrollo

| Ajuste                               | Dónde                                                                                                      | Por qué                                                                                                  |
| ------------------------------------ | ---------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| Opciones del Explorador              | Explorador > View > Show > File name extensions, Hidden items. **Ajustes `FileExtensions`, `HiddenFiles`** | Ver extensiones y dotfiles                                                                               |
| Windows Terminal como predeterminada | Windows Terminal > Settings > Startup > Default terminal application                                       | Las apps de consola se abren en Terminal en lugar de conhost                                             |
| Perfil de terminal                   | Ver `wezterm/` y `windows-terminal/` en este repo                                                          | Los atajos y las fuentes los gestiona este repo                                                          |
| Rutas largas en Git                  | `core.longpaths = true` en el `git/gitconfig` de este repo                                                 | Git maneja por sí mismo rutas profundas de Maven/`node_modules`, sin el flag del SO para toda la máquina |
| Límites de recursos de WSL2          | Ver [WSL](../wsl/README.es.md)                                                                             | Limita la memoria y las CPU de WSL                                                                       |

## 8. Medir

| Herramienta                     | Cómo                                                                | Uso                                                                                                                                                                       |
| ------------------------------- | ------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Administrador de tareas         | Ctrl+Shift+Esc > Processes / Startup apps / Performance             | Primera mirada; ordena por Memoria, CPU, Disco                                                                                                                            |
| Monitor de recursos             | `resmon`                                                            | Actividad de disco, red y archivos por proceso                                                                                                                            |
| Autoruns (Sysinternals)         | Ejecuta `autoruns.exe` sin elevar; Options > Hide Microsoft Entries | La lista más completa de ubicaciones de inicio automático. Desmarcar las entradas de tu propio usuario funciona; las entradas de toda la máquina necesitan admin: déjalas |
| Process Explorer (Sysinternals) | `procexp`                                                           | Árbol de procesos, qué proceso tiene bloqueado un archivo                                                                                                                 |

```powershell
# Los que más memoria consumen (working set, MB)
Get-Process | Sort-Object WS -Descending | Select-Object -First 15 Name, Id, @{n='WS_MB';e={[int]($_.WS/1MB)}}, @{n='CPU_s';e={[int]$_.CPU}}

# Agrupados por nombre (muchos procesos hijos de navegador/IDE)
Get-Process | Group-Object Name | ForEach-Object { [pscustomobject]@{Name=$_.Name; Count=$_.Count; WS_MB=[int](($_.Group | Measure-Object WS -Sum).Sum/1MB)} } | Sort-Object WS_MB -Descending | Select-Object -First 15
```
