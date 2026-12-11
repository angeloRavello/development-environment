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
        -- Table alignment only, run on demand with <leader>cT (below), never
        -- on save: it is not in formatters_by_ft. rumdl (Rust, installed by
        -- the rumdl stage) with every rule off except MD060 "aligned", and
        -- --no-config so a project's own .rumdl.toml cannot add other fixes.
        -- Pads every cell to its column width; the rest of the file is left
        -- as is.
        rumdl_tables = {
          command = "rumdl",
          args = {
            "fmt", "--stdin", "--no-config", "--enable", "MD060",
            "--config", "MD060.enabled = true",
            "--config", 'MD060.style = "aligned"',
          },
          stdin = true,
        },
      },
    },
  },
  -- Tables always rendered aligned (render-markdown.nvim, from the markdown
  -- extra). Its default pipe_table.cell = "padded" already pads every cell
  -- to its column width; these options remove the cases where a table still
  -- showed raw:
  --   render_modes = true  -> also rendered in insert/visual mode (default:
  --                           normal, command and terminal only)
  --   anti_conceal off     -> the cursor line stays rendered too (default:
  --                           shown raw so it can be edited in place)
  --   preset = "round"     -> rounded borders, easier to read
  --   win_options          -> raw view shows every character (see below)
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      render_modes = true,
      anti_conceal = { enabled = false },
      pipe_table = { preset = "round" },
      -- Raw view (<leader>um off): conceal off, so the backticks of inline
      -- code and the ** / _ of bold/italic stay visible and a raw table
      -- lines up character for character. render-markdown restores this
      -- "default" when it stops rendering; without it, it restores
      -- LazyVim's global conceallevel = 2, which hides that markup and
      -- makes aligned tables look misaligned. Rendered view keeps 3.
      win_options = { conceallevel = { default = 0, rendered = 3 } },
      -- Headings: icon replacing the "#" markers + a background that spans
      -- the whole window width (the plugin's defaults, pinned here so a
      -- plugin update can't change how headings look).
      heading = {
        icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
        width = "full",
      },
      -- Code blocks: thin top/bottom border (instead of hiding the fence
      -- lines) and the language icon + name above the block.
      code = {
        border = "thin",
        language_icon = true,
        language_name = true,
      },
      -- Checkboxes ("- [ ]" / "- [x]") rendered as icons. LazyVim's markdown
      -- extra turns this off (checkbox.enabled = false) and also empties the
      -- heading icons, so both are set back explicitly here. Callouts
      -- ("> [!NOTE]") stay at the plugin defaults (enabled).
      checkbox = { enabled = true },
    },
    init = function()
      -- <leader>cT (align tables, see rumdl_tables above) is unused by LazyVim.
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "markdown" },
        callback = function(ev)
          vim.keymap.set("n", "<leader>cT", function()
            if vim.fn.executable("rumdl") ~= 1 then
              vim.notify("rumdl is not on PATH (run main.ps1 -Tool rumdl)", vim.log.levels.WARN)
              return
            end
            require("conform").format({ bufnr = ev.buf, formatters = { "rumdl_tables" } })
          end, { buffer = ev.buf, desc = "Align tables (rumdl)" })
        end,
      })
    end,
  },
  -- Web preview (<leader>cp, LazyVim's markdown extra): open it in the
  -- browser that is already running (a new tab in its window), started
  -- directly. The plugin's own opener (and vim.ui.open) go through
  -- `cmd.exe /c start`, which some company machines block, so nothing
  -- opened. Windows: the running browser comes from `tasklist` (first of
  -- `browsers` below that has a process); its exe path from App Paths (the
  -- registry key Windows' "start <name>" uses; read with reg.exe, no
  -- shell). None running: Edge (App Paths, then its install folders). Not
  -- found, or Linux: vim.ui.open (default browser). The URL is always shown
  -- in a notification, so it can be opened by hand.
  --
  -- Build: the plugin's own build (LazyVim's extra calls mkdp#util#install)
  -- runs app/install.cmd, i.e. `PowerShell -ExecutionPolicy Bypass` +
  -- Invoke-Expression downloading an unsigned prebuilt server .exe -
  -- CrowdStrike blocked it on the user's machine, so no server ever
  -- started and <leader>cp did nothing. Replaced with `npm install
  -- --omit=dev` in app/ (the plugin then runs its server with node, which
  -- it does whenever app/bin has no server binary); any app/bin left from
  -- the old build is deleted so the blocked .exe is never preferred.
  {
    "iamcco/markdown-preview.nvim",
    build = function(plugin)
      local npm = vim.fn.exepath("npm")
      if npm == "" then
        error("npm not found: install Node (pwsh ./main.ps1 -Tool node), then :Lazy build markdown-preview.nvim")
      end
      local app = plugin.dir .. "/app"
      vim.fn.delete(app .. "/bin", "rf")
      local r = vim
        .system({ npm, "install", "--omit=dev", "--no-audit", "--no-fund" }, { cwd = app, text = true })
        :wait()
      if r.code ~= 0 then
        error("npm install failed in " .. app .. ":\n" .. (r.stderr or "") .. (r.stdout or ""))
      end
    end,
    init = function()
      local browsers = { "msedge.exe", "chrome.exe", "firefox.exe", "brave.exe", "vivaldi.exe", "opera.exe" }

      local function app_path(exe)
        local key = [[\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\]] .. exe
        for _, root in ipairs({ "HKCU", "HKLM" }) do
          local out = vim.fn.system({ "reg", "query", root .. key, "/ve" })
          if vim.v.shell_error == 0 then
            -- "    (Default)    REG_SZ    C:\...\msedge.exe" (label is localized)
            local path = out:match("REG_SZ%s+([^\r\n]-)%s*\r?\n")
            if path then
              path = path:gsub('^"(.*)"$', "%1")
              if vim.fn.executable(path) == 1 then
                return path
              end
            end
          end
        end
      end

      local function edge_path()
        local path = app_path("msedge.exe")
        if path then
          return path
        end
        for _, var in ipairs({ "ProgramFiles(x86)", "ProgramFiles", "LOCALAPPDATA" }) do
          local base = os.getenv(var)
          if base then
            path = vim.fs.joinpath(base, "Microsoft", "Edge", "Application", "msedge.exe")
            if vim.fn.executable(path) == 1 then
              return path
            end
          end
        end
      end

      -- Lower-cased image names of every running process, from
      -- `tasklist /fo csv /nh` lines like "msedge.exe","1234","Console",...
      local function running_images()
        local out = vim.fn.system({ "tasklist", "/fo", "csv", "/nh" })
        local seen = {}
        if vim.v.shell_error == 0 then
          for line in out:gmatch("[^\r\n]+") do
            local name = line:match('^"([^"]+)"')
            if name then
              seen[name:lower()] = true
            end
          end
        end
        return seen
      end

      local function browser_path()
        local seen = running_images()
        for _, exe in ipairs(browsers) do
          if seen[exe] then
            local path = exe == "msedge.exe" and edge_path() or app_path(exe)
            if path then
              return path
            end
          end
        end
        return edge_path()
      end

      function _G.devenv_mkdp_open(url)
        vim.notify("Markdown preview: " .. url, vim.log.levels.INFO)
        local browser = vim.fn.has("win32") == 1 and browser_path() or nil
        if browser then
          vim.system({ browser, url }, { detach = true })
          return
        end
        local _, err = vim.ui.open(url)
        if err then
          vim.notify("Markdown preview: could not open a browser (" .. err .. "); open the URL above by hand", vim.log.levels.WARN)
        end
      end

      vim.cmd([[
        function! DevenvMkdpOpen(url) abort
          call v:lua.devenv_mkdp_open(a:url)
        endfunction
      ]])
      vim.g.mkdp_browserfunc = "DevenvMkdpOpen"
    end,
  },
  -- Images, PDFs, LaTeX math and Mermaid diagrams (snacks.image) are OFF:
  -- this setup is for reading code and text. Disabled, snacks never sets the
  -- module up (nothing is loaded at startup or when a markdown file opens),
  -- and no image tool is needed: the kitty/wezterm/ghostty, magick, gs,
  -- tectonic/pdflatex and mmdc lines that `:checkhealth snacks` still prints
  -- under "Snacks.image" (after "setup {disabled}") can be ignored.
  -- To turn it back on: enabled = true (WezTerm shows images as a floating
  -- preview only, doc = { inline = false, float = true }).
  {
    "folke/snacks.nvim",
    opts = {
      image = { enabled = false },
    },
  },
  -- Markdown buffers start with wrap off (a wrapped row breaks a table):
  -- see config/autocmds.lua.
}
