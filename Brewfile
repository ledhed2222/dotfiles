# Shared Homebrew dependencies for this repo.
#
#   brew bundle --global          install everything missing
#   brew bundle check --global    report what's missing, install nothing
#
# make.sh symlinks this file to ~/.Brewfile, which is what `--global` reads,
# so both commands work from any directory once make.sh has run.
#
# Homebrew runs on Linux too, so this file is shared. The DSL is Ruby, so
# anything platform-specific is guarded with `if OS.mac?` / `if OS.linux?`:
# a guarded line is skipped entirely on the other platform, not attempted
# and failed. Casks install on Linux too, but only those that ship a Linux
# build; guard any cask that is macOS-only.

# terminal emulator. The PragmataPro font kitty.conf asks for is paid and
# per-person licensed -- see the README, it can't be installed from here.
# On Linux, install kitty from the distro or upstream instead.
cask "kitty" if OS.mac?

# keyboard remapping (Caps Lock as Esc/Ctrl), per config/karabiner
cask "karabiner-elements" if OS.mac?

# git. macOS ships an older Apple git; the formula keeps it current, and
# gitconfig's diff/merge tools shell out to nvim, declared below.
brew "git"
brew "gh"
brew "git-lfs"  # gitconfig declares the lfs filter with required = true
brew "jq"  # make.sh merges ~/.claude/settings.json with it

# search
brew "ripgrep"
brew "fzf"

# process viewer
brew "htop"

# editor
brew "neovim"
brew "tree-sitter-cli"
brew "universal-ctags"  # tagbar; macOS ships a BSD ctags it rejects

# language servers, shared by neovim's lsp config and Claude Code's *-lsp
# plugins in claude/settings.json -- one install serves both. Only the ones
# not tied to a mise language live here; ruby-lsp and basedpyright are in
# config/mise/config.toml, and the rest (gopls, elixir-ls) go in the repo that
# needs them, alongside its runtime.
# clangd ships with the Xcode Command Line Tools on macOS, but has to be
# installed on Linux.
brew "llvm" if OS.linux?  # clangd

# containers. On macOS the engine needs a Linux VM, which only the cask
# brings; the `docker` formula is just the CLI and has nothing to talk to.
# OrbStack ships docker, compose and kubectl in ~/.orbstack/bin, and its
# installer puts that on PATH from ~/.zprofile.
cask "orbstack" if OS.mac?

# node, python, ruby and npm CLIs, per config/mise/config.toml
brew "mise"

# tmux, plus the layout manager wt/mux drive
brew "tmux"
brew "tmuxinator"

# various ai helpers
brew "rtk"
brew "bun"  # runtime for claude-mem's local worker service
cask "anthropics/tap/ant"  # Claude Platform CLI

# Deliberately absent, because each ships its own updater and a formula would
# just install a second copy that competes with it:
#   claude code  -- native installer, self-updates ~/.local/share/claude/versions
#   oh my zsh    -- its own curl installer
#   tpm          -- tmux.conf clones it on first launch
