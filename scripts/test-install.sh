#!/bin/bash
# Usage: scripts/test-install.sh
# Tests scripts/install.sh on small signed test apps in a temporary folder. One PASS or FAIL
# line per case; exit 1 if any case fails. It leaves nothing behind and no process running.
#
# SAFETY. /Applications/Frog.app is the owner's. This script never runs install.sh without
# FROG_TEST_DEST set to a Frog.app inside its own temporary folder (guard_dest, below, aborts
# otherwise), and at the end checks that /Applications/Frog.app is unchanged.
# Tests that need things to go wrong put "shims" for mv, rm, ditto and codesign first in PATH:
# each can fail on purpose, or send a real signal to install.sh just before or after it runs.
# A signal sent to a script that is waiting for a command is handled right after that command
# returns, so the moment is exact, not a matter of sleeping.
set -u
cd "$(dirname "$0")/.."
ROOT="$(pwd -P)"
. scripts/frog-dest.sh
OWNER=/Applications/Frog.app
INSTALL_SH="${INSTALL_SH:-$ROOT/scripts/install.sh}"

die() { echo "ABORT: $*" >&2; exit 2; }

# --- the owner's app: noted now, compared at the end -----------------------------------------
owner_state() {
    local ino commit procs
    ino="$(ls -di "$OWNER" 2>/dev/null | awk '{print $1}')"
    commit="$(/usr/libexec/PlistBuddy -c "Print :FrogBuildCommit" "$OWNER/Contents/Info.plist" 2>/dev/null)"
    procs="$(ps -axo pid=,comm= | awk -v p="$OWNER/Contents/MacOS/Frog" '{ pid=$1; $1=""; sub(/^ /,""); if ($0==p) print pid }' | tr '\n' ' ')"
    echo "inode=$ino commit=$commit processes=[$procs]"
}
BEFORE="$(owner_state)"

# --- a temporary folder of our own ------------------------------------------------------------
T="$(mktemp -d "${TMPDIR:-/tmp}/frog-install-test.XXXXXX")" || die "no temporary folder"
T="$(cd "$T" && pwd -P)"
case "$T" in
    /private/tmp/frog-install-test.*|/private/var/folders/*/*/T/frog-install-test.*) ;;
    *) rm -rf "$T"; die "the temporary folder $T is not where expected" ;;
esac

stop_ours() { # kill only processes whose program lies inside $T
    local pid comm
    ps -axo pid=,comm= | while read -r pid comm; do
        case "$comm" in "$T"/*) kill -KILL "$pid" 2>/dev/null ;; esac
    done
    return 0
}
cleanup() {
    stop_ours
    case "$T" in
        /private/tmp/frog-install-test.*|/private/var/folders/*/*/T/frog-install-test.*) rm -rf "$T" ;;
    esac
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

# --- test apps: a harmless program that just sleeps, in place of the frog ---------------------
mkdir -p "$T/src" "$T/shims"
printf '#include <unistd.h>\nint main(void){ for(;;) sleep(60); }\n' > "$T/sleeper.c"
cc -o "$T/sleeper" "$T/sleeper.c" || die "cannot compile the stand-in program"
printf '#include <signal.h>\n#include <unistd.h>\nint main(void){ signal(SIGTERM, SIG_IGN); for(;;) sleep(60); }\n' > "$T/deaf.c"
cc -o "$T/deaf" "$T/deaf.c" || die "cannot compile the stand-in program that ignores TERM"

make_app() { # path commit [bundle id] [program: sleeper or deaf]
    local app="$1" commit="$2" id="${3:-}" prog="${4:-sleeper}"
    mkdir -p "$app/Contents/MacOS"
    cp "$T/$prog" "$app/Contents/MacOS/Frog"
    cp App/Info.plist "$app/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Add :FrogBuildCommit string $commit" "$app/Contents/Info.plist"
    [ -z "$id" ] || /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $id" "$app/Contents/Info.plist"
    # A password prompt would wait for the owner for ever: give up instead (and never type one).
    codesign --force --timestamp=none --sign "Apple Development" "$app" >/dev/null 2>&1 &
    local pid=$! n=0
    while kill -0 "$pid" 2>/dev/null; do
        sleep 0.2; n=$((n + 1))
        if [ "$n" -gt 150 ]; then kill -KILL "$pid" 2>/dev/null; echo "BLOCKED: signing a test app did not finish (a password prompt?)" >&2; exit 3; fi
    done
    wait "$pid" || { echo "BLOCKED: could not sign a test app with \"Apple Development\"" >&2; exit 3; }
}
make_app "$T/src/old.app" OLD
make_app "$T/src/new.app" NEW

# --- the shims --------------------------------------------------------------------------------
cat > "$T/shims/shim" <<'SHIM'
#!/bin/bash
# Rules, one per line in $SHIM_RULES:  tool|glob on "$*"|nth call that matches (or all)|action
# action: fail | before:SIGNAL | after:SIGNAL (sent to the install.sh whose pid is in $SHIM_PIDFILE)
#         | plant (after the command, make a foreign folder at $SHIM_PLANT) | plantprev (before it, make
#         a leftover .Frog-previous-N.app in $SHIM_PARENT with the pid of install.sh)
#         | run (before the command, run $SHIM_RUN_CMD to its end: a second install at that very moment)
#         | failsig:SIGNAL:MICROSECONDS (a signal now, the command fails, the same signal again that long
#         after the failure, from a helper that outlives it)
tool="${0##*/}"
case "$tool" in
    mv) real=/bin/mv ;; rm) real=/bin/rm ;; sleep) real=/bin/sleep ;; ditto) real=/usr/bin/ditto ;; codesign) real=/usr/bin/codesign ;;
    *) exit 99 ;;
