@echo off
rem pw7 - open a PowerShell 7 tab in this Windows Terminal window, starting
rem in the current folder. Works from cmd and from PowerShell (a .cmd on
rem PATH). "PowerShell 7" is the profile windows-terminal/install.ps1 adds.
rem `wt -w 0` targets the most recently used Windows Terminal window.
setlocal DisableDelayedExpansion
set "NAV_D=%CD%"
rem A drive root ends in "\", which would escape the closing quote for wt.
if "%NAV_D:~-1%"=="\" set "NAV_D=%NAV_D%."
wt.exe -w 0 new-tab -p "PowerShell 7" -d "%NAV_D%"
endlocal
