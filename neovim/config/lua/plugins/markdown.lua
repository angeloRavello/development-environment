-- Overrides for LazyVim's markdown extra (lazyvim.plugins.extras.lang.markdown),
-- which lints and formats markdown with markdownlint-cli2.
-- Points both at this repo's base config (deployed by neovim/install.ps1 to
-- <nvim config>/.markdownlint-cli2.yaml), which turns off line-length (MD013).
--
-- Lint diagnostics are OFF by default and toggled with <leader>uM
-- (vim.g.markdownlint = true in options.lua to start with them on).
-- Formatting (`markdownlint-cli2 --fix` on save / <leader>cf) always runs,
-- independently of that toggle.

local config_file = vim.fn.stdpath("config") .. "/.markdownlint-cli2.yaml"
local linter = "markdownlint-cli2"

if vim.g.markdownlint == nil then
  vim.g.markdownlint = false
end

return {
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters = {
        [linter] = {
          -- "-" (lint stdin) is nvim-lint's default arg for this linter; keep it.
          args = { "--config", config_file, "-" },
          -- LazyVim extension: the linter only runs while this returns true.
          condition = function()
            return vim.g.markdownlint
          end,
        },
      },
    },
    init = function()
      LazyVim.on_very_lazy(function()
        Snacks.toggle({
          name = "Markdown Lint",
          get = function()
            return vim.g.markdownlint
          end,
          set = function(state)
            vim.g.markdownlint = state
            local lint = require("lint")
            if state then
              if vim.bo.filetype:match("^markdown") then
                lint.try_lint(linter)
              end
            else
              vim.diagnostic.reset(lint.get_namespace(linter))
            end
          end,
        }):map("<leader>uM")
      end)
    end,
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters = {
        [linter] = {
          args = { "--fix", "--config", config_file, "$FILENAME" },
          -- LazyVim's extra only formats when markdownlint diagnostics are
          -- present, which would make formatting depend on the lint toggle
          -- above. Always run it instead - --fix is a no-op on a clean file.
          condition = function()
            return true
          end,
        },
      },
    },
  },
}
