#!/usr/bin/env bash
# ==============================================================================
# Shell Configuration
# ==============================================================================
# Entry point that loads all modules
#
# Usage: Add to ~/.bashrc:
#   source /path/to/bdai/projects/_experimental/sh/bashrc.sh
#
# Modules (tab-complete by prefix):
#   gpu-*       GPU/CUDA management
#   git-*       Git helpers
#   sys-*       System info & monitoring
#   vid-*       Video/media processing
#   (none)      Basic aliases
# ==============================================================================

# Get the directory where this script lives
SHELL_DIR="${BASH_SOURCE[0]%/*}"
MODULES_DIR="$SHELL_DIR/bashrc_modules"

# Source a module if it exists
_load_module() {
    local module="$MODULES_DIR/$1"
    [[ -f "$module" ]] && source "$module"
}

# Load all modules
_load_module "aliases.sh"
_load_module "git.sh"
_load_module "media.sh"
_load_module "system.sh"

# NEW BASH HISTORY
HISTSIZE=9000
HISTFILESIZE=$HISTSIZE
HISTCONTROL=ignorespace:ignoredups
_bash_history_sync() {
    builtin history -a
    HISTFILESIZE=$HISTSIZE
}
history() {
    _bash_history_sync
    builtin history "$@"
}
PROMPT_COMMAND=_bash_history_sync
 
if [[ "$-" =~ "i" ]] # Don't do this on non-interactive shells
then
    # Add MATLAB-style up-arrow, so if you type "ca[UP ARROW]" you'll get
    # completions for only things that start with "ca" like "cat abc.txt"
    bind '"\e[A":history-search-backward'
    bind '"\e[B":history-search-forward'
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
	xterm-color | *-256color | xterm-kitty) color_prompt=yes ;;
esac


export EDITOR=nvim
export GIT_EDITOR=nvim
~/pfetch.sh
