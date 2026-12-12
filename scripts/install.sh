#!/bin/bash
# Usage: scripts/install.sh [APP]   (default build/Frog.app)
# Stops a running Frog, replaces /Applications/Frog.app, and checks the result.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="${1:-build/Frog.app}"
DEST="/Applications/Frog.app"
ID="local.desktop-frog"
PB=/usr/libexec/PlistBuddy

bundle_id() { "$PB" -c "Print :CFBundleIdentifier" "$1/Contents/Info.plist" 2>/dev/null || true; }

[ "$(bundle_id "$SRC")" = "$ID" ] || { echo "FAIL: $SRC is not this project's Frog app" >&2; exit 1; }
if [ -e "$DEST" ] && [ "$(bundle_id "$DEST")" != "$ID" ]; then
    echo "FAIL: $DEST is not this project's Frog; leaving it alone" >&2
    exit 1
fi

# Stop only processes running this project's Frog (by program path and bundle id).
frog_pids() {
    local pid comm app
    while read -r pid comm; do
        case "$comm" in
            */Frog.app/Contents/MacOS/Frog)
                app="${comm%/Contents/MacOS/Frog}"
                [ "$(bundle_id "$app")" = "$ID" ] && echo "$pid"
                ;;
        esac
    done < <(ps -axo pid=,comm=)
    return 0
}
PIDS="$(frog_pids)"
if [ -n "$PIDS" ]; then
    echo "Stopping running Frog"
    # shellcheck disable=SC2086
    kill -TERM $PIDS 2>/dev/null || true
    for _ in $(seq 1 50); do
        [ -z "$(frog_pids)" ] && break
        sleep 0.2
    done
    if [ -n "$(frog_pids)" ]; then
        echo "FAIL: Frog did not stop" >&2
        exit 1
    fi
fi

rm -rf "$DEST"
ditto "$SRC" "$DEST"
scripts/check-app.sh "$DEST"
