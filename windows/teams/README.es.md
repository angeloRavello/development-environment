# Microsoft Teams: más liviano en una computadora de pocos recursos

[English](README.md) · **Español**

Ajustes por usuario del Teams nuevo, sin admin. Volver al [índice de la guía de Windows](../README.es.md).
Los nombres varían entre versiones de Teams. **(managed)** = tu empresa puede
ponerlo o bloquearlo, sobre todo en cuentas de trabajo.

## 1. Evitar que arranque solo

| Ajuste                       | Cómo                                                                      | Notas                                                                    |
| ---------------------------- | ------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| Entrada de inicio de Windows | Settings > Apps > Startup > Microsoft Teams Off                           | Teams de trabajo y personal pueden aparecer como dos entradas. (managed) |
| Arranque automático de Teams | Teams > Settings > General > "Auto-start Teams" Off                       | El mismo interruptor de la línea anterior, visto desde Teams             |
| Salir al cerrar              | Teams > Settings > General > "On close, keep the application running" Off | Si no, cerrar la ventana lo deja corriendo en la bandeja                 |

## 2. Efficiency mode, siempre

| Ajuste          | Cómo                                                                       | Notas                                                                                                                                                                                                                                             |
| --------------- | -------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Efficiency mode | Teams > Settings > General > Efficiency mode: "Always use efficiency mode" | Las opciones son "Never use efficiency mode", "Always use efficiency mode" y "Use only when resources are low" (predeterminada). "Always" reduce el uso de CPU y memoria todo el tiempo, no solo cuando Teams detecta un equipo de pocos recursos |

Vuelve a revisarlo después de reinstalar Teams o al pasar a una Cloud PC
nueva: es un ajuste de Teams por usuario que vuelve al valor predeterminado.

## 3. Links

| Ajuste                                     | Cómo                                                                                     | Notas                                                                         |
| ------------------------------------------ | ---------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| Abrir links en tu navegador predeterminado | Teams > Settings > Files and links > "Link open preference": tu navegador predeterminado | También cambia Outlook: la elección se comparte entre las dos apps. (managed) |
| Seguir con Edge, sin el chat lateral       | Ver [Edge](../edge/README.es.md#3-links-desde-teams-el-chat-lateral)                     | Los links se abren en Edge sin una segunda copia del chat                     |

## 4. Reuniones más livianas

| Ajuste           | Cómo                                 | Por qué                          |
| ---------------- | ------------------------------------ | -------------------------------- |
| Efectos de fondo | Desactívalos cuando no los necesites | Usan CPU y GPU toda la reunión   |
| Video entrante   | Desactívalo cuando no lo necesites   | Menos decodificación y menos red |

El Teams nuevo no tiene la opción "Disable GPU hardware acceleration"; las
ediciones de `desktop-config.json` que circulan en internet son para el Teams
clásico.

## 5. Qué puede hacer un script

| Ajuste                            | ¿Se puede con script?                                   | Cómo / por qué no                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| --------------------------------- | ------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Arranque automático               | No, a propósito: usa los pasos manuales de la sección 1 | El Teams nuevo es una app empaquetada: su arranque es una tarea de inicio, no una entrada `Run`, así que `optimize.ps1 -DisableStartup` no la ve. El interruptor por usuario es el valor `State` bajo `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MSTeams_8wekyb3d8bbwe\TeamsTfwStartupTask` (2 = activado). Lo documenta la comunidad, no Microsoft, y no se puede probar desde este repo, así que se deja manual |
| Efficiency mode, links, reuniones | No                                                      | Teams los guarda en sus propios archivos de configuración, sin documentar y reescritos por Teams; ninguna directiva aplica para ellos por usuario                                                                                                                                                                                                                                                                                                                             |

Verificación de solo lectura del valor de la tarea de inicio (no escribe nada):

```powershell
Get-ItemProperty 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MSTeams_8wekyb3d8bbwe\TeamsTfwStartupTask' -Name State -ErrorAction SilentlyContinue
```
