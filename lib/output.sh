# Messages to the terminal and questions to the user.

log_info() { echo "[INFO] $1"; }
log_warn() { echo "[WARN] $1" >&2; }
log_error() { echo "[ERROR] $1" >&2; }

# Succeeds only when the user types "yes".
confirm() {
    local answer=""
    printf '%s ' "$1"
    read -r answer
    case "$answer" in [Yy][Ee][Ss]) return 0 ;; *) return 1 ;; esac
}
