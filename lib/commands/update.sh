# --update: pulls the latest changes and rebuilds when the code changed.

# command_update NAME BRANCH BUILD(true|false)
command_update() {
    local dir before stashed=false pulled=true
    require_installed "$1" || return 1
    dir="$(project_dir "$1")"

    log_info "$(_t commands.update.status.checking_for_changes)"
    if git_has_changes "$dir"; then
        log_info "$(_t commands.update.status.stashing_changes)"
        before="$(git_stash_top "$dir")"
        if ! git -C "$dir" stash push --include-untracked -m "git-repo update"; then
            log_error "$(_t commands.update.error.stash_failed)"
            return 1
        fi
        # git also succeeds with nothing to save, and popping then would restore an older stash.
        [ "$(git_stash_top "$dir")" != "$before" ] && stashed=true
    fi

    _pull "$dir" "$2" || pulled=false
    # Restored even when the pull failed, so that local changes never stay hidden in the stash.
    if "$stashed" && ! _restore_changes "$dir"; then
        "$pulled" && log_error "$(_t commands.update.error.stash_pop_failed)"
        return 1
    fi
    "$pulled" || return 1

    if "$3"; then build_if_needed "$1" || return 1; fi
    log_info "$(_t commands.update.status.update_completed)"
}

_restore_changes() {
    log_info "$(_t commands.update.status.popping_stashed_changes)"
    git -C "$1" stash pop && return 0
    log_warn "$(_t commands.update.warn.changes_kept_in_stash)"
    return 1
}

_pull() {
    if [ -n "$2" ]; then
        log_info "$(_t commands.update.status.switching_branch branch "$2")"
        if ! git -C "$1" fetch || ! git -C "$1" switch "$2"; then
            log_error "$(_t commands.update.error.switch_failed branch "$2")"
            return 1
        fi
    fi
    log_info "$(_t commands.update.status.pulling_changes)"
    git -C "$1" pull && return 0
    log_error "$(_t commands.update.error.git_pull_failed)"
    return 1
}