esac
after=""
if [ -f "${SHIM_RULES:-/nonexistent}" ]; then
    i=0
    while IFS='|' read -r rtool glob nth act; do
        i=$((i + 1))
        [ "$rtool" = "$tool" ] || continue
        case "$*" in $glob) ;; *) continue ;; esac
        n=$(( $(cat "$SHIM_DIR/$i" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$SHIM_DIR/$i"
        [ "$nth" = all ] || [ "$nth" = "$n" ] || continue
        case "$act" in
            fail) echo "shim: $tool fails on purpose" >&2; exit 1 ;;
            before:*) kill -"${act#before:}" "$(cat "$SHIM_PIDFILE")" ;;
            plantprev) mkdir -p "$SHIM_PARENT/.Frog-previous-$(cat "$SHIM_PIDFILE").app"; echo mine > "$SHIM_PARENT/.Frog-previous-$(cat "$SHIM_PIDFILE").app/marker" ;;
            plant) after="$after plant" ;;
            run) bash -c "$SHIM_RUN_CMD" ;;
            failsig:*)
                IFS=: read -r _ sig us <<< "$act"
                python3 -I -c 'import os, signal, sys, time
pid = int(open(sys.argv[1]).read()); sig = getattr(signal, "SIG" + sys.argv[2])
os.kill(pid, sig)
if os.fork() == 0:
    while os.getppid() != 1: pass
    time.sleep(int(sys.argv[3]) / 1e6)
    os.kill(pid, sig)
    os._exit(0)
os._exit(1)' "$SHIM_PIDFILE" "$sig" "$us"
                exit 1 ;;
            after:*) after="$after ${act#after:}" ;;
        esac
    done < "$SHIM_RULES"
fi
"$real" "$@"; rc=$?
for s in $after; do
    if [ "$s" = plant ]; then mkdir -p "$SHIM_PLANT"; echo foreign > "$SHIM_PLANT/foreign.txt"
    else kill -"$s" "$(cat "$SHIM_PIDFILE")"; fi
done
exit $rc
SHIM
chmod +x "$T/shims/shim"
for tool in mv rm ditto codesign sleep; do ln -s shim "$T/shims/$tool"; done

