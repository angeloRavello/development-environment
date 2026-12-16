# tree-sitter

**English** · [Español](README.es.md)

The [tree-sitter](https://github.com/tree-sitter/tree-sitter) CLI. Here it
exists for one reason: LazyVim's nvim-treesitter (`main` branch) compiles
parsers locally with `tree-sitter build` and requires `tree-sitter-cli`
>= 0.26.1 (the npm package does not count). You rarely run it by hand.

## How this repo installs it

- `mise use --global tree-sitter` (`install.ps1`, Windows and Linux). The
  registry maps it to `aqua:tree-sitter/tree-sitter`. Rerun the script to
  upgrade.
- No config files, no environment variables.
- Telemetry and update checks: none. Checked in `crates/cli` at v0.27.2:
  no analytics code and no release check (the only HTTP code is a local
  server for the playground).
- A C compiler is also needed to build parsers. If none is on PATH,
  Neovim falls back to a zig wrapper, see `neovim/README.md` ("Treesitter
  parsers").

## Commands

| Command                                       | Action                                        |
| --------------------------------------------- | --------------------------------------------- |
| `tree-sitter --version`                       | Show the installed version                    |
| `tree-sitter build -o <out.so> <grammar dir>` | Compile a grammar (what nvim-treesitter runs) |
| `tree-sitter parse <file>`                    | Parse a file (needs configured grammars)      |

## Troubleshooting (inside Neovim)

| Command                        | Action                                                   |
| ------------------------------ | -------------------------------------------------------- |
| `:checkhealth nvim-treesitter` | Shows missing `tree-sitter-cli`, compiler, `tar`, `curl` |
| `:TSInstall <lang>`            | Compile and install one parser                           |
| `:TSUpdate`                    | Update all installed parsers                             |
