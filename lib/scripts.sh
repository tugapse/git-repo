# The project's own scripts: build.sh and run.sh.

# Holds the commit of the last successful build; inside .git, so it never counts as a change.
_build_record() { printf '%s' "$(project_dir "$1")/.git/git-repo-build"; }

_built_commit() { cat "$(_build_record "$1")" 2> /dev/null; }

# Succeeds when the last recorded build is of another commit. Fails when no build was recorded.
build_is_outdated() {
    local built
    [ -e "$(project_dir "$1")/build.sh" ] || return 1
    built="$(_built_commit "$1")" || return 1
    [ "$built" != "$(git_head "$(project_dir "$1")")" ]
}

# Runs the build script, if the project has one.
build_project() {
    local dir commit
    dir="$(project_dir "$1")"
    [ -e "$dir/build.sh" ] || return 0
    log_info "$(_t scripts.status.building script build.sh)"
    if ! chmod 755 "$dir/build.sh" || ! (cd "$dir" && ./build.sh); then
        log_error "$(_t scripts.error.build_script_failed)"
        return 1
    fi
    if commit="$(git_head "$dir")"; then
        printf '%s' "$commit" > "$(_build_record "$1")" || return 1
    fi
}

# Builds unless the current commit is already the one last built.
build_if_needed() {
    local built
    built="$(_built_commit "$1")"
    if [ -n "$built" ] && [ "$built" = "$(git_head "$(project_dir "$1")")" ]; then return 0; fi
    build_project "$1"
}

# Creates the executable that calls the project's run script.
create_wrapper() {
    local script target
    script="$(project_dir "$1")/run.sh"
    target="$(project_executable "$1")"
    if [ ! -e "$script" ]; then
        log_warn "$(_t scripts.warn.no_run_script script run.sh)"
        return 0
    fi
    log_info "$(_t scripts.status.linking script run.sh)"
    # Older versions installed a symlink to run.sh: writing through it would overwrite run.sh.
    chmod 755 "$script" && rm -f -- "$target" \
        && printf '#!/bin/bash\n"%s" "$@"\n' "$script" > "$target" && chmod 755 "$target"
}
