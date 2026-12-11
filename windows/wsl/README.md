# WSL2: cap its memory and CPU

**English** · [Español](README.es.md)

Per-user, no admin. Back to the [Windows guide index](../README.md).

| Setting       | Where                                             | Notes                                                                    |
| ------------- | ------------------------------------------------- | ------------------------------------------------------------------------ |
| Resource caps | `%UserProfile%\.wslconfig`, then `wsl --shutdown` | Defaults: `memory` = 50% of RAM, `processors` = all, `swap` = 25% of RAM |

`.wslconfig` example (units `GB`/`MB`):

```ini
[wsl2]
memory=8GB
processors=4
swap=2GB

[experimental]
autoMemoryReclaim=gradual
sparseVhd=true
```

`autoMemoryReclaim` and `sparseVhd` live under `[experimental]` in the
current doc. Docker Desktop with the WSL2 backend uses this file too.
