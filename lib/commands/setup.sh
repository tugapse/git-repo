# Default mode and --reinstall: clone, build and create the executable.

# command_setup NAME URL BRANCH BUILD(true|false)
command_setup() {
    local dir error
    require_name "$1" || return 1
    for dir in "$TOOLS_BASE_DIR" "$TOOLS_BIN_DIR"; do
        if ! error="$(mkdir -p -- "$dir" 2>&1)"; then
            log_error "$(_t commands.setup.error.dir_creation_failed path "$dir" error "$error")"
            return 1
        fi
    done
    dir="$(project_dir "$1")"
    if [ -e "$dir" ]; then
        log_warn "$(_t commands.setup.warn.repo_already_exists)"
    else
        log_info "$(_t commands.setup.status.cloning_repo url "$2")"
        if ! git_clone "$2" "$dir" "$3"; then
            log_error "$(_t commands.setup.error.clone_failed)"
            return 1
        fi
    fi
    if "$4"; then build_project "$1" || return 1; fi
    create_wrapper "$1" || return 1
    log_info "$(_t commands.setup.status.setup_completed)"
}

command_reinstall() {
    require_name "$1" || return 1
    log_info "$(_t commands.setup.status.reinstalling name "$1")"
    confirm "$(_t commands.setup.question.reinstall_proceed)" || return 0
    delete_project "$1" || return 1
    command_setup "$@"
}
