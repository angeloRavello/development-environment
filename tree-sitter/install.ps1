#Requires -Version 7.0
# Installs the tree-sitter CLI via mise. Runs under pwsh7 on both Windows and
# Linux. No config files to deploy.
#
# Why it is here: LazyVim uses nvim-treesitter's `main` branch, which no
# longer ships parsers. It compiles them locally with `tree-sitter build`
# and its health check requires tree-sitter-cli >= 0.26.1 (the npm package
# does not count; the plugin README asks for the real binary). Neovim's
# own C compiler fallback is configured in neovim/config/lua/config/ - see
# neovim/README.md ("Treesitter parsers").
#
# `mise registry tree-sitter` -> aqua:tree-sitter/tree-sitter, so the short
# name works (aqua verifies the release checksum).
#
# Idempotent: a no-op unless a newer release exists; rerun to upgrade.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "tree-sitter") -Label "mise use --global tree-sitter"
