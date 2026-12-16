@echo off
rem zi [words...] - zoxide interactive jump for cmd: pick a folder from the
rem zoxide database with fzf (`zoxide query --interactive`), Esc cancels.
rem Records the new folder with nav-hook.cmd (zoxide + recent folders).
rem This batch file runs inside your cmd session, so the final cd (after
rem endlocal) changes that session's folder.
setlocal DisableDelayedExpansion
set "Z_DIR="
for /f "delims=" %%i in ('zoxide query --interactive -- %*') do set "Z_DIR=%%i"
if defined Z_DIR goto :go
endlocal
exit /b 1

:go
endlocal & cd /d "%Z_DIR%" && call nav-hook.cmd
