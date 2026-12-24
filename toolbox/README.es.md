# JetBrains Toolbox — guía rápida

[English](README.md) · **Español**

Herramienta opcional, solo Windows: no está en la `A` del menú ni en `-All`.
La [Toolbox App](https://www.jetbrains.com/toolbox-app/) instala, actualiza
y elimina los IDEs de JetBrains (IntelliJ IDEA, ...). No está en el registro
de mise ni en aqua, así que `toolbox/install.ps1` la descarga directamente de
JetBrains.

## Qué hace la instalación

| Paso         | Detalle                                                                                                                       |
| ------------ | ----------------------------------------------------------------------------------------------------------------------------- |
| Verificación | Omite la instalación si existe `%LOCALAPPDATA%\JetBrains\Toolbox\bin\jetbrains-toolbox.exe`: Toolbox se actualiza solo        |
| Descarga     | La última release de la API de releases de JetBrains (`code=TBA`), x64 o arm64, en `DOWNLOADS_DIR`                            |
| Checksum     | SHA-256 contra el archivo `.sha256` que enlaza la API; si no coincide, borra el archivo y no instala nada                     |
| Instalación  | `jetbrains-toolbox-<build>.exe /headless`: silenciosa, por usuario (registrada en `HKCU`), sin admin, timeout de 600 s        |
| Estadísticas | `"statistics": {"allow": false}` en `%LOCALAPPDATA%\JetBrains\Toolbox\.settings.json`; se omite mientras Toolbox está abierto |

## Comandos

| Comando                                                             | Acción                                               |
| ------------------------------------------------------------------- | ---------------------------------------------------- |
| `pwsh ./main.ps1 -Tool toolbox`                                     | Instala si falta y luego apaga las estadísticas      |
| `& "$env:LOCALAPPDATA\JetBrains\Toolbox\bin\jetbrains-toolbox.exe"` | Abre Toolbox (o desde el menú Inicio)                |
| `& "$env:LOCALAPPDATA\JetBrains\Toolbox\bin\Uninstall.exe"`         | Desinstala Toolbox (los IDEs que instaló son aparte) |

Cierra Toolbox desde su ícono de la bandeja antes de volver a correr la
instalación; si no, el setting de estadísticas se omite con un WARN (un
Toolbox abierto mantiene su configuración en memoria).

## Actualizaciones

La autoactualización de Toolbox queda encendida a propósito: mantenerse al
día y mantener los IDEs es su trabajo. Este repo nunca reinstala ni baja de
versión un Toolbox existente.

## No verificado

- La instalación con `/headless` en sí: Toolbox ya estaba instalado en la
  computadora donde se escribió esto, así que solo se ejecutaron la descarga,
  la verificación SHA-256 y el setting de estadísticas. El switch sale del
  manifiesto de winget de `JetBrains.Toolbox`.
- Instalar IDEs a través de Toolbox desde la línea de comandos.
