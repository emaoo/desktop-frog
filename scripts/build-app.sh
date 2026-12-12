#!/bin/bash
# Usage: scripts/build-app.sh [--dev]
# Builds build/Frog.app (or build/Frog Dev.app with --dev) and signs it with
# the "Apple Development" certificate. Never falls back to an unsigned app.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" = "--dev" ]; then
    DEV=1; APP="build/Frog Dev.app"; EXE="FrogDev"
elif [ $# -eq 0 ]; then
    DEV=0; APP="build/Frog.app"; EXE="Frog"
else
    echo "usage: scripts/build-app.sh [--dev]" >&2; exit 2
fi

swift build -c release
BIN="$(swift build -c release --show-bin-path)/Frog"

COMMIT="$(git rev-parse HEAD)"
# Assigned on its own so that set -e stops the build if git status fails.
DIRTY="$(git status --porcelain -- . ':!docs')"
if [ -n "$DIRTY" ]; then COMMIT="$COMMIT-modified"; fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/$EXE"
cp App/Info.plist "$APP/Contents/Info.plist"
PLIST="$APP/Contents/Info.plist"
PB=/usr/libexec/PlistBuddy
"$PB" -c "Add :FrogBuildCommit string $COMMIT" "$PLIST"
if [ "$DEV" = 1 ]; then
    "$PB" -c "Set :CFBundleIdentifier local.desktop-frog.dev" "$PLIST"
    "$PB" -c "Set :CFBundleName Frog Dev" "$PLIST"
    "$PB" -c "Set :CFBundleExecutable FrogDev" "$PLIST"
fi

if ! codesign --force --timestamp=none --sign "Apple Development" "$APP"; then
    echo "FAIL: signing failed; not leaving an unsigned app behind" >&2
    rm -rf "$APP"
    exit 1
fi
echo "Built $APP (commit $COMMIT)"