# --- running install.sh, only ever on a test folder -------------------------------------------
# The test script's own guard: refuse unless the variable is a Frog.app inside our folder.
guard_dest() {
    local rest mid
    [ -n "$1" ] && [ "$1" != "$OWNER" ] || return 1
    case "$1" in "$T"/c[0-9]*/apps/Frog.app) ;; *) return 1 ;; esac
    rest="${1#"$T"/}"; mid="${rest%/apps/Frog.app}"
    case "$mid" in */*|*..*|"") return 1 ;; esac      # one case folder, no tricks with / or ..
    return 0
}
OUT=""; RC=0
run_install() { # case-dir source-app   (rules, if any, are in <case-dir>/rules)
    local dir="$1" src="$2" dest="$1/apps/Frog.app"
    guard_dest "$dest" || die "refusing to run install.sh with FROG_TEST_DEST=$dest"
    mkdir -p "$dir/shimstate"
    rm -f "$dir/shimstate"/*
    # SIGINT is ignored by a script started in the background, and cannot be trapped then: start it with it reset.
    { FROG_TEST_DEST="$dest" PATH="$T/shims:$PATH" SHIM_RULES="$dir/rules" SHIM_DIR="$dir/shimstate" SHIM_PIDFILE="$dir/pid" SHIM_PLANT="$dir/apps/Frog.app" SHIM_PARENT="$dir/apps" \
        python3 -I -c 'import os, signal, sys
signal.signal(signal.SIGINT, signal.SIG_DFL)
signal.signal(signal.SIGQUIT, signal.SIG_DFL)
if sys.argv[4] == "closed":
    # a terminal that has gone: every write fails (a pipe nobody reads, with SIGPIPE ignored so it is an error, not a death)
    signal.signal(signal.SIGPIPE, signal.SIG_IGN)
    r, w = os.pipe(); os.close(r); os.dup2(w, 1); os.dup2(w, 2); os.close(w)
open(sys.argv[1], "w").write(str(os.getpid()))
os.execv(sys.argv[2], sys.argv[2:4])' "$dir/pid" "$INSTALL_SH" "$src" "${CLOSED_OUTPUT:+closed}" > "$dir/out" 2>&1; } 2>/dev/null
    RC=$?
    OUT="$(cat "$dir/out")"
}
# Same, for a FROG_TEST_DEST that must be refused. Only harmless values (never a real app's place).
run_install_bad() { # value
    case "$1" in
        ""|/Applications*|/System*|/Library*|/Users*) die "run_install_bad was given a risky value: $1" ;;
    esac
    FROG_TEST_DEST="$1" PATH="$T/shims:$PATH" python3 -I -c 'import os, signal, sys
signal.signal(signal.SIGINT, signal.SIG_DFL)
os.execv(sys.argv[1], sys.argv[1:])' "$INSTALL_SH" "$T/src/new.app" > "$T/bad.out" 2>&1
    RC=$?
    OUT="$(cat "$T/bad.out")"
}

# --- cases -------------------------------------------------------------------------------------
CASES=0; FAILED=0; WHY=""; CASE=""; DIR=""
begin() { # name
    CASE="$1"; WHY=""; CASES=$((CASES + 1)); DIR="$T/c$CASES"
    mkdir -p "$DIR/apps"; : > "$DIR/rules"
}
finish_case() {
    # Whatever the case: success is stated only for a run that succeeded, once, and never with a FAIL line.
    case "$OUT" in *"Installed:"*)
        [ "$RC" = 0 ] || bad "it said Installed: but exited $RC"
        case "$OUT" in *"FAIL:"*) bad "it said Installed: and FAIL: in the same run" ;; esac
        [ "$(printf '%s\n' "$OUT" | grep -c '^Installed:')" = 1 ] || bad "it said Installed: more than once" ;;
    esac
    if [ -z "$WHY" ]; then
        echo "PASS: $CASE"
        # VERBOSE=1 shows what install.sh said, to read the messages themselves
        [ -z "${VERBOSE:-}" ] || printf '%s\n' "$OUT" | grep -v '^PASS: \|^$' | sed 's/^/      | /'
    else
        FAILED=$((FAILED + 1)); echo "FAIL: $CASE"
        printf '%b' "$WHY" | sed 's/^/    /'
        [ -z "${OUT:-}" ] || printf '    install.sh printed (exit %s):\n%s\n' "$RC" "$(printf '%s\n' "$OUT" | sed 's/^/      | /')"
    fi
    OUT=""
}
bad() { WHY="$WHY$1\n"; }
rule() { echo "$1" >> "$DIR/rules"; }
dest() { echo "$DIR/apps/Frog.app"; }
commit_of() { [ -f "$1/Contents/Info.plist" ] && /usr/libexec/PlistBuddy -c "Print :FrogBuildCommit" "$1/Contents/Info.plist" 2>/dev/null; return 0; }
expect_commit() { # app, want, what
    local have; have="$(commit_of "$1")"
    [ "$have" = "$2" ] || bad "$3: expected commit '$2' at ${1#$T/}, found '${have:-nothing}'"
}
expect_rc() { [ "$RC" = "$1" ] || bad "expected exit code $1, got $RC"; }
expect_rc_not0() { [ "$RC" != 0 ] || bad "expected a failure, got exit code 0"; }
expect_says() { case "$OUT" in *"$1"*) ;; *) bad "expected the output to say: $1" ;; esac; }
expect_last_line() { # what the very last line of the output must be
    local last; last="$(printf '%s\n' "$OUT" | tail -n 1)"
    [ "$last" = "$1" ] || bad "expected the last line to be: $1 (it was: $last)"
}
expect_not_says() { case "$OUT" in *"$1"*) bad "the output must not say: $1" ;; esac; }
junk() { ls -A "$DIR/apps" | grep -v '^Frog.app$' | tr '\n' ' '; }
expect_no_junk() { local j; j="$(junk)"; [ -z "$j" ] || bad "left behind: $j"; }
expect_empty_folder() { local j; j="$(ls -A "$DIR/apps" | tr '\n' ' ')"; [ -z "$j" ] || bad "expected nothing left behind, found: $j"; }
expect_checks_pass() { scripts/check-app.sh "$1" >/dev/null 2>&1 || bad "${1#$T/} does not pass check-app.sh"; }
LASTPID=""
start_prog() { # app   (the program is run from that very path)
    local exe="$1/Contents/MacOS/Frog" n=0
    ( exec "$exe" ) >/dev/null 2>&1 &
    LASTPID=$!
    disown "$LASTPID" 2>/dev/null
    while [ "$(ps -p "$LASTPID" -o comm= 2>/dev/null)" != "$exe" ]; do
        sleep 0.1; n=$((n + 1)); [ "$n" -lt 50 ] || { bad "could not start the test program"; return; }
    done
}
alive() { local s; s="$(ps -p "$1" -o stat= 2>/dev/null)"; [ -n "$s" ] && [ "${s#Z}" = "$s" ]; }
expect_dead() { ! alive "$1" || bad "process $1 is still running"; }
expect_alive() { alive "$1" || bad "$2 (process $1) was stopped; it is not running from DEST"; }
install_old() { ditto "$T/src/old.app" "$(dest)"; }

echo "Testing scripts/install.sh in $T (never touching $OWNER)"

begin "the test folder guard accepts only a Frog.app inside this script's own folder"
( guard_dest "$T/c1/apps/Frog.app" ) || bad "a good place was refused"
for v in "" "$OWNER" "$T/c1/apps/Other.app" "$T/x/Frog.app" "/private/tmp/c1/apps/Frog.app" "$T/c1/apps/../../../Frog.app" \
         "$T/c/../../apps/Frog.app" "$T/c1/x/apps/Frog.app" "$T/c1/../c2/apps/Frog.app" "$T/c1/apps/Frog.app/" "Frog.app"; do
    ( guard_dest "$v" ) && bad "guard_dest accepted: '$v'"
done
finish_case

begin "the destination check alone allows only a Frog.app inside a temporary folder"
mkdir -p "$DIR/apps/sub" "$DIR/link-parent"
ln -s /private/var/empty "$DIR/link-parent/linked"
ln -s "$DIR/apps" "$DIR/apps-link"
ln -s /nonexistent-target "$DIR/apps/sub/Frog.app"
got="$(frog_test_dest "$DIR/apps/Frog.app")"; [ "$got" = "$DIR/apps/Frog.app" ] || bad "a good place gave '$got'"
got="$(frog_test_dest "$DIR/apps/sub/../Frog.app")"; [ "$got" = "$DIR/apps/Frog.app" ] || bad "a place spelled with .. gave '$got'"
got="$(frog_test_dest "$DIR/apps-link/Frog.app")"; [ "$got" = "$DIR/apps/Frog.app" ] || bad "a place through a symlink to a good place gave '$got'"
for v in "" "Frog.app" "apps/Frog.app" "$OWNER" "/Applications/Frog.app/" "/Applications/../Applications/Frog.app" \
         "/Applications/sub/Frog.app" "/Users/Frog.app" "/Frog.app" "/private/tmp/Frog.app" "/tmp/Frog.app" \
         "$(dirname "$T")/Frog.app" "$DIR/apps/Other.app" "$DIR/apps/Frog.app/" "$DIR/apps/sub/Frog.apps" "$DIR/apps/sub/Frog.app" \
         "$DIR/link-parent/linked/Frog.app" "$DIR/apps/nonexistent/Frog.app" "/private/var/empty/Frog.app" \
         "$DIR/apps/sub/../../../../Frog.app" "/private/var/folders/Frog.app" "/private/var/folders/aa/bb/Frog.app"; do
    got="$(frog_test_dest "$v" 2>/dev/null)" && bad "frog_test_dest accepted '$v' as '$got'"
done
finish_case

begin "the test variable pointing somewhere not allowed is refused and nothing happens"
mkdir -p "$DIR/linked-parent" "$DIR/sub"; ln -s /private/var/empty "$DIR/linked-parent/via"
for v in "$DIR/apps/Other.app" "/private/var/empty/Frog.app" "$DIR/linked-parent/via/Frog.app" "$DIR/sub/../../../../../../../../../private/var/empty/Frog.app" "$(dirname "$T")/Frog.app"; do
    run_install_bad "$v"
    expect_rc 1
    expect_says "FROG_TEST_DEST"
    expect_says "nothing was changed"
done
expect_empty_folder
[ ! -e "$(dirname "$T")/Frog.app" ] || bad "an app appeared in the temporary folder itself"
finish_case

begin "first install"
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_commit "$(dest)" NEW "the new app"
expect_checks_pass "$(dest)"
expect_no_junk
expect_not_says "restored"
expect_last_line "Installed: the new Frog is at $(dest) and passed its check."
finish_case

begin "replacing an older app"
install_old
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_commit "$(dest)" NEW "the new app"
expect_checks_pass "$(dest)"
expect_no_junk
expect_not_says "Stopping"
expect_last_line "Installed: the new Frog is at $(dest) and passed its check."
expect_not_says "open it again"
finish_case

begin "replacing an older app while it runs"
install_old; start_prog "$(dest)"; P=$LASTPID
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_says "Stopping running Frog"
expect_dead "$P"
expect_commit "$(dest)" NEW "the new app"
expect_no_junk
expect_last_line "Installed: the new Frog is at $(dest) and passed its check. The running Frog had been stopped: open it again."
finish_case

begin "running but deleted from disk"
install_old; start_prog "$(dest)"; P=$LASTPID
sleep 0.7                           # let it settle: macOS kills a program whose file goes before it has loaded
rm -rf "$(dest)"
sleep 1.0
alive "$P" || bad "setup: the program stopped when its app was deleted"
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_says "Stopping running Frog"
expect_dead "$P"
expect_commit "$(dest)" NEW "the new app"
expect_no_junk
finish_case

begin "a stranger's program is left alone"
install_old; start_prog "$(dest)"; P=$LASTPID
mkdir -p "$DIR/other1" "$DIR/other2" "$DIR/other3"
make_app "$DIR/other1/Frog.app" OLD                        # this project's identifier, readable, but not running from DEST
make_app "$DIR/other2/Frog.app" OLD "com.example.stranger" # another program's identifier
make_app "$DIR/other3/Frog.app" OLD                        # this project's identifier, but deleted while running
start_prog "$DIR/other1/Frog.app"; S1=$LASTPID
start_prog "$DIR/other2/Frog.app"; S2=$LASTPID
start_prog "$DIR/other3/Frog.app"; S3=$LASTPID
sleep 0.7
rm -rf "$DIR/other3/Frog.app"
sleep 1.0
alive "$S3" || bad "setup: the program stopped when its app was deleted"
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_dead "$P"
expect_alive "$S1" "the program with this project's identifier at another path"
expect_alive "$S2" "the program with another identifier"
expect_alive "$S3" "the program with this project's identifier whose app was deleted"
expect_commit "$(dest)" NEW "the new app"
kill -KILL "$S1" "$S2" "$S3" 2>/dev/null
finish_case

begin "the new app fails its check once installed: the old app comes back"
install_old
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "the installed app did not pass check-app.sh; the old app was restored"
expect_commit "$(dest)" OLD "the old app"
expect_checks_pass "$(dest)"
expect_no_junk
finish_case

begin "the swap fails: the old app comes back"
install_old
rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "could not put the new app in place; the old app was restored"
expect_commit "$(dest)" OLD "the old app"
expect_no_junk
finish_case

begin "moving the old app aside fails: nothing changed"
install_old
rule "mv|*/apps/Frog.app */.Frog-previous-*.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "could not move the old app aside; nothing was changed"
expect_not_says "restored"
expect_commit "$(dest)" OLD "the old app"
expect_no_junk
finish_case

