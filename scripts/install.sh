#!/bin/bash
# Usage: scripts/install.sh [APP]   (default build/Frog.app)
# Replaces /Applications/Frog.app with APP and checks the result. The old app is only
# removed once the new one has been copied beside it and passed check-app.sh.
#
# However this script ends (a failed step, Ctrl-C, Ctrl-\, a closed terminal, kill), one of three
# things is true, and it says which: the old app is back; the new app is in place and checked; or the
# old app is kept in .Frog-previous-N.app beside the installed app, and the exact command to put it
# back is printed. When the new app is in place, the last line says "Installed:" and where.
# It never says the old app was restored unless it was. Only kill -9 or a power cut
# can stop it from saying so; the next run then reports what it finds and never deletes it.
#
# For tests only: FROG_TEST_DEST (see frog-dest.sh) replaces /Applications/Frog.app, and is
# accepted only inside a temporary folder. Then only processes running from there are stopped.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/frog-dest.sh
SRC="${1:-build/Frog.app}"
TESTING=0
if [ -n "${FROG_TEST_DEST+x}" ]; then
    DEST="$(frog_test_dest "$FROG_TEST_DEST")" || { echo "FAIL: refusing FROG_TEST_DEST; nothing was changed" >&2; exit 1; }
    TESTING=1
else
    DEST="/Applications/Frog.app"
fi
PARENT="$(dirname "$DEST")"

# A name for a folder of ours beside the installed app that nothing is using yet.
unique_name() { # kind
    local name="$PARENT/.Frog-$1-$$.app"
    while [ -e "$name" ]; do name="$PARENT/.Frog-$1-$$-$RANDOM.app"; done
    echo "$name"
}
STAGED="$(unique_name new)"
PREVIOUS="$(unique_name previous)"

# Where the install has got to. Each is set just BEFORE the step it describes, so that a signal at
# any moment finds the intent recorded; finish() then looks at the disk to see what happened.
MOVING_OLD=0     # the old app is being (or has been) moved to $PREVIOUS
PLACING_NEW=0    # the new app is being (or has been) moved to $DEST
STAGED_ID=""     # device:inode of the staged copy; a rename keeps it, so it tells our app at $DEST from another
DONE=0           # the new app is in place and has passed its check
REASON=""        # why the script is stopping, when it is not a plain early failure
SHOWN=0          # a FAIL line has been printed
ASKED=0          # a running Frog was asked to stop
STOPPED=0        # and it has stopped
LEFTOVERS=""     # older .Frog-previous-* folders from runs that never finished

# Everything this script deletes is a folder it made beside the installed app, an earlier run's
# half-copied new app, or the app it installed itself. Nothing else, whatever the arguments.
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
        SHOWN=1
    else
        REASON="$1"
    fi
    exit 1
}

# What the owner has to know about a Frog that was stopped for the install.
frog_note() {
    if [ "$STOPPED" = 1 ]; then echo " The running Frog had been stopped: open it again."
    elif [ "$ASKED" = 1 ]; then echo " The running Frog was asked to stop and may still be running."
    fi
}

