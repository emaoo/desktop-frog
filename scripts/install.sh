#!/bin/bash
# Usage: scripts/install.sh [APP]   (default build/Frog.app)
# Replaces /Applications/Frog.app with APP and checks the result. The old app is only
# removed once the new one has been copied beside it and passed check-app.sh, and it
# is put back if anything fails afterwards.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="${1:-build/Frog.app}"
DEST="/Applications/Frog.app"
ID="local.desktop-frog"
PB=/usr/libexec/PlistBuddy

bundle_id() { "$PB" -c "Print :CFBundleIdentifier" "$1/Contents/Info.plist" 2>/dev/null || true; }
fail() { echo "FAIL: $1" >&2; exit 1; }

[ -d "$SRC" ] || fail "$SRC is not an app folder"
[ "$(bundle_id "$SRC")" = "$ID" ] || fail "$SRC is not this project's Frog app"
if [ -e "$DEST" ]; then
    [ "$(bundle_id "$DEST")" = "$ID" ] || fail "$DEST is not this project's Frog; leaving it alone"
    # Same place, however it is spelled (trailing slash, symlink)?
    [ "$(stat -f %d:%i "$SRC/")" != "$(stat -f %d:%i "$DEST/")" ] || fail "$SRC is already the installed app"
fi
# Never start by touching what is installed: the new app must be good first.
scripts/check-app.sh "$SRC" || fail "$SRC did not pass check-app.sh; nothing was changed"

PARENT="$(dirname "$DEST")"
STAGED="$PARENT/.Frog-new-$$.app"
PREVIOUS="$PARENT/.Frog-previous-$$.app"
cleanup() { rm -rf "$STAGED"; }
trap cleanup EXIT

rm -rf "$STAGED"
ditto "$SRC" "$STAGED" || fail "could not copy $SRC; nothing was changed"
scripts/check-app.sh "$STAGED" >/dev/null || fail "the copy did not pass check-app.sh; nothing was changed"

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
    [ -z "$(frog_pids)" ] || fail "Frog did not stop; nothing was changed"
fi

# Swap by renaming, and put the old app back if any step fails.
HAD_OLD=0
if [ -e "$DEST" ]; then
    mv "$DEST" "$PREVIOUS" || fail "could not move the old app aside; nothing was changed"
    HAD_OLD=1
fi
if ! mv "$STAGED" "$DEST"; then
    [ "$HAD_OLD" = 1 ] && mv "$PREVIOUS" "$DEST"
    fail "could not put the new app in place; the old app was restored"
fi
if ! scripts/check-app.sh "$DEST"; then
    rm -rf "$DEST"
    [ "$HAD_OLD" = 1 ] && mv "$PREVIOUS" "$DEST"
    fail "the installed app did not pass check-app.sh; the old app was restored"
fi
rm -rf "$PREVIOUS"