begin "putting the old app back fails: it says where the old app is, and never says restored"
install_old
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
rule "mv|*/.Frog-previous-*.app */apps/Frog.app|all|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "NOT be put back"
expect_says ".Frog-previous-"
expect_not_says "was restored"
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
[ -n "$prev" ] && expect_commit "$prev" OLD "the kept old app" || bad "no .Frog-previous-N.app was kept"
case "$OUT" in *"$prev"*) ;; *) bad "the output does not give the path of the kept old app";; esac
finish_case

begin "the swap fails and putting back fails: it says where the old app is"
install_old
rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|fail"
rule "mv|*/.Frog-previous-*.app */apps/Frog.app|all|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "NOT be put back"
expect_not_says "was restored"
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
[ -n "$prev" ] && expect_commit "$prev" OLD "the kept old app" || bad "no .Frog-previous-N.app was kept"
finish_case

begin "clearing the failed new app fails while putting back: one failing step does not stop the rest (set -e in the trap)"
install_old
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
rule "rm|-rf -- */apps/Frog.app|all|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "NOT be put back"
expect_says "FAIL: the installed app did not pass check-app.sh"
expect_not_says "was restored"
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
[ -n "$prev" ] && expect_commit "$prev" OLD "the kept old app" || bad "no .Frog-previous-N.app was kept"
finish_case

