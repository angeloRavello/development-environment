-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

vim.opt.relativenumber = true
vim.opt.wrap = false

-- Remote sessions (Remote Desktop / Cloud PC, SSH): no animations. LazyVim
-- turns on snacks' smooth scrolling and other animations, and every frame of
-- them is sent over the connection, so <C-d> or a jump feels laggy. Windows
-- sets SESSIONNAME=RDP-Tcp#<n> inside an RDP session (Console locally).
-- vim.g.snacks_animate = false disables every snacks animation, scroll
-- included. <leader>ua turns them back on for the current session.
local session = vim.env.SESSIONNAME or ""
if session:match("^RDP") or (vim.env.SSH_CONNECTION or "") ~= "" then
  vim.g.snacks_animate = false
end

-- nvim-treesitter (main branch) compiles parsers locally and needs a C
-- compiler on PATH. On a machine with none (fresh Windows has no cl/gcc),
-- fall back to a zig wrapper from this repo (mise installs zig). The wrapper
-- strips the --target=x86_64-pc-windows-msvc that the tree-sitter CLI's
-- cc-rs passes, which zig cc cannot parse. CC is set here, inside Neovim's
-- own process, and never globally: a global CC would also hijack Rust/cargo
-- cc-rs builds that target MSVC.
if (vim.env.CC or "") == "" and vim.fn.executable("zig") == 1 then
  local has_compiler = false
  for _, exe in ipairs({ "cl", "gcc", "cc", "clang" }) do
    if vim.fn.executable(exe) == 1 then
      has_compiler = true
      break
    end
  end
  if not has_compiler then
    local wrapper = vim.fn.stdpath("config") .. "/bin/" .. (vim.fn.has("win32") == 1 and "zig-cc.cmd" or "zig-cc")
    if vim.fn.executable(wrapper) == 1 then
      vim.env.CC = wrapper
    end
  end
end
