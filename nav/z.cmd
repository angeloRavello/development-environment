@echo off
rem z [words...] - zoxide jump for cmd (zoxide has no cmd init of its own).
rem Same rules as zoxide's z in other shells: no argument = home folder; a
rem single argument that is an existing folder = cd there; otherwise the
rem best match of `zoxide query`, excluding the current folder. Records the
rem new folder with nav-hook.cmd (zoxide + recent folders).
rem This batch file runs inside your cmd session, so the final cd (after
rem endlocal) changes that session's folder.
setlocal DisableDelayedExpansion
set "Z_DIR="
if "%~1"=="" set "Z_DIR=%USERPROFILE%"
if defined Z_DIR goto :go
if "%~2"=="" if exist "%~1\*" set "Z_DIR=%~f1"
if defined Z_DIR goto :go
for /f "delims=" %%i in ('zoxide query --exclude "%CD%" -- %*') do set "Z_DIR=%%i"
if defined Z_DIR goto :go
endlocal
exit /b 1

:go
endlocal & cd /d "%Z_DIR%" && call nav-hook.cmd