begin "a first install whose new app fails its check leaves nothing behind and restores nothing"
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_not_says "old app was restored"
expect_not_says "was restored"
expect_empty_folder
finish_case

begin "a first install whose swap fails leaves nothing behind and restores nothing"
rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_not_says "was restored"
expect_empty_folder
finish_case

begin "a first install whose copy fails leaves nothing behind"
rule "ditto|*|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "nothing was changed"
expect_empty_folder
finish_case

for sig in INT TERM HUP QUIT; do
    case "$sig" in INT) code=130 ;; TERM) code=143 ;; HUP) code=129 ;; QUIT) code=131 ;; esac

    begin "interrupted by $sig before the first move: nothing changed, nothing left"
    install_old
    rule "ditto|*|1|after:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc "$code"
    expect_says "interrupted ($sig); nothing was changed"
    expect_commit "$(dest)" OLD "the old app"
    expect_no_junk
    finish_case

    begin "interrupted by $sig between the two moves: the old app is put back"
    install_old
    rule "mv|*/apps/Frog.app */.Frog-previous-*.app|1|after:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc "$code"
    expect_says "interrupted ($sig); the old app was restored"
    expect_commit "$(dest)" OLD "the old app"
    expect_checks_pass "$(dest)"
    expect_no_junk
    finish_case

    begin "interrupted by $sig after the second move, before the check: the old app is put back"
    install_old
    rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|after:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc "$code"
    expect_says "interrupted ($sig); the old app was restored"
    expect_commit "$(dest)" OLD "the old app"
    expect_no_junk
    finish_case

    begin "interrupted by $sig during the check of the installed app: the old app is put back"
    install_old
    rule "codesign|--verify --strict */apps/Frog.app|1|before:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc "$code"
    expect_says "interrupted ($sig); the old app was restored"
    expect_commit "$(dest)" OLD "the old app"
    expect_no_junk
    finish_case

    begin "$sig arrives while the old app is being put back: it is still put back"
    install_old
    rule "codesign|--verify --strict */apps/Frog.app|1|fail"
    rule "mv|*/.Frog-previous-*.app */apps/Frog.app|1|before:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc_not0
    expect_says "the old app was restored"
    expect_commit "$(dest)" OLD "the old app"
    expect_no_junk
    finish_case

    begin "$sig during a first install's check: the new app is removed and nothing is left"
    rule "codesign|--verify --strict */apps/Frog.app|1|before:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc "$code"
    expect_not_says "was restored"
    expect_says "interrupted ($sig); the new app was removed"
    expect_empty_folder
    finish_case

    begin "$sig right after a first install's move into place: the new app is removed and nothing is left"
    rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|after:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc "$code"
    expect_not_says "was restored"
    expect_says "interrupted ($sig); the new app was removed"
    expect_empty_folder
    finish_case

    begin "interrupted by $sig after a running Frog was stopped, at the first move: the old app is put back"
    install_old; start_prog "$(dest)"; P=$LASTPID
    rule "mv|*|1|before:$sig"
    run_install "$DIR" "$T/src/new.app"
    expect_rc "$code"
    expect_says "interrupted ($sig); the old app was restored"
    expect_dead "$P"
    expect_commit "$(dest)" OLD "the old app"
    expect_no_junk
    finish_case
done

