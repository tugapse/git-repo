#!/usr/bin/env bash
# Runs git-repo against temporary Git repositories. Usage: tests/cli.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf -- "$SANDBOX"' EXIT
export HOME="$SANDBOX" GIT_CONFIG_NOSYSTEM=1 GIT_REPO_LOCALE=en-EN
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.com
failures=0

check() { # DESCRIPTION COMMAND...
    local description="$1"
    shift
    if "$@"; then echo "ok   $description"; else echo "FAIL $description"; failures=$((failures + 1)); fi
}
refute() { ! "$@"; }
run() { OUTPUT="$("$ROOT/run.sh" "$@" 2>&1)"; }
answer() { local text="$1"; shift; OUTPUT="$(echo "$text" | "$ROOT/run.sh" "$@" 2>&1)"; }
shows() { case "$OUTPUT" in *"$1"*) return 0 ;; *) return 1 ;; esac }
builds() { [ "$(wc -l < "$TOOL/builds")" -eq "$1" ]; }
no_stash() { [ -z "$(git -C "$TOOL" stash list)" ]; }
commit() { echo "$1" > "$REMOTE/$1"; git -C "$REMOTE" add -A; git -C "$REMOTE" commit -qm "$1"; }

# A new remote, already installed as "tool"; its build script counts its runs in "builds".
fresh() {
    DIR="$SANDBOX/$1" REMOTE="$SANDBOX/$1/remote" TOOL="$SANDBOX/$1/tools/tool"
    export TOOLS_BASE_DIR="$DIR/tools" TOOLS_BIN_DIR="$DIR/bin"
    mkdir -p "$REMOTE"
    git -C "$REMOTE" init -qb master
    printf '#!/bin/sh\necho run >> builds\n' > "$REMOTE/build.sh"
    printf '#!/bin/sh\necho "tool $1"\n' > "$REMOTE/run.sh"
    echo builds > "$REMOTE/.gitignore"
    commit first
    run tool "$REMOTE"
}

fresh install
check "installs a working command" [ "$("$DIR/bin/tool" hello)" = "tool hello" ]
check "builds once" builds 1
ln -sf "$TOOL/run.sh" "$DIR/bin/tool"
run tool unused
check "replaces a symlink without overwriting run.sh" grep -q 'echo "tool' "$TOOL/run.sh"
ln -s "$ROOT/run.sh" "$DIR/linked"
check "runs through a symlink" [ "$("$DIR/linked" --version)" = "$("$ROOT/run.sh" --version)" ]

fresh rebuild
run -u tool
check "update without changes does not build" builds 1
commit second
run -u tool --no-build
check "--no-build does not build" builds 1
run -s tool
check "status reports the outdated build" shows "build is older"
run --update=tool
check "update builds changed code" builds 2

fresh branch
git -C "$REMOTE" switch -qc next
commit on-next
run -u tool -b next
check "update switches branch" [ -e "$TOOL/on-next" ]
check "update fails on a missing branch" refute run -u tool -b missing

fresh changes
echo mine > "$TOOL/staged"
git -C "$TOOL" add staged
echo mine > "$TOOL/untracked"
commit second
run -u tool
check "update keeps staged and untracked files" [ -e "$TOOL/staged" -a -e "$TOOL/untracked" -a -e "$TOOL/second" ]
check "update leaves no stash" no_stash

fresh failed-pull
echo mine > "$TOOL/first"
mv "$REMOTE" "$DIR/moved"
check "update fails without a remote" refute run -u tool
check "a failed pull restores local changes" grep -q mine "$TOOL/first"
check "a failed pull leaves no stash" no_stash
run -s
check "status reports an unreachable remote" shows "Could not reach the remote"
check "status does not claim to be up to date" refute shows "Up to date"

fresh conflict
echo mine > "$TOOL/first"
echo theirs > "$REMOTE/first"
commit second
check "update fails on a conflict" refute run -u tool
check "a conflict is explained" shows "still in the stash"
check "a conflict keeps the stash" refute no_stash
check "a conflict skips the build" builds 1

fresh remove
mkdir "$DIR/precious"
touch "$DIR/bin/other"
for name in "" . .. ../precious "$DIR/precious" other; do
    check "remove refuses '$name'" refute answer yes -r "$name"
done
check "nothing else was deleted" [ -e "$DIR/precious" -a -e "$DIR/bin/other" -a -e "$TOOL" ]
answer no -r tool
check "remove can be cancelled" [ -e "$TOOL" ]
answer yes tool "$REMOTE" --reinstall
check "reinstall builds from scratch" builds 1
answer yes -r tool
check "remove deletes project and command" [ ! -e "$TOOL" -a ! -e "$DIR/bin/tool" ]

fresh status
run -s
check "status shows an up-to-date project" shows "Up to date."
git -C "$TOOL" commit -q --allow-empty -m "local commit"
touch "$TOOL/dirty"
for n in 1 2 3 4 5 6 7; do commit "remote-$n"; done
head="$(git -C "$TOOL" rev-parse HEAD)"
run -s
for text in "Commits to pull: 7" "... and 2 more" "Commits to push: 1" "local commit" "local changes: 1"; do
    check "status summary shows '$text'" shows "$text"
done
run -s tool
check "status of one project lists 5 commits too" shows "... and 2 more"
check "status changes nothing" [ "$(git -C "$TOOL" rev-parse HEAD)" = "$head" ]

fresh changelog
printf '# Changelog\n\n## [1.0.0]\n- old entry\n' > "$REMOTE/CHANGELOG.md"
commit one
git -C "$REMOTE" tag v1.0.0
run -u tool
printf '# Changelog\n\n## [Unreleased]\n- soon\n\n## [v1.2.0] - 2026-12-30\n### Needs Node 20.1\n- newest\n\n## [1.1.0]\n```\n# 9.9 comment\n```\n\n## [1.0.0]\n- old entry\n\n## Links\nend\n' > "$REMOTE/CHANGELOG.md"
commit two
git -C "$REMOTE" tag v1.2.0
run -s
check "status shows the versions" shows "Version: v1.0.0 -> v1.2.0"
check "status summary leaves the changelog out" refute shows "newest"
run -s tool
for text in "## [v1.2.0]" "### Needs Node 20.1" "newest" "## [1.1.0]" "# 9.9 comment"; do
    check "status shows '$text' of the changelog" shows "$text"
done
check "the changelog replaces the commits" refute shows "< "
for text in "soon" "old entry" "Links"; do
    check "status leaves '$text' of the changelog out" refute shows "$text"
done
run -u tool
commit unlisted
run -s tool
check "status lists the commits without new versions" shows "unlisted"
check "status shows no empty changelog" refute shows "Changelog"

for args in "--unknown" "-u" "-l -s" "-u -b"; do
    # shellcheck disable=SC2086
    check "rejects '$args'" refute run $args
done
check "fails without arguments" refute run
GIT_REPO_LOCALE=pt_PT.UTF-8 run -l
check "shows Portuguese" shows "Projetos geridos:"

# Every text the code looks up must exist in every catalog.
for key in $(grep -rhoE '\b(cli|paths|scripts|commands\.[a-z]+)\.(help|label|status|warn|error|question)\.[a-z_]+' "$ROOT/lib" | sort -u); do
    name="${key##*.}" path="${key%.*}"
    file="${path%.*}"
    for lang in "$ROOT"/assets/locales/*/; do
        grep -qF "@[${path##*.}.$name]" "$lang${file//.//}.lang" || check "$(basename "$lang") has $key" false
    done
done

echo
[ "$failures" -eq 0 ] && echo "All tests passed." || { echo "Failed: $failures"; exit 1; }
