# IntelliJ IDEA (free tier) - lean setup

**English** · [Español](README.es.md)

Cheat sheet for running IntelliJ IDEA with low resource usage and tight control over active plugins. Documentation only: nothing here is deployed by `Sync-DotLink`, and IntelliJ is not installed by the bootstrap.

Verified against JetBrains docs (2026.2 / 2026.3 help) and against an installed IDEA 2026.2.0.1 (build 262.8665.337) on a Windows machine. Items marked "(unverified)" come from search summaries or are my own judgment, not a JetBrains statement.

## Script: `disable-plugins.ps1`

Adds groups of bundled plugin IDs to `<config dir>/disabled_plugins.txt` (the newest `IntelliJIdea*` config dir unless `-ConfigDir` is given). It only adds IDs, never removes yours. The IDE must be closed. The previous file is backed up to the backup dir from `application.properties` (`<timestamp>/` subfolder).

| Command | Action |
| --- | --- |
| `pwsh intellij-idea/disable-plugins.ps1 -List` | Show the groups, their IDs, and which are default |
| `pwsh intellij-idea/disable-plugins.ps1 -WhatIf` | Preview the default groups |
| `pwsh intellij-idea/disable-plugins.ps1` | Disable the default groups: `keymaps`, `trainer`, `remote-dev`, `ml`, `quality` |
| `pwsh intellij-idea/disable-plugins.ps1 -Groups javascript,css,gradle` | Disable the groups you name (also: `ai-agents`, `app-servers`) |
| `pwsh intellij-idea/disable-plugins.ps1 -Restore <file>` | Put the previous file back |

On the next start the IDE warns if an enabled plugin depends on one you disabled. Re-enable single plugins from `Settings > Plugins`.

## Quick checklist (highest impact first)