begin "a leftover from a killed run (kill -9 between the moves): the next run says what it found and keeps it"
install_old
rule "mv|*/apps/Frog.app */.Frog-previous-*.app|1|after:KILL"
run_install "$DIR" "$T/src/new.app"
expect_rc 137
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
[ -e "$(dest)" ] && bad "setup: Frog.app should be missing after the kill"
[ -n "$prev" ] && expect_commit "$prev" OLD "the only copy" || bad "setup: no .Frog-previous-N.app after the kill"
: > "$DIR/rules"
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_says "Found $prev"
expect_says "only copy"
expect_commit "$(dest)" NEW "the new app"
expect_checks_pass "$(dest)"
[ -n "$prev" ] && expect_commit "$prev" OLD "the left-over copy, still there" || true
finish_case

begin "a leftover from a killed run: when the next install fails, the only copy is still there and is named"
install_old
rule "mv|*/apps/Frog.app */.Frog-previous-*.app|1|after:KILL"
run_install "$DIR" "$T/src/new.app"
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "Found $prev"
expect_not_says "was restored"
[ -n "$prev" ] && expect_commit "$prev" OLD "the only copy" || bad "the leftover is gone"
[ -e "$(dest)" ] && bad "a failed install must leave no Frog at DEST here"
case "$OUT" in *"still where it was"*) ;; *) bad "the failure does not say the older copy is still where it was" ;; esac
finish_case

begin "a leftover from a kill after the second move: Frog is there, the older copy is left alone"
install_old
rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|after:KILL"
run_install "$DIR" "$T/src/new.app"
expect_rc 137
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
: > "$DIR/rules"
run_install "$DIR" "$T/src/new.app"
expect_says "Found $prev"
expect_says "older copy"
expect_rc 0
[ -n "$prev" ] && expect_commit "$prev" OLD "the left-over copy" || bad "the leftover is gone"
finish_case

# --- the owner's app must be exactly as it was ---------------------------------------------------
# ===== Fix round 1 =====================================================================================

# --- IG-I1: a signal at any moment, even just as the clean-up starts ------------------------------
begin "a signal pending when the final check fails: the old app comes back, and it says so"
install_old
rule "codesign|--verify --strict */apps/Frog.app|1|before:HUP"
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "the old app was restored"
expect_commit "$(dest)" OLD "the old app"
expect_no_junk
finish_case

STRESS="${STRESS_TRIES:-30}"
begin "two signals 50 to 400 microseconds apart as the clean-up starts ($STRESS tries): never no Frog without a word"
main_dir="$DIR"; lost=0
for i in $(seq 1 "$STRESS"); do
    DIR="$T/c${CASES}x$i"; mkdir -p "$DIR/apps"; : > "$DIR/rules"
    install_old
    us=$((50 + (i * 53) % 351))
    sig=HUP; [ $((i % 3)) = 1 ] && sig=TERM; [ $((i % 3)) = 2 ] && sig=INT
    # the failing command is install.sh's own child, so it wakes the moment the command ends
    rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|failsig:$sig:$us"
    run_install "$DIR" "$T/src/new.app"
    prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
    if [ "$(commit_of "$(dest)")" = OLD ] && [ -z "$prev" ]; then :                                   # the old app is back
    elif [ -n "$prev" ] && case "$OUT" in *"$prev"*) true ;; *) false ;; esac; then :                 # or it says where it is
    else lost=$((lost + 1)); bad "try $i ($sig, ${us} us apart): no old app at Frog.app, and no word on where it is. Frog.app is '$(commit_of "$(dest)")', kept: '${prev##*/}'"; fi
    case "$OUT" in *"was restored"*) [ "$(commit_of "$(dest)")" = OLD ] || bad "try $i: says restored, but Frog.app is '$(commit_of "$(dest)")'" ;; esac
done
DIR="$main_dir"
echo "      ($STRESS tries, $lost lost)"
finish_case

# --- IG-I2: only delete what this run put there --------------------------------------------------
begin "something that appears at the destination while installing is not deleted"
install_old
rule "mv|*/apps/Frog.app */.Frog-previous-*.app|1|after:plant"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_not_says "was restored"
[ -f "$(dest)/foreign.txt" ] || bad "what appeared at Frog.app was deleted"
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
[ -n "$prev" ] && expect_commit "$prev" OLD "the kept old app" || bad "the old app is not kept"
expect_says "left alone"
finish_case

# --- IG-I3: do not say a Frog was stopped when it was only asked ------------------------------------
begin "Ctrl-C while waiting for a Frog that ignores the request: it does not say the Frog was stopped"
make_app "$DIR/deaf.app" OLD "" deaf; ditto "$DIR/deaf.app" "$(dest)"
start_prog "$(dest)"; P=$LASTPID
rule "sleep|0.2|1|before:INT"
run_install "$DIR" "$T/src/new.app"
expect_rc 130
expect_says "asked to stop"
expect_not_says "was stopped"
expect_alive "$P" "the program that ignores the request"
expect_commit "$(dest)" OLD "the old app"
finish_case

begin "a Frog that will not stop: nothing is changed and it says so"
make_app "$DIR/deaf.app" OLD "" deaf; ditto "$DIR/deaf.app" "$(dest)"
start_prog "$(dest)"; P=$LASTPID
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "Frog did not stop; nothing was changed"
expect_alive "$P" "the program that ignores the request"
expect_commit "$(dest)" OLD "the old app"
expect_no_junk
finish_case

