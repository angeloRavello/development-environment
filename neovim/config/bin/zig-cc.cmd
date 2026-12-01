@echo off
rem C compiler fallback for nvim-treesitter's parser builds when the machine
rem has no cl/gcc/cc/clang. Used only by Neovim (config/lua/config/options.lua
rem sets CC to this file), never globally.
rem
rem The tree-sitter CLI is built for x86_64-pc-windows-msvc, so cc-rs passes
rem --target=x86_64-pc-windows-msvc, which zig cc cannot parse. Drop every
rem --target=* argument and pick the target (windows-gnu) ourselves.
setlocal EnableDelayedExpansion
set "ARGS="
:loop
if "%~1"=="" goto run
set "A=%~1"
if /I "!A:~0,9!"=="--target=" (
  shift
  goto loop
)
set ARGS=!ARGS! "%~1"
shift
goto loop
:run
zig cc -target native-windows-gnu %ARGS%
