@echo off
rem nav-list.cmd [folder ^| :up] - list source for the `t` folder navigator.
rem
rem fzf (started by t.cmd) runs this on every reload: once at start, then on
rem Enter with the chosen entry's path, and with ":up" on Backspace in an
rem empty query. It only uses cmd built-ins (for /d, set /p, echo), so a
rem reload costs one cmd.exe start and no other process - a PowerShell helper
rem here would add a pwsh start (hundreds of ms) to every keypress.
rem
rem State: %NAV_STATE% holds the folder currently shown (t.cmd creates it).
rem The argument is resolved against it; a folder that does not exist (or no
rem argument, e.g. the separator line) keeps the current one.
rem
rem Output, one entry per line: <full path>|<text shown>. "|" cannot occur in
rem a Windows path, so it is a safe field separator (fzf --delimiter "[|]",
rem --with-nth 2 shows only the text, {1} is the path). The first line is
rem fzf's header (--header-lines 1): the folder being shown.
rem
rem Sections, in order: shortcuts (only when there are any), folders, drives,
rem recent. A drive is shown as "[D:]" so that typing "[d" finds it and not
rem the shortcuts and recents on that drive. Only two tones, alternating by
rem section: default text and a soft blue (256-color 110).
rem
rem %NAV_DRIVES% is the line printed by `fsutil fsinfo drives` (set by t.cmd);
rem its first word is localized, so only tokens that are a drive root count.
rem %NAV_SHORTCUTS% is the FOLDER__SHORTCUTS folder list (nav/install.ps1).
rem
rem Keep this file ASCII-only: cmd reads batch files in the console code
rem page. %NAV_ESC% is the escape character (for the colors), set by t.cmd.
setlocal DisableDelayedExpansion

set "CUR="
if defined NAV_STATE if exist "%NAV_STATE%" set /p CUR=<"%NAV_STATE%"
if not defined CUR set "CUR=%CD%"
if not defined NAV_RECENT set "NAV_RECENT=%USERPROFILE%\.local\state\nav\recent-dirs.txt"

if not defined NAV_SHORTCUTS set "NAV_SHORTCUTS=%USERPROFILE%\.config\nav\shortcuts.txt"

set "ARG=%~1"
if not defined ARG set "ARG=%CUR%"
if "%ARG%"==":up" set "ARG=%CUR%\.."

rem NEW = the folder to show, without a trailing backslash ("C:" for a drive
rem root, so "%NEW%\*" is always a valid pattern).
call :resolve "%ARG%" || call :resolve "%CUR%" || call :resolve "%USERPROFILE%"
set "ROOT="
set "HAS_SHORTCUTS="
if "%NEW:~-1%"==":" set "ROOT=1"
set "SHOWN=%NEW%"
if defined ROOT set "SHOWN=%NEW%\"

rem Paths are only ever expanded through for-variables below: a %VAR%
rem holding "&" or ")" would break the line it is expanded in.
for /f "tokens=1,2 delims=|" %%C in ("%SHOWN%|%NEW%") do (
  >"%NAV_STATE%" echo(%%C
  echo(^|%%C
  if exist "%NAV_SHORTCUTS%" for /f "usebackq delims=" %%R in ("%NAV_SHORTCUTS%") do (
    if /i not "%%R"=="%%C" if exist "%%R\*" (
      if not defined HAS_SHORTCUTS echo(^|%NAV_ESC%[90m-- shortcuts --%NAV_ESC%[0m
      set "HAS_SHORTCUTS=1"
      echo(%%R^|%%R
    )
  )
  if defined HAS_SHORTCUTS echo(^|%NAV_ESC%[90m-- folders --%NAV_ESC%[0m
  if not defined ROOT for %%U in ("%%D\..") do echo(%%~fU^|%NAV_ESC%[38;5;110m..%NAV_ESC%[0m
  for /d %%S in ("%%D\*") do echo(%%~fS^|%NAV_ESC%[38;5;110m%%~nxS\%NAV_ESC%[0m
  echo(^|%NAV_ESC%[90m-- drives --%NAV_ESC%[0m
  for %%L in (%NAV_DRIVES%) do if "%%~dpL"=="%%L" if /i not "%%L"=="%%C" echo(%%L^|[%%~dL]
  echo(^|%NAV_ESC%[90m-- recent --%NAV_ESC%[0m
  if exist "%NAV_RECENT%" for /f "usebackq delims=" %%R in ("%NAV_RECENT%") do (
    if /i not "%%R"=="%%C" if exist "%%R\*" echo(%%R^|%NAV_ESC%[38;5;110m%%R%NAV_ESC%[0m
  )
)
exit /b 0

:resolve
rem %~f1 normalizes "..", "." and relative parts without touching the disk.
set "NEW=%~f1"
if "%NEW:~-1%"=="\" set "NEW=%NEW:~0,-1%"
if exist "%NEW%\*" exit /b 0
exit /b 1
