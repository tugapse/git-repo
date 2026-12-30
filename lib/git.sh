# Thin layer over the git command. Shows no text of its own.

# git_read DIR ARGS...: runs git silently and prints its output.
git_read() {
    local dir="$1"
    shift
    GIT_TERMINAL_PROMPT=0 git -C "$dir" "$@" 2> /dev/null < /dev/null
}

# git_latest_tag DIR REVISION: the latest tag that the revision contains.
git_latest_tag() { git_read "$1" describe --tags --abbrev=0 "$2"; }

git_head() { git_read "$1" rev-parse HEAD; }

# git_clone URL DIR [BRANCH]
git_clone() {
    if [ -n "${3:-}" ]; then
        git clone --branch "$3" -- "$1" "$2"
    else
        git clone -- "$1" "$2"
    fi
}

# Succeeds when git would find anything to stash.
git_has_changes() {
    local changes
    changes="$(git_read "$1" status --porcelain)" || return 0
    [ -n "$changes" ]
}

# Prints the number of modified, staged and untracked files. Changes of permissions alone do not
# count: installing makes the project's scripts executable.
git_edited_files() {
    local changes
    changes="$(git_read "$1" -c core.fileMode=false status --porcelain)" || return 1
    count_lines "$changes"
}

git_stash_top() { git_read "$1" rev-parse --quiet --verify refs/stash; }

count_lines() {
    if [ -z "$1" ]; then echo 0; else printf '%s\n' "$1" | wc -l | tr -d ' '; fi
}
