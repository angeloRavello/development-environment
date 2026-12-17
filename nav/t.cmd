@echo off
rem t [/print] - folder navigator: your shortcuts on top, then the subfolders
rem of the current folder, the drives and your recent folders (fzf filter).
rem   Enter        open the folder (any entry) and list it
rem   Backspace    with an empty filter: go up one folder
rem   Esc/Ctrl+Q   leave, staying in the folder shown
rem   Ctrl+C       leave without changing folder
rem
rem cmd: run as `t`; this batch file runs inside your cmd session, so its
rem final `cd /d` (after endlocal) changes that session's folder.
rem pwsh: the `t` function in your profile runs `t.cmd /print`, which prints
rem the folder instead, and does Set-Location itself.
rem
rem Every reload is nav-list.cmd (cmd built-ins only, see there). ASCII-only
rem file: cmd reads batch files in the console code page.
setlocal DisableDelayedExpansion

where fzf >nul 2>&1 || (
  echo t: fzf not found on PATH - run: pwsh ./main.ps1 -Tool fzf 1>&2
  endlocal
  exit /b 2
)

rem UTF-8 console code page, so folder names with accents survive the trip
rem through fzf (fzf reads and writes UTF-8). cmd-init.cmd already sets it.
chcp 65001 >nul

rem fzf runs bind commands with cmd /s/c unless SHELL is set (e.g. by Git
rem Bash); nav-list.cmd needs cmd.
set "SHELL="
if not defined NAV_ESC for /f %%e in ('echo prompt $E ^| cmd') do set "NAV_ESC=%%e"
if not defined NAV_RECENT set "NAV_RECENT=%USERPROFILE%\.local\state\nav\recent-dirs.txt"
if not defined NAV_SHORTCUTS set "NAV_SHORTCUTS=%USERPROFILE%\.config\nav\shortcuts.txt"
rem Drive list ("Drives: C:\ D:\"), read once per run: fsutil only asks Windows
rem for the letters, so a disconnected network drive cannot stall it.
set "NAV_DRIVES="
for /f "delims=" %%l in ('%SystemRoot%\System32\fsutil.exe fsinfo drives 2^>nul') do set "NAV_DRIVES=%%l"
set "NAV_STATE=%TEMP%\nav-%RANDOM%-%RANDOM%.txt"
for /f "delims=" %%c in ("%CD%") do (>"%NAV_STATE%" echo(%%c)

rem Full screen (no --height): fzf on Windows cannot read non-ASCII input
rem otherwise (fzf CHANGELOG 0.54.2). Esc is rebound to accept (exit 0, or 1
rem when nothing matches) so it can be told apart from Ctrl+C (130).
fzf --ansi --color header:-1 --layout=reverse --no-sort --cycle --no-multi ^
  --delimiter "[|]" --with-nth 2 --header-lines 1 ^
  --header "enter: open | bksp: up | esc: stay here | ctrl-c: cancel" ^
  --prompt "> " ^
  --bind "start:reload(nav-list.cmd)" ^
  --bind "enter:reload(nav-list.cmd {1})+clear-query" ^
  --bind "double-click:reload(nav-list.cmd {1})+clear-query" ^
  --bind "backward-eof:reload(nav-list.cmd :up)" ^
  --bind "esc:accept,ctrl-q:accept" >nul
set "NAV_CODE=%ERRORLEVEL%"

set "NAV_DIR="
set /p NAV_DIR=<"%NAV_STATE%"
del "%NAV_STATE%" 2>nul
if not "%NAV_CODE%"=="0" if not "%NAV_CODE%"=="1" (
  endlocal
  exit /b 130
)
if not defined NAV_DIR (
  endlocal
  exit /b 1
)
if /i "%~1"=="/print" (
  for /f "delims=" %%d in ("%NAV_DIR%") do echo(%%d
  endlocal
  exit /b 0
)
endlocal & cd /d "%NAV_DIR%" & call nav-hook.cmd
