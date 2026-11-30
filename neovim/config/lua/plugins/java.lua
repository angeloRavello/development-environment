-- Java + Maven support, on top of LazyVim's own Java extra
-- (https://www.lazyvim.org/extras/lang/java, imported from config/lazy.lua).
-- That extra already:
--   - attaches jdtls (Eclipse JDT Language Server) with LSP/completion/
--     refactoring, Mason-installs java-debug-adapter + java-test (only when
--     nvim-dap is present - hence the dap.core extra in config/lazy.lua), and
--     sets up treesitter for Java syntax.
--   - passes Mason's bundled lombok.jar to jdtls as a -javaagent, so Lombok
--     works with no extra setup.
--   - picks the project root by looking for mvnw/gradlew/.git before the
--     nearest pom.xml, so a multi-module build gets ONE jdtls for the whole
--     reactor instead of one per module.
--
-- Annotation processors (MapStruct, Lombok's mapstruct binding, Hibernate
-- metamodel, ...) run inside jdtls through its bundled m2e-apt, using
-- whatever maven-compiler-plugin <annotationProcessorPaths> the pom declares.
--
-- What this file adds on top:
--   - Every installed JDK major (discovered under mise's installs, i.e.
--     whatever JAVA__VERSIONS installed: `temurin-<N>` downloads, or the
--     `local-<N>` links of JAVA__LOCAL_PATHS, which win for their major)
--     registered as a jdtls runtime, so
--     each project compiles against the JDK its pom asks for. The default is the one JAVA_HOME points at.
--   - jdtls itself runs on the highest installed JDK >= 21 (local included) with a
--     bounded heap, instead of whatever `java` is first on PATH.
--   - Workspace data dirs that can't collide between two projects whose
--     root folders share a name (common across microservice repos).
--   - IDE-style settings: auto-reimport on pom changes, library sources and
--     decompiled classes for navigation, test-friendly static imports.

-- Max heap for jdtls. 1G is enough for a single service or a mid-size
-- multi-module build; raise it (e.g. JDTLS_XMX=2G) for a large monorepo.
local jdtls_xmx = vim.env.JDTLS_XMX or "1G"

-- jdtls itself needs a JDK >= 21. It runs on the highest installed JDK
-- major that satisfies this, independent of the JDKs a project compiles
-- against (those are the runtimes below).
local min_launcher_major = 21

local uv = vim.uv or vim.loop
local is_win = vim.fn.has("win32") == 1

-- Directory holding mise's Java installs. mise keeps one link per major in
-- there (temurin-<N>, a junction on Windows / symlink on Linux) that always
-- points at the newest installed patch, plus the concrete patch dirs and
-- partial-version links (temurin-17.0, global, ...), which are ignored.
local function mise_java_installs_dir()
  local data = vim.env.MISE_DATA_DIR
  if not data or data == "" then
    local xdg = vim.env.XDG_DATA_HOME
    if xdg and xdg ~= "" then
      data = vim.fs.joinpath(xdg, "mise")
    else
      data = vim.fs.joinpath(uv.os_homedir(), ".local", "share", "mise")
    end
  end
  local dir = vim.fs.joinpath(data, "installs", "java")
  if vim.fn.isdirectory(dir) == 1 then
    return dir
  end
  -- Non-standard layout: ask mise for any install path and take its parent.
  if vim.fn.executable("mise") == 1 then
    local out = vim.fn.system({ "mise", "ls", "java", "--installed", "--json" })
    local ok, list = pcall(vim.json.decode, out)
    if ok and type(list) == "table" and list[1] and list[1].install_path then
      return vim.fs.dirname(list[1].install_path)
    end
  end
  return dir
end

local function normalize(path)
  if not path or path == "" then
    return nil
  end
  local p = (uv.fs_realpath(path) or path):gsub("\\", "/"):gsub("/+$", "")
  return is_win and p:lower() or p
end

-- Installed JDK majors, ascending: { { major = 17, path = ".../temurin-17" }, ... }.
-- Two kinds of entry count: `temurin-<N>` (downloaded) and `local-<N>` (a JDK
-- the user already had on disk, linked by java/install.ps1 from
-- JAVA__LOCAL_PATHS). When a major has both, the local one wins - it is the one
-- the user chose. A directory only counts when it really holds a JDK (bin/java;
-- uv.fs_stat follows the link, so a dangling local link is skipped and the
-- Temurin of that major, if any, is used instead).
local function discover_jdks()
  local dir = mise_java_installs_dir()
  local exe = is_win and "java.exe" or "java"
  local by_major = {}
  local handle = uv.fs_scandir(dir)
  if not handle then
    return {}
  end
  while true do
    local name = uv.fs_scandir_next(handle)
    if not name then
      break
    end
    local major = name:match("^temurin%-(%d+)$")
    local is_local = false
    if not major then
      major = name:match("^local%-(%d+)$")
      is_local = major ~= nil
    end
    local path = vim.fs.joinpath(dir, name)
    if major and uv.fs_stat(vim.fs.joinpath(path, "bin", exe)) then
      local n = tonumber(major)
      if is_local or not by_major[n] then
        by_major[n] = { major = n, path = path }
      end
    end
  end
  local found = {}
  for _, jdk in pairs(by_major) do
    table.insert(found, jdk)
  end
  table.sort(found, function(a, b)
    return a.major < b.major
  end)
  return found
end

return {
  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      -- Every installed JDK major becomes a jdtls runtime, so each
      -- project compiles against the JDK its pom asks for. Which majors
      -- exist is decided by JAVA__VERSIONS in application.properties
      -- (java/install.ps1), not here. Names must match Eclipse JDT's
      -- execution-environment names: JavaSE-1.8 for 8, JavaSE-<N> since 9.
      local jdks = discover_jdks()

      -- Default runtime: the JDK JAVA_HOME points at (set by java/install.ps1
      -- from JAVA__DEFAULT) when it is one of ours, else the highest.
      local java_home = normalize(vim.env.JAVA_HOME)
      local default_major = jdks[#jdks] and jdks[#jdks].major
      for _, jdk in ipairs(jdks) do
        if java_home and normalize(jdk.path) == java_home then
          default_major = jdk.major
        end
      end

      local runtimes = {}
      local launcher
      for _, jdk in ipairs(jdks) do
        table.insert(runtimes, {
          name = jdk.major == 8 and "JavaSE-1.8" or ("JavaSE-" .. jdk.major),
          path = jdk.path,
          default = jdk.major == default_major or nil,
        })
        if jdk.major >= min_launcher_major then
          launcher = jdk -- ascending order: ends on the highest
        end
      end

      if not launcher then
        vim.schedule(function()
          vim.notify(
            ("jdtls needs a JDK >= %d but no JDK >= %d is installed. Add one to JAVA__VERSIONS in application.properties and run `pwsh java/install.ps1`."):format(
              min_launcher_major,
              min_launcher_major
            ),
            vim.log.levels.WARN
          )
        end)
      end
      -- JVM flags are vscode-java's defaults (tuned for an interactive
      -- language server, not throughput), with -Xms lowered from the
      -- launcher's hardcoded 1G - later flags win, and --jvm-arg values are
      -- appended after the launcher's own.
      vim.list_extend(opts.cmd, {
        "--jvm-arg=-Xms256m",
        "--jvm-arg=-Xmx" .. jdtls_xmx,
        "--jvm-arg=-XX:+UseParallelGC",
        "--jvm-arg=-XX:GCTimeRatio=4",
        "--jvm-arg=-XX:AdaptiveSizePolicyWeight=90",
        "--jvm-arg=-Dsun.zip.disableMemoryMapping=true",
      })
      if launcher then
        local exe = is_win and "java.exe" or "java"
        table.insert(opts.cmd, "--java-executable=" .. vim.fs.joinpath(launcher.path, "bin", exe))
      end
      -- Folder name + short hash of the full root path: two projects both
      -- rooted at a folder named "api" would otherwise share (and corrupt)
      -- one jdtls workspace.
      opts.project_name = function(root_dir)
        return root_dir and (vim.fs.basename(root_dir) .. "-" .. vim.fn.sha256(root_dir):sub(1, 8))
      end

      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          configuration = {
            runtimes = runtimes,
            -- Re-import the project as soon as a pom.xml changes (new
            -- dependency, new annotation processor) instead of prompting.
            updateBuildConfiguration = "automatic",
          },
          -- One build at a time: keeps CPU/RAM flat on small machines and
          -- when several services are open.
          maxConcurrentBuilds = 1,
          -- Library sources: javadoc on hover and real code on go-to-definition.
          maven = { downloadSources = true },
          eclipse = { downloadSources = true },
          -- Fall back to decompiling when a library ships no sources jar.
          contentProvider = { preferred = "fernflower" },
          references = { includeDecompiledSources = true },
          signatureHelp = { enabled = true, description = { enabled = true } },
          compile = { nullAnalysis = { mode = "automatic" } },
          sources = {
            -- Never collapse imports into a wildcard.
            organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 },
          },
          completion = {
            -- Offered as static-import completions without typing the class.
            favoriteStaticMembers = {
              "org.junit.jupiter.api.Assertions.*",
              "org.junit.jupiter.api.Assumptions.*",
              "org.assertj.core.api.Assertions.*",
              "org.mockito.Mockito.*",
              "org.mockito.ArgumentMatchers.*",
              "org.hamcrest.Matchers.*",
              "org.hamcrest.MatcherAssert.assertThat",
              "io.restassured.RestAssured.*",
              "org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*",
              "org.springframework.test.web.servlet.result.MockMvcResultMatchers.*",
              "java.util.Objects.requireNonNull",
              "java.util.Objects.requireNonNullElse",
            },
            -- JDK-internal and AWT types that otherwise crowd completion
            -- and auto-import (java.awt.List vs java.util.List).
            filteredTypes = { "com.sun.*", "sun.*", "jdk.*", "java.awt.*", "io.micrometer.shaded.*" },
          },
          codeGeneration = {
            useBlocks = true,
            hashCodeEquals = { useJava7Objects = true },
          },
        },
      })

      return opts
    end,
  },
}
