#!/bin/bash
# Usage: scripts/install.sh [APP]   (default build/Frog.app)
# Replaces /Applications/Frog.app with APP and checks the result. The old app is only
# removed once the new one has been copied beside it and passed check-app.sh. If anything
# goes wrong or the script is interrupted after the old app was moved aside, the old app is
# put back; if that cannot be done, the script says where it is kept (.Frog-previous-N.app
# beside the installed app). It never claims the old app was restored unless it was.
#
# For tests only: FROG_TEST_DEST (see frog-dest.sh) replaces /Applications/Frog.app, and is
# accepted only inside a temporary folder. Then only processes running from there are stopped.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="${1:-build/Frog.app}"
ID="local.desktop-frog"
PB=/usr/libexec/PlistBuddy
TESTING=0
if [ -n "${FROG_TEST_DEST+x}" ]; then
    . scripts/frog-dest.sh
    DEST="$(frog_test_dest "$FROG_TEST_DEST")" || { echo "FAIL: refusing FROG_TEST_DEST; nothing was changed" >&2; exit 1; }
    TESTING=1
else
    DEST="/Applications/Frog.app"
fi
PARENT="$(dirname "$DEST")"
STAGED="$PARENT/.Frog-new-$$.app"
PREVIOUS="$PARENT/.Frog-previous-$$.app"

# Where the swap has got to. Each is set just BEFORE the step it describes, so that a signal
# at any moment finds the intent recorded; finish() then looks at the disk to see what happened.
MOVING_OLD=0     # the old app is being (or has been) moved to $PREVIOUS
PLACING_NEW=0    # the new app is being (or has been) moved to $DEST
DONE=0           # the new app is in place and has passed its check
REASON=""        # why the script is stopping, when it is not a plain early failure
STOPPED=0        # a running Frog was stopped
LEFTOVERS=""     # older .Frog-previous-* folders from runs that never finished

bundle_id() { "$PB" -c "Print :CFBundleIdentifier" "$1/Contents/Info.plist" 2>/dev/null || true; }

# Everything this script deletes is a folder it made beside the installed app, or the app it
# installed itself. Nothing else, whatever the arguments.
rm_ours() {
    case "$1" in
        "$PARENT"/.Frog-new-*.app|"$PARENT"/.Frog-previous-*.app|"$DEST") rm -rf -- "$1" ;;
        *) echo "internal error: refusing to delete $1" >&2; return 1 ;;
    esac
}

# Before the swap a failure just says so. During it, finish() adds what happened to the old app.
fail() {
    if [ "$MOVING_OLD" = 0 ] && [ "$PLACING_NEW" = 0 ]; then
        echo "FAIL: $1" >&2
    else
        REASON="$1"
    fi
    exit 1
}

finish() {
    local code=$? outcome="" shown=0
    trap '' INT TERM HUP          # nothing may interrupt putting the old app back
    set +e                        # set -e is still on inside a trap: one failing step must not skip the rest
    rm_ours "$STAGED"
    if [ "$DONE" = 1 ]; then
        [ -e "$PREVIOUS" ] && echo "The old app is still at $PREVIOUS; you can delete it." >&2
        exit "$code"
    fi
    [ "$code" -ne 0 ] || code=1
    if [ "$MOVING_OLD" = 1 ] && [ -d "$PREVIOUS" ]; then
        # the old app is aside; whatever is at DEST now can only be the new one
        [ ! -e "$DEST" ] || rm_ours "$DEST"
        if [ -e "$DEST" ]; then
            outcome="the old app could NOT be put back: $DEST is in the way. The old app is kept at $PREVIOUS (rename it to Frog.app to get it back)"
        elif mv "$PREVIOUS" "$DEST" && [ -d "$DEST" ] && [ ! -e "$PREVIOUS" ]; then
            outcome="the old app was restored"
        else
            outcome="the old app could NOT be put back. It is kept at $PREVIOUS (rename it to Frog.app to get it back)"
        fi
    elif [ "$PLACING_NEW" = 1 ] && [ -e "$DEST" ]; then
        # a first install: there was no old app, so the new one must not stay
        rm_ours "$DEST"
        if [ -e "$DEST" ]; then outcome="the new app could not be removed from $DEST"
        else outcome="the new app was removed; there is no old app to restore"; fi
    elif [ "$STOPPED" = 1 ]; then
        outcome="the running Frog was stopped; nothing else was changed"
    else
        outcome="nothing was changed"
    fi
    if [ -n "$LEFTOVERS" ] && [ ! -e "$DEST" ]; then
        outcome="$outcome. The older copy from an earlier run is still where it was: $(echo "$LEFTOVERS" | tr '\n' ' ')"
    fi
    if [ -z "$REASON" ]; then
        if [ "$MOVING_OLD" = 0 ] && [ "$PLACING_NEW" = 0 ]; then exit "$code"; fi
        REASON="the script stopped unexpectedly (exit code $code)"
    fi
    echo "FAIL: $REASON; $outcome" >&2
    exit "$code"
}
on_signal() { REASON="interrupted ($1)"; exit "$2"; }
trap finish EXIT
trap 'on_signal INT 130' INT
trap 'on_signal TERM 143' TERM
trap 'on_signal HUP 129' HUP

