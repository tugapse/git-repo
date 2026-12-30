# --remove: deletes a project and its executable.

command_remove() {
    require_name "$1" || return 1
    if [ ! -e "$(project_dir "$1")" ]; then
        log_error "$(_t commands.remove.error.not_installed name "$1")"
        return 1
    fi
    echo "$(_t commands.remove.warn.permanent_deletion path "$(project_dir "$1")")"
    if ! confirm "$(_t commands.remove.question.are_you_sure)"; then
        log_info "$(_t commands.remove.status.removal_cancelled)"
        return 0
    fi
    delete_project "$1" || return 1
    log_info "$(_t commands.remove.status.removal_completed)"
}

# Deletes the files without asking.
delete_project() {
    local error
    require_name "$1" || return 1
    log_info "$(_t commands.remove.status.cleanup_starting name "$1")"
    if ! error="$(rm -rf -- "$(project_dir "$1")" 2>&1)"; then
        log_error "$(_t commands.remove.error.remove_dir_failed error "$error")"
        return 1
    fi
    rm -f -- "$(project_executable "$1")"
}