1. Install the **unified IntelliJ IDEA** (single installer, 2025.3+). Do not install the old "Community" build. See [What "free" means now](#what-free-means-now).
2. **Decline or end the 30-day Ultimate trial** if you want free-only behavior: `Help > Manage Subscription`. Data sharing and Full Line completion are Ultimate-gated (see below).
3. **Mark `target/` (and any generated/output folder) as Excluded**: right-click > `Mark Directory as > Excluded`. Maven importer: tick **Exclude build directory**.
4. **Unload modules** you are not touching in multi-module repos: right-click module > `Load/Unload Modules`.
5. **Turn off Maven auto-sync**: `Settings > Build, Execution, Deployment > Build Tools` (Auto-sync option), sync manually from the Maven tool window.
6. **Disable bundled plugins you never use** (JS/web stack, Docker/Kubernetes, remote dev, Gradle if Maven-only, keymaps...): `Settings > Plugins > Installed`. See [plugin table](#plugins).
7. **Leave `-Xmx` at the shipped default** (2048m in 2026.2) until the memory indicator or the low-memory warning says otherwise; then `Help > Change Memory Settings`.
8. **Add the memory indicator**: right-click status bar > Memory Indicator.
9. **Disable the Spelling inspection**: `Settings > Editor > Inspections > Proofreading > Spelling`.
10. **Disable inlay hints**: `Settings > Editor > Inlay Hints`, or action `Toggle Inlay Hints Globally`.
11. **Do not install/enable AI Assistant** (it is not bundled; disabled by default). Add an empty `.noai` file to project roots if you want it hard-off.
12. **Antivirus**: exclude the IDE install, `%LOCALAPPDATA%\JetBrains`, and project/`.m2` dirs. Needs admin (admin). See [Windows](#windows-and-linux-specifics).
13. **Keep projects and `~/.m2` on a local SSD**, not a network share (JetBrains system requirements: 3.5 GB disk, SSD recommended).
14. **Linux**: raise `fs.inotify.max_user_watches` if the IDE reports the watch limit (admin).
15. **Measure before and after**: `Help > Diagnostic Tools > Activity Monitor`. See [Diagnostics](#diagnostics).
16. **Temporary relief**: `File > Power Save Mode` (stops inspections and background analysis; not meant for permanent use).

## What "free" means now

| Fact | Detail | Source |
|---|---|---|
| Product | Community and Ultimate merged into one **unified IntelliJ IDEA** starting **2025.3**; single installer, single update stream | help: single-distribution, FAQ |
| Latest release | **2026.3** (what's-new page title; a release tracker lists 2026-11-05). 2026.2 shipped 2026-07-16, patch 2026.2.2 seen in Sept 2026 | jetbrains.com/idea/whatsnew, `product-info.json` |
| Free, no activation | Core Java/Kotlin (all former Community features), basic syntax highlighting for Spring/Jakarta EE/Thymeleaf, Spring Boot project wizard, DB connections + schema view + schema-aware SQL completion, full SQL language support, Ktor, LSP API, HELM schema support, Kubernetes integration, non-JVM language support | FAQ, help |
| Subscription (Ultimate) | Full Spring tooling, full JVM ecosystem/technologies beyond Java/Kotlin, integrated data tools, IntelliJ Profiler, HTTP Client, AI assistance, other advanced features | FAQ |
| Trial | 30-day Ultimate trial starts automatically on first install; advanced features switch off at the end, core stays free. End early at `Help > Manage Subscription` | FAQ |
| Not documented | Whether Quarkus, Micronaut, JSP, remote development are free: the FAQ does not say. An independent summary says Quarkus/Micronaut/JSP were not free in 2025.3 but planned (unverified for 2026.3) | FAQ, search summary |
| Download | https://www.jetbrains.com/idea/download/ , Toolbox App, or in-IDE update. Open-source build on GitHub also exists (core only, Marketplace plugins supported) | FAQ, help |

For a Spring-style project on the free tier: expect editor-level support only (highlighting, wizard). Full Spring navigation/inspections are Ultimate.

## Memory and JVM

| Setting | Where | Why |
|---|---|---|
| IDE heap (`-Xmx`) | `Help > Change Memory Settings` -> Save and Restart | Edits `-Xmx`; needs restart. Low-memory warning fires when free heap after GC is under 5% of max |
| Memory indicator | Right-click status bar | Shows used heap; decide on `-Xmx` from real use |
| Custom VM options | `Help > Edit Custom VM Options` | Per-user override; the default file in `<IDE_HOME>\bin` is replaced on update, do not edit it |
| User vmoptions file (Windows) | `%APPDATA%\JetBrains\IntelliJIdea<ver>\idea64.exe.vmoptions` | Seen on a real 2026.2 install |
| User vmoptions file (Linux) | `~/.config/JetBrains/IntelliJIdea<ver>/idea64.vmoptions` | Config dir per JetBrains docs; filename follows the default file `idea64.vmoptions` |
| Default vmoptions (Windows) | `<IDE_HOME>\bin\idea64.exe.vmoptions` | Read-only reference |
| Env override | `IDEA_VM_OPTIONS` | Overrides default and config-dir copies; use when the config dir is not writable |
| Initial heap | `-Xms` | Docs: usually about half of `-Xmx` |
| Young/old ratio | `-XX:NewRatio` | Docs: ratio of 2-4 in most cases; `1` if you open many files / switch projects often |
| Build-process heap | `Settings > Build, Execution, Deployment > Compiler > Shared build process heap size` | Separate from IDE heap |
| Maven importer heap/JDK | `Settings > Build, Execution, Deployment > Build Tools > Maven > Importing` | Importer VM default `-Xmx512m`; JDK default is the IDE's internal JRE |
| Toolbox-managed IDE | Toolbox > gear on the IDE > Settings > Configuration > Maximum heap size | Toolbox writes its own entries into the same vmoptions file |

Shipped defaults in 2026.2 (read from the real file): `-Xms128m`, `-Xmx2048m`, `-XX:ReservedCodeCacheSize=512m`, `-XX:CICompilerCount=2`, `-XX:+UseCompactObjectHeaders`, `-XX:+HeapDumpOnOutOfMemoryError`. The IDE runs on the bundled JetBrains Runtime (JBR); `product-info.json` requires Java 25 for the IDE, so it does not use your mise Temurin.

Guidance (judgment, unverified as a JetBrains statement): change only `-Xmx` (and optionally `-Xms`/`NewRatio` per the docs above). Do not paste GC/JIT flag lists from blogs; the shipped file already tunes them and JetBrains docs advise contacting Support before low-level changes because bad options can make the IDE fail to start. Shrinking `-Xmx` below the default trades GC thrash for little saving.

If the IDE will not start after a bad edit: delete the custom vmoptions file, or point `IDEA_VM_OPTIONS` at a good copy.

## Plugins

How it works:

| Fact | Where |
|---|---|
| Bundled plugins can be disabled, not uninstalled | `Settings > Plugins > Installed` -> select -> Disable |
| Disable all manually installed plugins at once | Plugins gear menu > `Disable All Downloaded Plugins` |
| Restart on disable | Docs do not state it. Platform supports dynamic load/unload since 2020.1, but the IDE asks for restart if unload fails. Expect a prompt sometimes |
| Disabled list on disk | `<config dir>\disabled_plugins.txt` (one plugin ID per line). Docs do not describe the file; seen on a real install. Edit with the IDE closed |
| Plugin list at last start | `<config dir>\bundled_plugins.txt` (name\|category) |
| Re-analysis | Enabling/disabling plugins triggers project analysis (indexing) again |

Config dir: Windows `%APPDATA%\JetBrains\IntelliJIdea<ver>`; Linux `~/.config/JetBrains/IntelliJIdea<ver>`.

Candidate bundled plugins to disable for Maven/Java backend work. IDs are from the 2026.2 Ultimate bundle on a real install. Which of these actually load in free mode was not verified. "Safe" is my judgment: the IDE warns when another enabled plugin depends on the one you disable.

| Plugin (ID) | Does | Verdict |
|---|---|---|
| JavaScript stack: `JavaScript`, `NodeJS`, `JavaScriptDebugger`, `Karma`, `intellij.javascript.eslint`, `intellij.prettierJS`, `intellij.webpack`, `intellij.vitejs`, `intellij.nextjs`, `com.intellij.react`, `org.jetbrains.plugins.vue`, `AngularJS`, `JSIntentionPowerPack`, `tslint`, `jshint`, `com.intellij.plugins.webcomponents`, `org.jetbrains.plugins.node-remote-interpreter` | JS/TS tooling | Disable if you do no frontend in IDEA |
| Styles: `com.intellij.css`, `org.jetbrains.plugins.sass`, `org.jetbrains.plugins.less`, `org.intellij.plugins.postcss`, `com.intellij.stylelint`, `com.intellij.tailwindcss` | CSS tooling | Disable (keep CSS only if you edit Thymeleaf styles) |
| Remote dev: `com.jetbrains.gateway`, `com.jetbrains.remoteDevServer`, `com.jetbrains.remoteDevelopment`, `com.jetbrains.station`, `org.jetbrains.plugins.remote-run`, `org.jetbrains.plugins.docker.gateway`, `intellij.platform.ijent.bundledBinaries` | Remote IDE backend | Disable if you never use JetBrains remote dev |
| Deployment: `Docker`, `Tomcat`, `JBoss`, `com.intellij.kubernetes`, `com.intellij.javaee.app.servers.integration`, `com.jetbrains.plugins.webDeployment`, `org.jetbrains.plugins.wsl.remoteSdk` (also disable only if no WSL SDKs) | App servers, containers, SFTP deploy | Disable what you do not use; keep Docker if you use the Services view with containers |
| Gradle: `org.jetbrains.plugins.gradle`, `org.jetbrains.idea.gradle.dsl`, `com.android.tools.gradle.dcl`, `com.intellij.gradle` | Gradle import/DSL | Disable for Maven-only; keep if any project uses Gradle |
| Keymaps: `com.intellij.plugins.eclipsekeymap`, `com.intellij.plugins.netbeanskeymap`, `com.intellij.plugins.visualstudiokeymap` | Alternative keymaps | Safe |
| Migration: `org.jetbrains.idea.eclipse` | Eclipse project import | Safe unless you import Eclipse projects |
| Coverage/quality: `Coverage`, `org.jetbrains.qodana`, `org.jetbrains.security.package-checker` | Coverage runner, Qodana, package vulnerability checks | Keep Coverage if you run coverage; Qodana and package-checker safe |
| Local ML: `org.jetbrains.completion.full.line`, `com.intellij.searcheverywhere.ml` | Full Line local completion model; ML ranking in Search Everywhere | Safe. Full Line is Ultimate-only per docs; disabling it may also affect AI Assistant if installed |
| AI/agents: `com.intellij.mcpServer`, `intellij.debuggerMcp`, `com.intellij.platform.acp` | MCP server, agent client protocol | Safe if you use no agent integration |
| Learning: `training` | IDE Features Trainer | Safe |
| Sync/telemetry-adjacent: `com.intellij.settingsSync` | Settings Sync | Safe if you do not sync settings |
| Web/microservices: `com.intellij.swagger`, `com.jetbrains.restClient`, `com.intellij.microservices.ui`, `com.intellij.microservices.jvm`, `intellij.grid.*`, `com.intellij.database` | OpenAPI, HTTP client, endpoint views, DB tools | Optional; keep `com.intellij.database` if you use the Database tool window. Disabling `microservices.jvm` may remove Spring endpoint views (unverified) |
| Other frameworks: `com.intellij.quarkus`, `com.intellij.micronaut`, `com.intellij.jsp`, `com.intellij.freemarker`, `com.intellij.velocity`, `com.intellij.cdi`, `com.intellij.javaee.*`, `org.jetbrains.plugins.javaFX`, `com.intellij.compose`, `intellij.ktor` | Frameworks you do not use | Disable the ones not in your stack; keep `com.intellij.persistence`/JPA only if you use JPA tooling |
| Misc: `com.jetbrains.sh` (shell scripts), `org.jetbrains.plugins.textmate`, `idea.plugin.protoeditor`, `com.intellij.mermaid`, `com.intellij.cron`, `org.toml.lang`, `com.intellij.jsonpath`, `org.intellij.groovy.*` | Language support | Disable what you never edit. `org.jetbrains.plugins.terminal`: disable if you always use WezTerm/tmux |
| `com.jetbrains.performancePlugin` | Needed for `Profile Slow Startup` | Keep while diagnosing |
| Third-party installed (examples seen disabled on a real install): GitHub Copilot, AWS Toolkit, Azure Toolkit, Red Hat telemetry | Marketplace plugins | Keep disabled unless needed; they run background services and some send their own telemetry (IDE settings do not control plugin telemetry) |

Do NOT disable (Java/Maven backend core):

| Plugin (ID) | Why |
|---|---|
| `com.intellij.java` (Java), `com.intellij.java.ide`, `intellij.java.aetherDependencyResolver.plugin` | Java language support |
| `org.jetbrains.idea.maven`, `org.jetbrains.idea.reposearch` | Maven integration and dependency search |
| `Git4Idea` (Git), `intellij.git.commit.modal`, `intellij.vcs.split.plugin` | Git integration |
| `lombok` (listed as "Lombook Plugin" in `bundled_plugins.txt`, JetBrains' spelling; category JVM Frameworks) | Lombok support; also enable annotation processing for Lombok/MapStruct (path not verified in this research: `Settings > Build, Execution, Deployment > Compiler > Annotation Processors`) |
| `JUnit`, `intellij.testRunner.plugin`, `TestNG-J` (TestNG only if used) | Test runners |
| `org.jetbrains.plugins.yaml`, `com.intellij.properties`, `HtmlTools`, `org.editorconfig.editorconfigjetbrains` | `application.yml`/`.properties`, XML/HTML, EditorConfig |
| `org.jetbrains.java.decompiler`, `ByteCodeViewer` | Navigate into class files |
| `org.jetbrains.kotlin` | Many other plugins depend on it; disabling is risky unless the IDE confirms no dependents |
| `org.intellij.plugins.markdown` | README/docs preview (disable only if you never open Markdown) |
| Spring plugins (`com.intellij.spring*`) | Keep if your license/trial includes Spring tooling; useless but harmless to disable if free-only (unverified which load) |

## Indexing / project analysis

Since 2025.3 JetBrains calls indexing "project analysis". Scanning cannot be paused; analysis can be paused and resumed from the Processes dialog (click the status-bar progress).

| Setting | Where | Why |
|---|---|---|
| Exclude folder | right-click > `Mark Directory as > Excluded` | Skipped by indexing, completion, inspections; use for `target/`, `node_modules`, `dist`, generated output |
| Exclude by name pattern | `Settings > Editor > File Types > Ignored Files and Folders` | Skip logs, artifacts everywhere |
| Plain-text override | `Override File Type` on a file | Excludes one big file from indexing |
| Unload modules | right-click module > `Load/Unload Modules` | Unloaded modules are not indexed or compiled (watch for compile errors from cross-module deps) |
| Maven: exclude build dir | `Settings > Build, Execution, Deployment > Build Tools > Maven > Importing` | `Exclude build directory`: skips `target` on import |
| Maven: generated sources | same page | Auto-detect searches `target/generated-sources`; MapStruct/Lombok output lives there, keep detection on |
| Maven: auto download | same page | `Automatically download` sources/docs/annotations; turn off to save bandwidth and time |
| Shared indexes | `Settings > Tools > Shared Indexes` (needs the "Shared Indexes" plugin for project indexes) | IDE ships prebuilt shared indexes for the three latest LTS JDKs. Maven-library download option names not verified for 2026.x. `File > Invalidate Caches > Invalidate downloaded shared indexes` to reset |
| Large-file limit | `Help > Edit Custom Properties`: `idea.max.intellisense.filesize=2500` (KB, default) | Above the limit code insight is off; lowering saves memory |
| Max openable file | `idea.max.content.load.filesize=20000` (KB, default) | Hard open limit |
| Re-run analysis | `File > Invalidate Caches` | Fixes corrupt/stale indexes |
| Power Save Mode | `File > Power Save Mode` | Turns off inspections and background analysis, code vision hints and auto-popup completion; navigation/refactoring/VCS still work |

## Inspections and background work

| Setting | Where | Why |
|---|---|---|
| Highlighting level per file | inspection widget, top right of the editor | `None` / `Syntax` / `All Problems` |
| Reduce inspection profile | `Settings > Editor > Inspections` | Clear checkboxes for what you do not need |
| Run analysis before commit only | Commit options | Postpones analysis |
| Spelling | `Settings > Editor > Inspections > Proofreading > Spelling` | Off = no on-the-fly typo checks |
| Commit-message grammar | `Settings > Editor > Natural Languages > Grammar and Style > Scope` -> clear "Commit messages" | Grazie checks |
| Spell check for new projects | `File > New Projects Setup > Settings for New Projects > Editor > Inspections` | Applies to projects opened afterward |
| Inlay hints | `Settings > Editor > Inlay Hints`; action `Toggle Inlay Hints Globally` | Fewer editor computations |
| Code vision (usages/inheritors) | `Settings > Editor > Inlay Hints > Code vision` (path inferred, not in the page I read) | Hidden automatically in Power Save Mode |
| Maven auto-sync | `Settings > Build, Execution, Deployment > Build Tools` (Auto-sync / "Any changes" vs external only) | Stops re-sync on every `pom.xml` edit |
| Sync on window focus | `Settings > Appearance & Behavior > System Settings` -> `Sync files on frame activation` | Keep it ON when Neovim edits the same tree, so its changes show up on alt-tab. Turning it off saves a VFS refresh per focus, but then you need `File > Reload All from Disk` |
| Save on frame deactivation / Autosave | same page | Fewer writes/rebuilds |
| Build delegation | `Settings > Build, Execution, Deployment > Build Tools > Maven > Runner` -> delegate to Maven | Default IDE builder is faster for pure Java (incremental). Delegate only for custom build output |
| VCS background | `Settings > Version Control` (not verified here) | Reduce background status refresh if slow on huge repos |

## Telemetry, network, AI

| Item | Where | Why / state |
|---|---|---|
| Data sharing | `Settings > Appearance & Behavior > System Settings > Data Sharing` | Release builds: collection off by default except "Send error reports to JetBrains automatically" (on). Options: error reports, anonymous usage statistics, detailed code-related data (AI usage). JetBrains states usage-data collection cannot be enabled without an Ultimate subscription. Untick error reports. Plugins' own telemetry is not covered |
| IDE update check | `Settings > Appearance & Behavior > System Settings > Check IDE updates` (option listed there) | Updates are owned by you; version pinned by Toolbox or manual install |
| Toolbox App vs standalone | Toolbox gear | Toolbox manages updates/vmoptions and adds `-Dide.managed.by.toolbox`; standalone zip/installer avoids the extra background app. Both work |
| AI Assistant | Not bundled, disabled by default (2026.2 docs) | `Disable Permanently via Plugin` in the AI widget, or uninstall in `Settings > Plugins > Installed`. `.noai` empty file in project root = off for that project. Block `api.jetbrains.ai` and `api.app.prod.grazie.aws.intellij.net` to cut network. AI Free tier availability for free unified IDEA is unconfirmed |
| Full Line completion (local model) | `Settings > Editor > General > Code Completion > Inline` -> clear "Enable inline completion using language models"; or disable plugin `org.jetbrains.completion.full.line` | Docs: needs Ultimate; Java/Kotlin models ship with the IDE; runs locally; needs AVX2 else auto-off. Memory use not documented |
| ML ranking in Search Everywhere | plugin `com.intellij.searcheverywhere.ml` | Disable via plugins |
| Code With Me | Plugin, being retired | JetBrains: unbundled from IDEs, 2026.1 last release with official support, relay goes offline Q1 2027. Remote development is unaffected |
| IDE Features Trainer / tips | plugin `training` | Disable plugin; welcome screen tips are cosmetic |
| Custom paths for caches | `Help > Edit Custom Properties` -> `idea.system.path`, `idea.config.path`, `idea.plugins.path`, `idea.log.path` | Move caches to another drive |

## Windows and Linux specifics

| Item | Detail |
|---|---|
| Config dir (Win) | `%APPDATA%\JetBrains\IntelliJIdea<ver>` |
| Caches/system/logs (Win) | `%LOCALAPPDATA%\JetBrains\IntelliJIdea<ver>` (`\log`) |
| Config (Linux) | `~/.config/JetBrains/IntelliJIdea<ver>` |
| Caches/logs (Linux) | `~/.cache/JetBrains/IntelliJIdea<ver>` (`/log`) |
| Plugins (Linux) | `~/.local/share/JetBrains/IntelliJIdea<ver>` |
| Defender notification | IDE offers to exclude IDE and project folders from Microsoft Defender real-time scanning. Automatic mode raises a UAC prompt (admin); without it, add folders manually under Windows Security > Virus & threat protection > Manage settings > Exclusions (admin). Use absolute paths, not `%USERPROFILE%`. JetBrains cannot read Defender's exclusion list without admin, so the prompt may keep reappearing (tracking issue IDEA-309894, per search summary of JetBrains forum; unverified in this session) |
| Folders worth excluding | IDE install dir, `%LOCALAPPDATA%\JetBrains`, projects, `~/.m2`; Defender Dev Drive is the other option (Microsoft feature, not verified here) |
| Linux inotify | Default `fs.inotify.max_user_watches` is often 8192. JetBrains suggests a drop-in such as `/etc/sysctl.d/60-jetbrains.conf` with `fs.inotify.max_user_watches = 524288` (JetBrains article suggested up to 1048576), then `sudo sysctl --system` and restart the IDE (admin). On Ubuntu 24.04 check that a later-sorting file in `/usr/lib/sysctl.d/` is not overriding it. Verify with `cat /proc/sys/fs/inotify/max_user_watches`. Instance limit is separate: `fs.inotify.max_user_instances` |
| JDKs from mise | `File > Project Structure > SDKs` -> add `~/.local/share/mise/installs/java/temurin-<N>` (the junction to the latest patch, so patch updates keep working). The IDE itself uses its bundled JBR |
| Neovim + IDEA on the same tree | Keep `Sync files on frame activation` ON (see Inspections and background work) |

## Diagnostics

| Tool | Where | Use |
|---|---|---|
| Activity Monitor | `Help > Diagnostic Tools > Activity Monitor` | CPU % per subsystem/plugin (experimental). If CPU is high with no analysis running, report to JetBrains |
| Memory indicator | status bar right-click | Heap used |
| Background tasks | status bar progress -> Processes dialog | What is running; pause project analysis |
| CPU profile | `Help > Diagnostic Tools > Start CPU Usage Profiling` / `Stop CPU Usage Profiling` | Snapshot for a freeze |
| Startup profile | `Help > Diagnostic Tools > Profile Slow Startup` | Needs the Performance Testing plugin (`com.jetbrains.performancePlugin`, bundled in the Ultimate build I inspected; JetBrains says to install it from Marketplace in some builds). Snapshot is for JetBrains Support, not a per-plugin table |
| Per-plugin startup time | not found in docs | "Analyze plugin startup" menu entry could not be verified; use Activity Monitor or compare startup with plugins disabled |
| Logs | `Help > Collect Logs and Diagnostic Data` | Zips logs; log dir paths in the table above |
| Freeze records | `<config dir>\options\pluginFreezes.xml` | Plugins implicated in freezes (seen on a real install) |

## Several Maven microservices (separate repos)

Options, with what JetBrains documents:

| Approach | How | Cost / behavior |
|---|---|---|
| One window per service | `File > Open` the service folder, choose `New Window` | Each project has its own modules, exclusions, run configs and index. Windows of one IDE instance run in one process (JetBrains support forum, not official docs: one JVM, one app-wide lock; Task Manager totals add up all windows). One `-Xmx` covers all open projects |
| Umbrella project (link several `pom.xml`) | Maven tool window > `Link Maven Projects` > select each `pom.xml` (docs). Unlink: right-click > `Unlink Maven Projects (Delete)`; or `Ignore Project` (stays listed, import stops) | One window, one index over all modules. Cost grows with total modules and dependencies; cross-service navigation and refactoring work. Ignored project that others depend on becomes a library (red if not in the local repo: run `install` on it) |
| Aggregator `pom.xml` with `<modules>` in a parent folder | Open the parent `pom.xml` | Same cost as the umbrella. Services are separate git repos, so the parent folder would need its own repo or be untracked; I found no JetBrains doc that covers this layout (unverified). Prefer linking over inventing a parent pom |
| Workspace (Multi-Project Workspace plugin) | Plugin from Marketplace; `File > New > Project` or `File > Open` several projects -> notification -> `New Workspace` | See below |
| Attach (Files tool window only) | `Attach` in the open dialog | Documented (DataGrip/DataSpell help) as adding the folder to the Files tool window of the current project, not as a build module. Fine for reading code; no Maven import (my inference) |

Workspace feature (status as documented in the 2026.2 and 2026.3 help):

- Needs the **Multi-Project Workspace** plugin, installed from Marketplace (`Settings > Plugins`). It is not in the bundled plugin list of the 2026.2 install I inspected.
- Docs do not say whether it is free or Ultimate, and do not mark it beta. Edition: unverified. The 2025-03 and 2024-08 JetBrains blog posts could not be fetched (403).
- A workspace does not change the original projects' configuration or location; `jb-workspace.xml` stores the project paths.
- Maven/Gradle projects keep their tool windows. Per project: `Unload` (deactivate) / `Load` in the Project tool window; unlinking in the Maven tool window deactivates it as well (relink via `Load`).
- Git: repository menu lists all repositories in the workspace; the Git tool window groups projects by repository.
- Build one project or `Build All Projects`.
- A JetBrains Git-worktrees page notes that IDEA misidentifies worktree projects as multi-root projects, which breaks the worktree integration (from a search summary of the 2026.2 page; unverified here).

Open-dialog behavior (documented in DataGrip 2026.3 help; the IDEA page was not read, behavior is shared platform UI, assumed same):

| Setting | Where | Values |
|---|---|---|
| Default for opening a project | `Settings > Appearance & Behavior > System Settings > Project > Open project in` | `New window`, `Current window`, `Ask` |
| Prompt choices | shown when opening a project | `Attach` (adds to Files tool window), `New Window`, `This Window` (closes current project) |
| Workspace shortcut | set `Open project in` to `Ask`, then `File > Open` | notification offers `Add to Workspace` |

Git with several roots in one project (docs read are thin): the Git repository menu / tool window list every repo in a workspace. `Settings > Version Control > Directory Mappings` is the usual place to map roots, but the doc I fetched does not cover it (unverified).

Recommendation (scenario to approach):

| Scenario | Approach | Why |
|---|---|---|
| Working on one service for the day | One window, that service only | Smallest index and heap; no cross-repo noise |
| Two or three services that call each other, changing both | One project, `Link Maven Projects` for each; or a Workspace if you want per-repo Git grouping | One window, cross-service navigation and refactoring |
| Many services (5+) mostly read-only | One window per active service; `Attach` or Neovim for the rest | Index cost scales with linked modules; keep the active set small |
| Linked project you need but not now | `Ignore Project` or workspace `Unload`, or `Load/Unload Modules` | Unloaded modules are not indexed or compiled (docs); ignored Maven project import stops |
| Shared libraries consumed as Maven artifacts | Keep them outside the project; `mvn install` locally | Avoids indexing sources you do not edit; or link/ignore only when editing |
| Need the same service in multiple branches | Separate checkouts or worktrees; do not mix with workspaces | Worktree/multi-root caveat above |

Resource implications:

| Topic | Fact | Source |
|---|---|---|
| Heap | One IDE `-Xmx` (`Help > Change Memory Settings`); build-process heap is separate (`Compiler > Shared build process heap size`) | Official help |
| Windows share one process | Support forum answers say all open project windows share one JVM and one application lock; one project analyzing can stall others | JetBrains support forum, not docs |
| Excluded folders | Per project: mark `target/` etc. as Excluded in each service (stored in that project's `.idea`) | Official help |
| Shared indexes | Reuse project file indexes across computers, not across your own local projects; bundled JDK indexes cover the three latest LTS JDKs | Official help |
| Unload | `Load/Unload Modules` skips indexing/compiling for unloaded modules; cross-dependencies can cause compile errors | Official help |
| Maven importer | `Exclude build directory`, importer `-Xmx512m` default | Official help |
| Close windows you are not using | Fewer indexes in memory | Inference, no official statement |

## Open questions

- Exact free-tier behavior for Quarkus, Micronaut, JSP, remote dev (FAQ silent).
- Whether disabling a given bundled plugin requires a restart (docs silent).
- Per-plugin startup breakdown in the IDE UI (not found).
- Whether the free unified IDE gets the AI Free tier.
- Maven library shared-index settings in 2026.x.
- Whether the Multi-Project Workspace plugin works in the free edition (docs silent).
- Official statement on memory sharing between project windows (only forum answers found).

## Sources

Pages read:

- https://www.jetbrains.com/help/idea/intellij-idea-single-distribution.html.md
- https://www.jetbrains.com/help/idea/2026.2/intellij-idea-single-distribution.html
- https://lp.jetbrains.com/intellij-idea-unified-faq/
- https://www.jetbrains.com/idea/whatsnew/
- https://www.jetbrains.com/help/idea/tuning-the-ide.html
- https://www.jetbrains.com/help/idea/increasing-memory-heap.html
- https://www.jetbrains.com/help/idea/directories-used-by-the-ide-to-store-settings-caches-plugins-and-logs.html
- https://www.jetbrains.com/help/idea/2026.2/file-idea-properties.html
- https://www.jetbrains.com/help/idea/2026.3/managing-plugins.html
- https://www.jetbrains.com/help/idea/plugins-settings.html
- https://www.jetbrains.com/help/rust/2025.3/performance-tuning-tips.html (same platform docs as IDEA; IDEA's own page returned 404)
- https://www.jetbrains.com/help/idea/activity-monitor.html
- https://jetbrains.com/help/datagrip/performance-issues-slow-startup.html
- https://jetbrains.com/help/idea/indexing.html
- https://www.jetbrains.com/help/idea/project-analysis.html.md
- https://www.jetbrains.com/help/idea/2026.3/shared-indexes.html
- https://www.jetbrains.com/help/idea/2026.3/maven-importing.html
- https://www.jetbrains.com/help/idea/2026.2/delegate-build-and-run-actions-to-maven.html
- https://www.jetbrains.com/help/idea/2026.3/workspaces.html.md
- https://www.jetbrains.com/help/idea/2026.2/workspaces.html
- https://www.jetbrains.com/help/datagrip/2026.3/create-open-and-move-projects.html (open-dialog options; DataGrip page)
- https://www.jetbrains.com/help/idea/set-up-a-git-repository.html.md
- https://www.jetbrains.com/help/idea/full-line-code-completion.html.md
- https://www.jetbrains.com/help/idea/usage-statistics.html
- https://www.jetbrains.com/help/idea/settings-usage-statistics.html.md
- https://www.jetbrains.com/help/idea/inlay-hints.html.md
- https://www.jetbrains.com/help/idea/spellchecking.html.md
- https://www.jetbrains.com/help/idea/settings-system-settings.html.md (returned the Getting started page; only its closing settings list was used)
- https://www.jetbrains.com/help/ai-assistant/2026.2/disable-ai-assistant.html
- https://platform.jetbrains.com/t/microsoft-defender-may-affect-ide/4624 (community thread, little content)
- Local inspection of an installed IntelliJ IDEA 2026.2.0.1: `product-info.json`, `bin\idea64.exe.vmoptions`, config-dir `bundled_plugins.txt`, `disabled_plugins.txt`, plugin folders.

From search summaries only (pages not opened successfully; treat as unverified):

- https://blog.jetbrains.com/platform/2026/03/sunsetting-code-with-me/
- https://intellij-support.jetbrains.com/hc/en-us/articles/15268113529362 (inotify; 403 on fetch)
- https://intellij-support.jetbrains.com/hc/en-us/articles/360006298560 (antivirus; 403 on fetch)
- https://plugins.jetbrains.com/docs/intellij/dynamic-plugins.html
- https://www.jetbrains.com.cn/en-us/help/rider/Power_save_mode.html
