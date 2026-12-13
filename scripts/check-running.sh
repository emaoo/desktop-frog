#!/bin/bash
# Usage: scripts/check-running.sh NAME COMMIT
# Proves the running process called NAME is the build from COMMIT, started after
# its program file was put in place. Prints PASS or FAIL lines; exit 1 on failure.
if [ $# -ne 2 ]; then echo "usage: check-running.sh NAME COMMIT" >&2; exit 2; fi
NAME="$1"; WANT="$2"
export LC_ALL=C
FAILED=0
report() { echo "$1: $2"; [ "$1" = PASS ] || FAILED=1; }
finish() { exit $FAILED; }

# Processes whose program file is named NAME (paths may contain spaces).
PIDS=(); PATHS=()
while read -r pid comm; do
    [ -n "$pid" ] || continue
    if [ "${comm##*/}" = "$NAME" ]; then PIDS+=("$pid"); PATHS+=("$comm"); fi
done < <(ps -axo pid=,comm=)

if [ "${#PIDS[@]}" -ne 1 ]; then
    report FAIL "exactly one $NAME process is running (found ${#PIDS[@]})"
    finish
fi
report PASS "exactly one $NAME process is running"
PID="${PIDS[0]}"; PROGRAM="${PATHS[0]}"
APP="${PROGRAM%/Contents/MacOS/*}"
if [ "$APP" = "$PROGRAM" ] || [ ! -d "$APP" ]; then
    report FAIL "the process runs from an app bundle"
    finish
fi

HAVE="$(/usr/libexec/PlistBuddy -c "Print :FrogBuildCommit" "$APP/Contents/Info.plist" 2>/dev/null)"
if [ -n "$HAVE" ] && [ "$HAVE" = "$WANT" ]; then
    report PASS "running app was built from commit $WANT"
else
    report FAIL "running app was built from commit $WANT"
fi

# Is the process running the very file that is on disk at that path? Renaming a whole
# bundle into place leaves the files inside with their old change time, so the time
# check below cannot see it. The inode of the file the process has mapped can.
DISK_INODE="$(stat -f %i "$PROGRAM" 2>/dev/null)"
if [ -n "$DISK_INODE" ] && lsof -a -p "$PID" -d txt -F i 2>/dev/null | grep -qx "i$DISK_INODE"; then
    report PASS "process is running the program file now on disk"
else
    report FAIL "process is running the program file now on disk"
fi

# When was the program file put there? Not the modification time: cp -p, ditto and
# rsync keep the old one. The inode change time moves whenever a file is written,
# renamed or copied in, and cannot be set by those tools.
PLACED="$(stat -f %c "$PROGRAM")"
STARTED_TEXT="$(ps -o lstart= -p "$PID" | sed 's/^ *//')"
STARTED="$(date -j -f "%a %b %e %T %Y" "$STARTED_TEXT" +%s 2>/dev/null)"
if [ -n "$STARTED" ] && [ "$STARTED" -ge "$PLACED" ]; then
    report PASS "process started after its program file was put there"
else
    report FAIL "process started after its program file was put there"
fi
finish
