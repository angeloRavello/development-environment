-- Yazi init - https://yazi-rs.github.io/docs/plugins/overview
-- Deployed by ../install.ps1 to $YAZI_CONFIG_HOME/init.lua.

-- Record every directory visited inside yazi in zoxide's database (runs
-- `zoxide add <dir>` on each "cd" event), so `Z` / `g z` can jump back to
-- recent locations. Off by default in yazi's built-in zoxide plugin.
require("zoxide"):setup({ update_db = true })
