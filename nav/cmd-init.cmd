@echo off
rem cmd-init.cmd - setup for interactive cmd sessions, without Clink.
rem
rem Loaded ONLY by the Windows Terminal "cmd" profile:
rem   cmd.exe /k "%USERPROFILE%\.local\bin\cmd-init.cmd"
rem Deliberately not the registry AutoRun value: AutoRun also runs for every
rem `cmd /c` on the machine (scripts, installers, build tools).
rem
rem What it sets, for this cmd window only:
rem   - code page 65001 (UTF-8): folder names with accents in t / z / zi and
rem     the recent-folders file;
rem   - prompt: folder in color, plus the OSC 9;9 sequence that tells Windows
rem     Terminal the current folder (Duplicate Tab / Split Pane can then open
rem     there; Windows Terminal docs, "Opening a tab or pane in the same
rem     directory");
rem   - doskey macros: cd / chdir / .. record the folder (nav-cd.cmd), ll, e.
rem     t, z, zi, pw5, pw7 are .cmd files on PATH (%USERPROFILE%\.local\bin),
rem     so they need no macro and also work from PowerShell or a script.
rem
rem doskey macros only expand at the start of a line typed at the prompt:
rem not after "&" or "|", not inside .bat/.cmd files.

chcp 65001 >nul
for /f %%e in ('echo prompt $E ^| cmd') do set "NAV_ESC=%%e"
set "NAV_RECENT=%USERPROFILE%\.local\state\nav\recent-dirs.txt"

prompt $e]9;9;$P$e\$e[36m$P$e[0m$G

doskey cd=nav-cd.cmd $*
doskey chdir=nav-cd.cmd $*
doskey ..=nav-cd.cmd ..
doskey ll=dir /a /o:gn $*
doskey e=explorer .