# The last thing that runs, however the script ends (it is the EXIT trap, and a signal calls it
# directly). $1 is the exit code when a signal calls it.
finish() {
    local code=${1:-$?} outcome="" back="" cmd=""
    trap '' INT TERM HUP QUIT     # nothing may interrupt this, and it must not run twice
    trap - EXIT
    set +e                        # set -e is still on inside a trap: one failing step must not skip the rest
    if ! rm_ours "$STAGED"; then echo "A half-copied new app is left at $STAGED; you can delete it." >&2; fi
    if [ "$DONE" = 1 ]; then
        if [ -e "$PREVIOUS" ]; then
            echo "The old app's folder is still at $PREVIOUS (it may be partly deleted); you can delete it." >&2
        fi
        if [ "$code" = 0 ]; then
            # Last, and once. A terminal that has gone must not change the result: a failed write is ignored.
            trap '' PIPE
            echo "Installed: the new Frog is at $DEST and passed its check.$(frog_note)" 2>/dev/null || true
        else
            echo "Interrupted, but the new Frog is installed and passed its check." >&2
        fi
        exit "$code"
    fi
    [ "$code" -ne 0 ] || code=1
    back="mv -- $(printf '%q %q' "$PREVIOUS" "$DEST")"   # printed alone on the last line, to be pasted
    if [ "$MOVING_OLD" = 1 ] && [ -d "$PREVIOUS" ]; then
        # The old app is aside. At DEST there can be the new app this run put there, or, if
        # PLACING_NEW is 0, something that is not ours and is never deleted.
        # (Our app only if it is the very folder we staged: another install may have put its own there.)
        if [ "$PLACING_NEW" = 1 ] && [ -n "$STAGED_ID" ] && [ "$(stat -f %d:%i "$DEST" 2>/dev/null)" = "$STAGED_ID" ]; then
            rm_ours "$DEST"
        fi
        if [ -e "$DEST" ]; then
            outcome="the old app could NOT be put back: something is at $DEST and is left alone. The old app is kept at $PREVIOUS. Move what is at $DEST out of the way, then run the command below"; cmd="$back"
        elif mv "$PREVIOUS" "$DEST" && [ -d "$DEST" ] && [ ! -e "$PREVIOUS" ]; then
            outcome="the old app was restored"
        else
            outcome="the old app could NOT be put back. It is kept at $PREVIOUS. To put it back, run the command below"; cmd="$back"
        fi
    elif [ "$PLACING_NEW" = 1 ] && [ -e "$DEST" ]; then
        # a first install: there was no old app, so the new one must not stay (if it is ours)
        if [ -n "$STAGED_ID" ] && [ "$(stat -f %d:%i "$DEST" 2>/dev/null)" = "$STAGED_ID" ]; then rm_ours "$DEST"; fi
        if [ ! -e "$DEST" ]; then outcome="the new app was removed; there is no old app to restore"
        else outcome="the new app could not be removed from $DEST, or it is not ours and is left alone"; fi
    else
        outcome="nothing was changed"
    fi
    outcome="$outcome.$(frog_note)"
    if [ -n "$LEFTOVERS" ] && [ ! -e "$DEST" ]; then
        outcome="$outcome The older copy from an earlier run is still where it was: $(echo "$LEFTOVERS" | tr '\n' ' ')"
    fi
    if [ -z "$REASON" ]; then
        [ "$SHOWN" = 1 ] && exit "$code"
        REASON="the script stopped unexpectedly (exit code $code)"
    fi
    echo "FAIL: $REASON; $outcome" >&2
    [ -z "$cmd" ] || echo "$cmd" >&2
    exit "$code"
}
on_signal() { # name, exit code. The EXIT trap must not run as well: finish() ends the script itself.
    trap '' INT TERM HUP QUIT
    trap - EXIT
    REASON="interrupted ($1)"
    finish "$2"
}
trap finish EXIT
trap 'on_signal INT 130' INT
trap 'on_signal TERM 143' TERM
trap 'on_signal HUP 129' HUP
trap 'on_signal QUIT 131' QUIT

# Say what an earlier run left, before any check that can end this one. A run that was killed
# outright (kill -9) cannot clean up. Old apps it left are never deleted; its half-copied new apps are.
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
for left in "$PARENT"/.Frog-new-*.app; do
    [ -e "$left" ] || continue
    echo "Found $left, a half-copied new app from an earlier install that was stopped. Removing it."
    rm_ours "$left" || fail "could not remove $left"
done

[ -d "$SRC" ] || fail "$SRC is not an app folder"
[ "$(frog_bundle_id "$SRC")" = "$FROG_ID" ] || fail "$SRC is not this project's Frog app"
if [ -e "$DEST" ]; then
    [ "$(frog_bundle_id "$DEST")" = "$FROG_ID" ] || fail "$DEST is not this project's Frog; leaving it alone"
    # Same place, however it is spelled (trailing slash, symlink)?
    [ "$(stat -f %d:%i "$SRC/")" != "$(stat -f %d:%i "$DEST/")" ] || fail "$SRC is already the installed app"
fi
# Never start by touching what is installed: the new app must be good first.
scripts/check-app.sh "$SRC" || fail "$SRC did not pass check-app.sh; nothing was changed"

ditto "$SRC" "$STAGED" || fail "could not copy $SRC; nothing was changed"
scripts/check-app.sh "$STAGED" >/dev/null || fail "the copy did not pass check-app.sh; nothing was changed"
STAGED_ID="$(stat -f %d:%i "$STAGED")"

# Stop what runs from DEST, even when nothing is at DEST any more (see frog_pids in frog-dest.sh).
PIDS="$(frog_pids "$DEST" "$TESTING")"
if [ -n "$PIDS" ]; then
    echo "Stopping running Frog"
    ASKED=1
    # shellcheck disable=SC2086
    kill -TERM $PIDS 2>/dev/null || true
    for _ in $(seq 1 50); do
        [ -z "$(frog_pids "$DEST" "$TESTING")" ] && break
        sleep 0.2
    done
    [ -z "$(frog_pids "$DEST" "$TESTING")" ] || fail "Frog did not stop; nothing was changed"
    STOPPED=1
fi

# Swap by renaming. From here on, finish() puts the old app back if anything fails or stops us.
if [ -e "$DEST" ]; then
    PREVIOUS="$(unique_name previous)"     # chosen now, so a folder that appeared meanwhile is never reused
    MOVING_OLD=1
    mv "$DEST" "$PREVIOUS" || fail "could not move the old app aside"
fi
[ ! -e "$DEST" ] || fail "something appeared at $DEST while installing"
PLACING_NEW=1
mv "$STAGED" "$DEST" || fail "could not put the new app in place"
scripts/check-app.sh "$DEST" || fail "the installed app did not pass check-app.sh"
DONE=1
rm_ours "$PREVIOUS" || true      # finish() says so if it is still there
