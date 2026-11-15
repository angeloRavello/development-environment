-- Show dotfiles by default in the file explorer and pickers.
-- Gitignored files (node_modules, target, ...) stay hidden; toggle them with `I` / `<a-i>`.
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = { hidden = true },
        files = { hidden = true },
        grep = { hidden = true },
      },
    },
  },
}
