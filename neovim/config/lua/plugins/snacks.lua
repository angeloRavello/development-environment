-- Show every file by default in the file explorer and pickers: dotfiles
-- (hidden) AND gitignored files (ignored), so per-machine files such as
-- application.properties or .env are visible. The cost is that node_modules,
-- target, build, ... show up too; hide them on the fly with `I` (explorer) /
-- `<a-i>` (pickers). The .git folder stays out of the files/grep pickers:
-- snacks always excludes it (`-E .git` for fd, `--glob=!.git` for rg).
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = { hidden = true, ignored = true },
        files = { hidden = true, ignored = true },
        grep = { hidden = true, ignored = true },
      },
    },
  },
}
