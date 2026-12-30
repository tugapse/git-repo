# Interface texts in the user's language.
#
# The texts live in assets/locales/<lang>/<namespace>.lang. The language is the first of:
# GIT_REPO_LOCALE, the system language (LANGUAGE, LC_ALL, LC_MESSAGES, LANG), en-EN.
# A key missing in that language is shown in en-EN.

LOCALES_DIR="$ROOT_DIR/assets/locales"
DEFAULT_LOCALE="en-EN"

_lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# The available locale for a system tag ("pt_PT.UTF-8" -> "pt-PT"); fails when there is none.
_match_locale() {
    local tag dir name same=""
    tag="${1%%[.@]*}"
    tag="$(_lower "${tag//_/-}")"
    case "$tag" in "" | c | posix) return 1 ;; esac
    for dir in "$LOCALES_DIR"/*/; do
        name="$(basename -- "$dir")"
        if [ "$(_lower "$name")" = "$tag" ]; then
            echo "$name"
            return 0
        fi
        if [ "$(_lower "${name%%-*}")" = "${tag%%-*}" ] && [ -z "$same" ]; then same="$name"; fi
    done
    [ -n "$same" ] && echo "$same"
}

_preferred_locale() {
    local tag tags
    IFS=: read -r -a tags <<< "${GIT_REPO_LOCALE:-}:${LANGUAGE:-}:${LC_ALL:-}:${LC_MESSAGES:-}:${LANG:-}:$DEFAULT_LOCALE"
    for tag in "${tags[@]}"; do
        _match_locale "$tag" && return 0
    done
    echo "$DEFAULT_LOCALE"
}

LOCALE="$(_preferred_locale)"

# _read_text FILE KEY: the value below "@[KEY]", until the next key.
_read_text() {
    [ -f "$1" ] || return 1
    local line text="" found=1
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            "@[$2]") found=0 ;;
            "@["*"]") [ "$found" = 0 ] && break ;;
            "//"*) ;;
            *) [ "$found" = 0 ] && text="$text$line"$'\n' ;;
        esac
    done < "$1"
    [ "$found" = 0 ] || return 1
    while [ "${text%$'\n'}" != "$text" ]; do text="${text%$'\n'}"; done
    printf '%s' "$text"
}

# _t NAMESPACE.GROUP.NAME [PLACEHOLDER VALUE]...: a text with its {placeholders} filled.
_t() {
    local name="${1##*.}" path="${1%.*}" text
    local file="${path%.*}"
    file="${file//.//}.lang"
    local key="${path##*.}.$name"
    text="$(_read_text "$LOCALES_DIR/$LOCALE/$file" "$key" \
        || _read_text "$LOCALES_DIR/$DEFAULT_LOCALE/$file" "$key" || printf '%s' "$1")"
    shift
    while [ $# -ge 2 ]; do
        case "$text" in *"{$1}"*) text="${text%%"{$1}"*}$2${text#*"{$1}"}" ;; esac
        shift 2
    done
    printf '%s' "$text"
}
