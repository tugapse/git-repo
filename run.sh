#!/usr/bin/env bash
# git-repo: installs, updates, compares and removes command-line tools distributed via Git.
# Bash counterpart of https://github.com/tugapse/git-repo-rs: same commands, same behaviour.
set -uo pipefail

# The folder of this file, also when it is started through symlinks.
script="${BASH_SOURCE[0]}"
while [ -L "$script" ]; do
    target="$(readlink "$script")"
    case "$target" in
        /*) script="$target" ;;
        *) script="$(dirname -- "$script")/$target" ;;
    esac
done
ROOT_DIR="$(cd -P -- "$(dirname -- "$script")" && pwd)"
unset script target

for module in i18n output paths git changelog scripts commands/list commands/remove commands/setup \
    commands/status commands/update cli; do
    # shellcheck source=/dev/null
    . "$ROOT_DIR/lib/$module.sh" || exit 1
done
unset module

cli_main "$@"
