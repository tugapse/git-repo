# --list: the installed projects.

command_list() {
    local line="-----------------------------------------" names
    names="$(all_projects)"
    printf '%s\n%s\n%s\n' "$line" "$(_t commands.list.label.managed_projects)" "$line"
    if [ -z "$names" ]; then
        echo "$(_t commands.list.status.no_projects_found)"
        return 0
    fi
    printf '%s\n' "$names" | sed 's/^/ - /'
    printf '%s\n%s\n' "$line" "$(_t commands.list.status.total_projects_found count "$(count_lines "$names")")"
}
