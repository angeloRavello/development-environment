@echo off
rem nav-hook.cmd - record the current folder (cmd side).
rem
rem Called after every folder change made through this repo's cmd helpers
rem (cd/chdir/.. via nav-cd.cmd, t, z, zi). It:
rem   1. feeds zoxide (`zoxide add`), so z/zi keep learning from cmd;
rem   2. puts the folder first in the recent-folders file shown by `t`:
rem      newest first, no duplicates (case-insensitive), at most 30 entries,
rem      folders that no longer exist dropped.
rem pwsh does the same from its prompt (profile block, Update-NavRecent).
rem
rem The file is UTF-8 (both shells write it; cmd-init.cmd and t.cmd switch
rem the console to code page 65001). ASCII-only batch file.
setlocal DisableDelayedExpansion
if not defined NAV_RECENT set "NAV_RECENT=%USERPROFILE%\.local\state\nav\recent-dirs.txt"
for %%F in ("%NAV_RECENT%") do if not exist "%%~dpF" mkdir "%%~dpF" 2>nul

zoxide add -- "%CD%" 2>nul

set "NAV_TMP=%NAV_RECENT%.%RANDOM%.tmp"
set /a NAV_N=1
for /f "delims=" %%c in ("%CD%") do (
  >"%NAV_TMP%" echo(%%c
  if exist "%NAV_RECENT%" for /f "usebackq delims=" %%L in ("%NAV_RECENT%") do (
    if /i not "%%L"=="%%c" if exist "%%L\*" call :keep "%%L"
  )
)
move /y "%NAV_TMP%" "%NAV_RECENT%" >nul 2>&1 || del "%NAV_TMP%" 2>nul
endlocal
exit /b 0

:keep
if %NAV_N% geq 30 exit /b 0
rem Through a for-variable: a bare %~1 holding "&" would split the line.
for %%k in ("%~1") do >>"%NAV_TMP%" echo(%%~k
set /a NAV_N+=1
exit /b 0