[ -d "$SRC" ] || fail "$SRC is not an app folder"
[ "$(bundle_id "$SRC")" = "$ID" ] || fail "$SRC is not this project's Frog app"
if [ -e "$DEST" ]; then
    [ "$(bundle_id "$DEST")" = "$ID" ] || fail "$DEST is not this project's Frog; leaving it alone"
    # Same place, however it is spelled (trailing slash, symlink)?
    [ "$(stat -f %d:%i "$SRC/")" != "$(stat -f %d:%i "$DEST/")" ] || fail "$SRC is already the installed app"
fi
# Never start by touching what is installed: the new app must be good first.
scripts/check-app.sh "$SRC" || fail "$SRC did not pass check-app.sh; nothing was changed"

# A run that was killed outright (kill -9) cannot clean up. Say what it left, and never delete it.
for left in "$PARENT"/.Frog-previous-*.app; do
    [ -e "$left" ] || continue
    LEFTOVERS="$LEFTOVERS$left
"
    echo "Found $left, an old Frog left by an earlier install that was stopped before it finished."
    if [ -e "$DEST" ]; then
        echo "  Frog is installed at $DEST; that folder is an older copy. It is left alone."
    else
        echo "  There is no Frog at $DEST, so it may be the only copy of the old app. It is left alone,"
        echo "  and stays there until you remove it, even after this install."
    fi
done
LEFTOVERS="${LEFTOVERS%$'\n'}"

rm_ours "$STAGED"
ditto "$SRC" "$STAGED" || fail "could not copy $SRC; nothing was changed"
scripts/check-app.sh "$STAGED" >/dev/null || fail "the copy did not pass check-app.sh; nothing was changed"

# Stop processes running from DEST, even when nothing is at DEST any more (its app was deleted
# while it ran). Any other processes of this project's Frog (by program path and bundle id)
# are stopped too, but never when testing, and never a program whose bundle id cannot be read.
frog_pids() {
    local pid comm app
    while read -r pid comm; do
        if [ "$comm" = "$DEST/Contents/MacOS/Frog" ]; then echo "$pid"; continue; fi
        [ "$TESTING" = 0 ] || continue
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
    STOPPED=1
    # shellcheck disable=SC2086
    kill -TERM $PIDS 2>/dev/null || true
    for _ in $(seq 1 50); do
        [ -z "$(frog_pids)" ] && break
        sleep 0.2
    done
    [ -z "$(frog_pids)" ] || fail "Frog did not stop; nothing was changed"
fi

# Swap by renaming. From here on, finish() puts the old app back if anything fails or stops us.
if [ -e "$DEST" ]; then
    MOVING_OLD=1
    mv "$DEST" "$PREVIOUS" || fail "could not move the old app aside"
fi
[ ! -e "$DEST" ] || fail "something appeared at $DEST while installing"
PLACING_NEW=1
mv "$STAGED" "$DEST" || fail "could not put the new app in place"
scripts/check-app.sh "$DEST" || fail "the installed app did not pass check-app.sh"
DONE=1
rm_ours "$PREVIOUS" || true      # finish() says so if it is still there
