# Sourced by install.sh and test-install.sh. Defines functions only (frog_test_dest, frog_bundle_id,
# frog_pids); it runs nothing.
#
# The one way to install somewhere else than /Applications/Frog.app is FROG_TEST_DEST, for tests.
# `frog_test_dest VALUE` prints the place to use, or says why not and fails. It allows only an
# app called Frog.app whose folder really (symlinks followed) lies inside a temporary folder:
# /private/tmp/... or this user's /private/var/folders/.../T/... It never looks at any other
# environment variable, so nothing can widen what it allows. An empty VALUE is refused: it
# must never mean "the default".
frog_test_dest() {
    local value="$1" dir phys
    if [ -z "$value" ]; then echo "FROG_TEST_DEST is empty" >&2; return 1; fi
    case "$value" in
        /*/Frog.app) ;;
        *) echo "FROG_TEST_DEST must be a full path ending in /Frog.app" >&2; return 1 ;;
    esac
    if [ -L "$value" ]; then echo "FROG_TEST_DEST must not be a symbolic link" >&2; return 1; fi
    dir="$(dirname "$value")"
    phys="$(cd "$dir" 2>/dev/null && pwd -P)" || { echo "FROG_TEST_DEST: the folder does not exist" >&2; return 1; }
    case "$phys" in
        /private/tmp/?*|/private/var/folders/?*/?*/T/?*) ;;
        *) echo "FROG_TEST_DEST must be inside a temporary folder" >&2; return 1 ;;
    esac
    [ "$phys/Frog.app" != "/Applications/Frog.app" ] || { echo "FROG_TEST_DEST must not be the real app" >&2; return 1; }
    printf '%s\n' "$phys/Frog.app"
}

FROG_ID="local.desktop-frog"

# The bundle identifier of the app folder $1, or nothing when it cannot be read.
frog_bundle_id() { /usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$1/Contents/Info.plist" 2>/dev/null || true; }

# `frog_pids DEST TESTING` lists (never stops) the processes install.sh stops: the ones running from
# DEST, even when nothing is at DEST any more; and, unless TESTING is 1, any other
# .../Frog.app/Contents/MacOS/Frog whose app says it is this project's Frog. A program whose
# identifier cannot be read (its app is gone) is never listed by that second rule.
frog_pids() {
    local dest="$1" testing="$2" pid comm app
    while read -r pid comm; do
        if [ "$comm" = "$dest/Contents/MacOS/Frog" ]; then echo "$pid"; continue; fi
        [ "$testing" = 0 ] || continue
        case "$comm" in
            */Frog.app/Contents/MacOS/Frog)
                app="${comm%/Contents/MacOS/Frog}"
                [ "$(frog_bundle_id "$app")" = "$FROG_ID" ] && echo "$pid"
                ;;
        esac
    done < <(ps -axo pid=,comm=)
    return 0
}
