#!/bin/bash
# Usage: scripts/test.sh [swift test arguments]
# Runs `swift test`, shows its output, and succeeds only if the exit code is 0 AND the
# last summary line says the run passed. `swift test` has been seen to stop early and
# still exit 0, so an exit code alone proves nothing.
cd "$(dirname "$0")/.."
OUT="$(mktemp)"
trap 'rm -f "$OUT"' EXIT
swift test "$@" 2>&1 | tee "$OUT"
CODE=${PIPESTATUS[0]}
SUMMARY="$(grep -E 'Test run with [0-9]+ tests? (passed|failed)' "$OUT" | tail -1 || true)"
if [ -z "$SUMMARY" ]; then
    echo "test.sh: the run stopped early: no \"Test run with N tests passed\" line was printed (exit code $CODE)." >&2
    exit 1
fi
if [ "$CODE" -ne 0 ]; then
    echo "test.sh: swift test exited with code $CODE." >&2
    exit 1
fi
# "0 tests passed" is a run that tested nothing (a filter that matched nothing, say).
COUNT="$(echo "$SUMMARY" | sed -E 's/.*Test run with ([0-9]+) tests?.*/\1/')"
if [ "$COUNT" = 0 ]; then
    echo "test.sh: no tests ran: $SUMMARY" >&2
    exit 1
fi
case "$SUMMARY" in
    *passed*) exit 0 ;;
    *) echo "test.sh: the last summary line does not say passed: $SUMMARY" >&2; exit 1 ;;
esac
