# shellcheck shell=bash
# Use the global mise binary even in projects with a different PATH.
unset BW_SESSION
bw-unlock() (
    set +x
    unset BW_SESSION
    local cli="$HOME/.local/share/mise/installs/bitwarden/global/bw" key
    if [[ -n ${BITWARDENCLI_APPDATA_DIR:-} ]]; then
        echo 'Use the default CLI profile for bw-unlock.' >&2
        return 1
    fi
    /usr/bin/systemctl --user start bw-session.service || return
    key=$("$cli" unlock --raw) || return
    [[ -n $key ]] || return 1
    if ! printf %s "$key" | /usr/bin/secret-tool store \
        --collection=/org/freedesktop/secrets/collection/session \
        --label='Bitwarden CLI desktop session' application bw-bash-session; then
        "$cli" lock >/dev/null
        return 1
    fi
    echo 'Bitwarden CLI unlocked. Run bw-lock when finished.'
)

bw() (
    set +x
    local cli="$HOME/.local/share/mise/installs/bitwarden/global/bw"
    if [[ -n ${BITWARDENCLI_APPDATA_DIR:-} ]]; then
        exec "$cli" "$@"
    fi
    unset BW_SESSION
    case ${1:-} in
        lock|logout)
            /usr/bin/secret-tool clear application bw-bash-session || :
            exec "$cli" "$@" ;;
        login|unlock|--version|--help) exec "$cli" "$@" ;;
    esac
    BW_SESSION=$(/usr/bin/secret-tool lookup application bw-bash-session) || unset BW_SESSION
    if [[ -n ${BW_SESSION:-} ]]; then export BW_SESSION; fi
    exec "$cli" "$@"
)

bw-lock() {
    unset BW_SESSION
    bw lock
}
