-- Bootstraps lazy.nvim and LazyVim. This is LazyVim's own starter file,
-- kept as-is except for the extras imports in the spec below - customize
-- options.lua / keymaps.lua / autocmds.lua / plugins/ instead of this one.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    -- add LazyVim and import its plugins
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    -- LazyVim extras must be imported here, after lazyvim.plugins and before
    -- your own plugins - importing them from inside plugins/ trips LazyVim's
    -- import-order check on startup.
    -- Debugger (nvim-dap). The java extra only wires up debugging and its
    -- test runner (<leader>tt/tr/tT) when nvim-dap is present.
    { import = "lazyvim.plugins.extras.dap.core" },
    -- Language support matching the toolchains this dotfiles repo installs
    -- (../python, ../rust, ../zig, ../java). Java's multi-JDK overrides
    -- live in plugins/java.lua.
    { import = "lazyvim.plugins.extras.lang.python" },
    { import = "lazyvim.plugins.extras.lang.rust" },
    { import = "lazyvim.plugins.extras.lang.zig" },
    { import = "lazyvim.plugins.extras.lang.java" },
    -- Markdown: render-markdown (<leader>um toggle), markdownlint-cli2 lint
    -- and format, marksman LSP. plugins/markdown.lua only overrides it:
    -- without this import <leader>um does not exist and markdown files are
    -- never linted or formatted.
    { import = "lazyvim.plugins.extras.lang.markdown" },
    -- import/override with your plugins
    { import = "plugins" },
  },
  defaults = {
    -- By default, only LazyVim plugins will be lazy-loaded. Your custom plugins will load during startup.
    -- If you know what you're doing, you can set this to `true` to have all your custom plugins lazy-loaded by default.
    lazy = false,
    -- It's recommended to leave version=false for now, since a lot the plugin that support versioning,
    -- have outdated releases, which may break your Neovim install.
    version = false, -- always use the latest git commit
    -- version = "*", -- try installing the latest stable version for plugins that support semver
  },
  install = { colorscheme = { "tokyonight", "habamax" } },
  -- No periodic update check: it runs a git fetch for every plugin at
  -- startup and again every hour, even with notify = false. Check or update
  -- by hand with :Lazy check / :Lazy update.
  checker = { enabled = false },
  performance = {
    rtp = {
      -- disable some rtp plugins
      disabled_plugins = {
        "gzip",
        -- "matchit",
        -- "matchparen",
        -- "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
