# lazysql

**English** · [Español](README.es.md)

[lazysql](https://github.com/jorgerojas26/lazysql) is a terminal UI SQL
client in the style of lazygit. It works with PostgreSQL, MySQL, SQL
Server, SQLite, Oracle, ClickHouse and more, with vim-style keys, tabs and
a SQL editor. Upstream marks it as ALPHA.

Keys below are the defaults from the upstream README at the installed tag
(v0.7.0). Press `?` inside the app for the full list.

## How this repo installs it

- `mise use --global aqua:jorgerojas26/lazysql` (`install.ps1`, Windows
  and Linux). It has no short name in mise's registry. The aqua backend
  picks the right release asset per OS and verifies its checksum. Rerunning
  the script is a no-op unless a newer release exists, and rerunning it is
  how you upgrade.
- `LAZYSQL_NO_UPDATE_CHECK=1` (user env var) turns off lazysql's automatic
  update check. On Linux, its in-app upgrade would overwrite the binary
  mise manages. `F10` still checks manually, but upgrade through mise.
- Config: `~/.config/lazysql/config.toml` on both OSes (lazysql honors
  `XDG_CONFIG_HOME`, which the bootstrap sets on Windows). It holds your
  connections, so it is per machine and **not** deployed by this repo.
- Telemetry: official builds send anonymous usage counts by default.
  `install.ps1` sets `LAZYSQL_NO_TELEMETRY=1`, which sends nothing and
  skips the first-run prompt. The bootstrap's `DO_NOT_TRACK=1` does the
  same.

## Command line

From `lazysql --help`.

| Command                               | Action                           |
| ------------------------------------- | -------------------------------- |
| `lazysql`                             | Open the connection picker       |
| `lazysql <connection_url>`            | Connect directly                 |
| `lazysql -read-only <connection_url>` | Connect in read-only mode        |
| `lazysql -no-telemetry`               | Disable telemetry and its prompt |
| `lazysql -config <file>`              | Use another config file          |
| `lazysql -version`                    | Show version                     |

## Connections

| Key           | Action                                               |
| ------------- | ---------------------------------------------------- |
| `n`           | New connection                                       |
| `Enter` / `c` | Connect                                              |
| `e`           | Edit connection                                      |
| `d`           | Delete connection                                    |
| `Backspace`   | Back to the connection list (from inside a database) |
| `q`           | Quit                                                 |

Connection URL examples:

```
postgres://user:pass@localhost/dbname
mysql://user:pass@localhost/dbname
sqlserver://user:pass@remote-host.com/dbname
oracle://user:pass@somehost.com/sid
/path/to/sqlite/file/test.db
clickhouse://user:pass@localhost:9000/dbname
```

Keep passwords out of `config.toml` with environment variables:
`URL = 'postgres://${env:DB_USER}:${env:DB_PASSWORD}@localhost:5432/mydb'`.
`ReadOnly = true` on a connection blocks INSERT/UPDATE/DELETE/DROP.

## Global

| Key       | Action                   |
| --------- | ------------------------ |
| `H` / `L` | Focus tree / focus table |
| `T`       | Toggle the tree          |
| `Ctrl+E`  | Open the SQL editor      |
| `Ctrl+S`  | Execute pending changes  |
| `Ctrl+P`  | Global search            |
| `Ctrl+_`  | Query history            |
| `?`       | Help                     |
| `q`       | Quit                     |

## Tree (databases and tables)

| Key                 | Action                                  |
| ------------------- | --------------------------------------- |
| `j` / `k`           | Down / up                               |
| `g` / `G`           | Top / bottom                            |
| `Ctrl+D` / `Ctrl+U` | Page down / up                          |
| `Enter`             | Open table                              |
| `/`                 | Search; `n` / `N` next / previous match |
| `e` / `c`           | Expand all / collapse all               |
| `R`                 | Refresh                                 |

## Table

| Key                 | Action                                                   |
| ------------------- | -------------------------------------------------------- |
| `1` `2` `3` `4` `5` | Records / columns / constraints / foreign keys / indexes |
| `w` / `b`           | Next / previous cell                                     |
| `0` / `$`           | First / last cell                                        |
| `>` / `<`           | Next / previous page                                     |
| `[` / `]`           | Previous / next tab                                      |
| `{` / `}`           | First / last tab                                         |
| `X`                 | Close tab                                                |
| `/`                 | Filter rows (SQL `WHERE` expression)                     |
| `K` / `J`           | Sort ascending / descending                              |
| `R`                 | Refresh                                                  |
| `#`                 | Exact record count (or cancel it)                        |
| `Enter`             | Follow the foreign key under the cursor (records tab)    |
| `f`                 | Open a table that references the current row             |
| `c`                 | Edit cell                                                |
| `C`                 | Set cell to NULL / EMPTY / DEFAULT                       |
| `o` / `O`           | Append new row / duplicate row                           |
| `d`                 | Delete row                                               |
| `v` / `Space`       | Select a row range / toggle row selection                |
| `y`                 | Copy cell (or marked rows)                               |
| `Y`                 | Copy rows as SQL, Markdown, JSON or CSV                  |
| `E`                 | Export to CSV                                            |
| `z` / `Z`           | JSON viewer for cell / row (`w` wrap, `y` copy)          |
| `s` / `S`           | Focus / toggle the row sidebar                           |

Edits, inserts and deletes are only staged. `Ctrl+S` shows them and runs
them.

## SQL editor

| Key          | Action                                         |
| ------------ | ---------------------------------------------- |
| `Ctrl+R`     | Run the query                                  |
| `Esc`        | Cancel the running query                       |
| `Ctrl+Space` | Open in external editor (Linux and macOS only) |

## Query history (`Ctrl+_`)

| Key       | Action              |
| --------- | ------------------- |
| `/`       | Search              |
| `s`       | Save query          |
| `y`       | Copy                |
| `d`       | Delete              |
| `[` / `]` | Previous / next tab |
| `q`       | Close               |
