# Where the projects and their executables live.

TOOLS_BASE_DIR="${TOOLS_BASE_DIR:-$HOME/.local/share/tools}"
TOOLS_BIN_DIR="${TOOLS_BIN_DIR:-$HOME/.local/bin}"

is_plain_name() {
    case "$1" in
        "" | . | .. | */* | *\\* | *:*) return 1 ;;
        *[![:space:]]*) return 0 ;;
        *) return 1 ;;
    esac
}

# Fails unless the name is a plain folder name, so that no path outside the base directory (nor
# the base directory itself) can be updated or deleted.
require_name() {
    is_plain_name "$1" && return 0
    log_error "$(_t paths.error.invalid_name name "$1")"
    return 1
}

# A project that must already be installed as a Git repository.
require_installed() {
    require_name "$1" || return 1
    if [ ! -e "$(project_dir "$1")" ]; then
        log_error "$(_t paths.error.project_dir_missing)"
        return 1
    fi
    if [ ! -e "$(project_dir "$1")/.git" ]; then
        log_error "$(_t paths.error.not_git_repository)"
        return 1
    fi
}

project_dir() { printf '%s' "$TOOLS_BASE_DIR/$1"; }
project_executable() { printf '%s' "$TOOLS_BIN_DIR/$1"; }

# The names of the installed projects, one per line.
all_projects() {
    local dir name
    for dir in "$TOOLS_BASE_DIR"/.[!.]*/ "$TOOLS_BASE_DIR"/*/; do
        [ -e "$dir.git" ] || continue
        name="$(basename -- "$dir")"
        is_plain_name "$name" && echo "$name"
    done
}
