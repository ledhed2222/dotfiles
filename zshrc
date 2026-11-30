# MacOS-specific stuff
if [[ $(uname) == "Darwin" ]]; then
  # Docker Desktop
  if [[ -d "$HOME/.docker/bin" ]]; then
    export PATH="$HOME/.docker/bin:$PATH"
  fi
fi

# Homebrew, wherever this platform keeps it: /opt/homebrew on Apple silicon,
# /usr/local on an Intel mac, /home/linuxbrew on Linux. Its shellenv is what
# exports HOMEBREW_PREFIX, which everything below keys on rather than repeating
# those prefixes -- and picking the prefix by probing for the binary replaces a
# `sysctl | grep` pair that ran at every single shell start.
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  if [[ -x $_brew ]]; then
    eval "$($_brew shellenv)"
    break
  fi
done
unset _brew

# fzf, installed from the Brewfile. This was three near-identical blocks, one
# per platform; the Linux copy pointed at ~/.fzf, which nothing installs any
# more, so its unguarded `source` failed on every Linux shell start. Guarding on
# the directory keeps the source itself unguarded, so a genuinely broken install
# still says so instead of failing silently.
if [[ -d $HOMEBREW_PREFIX/opt/fzf ]]; then
  export FZF_HOME="$HOMEBREW_PREFIX/opt/fzf"
  if [[ ! "$PATH" == *"$FZF_HOME/bin"* ]]; then
    export PATH="${PATH:+${PATH}:}$FZF_HOME/bin"
  fi
  [[ $- == *i* ]] && source "$FZF_HOME/shell/completion.zsh" 2> /dev/null
  source "$FZF_HOME/shell/key-bindings.zsh"
fi

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="agnoster"
# Hide user and host in prompt for local machine
DEFAULT_USER="$(whoami)"

# tmux configs
export ZSH_TMUX_AUTOSTART=true
export ZSH_TMUX_AUTOCONNECT=${ZSH_TMUX_AUTOCONNECT:-true}
export ZSH_TMUX_UNICODE=true
export ZSH_TMUX_CONFIG=~/.config/tmux/tmux.conf

plugins=(git tmux vi-mode)
# Default 0.4s Esc wait makes vi-mode feel laggy.
KEYTIMEOUT=1

source $ZSH/oh-my-zsh.sh

# The omz tmux plugin aliases `tmux` to `_zsh_tmux_plugin_run`, but Claude Code's
# shell snapshot captures aliases without the referenced function, breaking `tmux`.
# Unaliasing here lets `tmux` resolve to the real binary while keeping autostart.
unalias tmux 2>/dev/null || true

# Preferred editor
export EDITOR="nvim"

# Aliases
alias rm="rm -i"
alias grep="grep -E --color=auto"
# `clear` only erases the visible screen: no terminfo entry on this machine
# defines E3 (not screen-256color, not even kitty's own), so clear/tput never
# emit the scrollback reset. CSI 3J is that reset, and tmux implements it by
# clearing the pane's history -- so this wipes the scrollback, not just the view.
alias clear='printf "\033[H\033[2J\033[3J"'
alias mux="tmuxinator"

# Bare `claude` resumes this directory's most recent conversation. `--continue`
# exits 1 when there's no history to resume, so fall back to a fresh session.
# `--new` forces a fresh one; claude has no such flag of its own, so it is
# stripped rather than passed on. Any other args (-p, --resume, a prompt) pass
# straight through.
function claude {
  if (( ${@[(I)--new]} )); then
    command claude "${@:#--new}"
  elif (( $# == 0 )); then
    command claude --continue || command claude
  else
    command claude "$@"
  fi
}

# Common locations
export DEVHOME="$HOME/Dev"
export WORKHOME="$HOME/Documents/Work"
export XDG_CONFIG_HOME="$HOME/.config"

# Everything in the repo's zsh/ dir. Resolved relative to this file's real
# location (%x survives being read as ~/.zshrc; :A resolves the symlink), so it
# works straight out of the repo without make.sh having run. (N) skips the loop
# entirely when nothing matches.
for _zshrc_part in "${${(%):-%x}:A:h}"/zsh/*.zsh(N); do
  source "$_zshrc_part"
done
unset _zshrc_part

# Go setup
export GOPATH="$DEVHOME/go"
export PATH="$PATH:$GOPATH/bin"

# Elixir setup
export ERL_AFLAGS="-kernel shell_history enabled"

# node, python, ruby and npm CLIs, per config/mise/config.toml, plus whatever
# the current repo's mise.toml / mise.local.toml adds
if (command -v mise > /dev/null); then
  eval "$(mise activate zsh)"
fi

# Finally - allow a place per machine to override anything here in case some
# path is super specific on another machine
if [[ -a $HOME/.zshrc_local_overrides ]]; then
  source $HOME/.zshrc_local_overrides
fi

# Ensure shell starts with clean exit status
true
