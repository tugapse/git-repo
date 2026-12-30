# --status: what differs between the installed copies and their remotes.
#
# Fetches, but never touches the working tree nor the local branches.

# Commits listed per direction when showing every project.
SUMMARY_COMMITS=5

# command_status [NAME]: one project in full, or a summary of all of them.
command_status() {
    if [ $# -gt 0 ]; then
        require_installed "$1" || return 1
        _report "$1" true
        return 0
    fi
    local names name reports index=0 count
    names="$(all_projects)"
    if [ -z "$names" ]; then
        echo "$(_t commands.status.status.no_projects_found)"
        return 0
    fi
    # Fetching is mostly waiting for the network: all projects at once, printed in order.
    reports="$(mktemp -d)" || return 1
    while IFS= read -r name; do
        index=$((index + 1))
        _report "$name" false > "$reports/$index" &
    done <<< "$names"
    wait
    count=$index
    for ((index = 1; index <= count; index++)); do cat "$reports/$index"; done
    rm -rf -- "$reports"
}

# _report NAME FULL(true|false)
_report() {
    local name="$1" full="$2" dir branch upstream incoming outgoing files edited local_tag remote_tag fetched=true
    dir="$(project_dir "$name")"
    git_read "$dir" fetch --quiet || fetched=false
    branch="$(git_read "$dir" rev-parse --abbrev-ref HEAD)"

    if upstream="$(git_read "$dir" rev-parse --abbrev-ref '@{upstream}')"; then
        echo "$name ($branch <- $upstream)"
    else
        upstream=""
        echo "$name ($branch)"
    fi
    "$fetched" || echo "  $(_t commands.status.warn.fetch_failed)"

    if [ -z "$upstream" ]; then
        echo "  $(_t commands.status.warn.no_upstream)"
    else
        incoming="$(git_read "$dir" log --no-color --format='%h %s' 'HEAD..@{upstream}')"
        outgoing="$(git_read "$dir" log --no-color --format='%h %s' '@{upstream}..HEAD')"
        if [ -z "$incoming$outgoing" ]; then
            # Without a fetch this is only what was known before.
            "$fetched" && echo "  $(_t commands.status.status.up_to_date)"
        fi
        if local_tag="$(git_latest_tag "$dir" HEAD)" && remote_tag="$(git_latest_tag "$dir" '@{upstream}')" \
            && [ "$local_tag" != "$remote_tag" ]; then
            echo "  $(_t commands.status.label.version local "$local_tag" remote "$remote_tag")"
        fi
        _print_commits commands.status.label.to_pull '<' "$incoming" "$full"
        _print_commits commands.status.label.to_push '>' "$outgoing" "$full"
        files="$(git_read "$dir" diff --no-color --stat 'HEAD...@{upstream}')"
        if "$full" && [ -n "$files" ]; then
            echo "  $(_t commands.status.label.incoming_files)"
            printf '%s\n' "$files" | sed 's/^ */    /'
        fi
        if "$full" && [ -n "$incoming" ]; then _print_changelog "$dir"; fi
    fi

    if ! edited="$(git_edited_files "$dir")"; then
        echo "  $(_t commands.status.warn.local_changes_unknown)"
    elif [ "$edited" -gt 0 ]; then
        echo "  $(_t commands.status.status.local_changes count "$edited")"
    fi
    if build_is_outdated "$name"; then echo "  $(_t commands.status.warn.build_outdated)"; fi
}

_print_changelog() {
    local changelog
    changelog="$(new_changelog "$1")"
    if [ -z "$changelog" ]; then
        echo "  $(_t commands.status.status.no_changelog_entries)"
        return 0
    fi
    echo "  $(_t commands.status.label.changelog)"
    printf '%s\n' "$changelog" | sed -e 's/^/    /' -e 's/ *$//'
}

# _print_commits LABEL_KEY MARKER COMMITS FULL(true|false)
_print_commits() {
    [ -n "$3" ] || return 0
    local count commit shown=0
    count="$(count_lines "$3")"
    echo "  $(_t "$1" count "$count")"
    while IFS= read -r commit; do
        if ! "$4" && [ "$shown" -eq "$SUMMARY_COMMITS" ]; then
            echo "    $(_t commands.status.status.more_commits count "$((count - shown))")"
            return 0
        fi
        printf '    %s %s\n' "$2" "$commit"
        shown=$((shown + 1))
    done <<< "$3"
}
