# ==============================================================================
# System Information
# ==============================================================================

fix_x11() {
    eval "$(tmux showenv -s | grep DISPLAY)"
	export XAUTHORITY=$HOME/.Xauthority
    echo "Display set to $DISPLAY"
    echo "Xauth set to $XAUTHORITY"
}

# System info
sys-info() {
    echo "=== SYSTEM INFO ==="
    echo ""

    # OS
    echo "OS:"
    if [ -f /etc/os-release ]; then
        source /etc/os-release
        echo "  $PRETTY_NAME"
    fi
    echo "  Kernel: $(uname -r)"
    echo "  Host: $(hostname)"
    echo ""

    # Hardware
    echo "Hardware:"
    echo "  CPU: $(lscpu 2>/dev/null | grep 'Model name' | cut -d':' -f2- | xargs || echo 'Unknown')"
    echo "  Cores: $(nproc 2>/dev/null || echo 'Unknown')"
    if command -v free &>/dev/null; then
        local mem=$(free -h | awk '/^Mem:/ {print $3 "/" $2}')
        echo "  Memory: $mem"
    fi
    echo ""

    # Storage
    echo "Storage:"
    df -h | grep -E '^(/dev/|tmpfs)' | awk '{print "  " $6 ": " $3 "/" $2 " (" $5 ")"}' | head -5
    echo ""

    # Network
    echo "Network:"
    echo "  External: $(curl -s --max-time 3 ifconfig.me 2>/dev/null || echo 'N/A')"
    local internal=$(ip route get 1.1.1.1 2>/dev/null | awk '{print $7}' | head -1)
    [ -n "$internal" ] && echo "  Internal: $internal"
    echo ""

    # Dev environment
    echo "Development:"
    [ -n "$VIRTUAL_ENV" ] && echo "  venv: $(basename $VIRTUAL_ENV)"
    command -v python3 &>/dev/null && echo "  Python: $(python3 --version 2>&1 | cut -d' ' -f2)"
    command -v node &>/dev/null && echo "  Node: $(node --version)"
    command -v git &>/dev/null && echo "  Git: $(git --version | cut -d' ' -f3)"
    echo ""

    # GPU (if available)
    if command -v nvidia-smi &>/dev/null; then
        echo "GPU:"
        nvidia-smi --query-gpu=name,memory.used,memory.total --format=csv,noheader |
            awk -F', ' '{print "  " $1 ": " $2 "/" $3}'
    fi
}

# Find large files
sys-large-files() {
    local size="${1:-100M}"
    local path="${2:-.}"
    echo "Files larger than $size in $path:"
    find "$path" -type f -size +$size -exec ls -lh {} \; 2>/dev/null |
        sort -k5 -hr | head -20 | awk '{print $5 "\t" $NF}'
}

# Resource monitoring
sys-monitor() {
    local interval=${1:-1}
    echo "Monitoring resources (interval: ${interval}s, Ctrl+C to stop)..."
    watch -n "$interval" "
    echo '=== CPU & Memory ==='
    top -bn1 | head -5
    echo ''
    echo '=== GPU ==='
    nvidia-smi --query-gpu=utilization.gpu,utilization.memory,memory.used,memory.total --format=csv,noheader 2>/dev/null || echo 'No GPU'
    echo ''
    echo '=== Disk I/O ==='
    iostat -x 1 1 2>/dev/null | tail -n +4 || echo 'iostat not available'
    "
}

# Weather
sys-weather() {
    local city="${1:-Cambridge+MA}"
    curl -s "wttr.in/$city?format=4" || echo "Unable to fetch weather"
}