# --- IG-I5: the wider rule of the real run, listed only -----------------------------------------------
begin "the stop rule of the real run (not testing) lists the right programs and stops nothing"
mkdir -p "$DIR/apps" "$DIR/elsewhere1" "$DIR/elsewhere2" "$DIR/elsewhere3"
install_old; start_prog "$(dest)"; PA=$LASTPID                               # running from DEST
make_app "$DIR/elsewhere1/Frog.app" OLD;                    start_prog "$DIR/elsewhere1/Frog.app"; PB=$LASTPID   # this project's id, elsewhere
make_app "$DIR/elsewhere2/Frog.app" OLD "com.example.other"; start_prog "$DIR/elsewhere2/Frog.app"; PC=$LASTPID   # another id
make_app "$DIR/elsewhere3/Frog.app" OLD;                    start_prog "$DIR/elsewhere3/Frog.app"; PD=$LASTPID   # id unreadable: app deleted
sleep 0.7; rm -rf "$DIR/elsewhere3/Frog.app"; sleep 1
listed_real="$(frog_pids "$(dest)" 0 | tr '\n' ' ')"
listed_test="$(frog_pids "$(dest)" 1 | tr '\n' ' ')"
has() { case " $1" in *" $2 "*) return 0 ;; *) return 1 ;; esac; }
has "$listed_real" "$PA" || bad "not testing: the program running from DEST is not listed"
has "$listed_real" "$PB" || bad "not testing: this project's Frog running from another place is not listed"
has "$listed_real" "$PC" && bad "not testing: a program with another identifier is listed"
has "$listed_real" "$PD" && bad "not testing: a program whose identifier cannot be read is listed"
has "$listed_test" "$PA" || bad "testing: the program running from DEST is not listed"
has "$listed_test" "$PB" && bad "testing: a program from another place is listed"
for p in "$PA" "$PB" "$PC" "$PD"; do alive "$p" || bad "listing stopped process $p"; done
kill -KILL "$PA" "$PB" "$PC" "$PD" 2>/dev/null
finish_case

# --- IG-M1: a name that is already taken ---------------------------------------------------------------
begin "a leftover with the same process number as this run is not touched, and the old app is not moved inside it"
install_old
rule "ditto|*|1|plantprev"
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_commit "$(dest)" NEW "the new app"
left="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
[ -f "$left/marker" ] || bad "the leftover with the same number was changed or removed"
[ "$(ls -A "$left" | tr '\n' ' ')" = "marker " ] || bad "something was moved into the leftover: $(ls -A "$left" | tr '\n' ' ')"
finish_case

# --- IG-M2: interrupted after the new Frog is in place ---------------------------------------------------
begin "interrupted while the old copy is being deleted: it says the new Frog is installed"
install_old
rule "rm|-rf -- */.Frog-previous-*.app|1|after:INT"
run_install "$DIR" "$T/src/new.app"
expect_rc 130
expect_says "new Frog is installed"
expect_not_says "was restored"
expect_not_says "Installed:"
expect_commit "$(dest)" NEW "the new app"
expect_checks_pass "$(dest)"
finish_case

begin "success, but the old copy cannot be deleted: it says where it is kept"
install_old
rule "rm|-rf -- */.Frog-previous-*.app|all|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_says ".Frog-previous-"
expect_says "you can delete it"
expect_commit "$(dest)" NEW "the new app"
expect_last_line "Installed: the new Frog is at $(dest) and passed its check."
finish_case

begin "success with the terminal gone (every write fails): same exit code, same result"
install_old
CLOSED_OUTPUT=1 run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_commit "$(dest)" NEW "the new app"
expect_checks_pass "$(dest)"
expect_no_junk
finish_case

# --- IG-M3: say what was found before anything can end the run ---------------------------------------
begin "a leftover is reported even when the installed app is not this project's Frog"
make_app "$DIR/stranger.app" OLD "com.example.other"; ditto "$DIR/stranger.app" "$(dest)"
ditto "$T/src/old.app" "$DIR/apps/.Frog-previous-424242.app"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "is not this project's Frog; leaving it alone"
expect_says "Found $DIR/apps/.Frog-previous-424242.app"
expect_commit "$(dest)" OLD "the stranger (untouched)"
[ "$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$(dest)/Contents/Info.plist")" = "com.example.other" ] || bad "the other program's app was changed"
finish_case

# --- IG-M5: half-copied new apps from a killed run ---------------------------------------------------------
begin "a half-copied new app from a killed run is reported and removed"
install_old
mkdir -p "$DIR/apps/.Frog-new-424242.app/Contents"
run_install "$DIR" "$T/src/new.app"
expect_rc 0
expect_says "Found $DIR/apps/.Frog-new-424242.app"
expect_no_junk
finish_case

begin "a half-copied new app that cannot be removed ends the run with a FAIL line and changes nothing"
install_old
mkdir -p "$DIR/apps/.Frog-new-424242.app/Contents"
rule "rm|-rf -- */.Frog-new-424242.app|all|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "FAIL:"
expect_commit "$(dest)" OLD "the old app"
finish_case

# --- IG-M6, M7: what to do next ---------------------------------------------------------------------------------
begin "after a failure that stopped a running Frog, it says the Frog has to be opened again"
install_old; start_prog "$(dest)"; P=$LASTPID
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "the old app was restored"
expect_says "open it again"
expect_dead "$P"
finish_case

begin "when the old app cannot be put back it prints the exact command, and nothing is moved inside what is in the way"
install_old
rule "mv|*/apps/Frog.app */.Frog-previous-*.app|1|after:plant"
run_install "$DIR" "$T/src/new.app"
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
expect_says "mv -- $prev $(dest)"
expect_says "out of the way"
finish_case

