@echo off
rem nav-cd.cmd [/d] [folder] - `cd` for cmd that also records the folder.
rem
rem cmd-init.cmd maps `cd`, `chdir` and `..` to this with doskey (a batch
rem file named cd.cmd would never run: cmd's built-in cd always wins). It
rem always switches drive too (cd /d), so `cd D:\work` works without /d, and
rem a leading /d you type out of habit is dropped. Without an argument it
rem prints the current folder, like cd. After a successful change it runs
rem nav-hook.cmd (zoxide + recent folders).
rem
rem The path is passed on unquoted, as typed: cd itself accepts spaces in an
rem unquoted path ("cd C:\Program Files"), and a quoted one stays quoted.
setlocal DisableDelayedExpansion
set "NAV_ARGS=%*"
if not defined NAV_ARGS (
  endlocal
  cd
  exit /b 0
)
if /i "%NAV_ARGS:~0,3%"=="/d " set "NAV_ARGS=%NAV_ARGS:~3%"
endlocal & cd /d %NAV_ARGS% && call nav-hook.cmd
