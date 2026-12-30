# Command-line arguments.

VERSION="1.18.0"

_print_option() { printf '  %-22s %s\n' "$1" "$2"; }

show_help() {
    cat <<HELP
$(_t cli.help.about)

$(_t cli.label.usage) git-repo [OPTIONS] [REPO_NAME] [GITHUB_URL]

$(_t cli.label.arguments)
$(_print_option "[REPO_NAME]" "$(_t cli.help.repo_name)")
$(_print_option "[GITHUB_URL]" "$(_t cli.help.github_url)")

$(_t cli.label.options)
$(_print_option "-r, --remove <NAME>" "$(_t cli.help.remove)")
$(_print_option "-u, --update <NAME>" "$(_t cli.help.update)")
$(_print_option "-s, --status [<NAME>]" "$(_t cli.help.status)")
$(_print_option "-l, --list" "$(_t cli.help.list)")
$(_print_option "    --reinstall" "$(_t cli.help.reinstall)")
$(_print_option "-b, --branch <BRANCH>" "$(_t cli.help.branch)")
$(_print_option "    --no-build" "$(_t cli.help.no_build)")
$(_print_option "-h, --help" "$(_t cli.help.help)")
$(_print_option "-V, --version" "$(_t cli.help.version)")
HELP
}

_usage_error() {
    log_error "$1"
    exit 2
}

cli_main() {
    local mode="" name="" has_name=false url="" branch="" build=true positional=0 option
    while [ $# -gt 0 ]; do
        # "--option=value" is read as "--option value".
        case "$1" in
            --remove=* | --update=* | --status=* | --branch=*)
                option="$1"
                shift
                set -- "${option%%=*}" "${option#*=}" "$@"
                ;;
        esac
        option="$1"
        shift
        case "$option" in
            -r | --remove | -u | --update | -s | --status | -l | --list | --reinstall)
                [ -z "$mode" ] || _usage_error "$(_t cli.error.conflicting_options option "$option")"
                ;;
        esac
        case "$option" in
            -r | --remove | -u | --update | -b | --branch)
                case "${1--}" in -*) _usage_error "$(_t cli.error.missing_value option "$option")" ;; esac
                ;;
        esac
        case "$option" in
            -r | --remove) mode=remove name="$1"; shift ;;
            -u | --update) mode=update name="$1"; shift ;;
            -s | --status)
                mode=status
                case "${1--}" in -*) ;; *) name="$1" has_name=true; shift ;; esac
                ;;
            -l | --list) mode=list ;;
            --reinstall) mode=reinstall ;;
            -b | --branch) branch="$1"; shift ;;
            --no-build) build=false ;;
            -h | --help) show_help; exit 0 ;;
            -V | --version) echo "git-repo $VERSION"; exit 0 ;;
            -*) _usage_error "$(_t cli.error.unknown_option option "$option")" ;;
            *)
                positional=$((positional + 1))
                case "$mode:$positional" in
                    :1 | reinstall:1) name="$option" ;;
                    :2 | reinstall:2) url="$option" ;;
                    *) _usage_error "$(_t cli.error.unexpected_argument argument "$option")" ;;
                esac
                ;;
        esac
    done

    case "$mode" in
        remove) command_remove "$name" ;;
        update) command_update "$name" "$branch" "$build" ;;
        status) if "$has_name"; then command_status "$name"; else command_status; fi ;;
        list) command_list ;;
        *)
            if [ "$positional" -lt 2 ]; then
                log_error "$(_t cli.error.invalid_arguments)"
                return 1
            fi
            if [ "$mode" = reinstall ]; then
                command_reinstall "$name" "$url" "$branch" "$build"
            else
                command_setup "$name" "$url" "$branch" "$build"
            fi
            ;;
    esac
}
