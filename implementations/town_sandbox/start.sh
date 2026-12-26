#!/bin/bash
set -eu
cd -- "$(dirname -- "$0")"
umask 077
export TMPDIR="$PWD/.local/tmp"
export XDG_DATA_HOME="$PWD/.local/data" XDG_CONFIG_HOME="$PWD/.local/config" XDG_CACHE_HOME="$PWD/.local/cache"
mkdir -p "$TMPDIR" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
app=(.local/linux/Lindenkai.x86_64)
if [[ ${1:-} == --fallback ]]; then
    app=(.local/fallback/Lindenkai.x86_64)
    shift
elif [[ ${1:-} == --source || ! -x ${app[0]} ]]; then
    if [[ ${1:-} == --source ]]; then shift; fi
    app=(tools/engine --path ../.. res://implementations/town_sandbox/town.tscn)
fi
owner=
cleanup() {
    if [[ -n $owner ]]; then
        kill -TERM "$owner" 2>/dev/null || true
        wait "$owner" || true
    fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP
if ! ./town status >/dev/null 2>&1; then
    ./town serve &
    owner=$!
    for attempt in {1..20}; do
        if ! kill -0 "$owner" 2>/dev/null; then owner=; break; fi
        if ./town status >/dev/null 2>&1; then break; fi
        sleep 0.15
    done
fi
"${app[@]}" --rendering-method gl_compatibility --display-driver x11 --max-fps 45 -- "$@"
