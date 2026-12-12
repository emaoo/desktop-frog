#!/bin/bash
# Usage: scripts/check-app.sh APP [COMMIT]
# One PASS or FAIL line per check; exit 1 if any fails. Prints no signature details.
# spctl is deliberately not a pass condition (see the plan); its result is for information.
if [ $# -lt 1 ] || [ $# -gt 2 ]; then echo "usage: check-app.sh APP [COMMIT]" >&2; exit 2; fi
NARGS=$#; APP="$1"; WANT="${2:-}"
FAILED=0
report() { # status label
    echo "$1: $2"
    [ "$1" = PASS ] || FAILED=1
}

if codesign --verify --strict "$APP" >/dev/null 2>&1; then
    report PASS "signature is valid and sealed"
else
    report FAIL "signature is valid and sealed"
fi

DETAILS="$(codesign -dvv "$APP" 2>&1)"
if printf '%s\n' "$DETAILS" | grep -q '^Authority=Apple Development'; then
    report PASS "signed by an Apple Development authority"
else
    report FAIL "signed by an Apple Development authority"
fi
TEAM="$(printf '%s\n' "$DETAILS" | sed -n 's/^TeamIdentifier=//p')"
if [ -n "$TEAM" ] && [ "$TEAM" != "not set" ] && ! printf '%s\n' "$DETAILS" | grep -q '^Signature=adhoc'; then
    report PASS "has a team and is not ad hoc"
else
    report FAIL "has a team and is not ad hoc"
fi

if plutil -lint "$APP/Contents/Info.plist" >/dev/null 2>&1; then
    report PASS "app settings are valid"
else
    report FAIL "app settings are valid"
fi

if [ "$NARGS" -eq 2 ]; then
    HAVE="$(/usr/libexec/PlistBuddy -c "Print :FrogBuildCommit" "$APP/Contents/Info.plist" 2>/dev/null)"
    if [ -n "$HAVE" ] && [ "$HAVE" = "$WANT" ]; then
        report PASS "built from commit $WANT"
    else
        report FAIL "built from commit $WANT"
    fi
fi
exit $FAILED
