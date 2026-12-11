# WSL2: limitar su memoria y CPU

[English](README.md) · **Español**

Por usuario, sin admin. Volver al [índice de la guía de Windows](../README.es.md).

| Ajuste              | Dónde                                                | Notas                                                                                         |
| ------------------- | ---------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| Límites de recursos | `%UserProfile%\.wslconfig`, después `wsl --shutdown` | Valores por defecto: `memory` = 50 % de la RAM, `processors` = todos, `swap` = 25 % de la RAM |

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

`autoMemoryReclaim` y `sparseVhd` están bajo `[experimental]` en la
documentación actual. Docker Desktop con el backend WSL2 también usa este
archivo.
