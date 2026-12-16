# lazysql

[English](README.md) · **Español**

[lazysql](https://github.com/jorgerojas26/lazysql) es un cliente SQL con
interfaz de terminal al estilo de lazygit. Funciona con PostgreSQL, MySQL,
SQL Server, SQLite, Oracle, ClickHouse y más, con teclas al estilo vim,
pestañas y un editor SQL. Upstream lo marca como ALPHA.

Las teclas de abajo son los defaults del README de upstream en la etiqueta
instalada (v0.7.0). Presiona `?` dentro de la app para ver la lista completa.

## Cómo lo instala este repo

- `mise use --global aqua:jorgerojas26/lazysql` (`install.ps1`, Windows y
  Linux). No tiene nombre corto en el registro de mise. El backend aqua
  elige el asset de release correcto para cada SO y verifica su checksum.
  Volver a ejecutar el script no hace nada salvo que haya una release más
  nueva, y volver a ejecutarlo es la forma de actualizar.
- `LAZYSQL_NO_UPDATE_CHECK=1` (variable de entorno de usuario) desactiva la
  búsqueda automática de actualizaciones de lazysql. En Linux, su
  actualización desde la app sobrescribiría el binario que gestiona mise.
  `F10` sigue buscando de forma manual, pero actualiza con mise.
- Config: `~/.config/lazysql/config.toml` en los dos SO (lazysql respeta
  `XDG_CONFIG_HOME`, que el bootstrap define en Windows). Contiene tus
  conexiones, así que es por máquina y este repo **no** la despliega.
- Telemetría: los builds oficiales envían conteos de uso anónimos por
  defecto. `install.ps1` define `LAZYSQL_NO_TELEMETRY=1`, que no envía nada
  y se salta la pregunta del primer arranque. El `DO_NOT_TRACK=1` del
  bootstrap hace lo mismo.

## Línea de comandos

De `lazysql --help`.

| Comando                               | Acción                                |
| ------------------------------------- | ------------------------------------- |
| `lazysql`                             | Abre el selector de conexiones        |
| `lazysql <connection_url>`            | Se conecta directamente               |
| `lazysql -read-only <connection_url>` | Se conecta en modo de solo lectura    |
| `lazysql -no-telemetry`               | Desactiva la telemetría y su pregunta |
| `lazysql -config <file>`              | Usa otro archivo de config            |
| `lazysql -version`                    | Muestra la versión                    |

## Conexiones

| Tecla         | Acción                                                              |
| ------------- | ------------------------------------------------------------------- |
| `n`           | Conexión nueva                                                      |
| `Enter` / `c` | Conectar                                                            |
| `e`           | Editar la conexión                                                  |
| `d`           | Borrar la conexión                                                  |
| `Backspace`   | Volver a la lista de conexiones (desde dentro de una base de datos) |
| `q`           | Salir                                                               |

Ejemplos de URL de conexión:

```
postgres://user:pass@localhost/dbname
mysql://user:pass@localhost/dbname
sqlserver://user:pass@remote-host.com/dbname
oracle://user:pass@somehost.com/sid
/path/to/sqlite/file/test.db
clickhouse://user:pass@localhost:9000/dbname
```

Deja las contraseñas fuera de `config.toml` con variables de entorno:
`URL = 'postgres://${env:DB_USER}:${env:DB_PASSWORD}@localhost:5432/mydb'`.
`ReadOnly = true` en una conexión bloquea INSERT/UPDATE/DELETE/DROP.

## Global

| Tecla     | Acción                          |
| --------- | ------------------------------- |
| `H` / `L` | Enfocar el árbol / la tabla     |
| `T`       | Mostrar/ocultar el árbol        |
| `Ctrl+E`  | Abrir el editor SQL             |
| `Ctrl+S`  | Ejecutar los cambios pendientes |
| `Ctrl+P`  | Búsqueda global                 |
| `Ctrl+_`  | Historial de consultas          |
| `?`       | Ayuda                           |
| `q`       | Salir                           |

## Árbol (bases de datos y tablas)

| Tecla               | Acción                                              |
| ------------------- | --------------------------------------------------- |
| `j` / `k`           | Abajo / arriba                                      |
| `g` / `G`           | Principio / final                                   |
| `Ctrl+D` / `Ctrl+U` | Página abajo / arriba                               |
| `Enter`             | Abrir la tabla                                      |
| `/`                 | Buscar; `n` / `N` coincidencia siguiente / anterior |
| `e` / `c`           | Expandir todo / contraer todo                       |
| `R`                 | Refrescar                                           |

## Tabla

| Tecla               | Acción                                                             |
| ------------------- | ------------------------------------------------------------------ |
| `1` `2` `3` `4` `5` | Registros / columnas / restricciones / claves foráneas / índices   |
| `w` / `b`           | Celda siguiente / anterior                                         |
| `0` / `$`           | Primera / última celda                                             |
| `>` / `<`           | Página siguiente / anterior                                        |
| `[` / `]`           | Pestaña anterior / siguiente                                       |
| `{` / `}`           | Primera / última pestaña                                           |
| `X`                 | Cerrar la pestaña                                                  |
| `/`                 | Filtrar filas (expresión SQL `WHERE`)                              |
| `K` / `J`           | Ordenar ascendente / descendente                                   |
| `R`                 | Refrescar                                                          |
| `#`                 | Conteo exacto de registros (o cancelarlo)                          |
| `Enter`             | Seguir la clave foránea bajo el cursor (pestaña de registros)      |
| `f`                 | Abrir una tabla que referencia la fila actual                      |
| `c`                 | Editar la celda                                                    |
| `C`                 | Poner la celda a NULL / EMPTY / DEFAULT                            |
| `o` / `O`           | Agregar una fila nueva / duplicar la fila                          |
| `d`                 | Borrar la fila                                                     |
| `v` / `Space`       | Seleccionar un rango de filas / alternar la selección de la fila   |
| `y`                 | Copiar la celda (o las filas marcadas)                             |
| `Y`                 | Copiar filas como SQL, Markdown, JSON o CSV                        |
| `E`                 | Exportar a CSV                                                     |
| `z` / `Z`           | Visor JSON de la celda / la fila (`w` ajuste de línea, `y` copiar) |
| `s` / `S`           | Enfocar / mostrar u ocultar la barra lateral de la fila            |

Las ediciones, inserciones y borrados solo quedan pendientes. `Ctrl+S` los
muestra y los ejecuta.

## Editor SQL

| Tecla        | Acción                                          |
| ------------ | ----------------------------------------------- |
| `Ctrl+R`     | Ejecutar la consulta                            |
| `Esc`        | Cancelar la consulta en curso                   |
| `Ctrl+Space` | Abrir en un editor externo (solo Linux y macOS) |

## Historial de consultas (`Ctrl+_`)

| Tecla     | Acción                       |
| --------- | ---------------------------- |
| `/`       | Buscar                       |
| `s`       | Guardar la consulta          |
| `y`       | Copiar                       |
| `d`       | Borrar                       |
| `[` / `]` | Pestaña anterior / siguiente |
| `q`       | Cerrar                       |
