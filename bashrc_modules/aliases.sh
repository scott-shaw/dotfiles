# ==============================================================================
# Basic Aliases
# ==============================================================================

# Clipboard
alias xsc='xclip -selection clipboard'
alias xsp='xclip -selection clipboard -o'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'

# Display
alias ls='lsd'
alias cat="batcat --paging=never"
alias icat='kitten icat --align left'

# Development
alias mux=tmuxinator
pyenv() {
    # Default name to '.venv' if no argument is provided
    local VENV_NAME=${1:-.venv}

    # Create the virtual environment
    if python3.10 -m venv "$VENV_NAME"; then
        echo "Successfully created virtual environment: $VENV_NAME"
        # Activate the environment
        source "$VENV_NAME/bin/activate"
    else
        echo "Error: Failed to create virtual environment."
        return 1
    fi
}

# Process management
kall() { kill -9 "$(ps aux | grep -Ei 'python|ros' | grep -Ei -v 'nvim|mason' | awk '{print $2}')"; }
kpat() {
    local pattern
    pattern=$(IFS='|'; echo "$*")
    kill -9 "$(ps aux | grep -Ei "$pattern" | grep -Ei -v 'nvim|mason' | awk '{print $2}')"
}

# Network
alias myip='curl -s ifconfig.me && echo'
localip() { ip route get 1 | awk "{print \$7}" | head -1; }

# Quick utilities
mkcd() { mkdir -p "$1" && cd "$1" || exit; }

# Help
alias-help() {
    cat <<'EOF'
Basic aliases (no prefix):

  Clipboard
    xsc               Copy stdin to clipboard
    xsp               Paste from clipboard

  Navigation
    ..                cd ..
    ...               cd ../..

  Display
    ls                lsd
    cat               batcat
    icat              Display image in terminal using kitty's icat

  Development
    mux               tmuxinator
    pyenv             Create python venv (default: .venv if no arg provided)

  Process
    kall              Kill all Python and ROS processes
    kpat              Kill processes matching args (e.g., `kpat python ros`)

  Network
    myip              Show external IP
    localip           Show local IP

  Utilities
    mkcd DIR          mkdir + cd
EOF
}
