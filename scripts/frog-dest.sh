# Sourced by install.sh and test-install.sh. Defines only `frog_test_dest`; it runs nothing.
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