# --- IG-M9: checks that earlier nothing noticed ------------------------------------------------------------------
begin "the installed app is not this project's Frog: it is left alone"
make_app "$DIR/stranger.app" OLD "com.example.other"; ditto "$DIR/stranger.app" "$(dest)"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "is not this project's Frog; leaving it alone"
[ "$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$(dest)/Contents/Info.plist")" = "com.example.other" ] || bad "the other program's app was replaced"
expect_no_junk
finish_case

begin "the copy fails its check: nothing is changed"
install_old
rule "codesign|--verify --strict */.Frog-new-*.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "the copy did not pass check-app.sh; nothing was changed"
expect_commit "$(dest)" OLD "the old app"
expect_no_junk
finish_case

begin "the source app fails its check first: nothing is copied or changed"
install_old
rule "codesign|--verify --strict */src/new.app|1|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "$T/src/new.app did not pass check-app.sh; nothing was changed"
expect_commit "$(dest)" OLD "the old app"
expect_no_junk
finish_case

# ===== Fix round 2 =====================================================================================

# The restore command: take the line from the output, check it is ours, and run it.
restore_line() { printf '%s\n' "$OUT" | grep '^mv -- ' | tail -1; }
run_restore_line() { # runs the printed command in the temporary folder only; sets bad if it is not
    local line; line="$(restore_line)"
    [ -n "$line" ] || { bad "no line starting with 'mv -- ' in the output"; return; }
    case "$line" in *"$T"/*"$T"/*) ;; *) bad "the command does not name two paths inside the test folder: $line"; return ;; esac
    case "$line" in *";"*|*"&"*|*'|'*|*'$('*|*'`'*) bad "the command is not one plain mv: $line"; return ;; esac
    ( cd "$T" && eval "$line" ) 2>&1 || bad "running the printed command failed: $line"
}

begin "the printed restore command is on its own line and, run as it stands, puts the old app back (path with a space)"
DIR="$T/c$CASES with space"; mkdir -p "$DIR/apps"; : > "$DIR/rules"
install_old
rule "codesign|--verify --strict */apps/Frog.app|1|fail"
rule "mv|*/.Frog-previous-*.app */apps/Frog.app|all|fail"
run_install "$DIR" "$T/src/new.app"
expect_rc_not0
expect_says "NOT be put back"
last="$(printf '%s\n' "$OUT" | tail -1)"
case "$last" in "mv -- "*) ;; *) bad "the last line of the output is not the command alone: $last" ;; esac
rm -rf "$(dest)"                                  # the failed new app is what is at DEST: clear it, then paste
run_restore_line
expect_commit "$(dest)" OLD "the old app, after running the printed command"
finish_case

begin "with something in the way, the printed command (after moving it aside as told) puts the old app back"
install_old
rule "mv|*/apps/Frog.app */.Frog-previous-*.app|1|after:plant"
run_install "$DIR" "$T/src/new.app"
expect_says "out of the way"
last="$(printf '%s\n' "$OUT" | tail -1)"
case "$last" in "mv -- "*) ;; *) bad "the last line of the output is not the command alone: $last" ;; esac
mv "$(dest)" "$DIR/aside"                         # what the message tells the owner to do first
run_restore_line
expect_commit "$(dest)" OLD "the old app, after running the printed command"
[ -f "$DIR/aside/foreign.txt" ] || bad "the foreign folder was lost"
finish_case

begin "a second install at the very moment of the first one's move: its checked app is not deleted by the first"
install_old
SHIM_RUN_CMD="env -u SHIM_RULES -u SHIM_PIDFILE FROG_TEST_DEST='$(dest)' '$INSTALL_SH' '$T/src/new.app' > '$DIR/b.out' 2>&1; echo \$? > '$DIR/b.rc'"
guard_dest "$(dest)" || die "refusing to build a second install command for $(dest)"
export SHIM_RUN_CMD
rule "mv|*/.Frog-new-*.app */apps/Frog.app|1|run"
run_install "$DIR" "$T/src/new.app"
unset SHIM_RUN_CMD
[ "$(cat "$DIR/b.rc" 2>/dev/null)" = 0 ] || bad "setup: the second install did not succeed: $(cat "$DIR/b.out" 2>/dev/null)"
expect_commit "$(dest)" NEW "the second install's app"
expect_checks_pass "$(dest)"
expect_rc_not0
expect_not_says "was restored"
prev="$(ls -d "$DIR"/apps/.Frog-previous-*.app 2>/dev/null | head -1)"
[ -n "$prev" ] && expect_commit "$prev" OLD "the kept old app" || bad "the old app is not kept"
finish_case

begin "nothing was left running by the tests"
stop_ours
sleep 0.3
left="$(ps -axo pid=,comm= | awk -v t="$T/" 'index($0, t) {print $1}' | tr '\n' ' ')"
[ -z "$left" ] || bad "processes still running from the test folder: $left"
finish_case

begin "the owner's /Applications/Frog.app is exactly as it was"
AFTER="$(owner_state)"
[ "$AFTER" = "$BEFORE" ] || bad "before: $BEFORE\n    after:  $AFTER"
finish_case

echo "$((CASES - FAILED)) of $CASES cases passed"
[ "$FAILED" = 0 ]
