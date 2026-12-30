# Finds what is new in a project's Markdown changelog.

# new_changelog DIR: the release sections of the remote changelog whose version is not in the
# local one. Without a local changelog to compare with, only the latest release.
new_changelog() {
    local file local_text has_local=1
    file="$(git_read "$1" ls-tree --name-only '@{upstream}' \
        | grep -iE '^(change[-_]?log|changes|history)(\.md)?$' | head -n 1)"
    [ -n "$file" ] || return 0
    local_text="$(git_read "$1" show "HEAD:$file")" || has_local=0
    {
        printf '%s\n' "$local_text"
        printf '\001\n'
        git_read "$1" show "@{upstream}:$file"
    } | awk -v has_local="$has_local" "$_NEW_SECTIONS"
}

# Input: the local changelog, a line with \001, the remote changelog. A release is a heading with
# a version number, up to the next heading of its level or above. The first such heading sets the
# level of all, so "### Needs Node 20.1" is not a release.
# shellcheck disable=SC2016
_NEW_SECTIONS='
function version_in(heading) {
    if (!match(heading, /(^|[^0-9A-Za-z.+-])[vV]?[0-9]+\.[0-9][0-9A-Za-z.+-]*/)) return ""
    heading = substr(heading, RSTART, RLENGTH)
    sub(/^[^0-9]+/, "", heading)
    sub(/\.+$/, "", heading)
    return heading
}
{ sub(/[ \t\r]+$/, "") }
$0 == "\001" { remote = 1; release_level = 0; inside = 0; fenced = 0; next }
/^[ \t]*```/ { fenced = !fenced }
!fenced && /^#+ / {
    match($0, /^#+/)
    level = RLENGTH
    version = version_in($0)
    if (version != "" && (!release_level || level == release_level)) {
        release_level = level
        if (!remote) known[version] = 1
        inside = remote && !(version in known) && (has_local || !shown)
        shown = shown || inside
    } else if (release_level && level <= release_level) {
        inside = 0
    }
}
inside { print }
'
