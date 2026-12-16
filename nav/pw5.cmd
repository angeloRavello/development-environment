@echo off
rem pw5 - open a Windows PowerShell 5.1 tab in this Windows Terminal window,
rem starting in the current folder. Works from cmd and from PowerShell (a
rem .cmd on PATH). "Windows PowerShell" is Windows Terminal's built-in
rem profile for powershell.exe. `wt -w 0` targets the most recently used
rem Windows Terminal window.
setlocal DisableDelayedExpansion
set "NAV_D=%CD%"
rem A drive root ends in "\", which would escape the closing quote for wt.
if "%NAV_D:~-1%"=="\" set "NAV_D=%NAV_D%."
wt.exe -w 0 new-tab -p "Windows PowerShell" -d "%NAV_D%"
endlocal
