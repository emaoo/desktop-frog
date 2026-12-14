# Desktop Frog Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Read "Milestone workflow" first: it overrides that skill's rules on parking failures, stopping and resuming.

**Goal:** Build `Frog.app`, a small pixel art frog that keeps the owner company on their Mac, through four reviewed GitHub pull requests.

**Architecture:** A Swift package with four libraries and a thin program. `FrogBrain` decides what the frog does and knows nothing about the screen. `FrogArt` turns a pose and a time into colored pixels. `FrogBody` is the see-through window. `FrogApp` connects them and runs the menu. Time and randomness are handed to the brain, so tests run whole days instantly.

**Tech Stack:** Swift 6.1 command line tools, Swift Package Manager, Swift Testing, AppKit, ServiceManagement. No full Xcode.

**Spec:** [`docs/superpowers/specs/2026-12-11-desktop-frog-design.md`](../specs/2026-12-11-desktop-frog-design.md). Where this plan and the spec disagree, the spec wins.

**Status:** approved by the owner on 2026-12-12. To begin, read [`docs/superpowers/execution-handoff.md`](../execution-handoff.md).

## Global Constraints

- macOS 15 or later, Apple silicon. Must build, test and package from the command line, without full Xcode.
- No third-party dependencies.
- **Frog itself** makes no network connections and needs no macOS permissions. If macOS asks for one on Frog's behalf, stop and ask the owner. This limits the app, not the work of building it: the git and GitHub steps the owner approves are fine.
- Never commit a password, key or token. The owner has said no other privacy checks are needed.
- Scripts refer to the certificate as `Apple Development`, so they still work after it is renewed.
- Never type a password. If macOS asks for one, for example to let `codesign` use the certificate, the owner types it.
- Copy artwork from `docs/superpowers/specs/reference/frog-poses.html`, not code. One art pixel is 4 × 4 points; the sleeping z's are 2 × 2.
- The frog jumps **only** on a click. It never takes keyboard focus by itself.
- The window extends at most 8 points beyond the current pose on any side, except during a jump.
- **Behavior timing** lives only in `Timings.swift`: how long activities last, when blinks and croaks happen, the five-minute rule, the weights, and how long a jump keeps the frog busy.
- **Animation timing** lives only in `Animator.swift`: how long a blink or croak looks, when pictures swap, and the jump's path. The jump's 3.2 s is the one number both need; a test in Task 8 checks that they match.
- Commands run from the project folder.
- **"Test, fail, build, pass"** in a step means: write the listed tests; run `swift test` and see them fail because the feature is missing; write the code; run `swift test` again and see everything pass.
- Swift does not make automatic initializers public. Any `public` type another module creates needs the `public init` shown in its task. Test targets use plain `import`, not `@testable`, so a missing one fails to compile.
- Never weaken, skip or delete a test or check to make it pass. If one is wrong, the coordinator records why, and the spec decides.
- End each commit message with a `Task: N` line.
- Steps marked **(coordinator)** are not for the task's builder.

## Behavior priorities

This is the rule the whole brain is built around. A higher row wins.

| Priority | What happens | Can interrupt |
|---|---|---|
| 1. Owner's hand | Click jumps; drag dangles | Everything except a jump or drag already under way |
| 2. Five-minute rule | 300 s without input: away sleep, **at once** | Sitting, laptop, nap |
| 3. Ordinary routine | Next activity, chosen by how active the owner is | **Nothing.** It waits until the current activity finishes |

| | Voluntary nap (`.nap`) | Away sleep (`.awaySleep`) |
|---|---|---|
| Starts | Only when the routine picks it between activities | The moment input has been absent for 300 s |
| Ends by itself | After 300 to 600 s | Never |
| Mouse or typing | Does **not** wake it | Wakes it on the next one-second check |
| Click or drag | Wakes it: jump or dangle | The movement beforehand already counts as returning |
| Mac wakes from sleep | Wakes it into sitting | Wakes it into sitting |
| Afterward | Sitting or laptop, by the weights | Always a new sitting period, no jump |

A nap that reaches 300 s without input **becomes** an away sleep. The picture doesn't change or restart; only the wake rule does.

### Timing allowances

The frog checks the time about once a second, so nothing happens at an exact instant. A trial timer on this Mac ran 0.97 to 1.09 s apart over 75 checks. That was an idle test program, so the real app gets more room.

| Where | Allowance |
|---|---|
| Brain tests, with a made-up clock | Checks are exactly 1 s apart, so an event may land up to 1 s after it is due. A jump ends at exactly 3.2 s because the test checks then. |
| Real app and log checker | `Timings.checkAllowance`, 2 s after the limit and never before it. These are real seconds, so `--speed` does not shrink them. |

So in the real app, away sleep begins at 300 to 302 s without input, the frog wakes within 2 s of input, and an activity lasts 300 to 602 s. At `--speed 60` those are 5 to 7 s, 2 s, and 5 to 12 s.

If two checks are ever more than 2 s apart, the app logs `late` with the gap. The log checker extends the time limit for that one activity by the extra gap, and reports how often this happened. It never excuses a wrong reason, such as input waking a nap.

## Review Focus

Situations the spec implies that are most likely to bite, each tested in the task named:

1. The lid closes mid-nap and opens hours later: one calm sitting frog, with no burst of queued-up blinks, croaks or activities (Task 7).
2. A monitor is unplugged or the resolution changes while running: the frog returns to the starting corner, never off screen (Task 10).
3. The app is opened while already running: still one frog, and it is shown if it was hidden (Task 3).
4. The owner turns the startup setting off in System Settings: the menu shows the real setting, not a remembered one (Task 3).
5. The saved position is damaged or nonsense: the frog starts in the corner instead of crashing (Task 10).

## File Structure

| Path | Responsibility |
|---|---|
| `Package.swift` | Libraries `FrogBrain`, `FrogArt`, `FrogBody` (uses Art and Brain), `FrogApp` (uses all); program `Frog`; a test target for each library |
| `Sources/FrogBrain/` | `Timings`, `Activity` (activities, events, reasons), `ActivityMeter`, `SeededRandom`, `Brain` |
| `Sources/FrogArt/` | `Sprites` (grids, colors), `Frame`, `Animator`, `PoseSheet` |
| `Sources/FrogBody/` | `Placement` (pure geometry), `PointerGesture`, `FrogPanel`, `FrogView` |
| `Sources/FrogApp/` | `Launcher`, `AppController`, `AppParts`, `FrogMenu`, `LoginItem`, `InputReader`, `PositionStore`, `LaunchOptions`, `EventLog`, `LogChecker` |
| `Sources/Frog/main.swift` | One line: `exit(Launcher.run(CommandLine.arguments))` |
| `App/Info.plist` | App settings |
| `scripts/` | `build-app.sh`, `check-app.sh`, `check-running.sh`, `install.sh`, `measure.sh` |
| `CLAUDE.md` | Tells any new Claude session to follow "Resuming" below |
| `docs/progress.md` | Where the build is right now |
| `docs/build-record.md` | Start of the record: planning history, then links to each milestone's record |
| `docs/record/milestone-N.md` | Agents, decisions and checks for that milestone, in date order |
| `docs/reviews/milestone-N.md` | Every reviewer finding and what happened to it |
| `docs/evidence/milestone-N/` | Command output, measurements and pictures |

## Milestone workflow

*For the coordinator. Task builders don't need this section.*

| Milestone | Branch | What the owner sees in the pull request | Tasks |
|---|---|---|---|
| **M1. On the screen** | `m1-on-screen` | A real, signed app: a still frog in the corner, with a working menu and startup setting | 1–3 |
| **M2. Alive** | `m2-artwork` | Every pose, moving, for approval of the look | 4–5 |
| **M3. A life of its own** | `m3-routine` | It sits, works, naps, croaks and notices when they leave | 6–8 |
| **M4. Yours** | `m4-touch` | Click, drag, remembered position, measurements, final checks | 9–12 |

M1 comes first because it tests the three things most likely to go wrong: signing, startup, and controlling the app on the real screen.

### Who does what

| Role | Does | Never does |
|---|---|---|
| Coordinator (the main Claude session) | Assigns work, keeps the record, opens pull requests | Writes or fixes app code |
| Builder (new agent per task) | Writes tests and code, commits | Judges its own work; starts other agents |
| Task reviewer (new agent per task) | Checks the change against the task and the spec | Edits code |
| App evaluator (new agent per milestone) | Runs the real app through the checks below | Edits code; reads the builder's claims first |
| Milestone reviewer (new agent, most capable model) | Reviews the whole pull request | Edits code |
| Owner | Reviews and merges | |

### Autonomous within a milestone, waiting between milestones

The owner decided this: **Claude doesn't start the next milestone until the owner has approved the current one.**

- **Within a milestone**, Claude builds, tests, reviews and fixes without stopping between tasks. This is the long-running part.
- **At the end of a milestone**, Claude opens the pull request, tells the owner what to look at, and waits. It doesn't start, prepare or assign any later work while waiting.
- If the owner asks for changes, they go through the same build, review and check cycle on the same pull request. Then Claude waits again.
- **Approval** means the owner says so in chat or merges the pull request. Silence, a comment, or an answer to a different question isn't approval. The owner merges; the next branch then starts from the updated `main`. If they approve but haven't merged, Claude asks them to merge first.
- Checks that need the owner, or would take over their mouse or keyboard, are saved up and asked for together.

**Within a milestone, Claude stops only when:**

1. it needs a password, a new permission, a download, a change to anything marked [owner], or approval for something this plan doesn't cover
2. everything left in the milestone needs the owner or depends on blocked work

The Mac must be awake and the Claude app open for work to continue.

### Fixing, and what happens when fixing fails

Findings go back to the builder word for word. It fixes them, then a separate agent checks each one again, for at most **five rounds**. Findings from the app evaluator and milestone reviewer use the same loop and limit.

A **blocking failure** is a failed test, a failed real Mac check, a spec requirement that isn't met, or a reviewer finding rated Critical or Important. If one is still open after round five:

- It is marked **BLOCKED** in `docs/progress.md`, the milestone's record and its review file, with what was expected, what happens instead, and what each round tried.
- The task and milestone are **not complete**. The pull request stays a draft, its title begins `[Blocked]`, and the failure is the first thing in it.
- Claude cannot waive it, reword the requirement, lower its rating, or call it done. This replaces the skill's rule that lets the coordinator set such findings aside.
- Tasks that depend on it don't start. Independent ones in the same milestone continue. The next milestone waits for the owner, as always.
- Claude tells the owner at once, with options. **Only the owner can accept a failure**, by saying so in chat. It is then recorded as "accepted by the owner", never as passed. Merging is not the same as accepting.

If the coordinator thinks a finding is *wrong*, a second new reviewer decides from the evidence. If that reviewer disagrees with the coordinator, the finding stands. Minor findings may wait, and are listed in the pull request.

Every requirement and check has one of these results: **passed**, **failed**, **blocked**, **not tested**, or **accepted by the owner**. Only "passed" is a pass.

### Resuming

A session can end at any time: a restart, a usage limit, or the startup test itself. Agents don't survive it. An agent's work counts only if its commit or review file exists.

`docs/progress.md` is updated and committed at every change of state, and pushed at least once per task. It has one row per task and per milestone step:

`item | branch | state | start commit | last reviewed commit | fix round | depends on | next action`

States: `not started`, `building`, `in review`, `fixing`, `waiting for owner`, `blocked`, `accepted by the owner`, `done`.

**Reread, in this order:**

1. `CLAUDE.md`, then this whole plan and the spec
2. `docs/progress.md`, on the highest-numbered milestone branch, or on `main` if that branch is merged
3. The current milestone's record and review file
4. The subagent skill, loaded again, and its ledger and reports in `.superpowers/sdd/`
5. `git status`, `git log --oneline -20`, `git branch -vv`, and each open pull request with its comments

**Check that it's true.** Every task marked `done` must have commits with its `Task: N` line and a clean review on file, and `swift test` must pass. Where sources disagree, commits beat `progress.md`, which beats the ledger. Correct `progress.md` before going on.

**Choose the next action.** If the session ended for the startup test, record that result first (R4 or R5), before opening or closing Frog. Then take the first that applies:

1. A milestone's pull request is open and the owner hasn't approved it: make any changes they asked for, otherwise **wait**. Start nothing new.
2. A task is `in review`: review it again from its start commit.
3. A task is `fixing`: continue at the recorded round. The count never starts over.
4. A task is `building`: never discard uncommitted work. Give it to a new builder with the task brief and report.
5. A milestone has unfinished end steps: do the first one.
6. Otherwise, in the current milestone, or the next one if the owner has approved and merged the current one: the lowest-numbered `not started` task whose dependencies are all `done` or `accepted by the owner`.

Then write a "resumed" entry in the record, tell the owner which task is next and why, and continue. The restart in M1 is the first real test of this, so record how it went.

### Every milestone ends the same way

1. Commit everything. `swift test` passes. Build both apps, check each with `scripts/check-app.sh APP COMMIT`, and copy the real one to `build/milestones/MN/Frog.app`. That commit is the milestone's **app commit**.
2. The app evaluator runs the milestone's real Mac checks. Failures go through the fix loop, then are run again.
3. The milestone reviewer reviews the whole branch. Findings go through the fix loop. If app code changed, repeat steps 1 and 2 for whatever it could affect.
4. Save decisions, findings and evidence in `docs/`, and commit. The superpowers workspace isn't in git, so copy out anything worth keeping. Keep that workspace until M4 is merged, because all four milestones share it.
5. Push, and open the pull request. It contains: what to look at, how to try it, every check result including failed, blocked and not tested, decisions made, and anything put off. Post the reviewer's findings as a comment that begins "Review by a Claude reviewer agent". It stays a draft while anything is blocked.
6. Tell the owner in chat what to look at, which app to open, and which checks need them.
7. **Wait for the owner's approval.** Claude never merges into `main`. After the owner approves and merges, start the next branch from the updated `main`.

If any later fix changes app code, every check it could affect is run again. Evidence always names the commit it was made from.

Evidence and notes are committed after the app commit, so the branch's last commit is usually newer. The app commit still stands if `git diff --quiet APP_COMMIT HEAD -- Sources App Package.swift scripts/build-app.sh` shows no difference. Otherwise, rebuild and start again from step 1.

### Which app is launched

Three kinds of copy exist, all made from the same app commit:

- **Frog Dev**, `build/Frog Dev.app`: for agents' testing. It has its own name, settings and log.
- **The milestone copy**, `build/milestones/MN/Frog.app`: kept for installing. It is never opened from there, because macOS would confuse it with the installed Frog.
- **The installed Frog**, `/Applications/Frog.app`: the owner's. Only this one is used for startup and everyday use.

| Milestone | Frog Dev | Installed Frog | Consent to install |
|---|---|---|---|
| M1 | R3 | M1 build: R1, R2, R4–R6 | Covered by approving this plan |
| M2 | R2, R7 | Not touched; still M1 | None needed. The owner can try M2 by opening Frog Dev. |
| M3 | R2, R8, R10 | M3 build: R1, R9 | **Asked separately in chat**, see below |
| M4 | While fixing only | M4 build: all of R1–R17 and the measurements | **Asked separately in chat** |

Also run R1 on every milestone copy; it doesn't need to be opened for that.

**Before every check that opens an app:** run `check-app.sh APP APP_COMMIT`, open it, run `check-running.sh NAME APP_COMMIT`, and put both results in the evidence. If either fails, the check hasn't been run. If the owner's Frog is running, ask them to hide or quit it first, so two frogs aren't mixed up.

### The owner's M3 session (R9)

1. Finish R1, R2, R8, R10 and the milestone review first, so the owner isn't given a build with known faults. Open the pull request with R9 marked **not tested**.
2. Ask in chat: "May I replace the Frog in your Applications folder with the M3 build, restart it, and keep a log while you use your Mac normally for two hours or more, including one hands-off break of 6 to 9 minutes, on the charger with the lid open?" The break has limits on both sides: the frog needs 5 minutes without input to fall asleep, and after 10 minutes this Mac's display sleeps and the Mac soon after. If the Mac sleeps, the frog wakes because the Mac woke, and that away sleep doesn't count. Also tell them: don't quit or reopen Frog or restart the Mac, because a reopened Frog keeps no log; hiding it is fine; clicking it does nothing until M4; if it's lost after a monitor is unplugged, choose Hide, then Show. State the commit, what the log contains (what the frog did and when there was input, never what was typed), and how to stop. **Approving this plan, or an earlier milestone, isn't consent to this.**
3. Only after a yes: ask whether "Open When Mac Starts" is on now. Run `scripts/install.sh build/milestones/M3/Frog.app`, then `check-app.sh` on the installed copy. `mkdir -p build/logs`, then `open /Applications/Frog.app --args --log "$PWD/build/logs/m3-session.log"`: the path must be complete, because an app opened this way starts in `/`. Run `check-running.sh Frog APP_COMMIT`, see that the log is being written, and tell the owner it has started.
4. During the session, agents send no clicks or keys and don't replace the app, because that would count as the owner's input.
5. The owner says when they're done. Leave Frog running and run `/Applications/Frog.app/Contents/MacOS/Frog --check-log "$PWD/build/logs/m3-session.log"`. "No rule broken" isn't enough: it must also report the app commit, `Speed: 1.0`, two hours or more, at least one nap with input, and at least one away sleep that the owner's return ended, as R9 says. Look into any late check or quiet end longer than about a minute (M3 decision 29). If it says the app was stuck but something was written meanwhile, first find out whether macOS slowed the app; that can make an honest log look bad (M3R-M1). Ask the owner whether "Open When Mac Starts" is still as it was. Never commit the log: it shows when they used the Mac. Record the result, update the pull request, and wait for approval.

If the owner says no or not now, R9 stays **not tested**, and M3 waits. If a later fix could affect the routine, ask again for a new session with the new build.

### The record

The current milestone's file in `docs/record/` gets an entry as each thing happens: agent started or returned (role, model, assignment, result), skill loaded (and why), decision (options, choice, reason), review finding, and check (command, commit, actual result). `docs/build-record.md` begins with the planning history already in the spec and links to these files. Failed attempts stay in. Continuing under an already-loaded skill is not an event.

### What the owner will be asked to do

| When | What |
|---|---|
| Before starting (done 2026-12-12) | Approve this plan. That covers creating a **private** GitHub repository named `desktop-frog`, pushing to it, opening pull requests and comments, and installing M1's `Frog.app` into Applications. It doesn't approve any later milestone. |
| M1, when asked | Allow the screen-control tool to use Frog, Frog Dev and TextEdit. Enter the Mac password if `codesign` asks. Do the startup test whenever convenient; it needs a logout and a restart. Afterward, open this project in Claude and say "resume the frog build". |
| M2 | Approve the look. |
| M3 | When asked, agree to install the M3 build. Then use the Mac normally with it for two hours or more, including one break of at least six minutes. |
| M4 | When asked, agree to install the M4 build. Use it normally for four hours or more, try it by hand, then repeat the restart test with the final version. |
| Every milestone | Review, approve and merge when ready. Claude waits until then. |

## Real Mac checks

*The app evaluator follows these exactly and records a result with evidence, using the result words above.*

"Which app is launched" above says which copy each check uses. The commands below say `Frog`; for Frog Dev, use `FrogDev`.

If the evaluator agent can't use the screen-control tool, the coordinator performs the steps and the evaluator judges the evidence. If the tool can't control the frog at all, the owner does those checks by hand and the record says so.

| ID | From | Check | Passes when |
|---|---|---|---|
| R1 | All | **Signing.** Run `scripts/check-app.sh APP APP_COMMIT` on the milestone copy, and on the installed Frog where it is used | `codesign --verify --strict` exits 0; the signature lists an `Apple Development` authority and a team; it is not ad hoc. Then append one byte to a *copy's* program: the script must fail on that copy. |
| R2 | All | **It really runs.** Open the app from Finder | Frog visible in the corner within 3 s, no Dock icon, no window, no permission prompt |
| R3 | M1 | **Screen-control tool.** Capture the frog, then open its menu | The capture shows the frog and the menu responds. Otherwise record what failed and use the fallback above. |
| R4 | M1, M4 | **Startup, off (the control).** Setting off, "Reopen windows" unticked, log out and back in | Frog not running 2 min after login |
| R5 | M1, M4 | **Startup, on.** Owner turns it on in the menu, sees Frog in System Settings › General › Login Items, unticks "Reopen windows", restarts and doesn't open Frog | Frog appears by itself. `ps -o lstart= -p $(pgrep -x Frog)` is later than the login time from `who` and within 2 min of it. |
| R6 | M1 | **Startup, real setting.** Turn Frog off in System Settings, reopen the menu | The checkmark is gone |
| R7 | M2 | **Looks right.** Compare the pose sheet, and each pose on the real screen, with the reference | Same shapes and colors, hard edges, body doesn't shift between poses |
| R8 | M3 | **Routine.** Run at `--speed 60` for 5 min with input going, then stop all input for 10 s, then resume | All three activities and a croak seen; sleeps 5 to 7 s after the last input; wakes to sitting within 2 s of input, without a jump |
| R9 | M3, M4 | **Nap versus away sleep at normal speed.** Owner's session of two hours or more with `--log`, then `Frog --check-log FILE` | No rule broken. Log has at least one nap with input during it that did not wake the frog, and one away sleep that began at 300 to 302 s without input and ended within 2 s of input. If either didn't occur, run longer. |
| R10 | M3, M4 | **Focus.** With TextEdit in front, type 500 known characters while the frog runs at `--speed 60` | All 500 arrive in order, and the log has no `becameActive` event |
| R11 | M4 | **Click.** Click the frog while sitting, on its laptop and napping; click twice quickly | One jump with a heart each time, then sitting. Clicking back into TextEdit, typing works. |
| R12 | M4 | **Drag.** Drag by its head, its feet and an empty corner; drop it mid-screen, on the Dock, and past a screen edge | Follows the pointer, stays where dropped, always fully on a screen, drawn in front of the Dock |
| R13 | M4 | **Out of the way.** Click 12 points outside each side of the frog, over a TextEdit window | TextEdit receives every click |
| R14 | M4 | **Spaces.** Switch desktops, then make an app full screen | On every desktop, absent in full screen |
| R15 | M4 | **Memory.** Drop it somewhere, quit and reopen | Same position |
| R16 | M4 | **Quiet when unseen.** Hide the frog, then separately sleep the display; watch the log for 30 s each | No `drew` events |
| R17 | M4 | **Reduce Motion.** Owner turns it on; click the frog | Still poses; happy face and heart with no jump |

## Tasks

### Task 1: Project, signing and app bundle

**Files:** Create `.gitignore`, `CLAUDE.md`, `Package.swift`, `App/Info.plist`, `Sources/Frog/main.swift`, `Sources/FrogApp/Launcher.swift`, `Sources/FrogApp/AppController.swift`, `Sources/FrogApp/LaunchOptions.swift`, `Tests/FrogAppTests/LaunchOptionsTests.swift`, `scripts/build-app.sh`, `scripts/check-app.sh`, `scripts/check-running.sh`, `scripts/install.sh`, `docs/progress.md`, `docs/build-record.md`, `docs/record/milestone-1.md`. Add each other library to `Package.swift` when its task arrives.

**Interfaces:**
- Produces `build/Frog.app`, `build/Frog Dev.app`, and in `FrogApp`:

```swift
public struct LaunchOptions: Equatable, Sendable {
    public var speed: Double; public var log, poseSheet, checkLog: String?
    public init(_ arguments: [String]) throws          // without the program's own name
}
public enum Launcher { @MainActor public static func run(_ arguments: [String]) -> Int32 }   // full arguments; returns the exit code
@MainActor public final class AppController: NSObject, NSApplicationDelegate { public override init() }   // replaced in Task 3
```

- [ ] **Step 1: Set up git (coordinator).** `git init -b main`. Set this repository's author to the GitHub account name and its `noreply` address. `.gitignore`: `.build/`, `build/`, `.superpowers/`, `.DS_Store`, `*.log`. Write `CLAUDE.md` (under 20 lines: what this is, and "to continue the build, follow *Resuming* in the plan"), `docs/progress.md` with every task and milestone step, and the record. Commit them with the spec, reference files, plan and execution handoff as "Add design and plan". Then create branch `m1-on-screen`. Nothing is published yet.
- [ ] **Step 2: Write the failing tests**

```swift
@Test func normalLaunchHasNoDevelopmentOptions() throws {
    let o = try LaunchOptions([])
    #expect(o.speed == 1 && o.log == nil && o.poseSheet == nil && o.checkLog == nil)
}
@Test func readsSpeedAndLog() throws {
    let o = try LaunchOptions(["--speed", "60", "--log", "a.log"])
    #expect(o.speed == 60 && o.log == "a.log")
}
@Test(arguments: [["--speed", "0"], ["--speed", "-1"], ["--speed", "fast"], ["--speed"], ["--what"]])
func rejectsBadOptions(_ a: [String]) { #expect(throws: (any Error).self) { try LaunchOptions(a) } }
```

- [ ] **Step 3:** Run `swift test`. Expected: fails to compile, `LaunchOptions` not found. Implement it, and an `AppController` that only starts. Also accept `--pose-sheet PATH` and `--check-log PATH`. Expected: all pass.
- [ ] **Step 4: `App/Info.plist`:** `CFBundleIdentifier` `local.desktop-frog`, `CFBundleName` and `CFBundleExecutable` `Frog`, `CFBundlePackageType` `APPL`, `CFBundleShortVersionString` `0.1.0`, `CFBundleVersion` `1`, `LSMinimumSystemVersion` `15.0`, `LSUIElement` true, `LSMultipleInstancesProhibited` true, `NSHighResolutionCapable` true.
- [ ] **Step 5: `scripts/build-app.sh`:** release build, assemble `build/Frog.app`, write the full git commit into its `Info.plist` as `FrogBuildCommit` (with `-modified` added if anything outside `docs/` is uncommitted), then `codesign --force --timestamp=none --sign "Apple Development" build/Frog.app`. If signing fails, exit with an error; **never fall back to an unsigned or ad hoc app**. With `--dev` it makes `build/Frog Dev.app` instead: identifier `local.desktop-frog.dev`, name `Frog Dev`, program name `FrogDev`, signed the same way. `scripts/install.sh [APP]` (default `build/Frog.app`): quit a running Frog and wait until it has ended, replace `/Applications/Frog.app`, run `check-app.sh` on it. If something other than this project's Frog is at that path, stop.
- [ ] **Step 6: `scripts/check-app.sh APP [COMMIT]` and `scripts/check-running.sh NAME COMMIT`.** The first checks that `codesign --verify --strict` exits 0, that the signature lists an `Apple Development` authority and a team and is not ad hoc, and that `plutil -lint` accepts the app settings. With `COMMIT`, it also checks that `FrogBuildCommit` is exactly that commit. It prints one `PASS` or `FAIL` line each, and exits 1 on any failure. `spctl --assess` is **not** a pass condition: Apple's public-download check is expected to reject an app signed only for development, and this app is never downloaded. Record its output for information.

  `check-running.sh` proves that the *running* frog is the build we think it is. It finds exactly one process with that name, takes its app's path from `ps -o comm=`, checks that app's `FrogBuildCommit`, and checks that the process started after the app's program file was put there. That last part catches an old copy still running after its file was replaced.
- [ ] **Step 7:** Run `scripts/build-app.sh && scripts/check-app.sh build/Frog.app`, then the same for `--dev`, giving the current commit each time. Expected: all `PASS`; with a wrong commit, `FAIL`. Then copy the app to a temporary folder, append one byte to the copy's program, and check the copy. Expected: `FAIL`, exit 1.
- [ ] **Step 8: Commit** "Add project and signed app bundle"
- [ ] **Step 9: Publish (coordinator), only after this task passes review.** `gh repo create desktop-frog --private --source .`, verify `gh repo view --json visibility` prints `PRIVATE`, and push `main` and `m1-on-screen`. *(Done 2026-12-12. On 2026-12-14 the owner decided to make the repository public, so don't set it back to private.)*

### Task 2: A still frog in the corner

**Files:** Create `Sources/FrogArt/Sprites.swift`, `Sources/FrogArt/Frame.swift`, `Sources/FrogBody/Placement.swift`, `Sources/FrogBody/FrogPanel.swift`, `Sources/FrogBody/FrogView.swift`; tests `SpritesTests`, `PlacementTests`. Modify `Package.swift`, `AppController.swift`.

**Interfaces:**
- Produces, in `FrogArt`. A *cell* is half an art pixel, 2 points. `x` is measured from the sitting frog's left edge and `bottom` up from its feet, both in cells:

```swift
public struct RGB: Equatable, Sendable { public let r, g, b: UInt8; public init(r: UInt8, g: UInt8, b: UInt8) }
public enum Sprites { public static let idle: [String]; public static func color(_ c: Character) -> RGB? }
public struct Layer: Equatable, Sendable {
    public var rows: [String]; public var x, bottom, pixel: Int      // pixel: 2 normal, 1 for z's
    public init(rows: [String], x: Int, bottom: Int, pixel: Int = 2)
}
public struct CellRect: Equatable, Sendable {
    public var minX, minY, maxX, maxY: Int
    public init(minX: Int, minY: Int, maxX: Int, maxY: Int)
    public func union(_ o: CellRect) -> CellRect
}
public struct Frame: Equatable, Sendable {
    public var layers: [Layer]; public var bounds: CellRect { get }  // layers draw in order, the last on top
    public init(layers: [Layer])
}
```

- Produces, in `FrogBody`. An *anchor* is the screen point at the sitting frog's bottom left, its feet:

```swift
public struct ScreenInfo: Equatable, Sendable { public var frame, visible: CGRect; public init(frame: CGRect, visible: CGRect) }
public enum Placement {
    public static let frogSize = CGSize(width: 80, height: 56)
    public static func start(on main: ScreenInfo) -> CGPoint
    public static func windowFrame(anchor: CGPoint, bounds: CellRect) -> CGRect
}
@MainActor public final class FrogPanel: NSPanel { public init(); public func show(_ frame: Frame, bounds: CellRect, anchor: CGPoint) }
```

- [ ] **Step 1: Write the failing tests**

```swift
let screen = CGRect(x: 0, y: 0, width: 1710, height: 1107)
@Test func startsAboveABottomDock() {
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 0, y: 65, width: 1710, height: 1004))) == CGPoint(x: 1590, y: 65))
}
@Test func startsBesideARightDock() {
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 0, y: 0, width: 1640, height: 1069))) == CGPoint(x: 1520, y: 0))
}
@Test func startsOnTheBottomEdgeWithALeftOrHiddenDock() {
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 70, y: 0, width: 1640, height: 1069))) == CGPoint(x: 1590, y: 0))
    #expect(Placement.start(on: .init(frame: screen, visible: CGRect(x: 0, y: 0, width: 1710, height: 1069))) == CGPoint(x: 1590, y: 0))
}
@Test func windowMovesButTheBodyDoesNot() {
    let a = CGPoint(x: 100, y: 50)
    #expect(Placement.windowFrame(anchor: a, bounds: .init(minX: -24, minY: 0, maxX: 40, maxY: 28)) == CGRect(x: 52, y: 50, width: 128, height: 56))
}
@Test func idleSpriteIsTwentyByFourteen() {
    #expect(Sprites.idle.count == 14 && Sprites.idle.map(\.count).allSatisfy { $0 <= 20 })
}
```

  Also `artMatchesTheApprovedReference`: read `frog-poses.html` from the repository, extract the `const idle=[…]` strings and the `pal` colors, and expect them to equal `Sprites`.
- [ ] **Step 2: Test, fail, build, pass.** Draw each pixel as a filled square with antialiasing off.
- [ ] **Step 3: Panel settings.** Borderless, `.nonactivatingPanel`, clear and not opaque, no shadow, `hidesOnDeactivate = false`, level one above `.dockWindow`, `collectionBehavior` `[.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]`. Set `ignoresMouseEvents = false` explicitly so empty pixels inside the window still receive clicks. Override `constrainFrameRect` to return its input, so the laptop may hang off a screen edge without moving the body.
- [ ] **Step 4:** Show the idle frog on launch. Build, sign and open it; confirm `pgrep -x Frog` finds one process. A separate agent checks how it looks later.
- [ ] **Step 5: Commit** "Show a still frog above the Dock"

### Task 3: Menu and opening at startup

**Files:** Create `Sources/FrogApp/LoginItem.swift`, `Sources/FrogApp/FrogMenu.swift`, `Sources/FrogApp/AppParts.swift`; tests `FrogMenuTests`, `AppControllerTests`. Modify `AppController.swift`, `Launcher.swift`.

**Interfaces:**

```swift
public enum LoginStatus: Equatable { case off, on, needsApproval }
@MainActor public protocol LoginService { var status: LoginStatus { get }; func turnOn() throws; func turnOff() throws; func openSettings() }
public final class SystemLoginService: LoginService { public init() }   // wraps SMAppService.mainApp; notRegistered and notFound are .off
@MainActor public final class FrogMenu: NSObject, NSMenuDelegate {
    public init(login: LoginService, isHidden: @escaping () -> Bool, toggleHidden: @escaping () -> Void, quit: @escaping () -> Void)
    public let menu: NSMenu
}
@MainActor public struct AppParts {                  // everything the app gets from outside, so tests can replace it
    public var login: LoginService
    public init(login: LoginService)
    public static func live(_ options: LaunchOptions) throws -> AppParts
}
@MainActor public final class AppController: NSObject, NSApplicationDelegate {
    public init(parts: AppParts)
    public private(set) var isHidden: Bool
    public func toggleHidden()
}
```

Later tasks add fields to `AppParts`, and to its `init` and `live`. `AppController` and `Launcher` signatures don't change again. The test target has one helper, `AppParts.fake()`, updated with each new field.

- [ ] **Step 1: Write the failing tests** using a fake `LoginService`:
  - `menuHasThreeItemsInOrder`: titles are `Hide Frog`, `Open When Mac Starts`, `Quit Frog`, ignoring separators.
  - `hideBecomesShow`: with `isHidden` true, the first title is `Show Frog`.
  - `checkmarkFollowsTheRealSetting`: open the menu with status `.on`, expect `.on`; change the fake to `.off` directly, reopen, expect `.off`. The setting is never stored by the app.
  - `needsApprovalOpensSettings`: with `.needsApproval`, choosing the item calls `openSettings()`, and the title is `Open When Mac Starts (Allow in System Settings…)`.
  - `failureLeavesItOff`: `turnOn()` throws; the checkmark stays off and the app keeps running.
  - `reopeningShowsAHiddenFrog`: hide, call `applicationShouldHandleReopen`, expect `isHidden == false`.
- [ ] **Step 2: Test, fail, build, pass.** Rebuild the menu's state in `menuWillOpen`. The menu bar icon is the idle sprite's outline as an 18-point template image. Hidden is not remembered across launches.
- [ ] **Step 3: Commit** "Add menu and startup setting"
- [ ] **Step 4: Milestone M1 (coordinator).** Checks R1–R6. The evaluator does R1–R3 before the pull request opens. R4–R6 need the owner, so the pull request lists them step by step as **not tested**. The owner does them before approving M1, and the coordinator records the results. The restart ends Claude's session; continue by following "Resuming". If startup proves unreliable, ask the owner whether to leave it out.

### Task 4: All the artwork

**Files:** Modify `Sprites.swift`, `Launcher.swift`. Create `Sources/FrogArt/Animator.swift`, `Sources/FrogArt/PoseSheet.swift`; tests `AnimatorTests`, extend `SpritesTests`.

**Interfaces:**

```swift
public enum Pose: CaseIterable, Sendable { case sitting, laptop, sleeping, jumping, dangling }
public struct Scene: Equatable, Sendable {
    public var pose: Pose; public var elapsed: TimeInterval          // since the pose began
    public var sinceBlink, sinceCroak: TimeInterval?                 // nil when not happening
    public var maxLift: Int                                          // art pixels, 0...15
    public var still: Bool                                           // Reduce Motion
    public init(pose: Pose, elapsed: TimeInterval, sinceBlink: TimeInterval? = nil, sinceCroak: TimeInterval? = nil, maxLift: Int = 15, still: Bool = false)
}
public enum Animator {
    public static let blinkLength = 0.18, croakLength = 1.26, jumpLength = 3.2, airborneRedraw = 1.0 / 30
    public static func frame(_ s: Scene) -> Frame
    public static func bounds(_ pose: Pose, maxLift: Int) -> CellRect      // covers every frame of the pose
    public static func nextChange(_ s: Scene) -> TimeInterval?             // seconds until the next redraw is due; nil if none is
}
public enum PoseSheet { public static func png(scale: Int) -> Data }
```

Layer positions, in **art pixels** (double them for cells), taken from the reference:

| Piece | x, bottom | Timing |
|---|---|---|
| Idle body | 0, 0 | |
| Shut eyes `gg/bb`, happy eyes `gbg/bgb` on the idle body | 2 and 9, 10 | Shut for 0.18 s |
| Laptop | −12, 0 | |
| Typing hands `Dgg/KKK` | −2, 1 then −2, 2 | Swap every 0.25 s |
| Throat puff | −1, 3 | On 0–0.47 s, off to 0.68, on to 1.26 |
| Sleep, lower 3 rows | 0, 0 | |
| Sleep, upper 7 rows | 0, 3 then 0, 2 | Swap every 1.7 s |
| Three z's, half size | (19, 9), (21.5, 12), (20.5, 15.5) | Appear at 0.54, 1.44, 2.34 s; all vanish at 3.96; repeat every 4.5 |
| Hanging body over legs | 0, 4 over 0, 0 | Legs A and B swap every 0.45 s |
| Wide eyes (dangling), happy eyes (in air) | 2 and 9, 12; 2 and 9, 13 | |
| Heart | 20, 17 | Appears at 0.77 s 3 pixels low, in place by 1.09, gone at 2.56 |

Jump, 3.2 s in all: happy idle to 0.32, squash to 0.576, in air to 1.792 (hanging body, legs A, happy eyes), squash to 1.984, happy idle to the end. Height with peak `h = min(15, maxLift)`: rising until 1.216 s, `h × (1 − (1 − t)²)`; falling until 1.792 s, `h × (1 − t²)`, where `t` runs 0 to 1 in each part. Round to whole cells.

- [ ] **Step 1: Write the failing tests**
  - `allGridsMatchTheReference`: extend Task 2's test to `sleep`, `squash`, `hang`, `legsA`, `legsB`, the laptop, hands, heart and puff.
  - `everyCharacterHasAColor`: for every grid, each character is `.` or has a color.
  - `bodyNeverShifts`: for sitting and laptop, the idle layer is at x 0, bottom 0 in every frame over 20 s.
  - `windowStaysClose`: for every pose but jumping, each side of `bounds` is within 4 cells (8 points) of the union of that pose's normal frames, without blink or croak. Sampled every 0.05 s over 20 s.
  - `jumpPositions`: the body's height, in cells, is exactly 0, 13, 28, 30, 28, 13, 0 at 0.576, 0.736, 1.056, 1.216, 1.36, 1.648 and 1.792 s. It never falls before 1.216 s or rises after. With `maxLift` 4 the peak is 8 cells.
  - `jumpEndpoints`: just before 0.576 s the picture is the squash, and from 0.576 s it is the hanging body. From 1.792 s it is the squash again, on the ground. At 0 and 3.2 s it is the happy idle frog at height 0.
  - `airborneCadence`: anywhere from 0.576 to 1.792 s, `nextChange` is `airborneRedraw`, or the time left until landing if that is shorter. It never skips past the landing.
  - `zsAppearOneByOne`: z count is 0, 1, 2, 3, 0 at 0.2, 1.0, 2.0, 3.0 and 4.2 s.
  - `stillMeansStill`: with `still`, `nextChange` is nil for every pose. A still jump shows the heart, happy eyes and no lift for its whole length.
  - `nextChangeIsNeverLate`: for every pose **except while airborne**, sampled every 5 ms over 20 s (3.2 s for the jump), the picture never changes before the time `nextChange` gave, and does differ 1 ms after it. The airborne part is left out because its path is worked out continuously: `frame` may give a new position between redraws, and the screen simply shows the next one when its redraw is due.
- [ ] **Step 2: Test, fail, build, pass.** While airborne, two redraws in a row may give the same picture after rounding; that is fine. Treat a time within a millionth of a second of a takeoff, landing or swap as having reached it, so tiny arithmetic errors can't add an extra redraw.
- [ ] **Step 3:** `--pose-sheet PATH` writes one image with every distinct frame, labeled, at 4× and exits without opening the app. Save it to `docs/evidence/milestone-2/pose-sheet.png` and look at it beside the reference.
- [ ] **Step 4: Commit** "Add all poses and animation"

### Task 5: The frog moves on the screen

**Files:** Create `Sources/FrogBody/FrogPlayer.swift`, `Sources/FrogApp/EventLog.swift`; tests `FrogPlayerTests`, `EventLogTests`. Modify `AppController.swift`, `AppParts.swift`, `LaunchOptions.swift`.

**Interfaces:**

```swift
public typealias Schedule = @MainActor (_ after: TimeInterval, _ action: @escaping @MainActor () -> Void) -> (@MainActor () -> Void)   // returns a cancel
@MainActor public final class FrogPlayer {
    public init(clock: @escaping () -> TimeInterval, schedule: @escaping Schedule, draw: @escaping (Frame, CellRect) -> Void)
    public func play(_ pose: Pose)        // the same pose again keeps its elapsed time
    public func blink(); public func croak()
    public var isPaused: Bool; public var still: Bool; public var maxLift: Int
    public func refresh()                 // draws if changed, schedules one timer for nextChange
}
@MainActor public final class EventLog { public init(path: String?) throws; public func write(_ event: String, _ details: [String: String]) }
// AppParts gains: clock: () -> TimeInterval, schedule: Schedule, log: EventLog
```

- [ ] **Step 1: Write the failing tests** with a fake clock and a fake `schedule` that runs actions when the clock is moved: `samePoseDoesNotRestart` (elapsed continues); `newPoseRestarts`; `pausedDrawsNothing` (100 refreshes, 0 draws); `unpausingDrawsOnce`; `unchangedFrameIsNotRedrawn`; `noLogPathWritesNothing`; `logLinesAreJSON` (each line parses and has `t` and `event`).
  - `jumpOnScreen`: play a whole jump. From takeoff to landing, the player asks for 37 redraws, none more than 1/30 s after the last, and the final one falls at 1.792 s. Each picture drawn equals `Animator.frame` for that moment. After landing the cadence stops.
- [ ] **Step 2: Test, fail, build, pass.** The log's first line is `started`, with the app's `commit` (`FrogBuildCommit`, or `unknown` under `swift run`). One scheduled action for the next change, not a constant frame rate; `oneActionAtATime` checks that starting a new pose cancels the old one. With `--log`, write `drew`, `window` (frame) and `becameActive`. The log is for development only, is never on by default, and is never committed.
- [ ] **Step 3:** Add `--show-pose NAME` to hold one pose on the real screen so each can be compared with the reference.
- [ ] **Step 4: Commit** "Play poses on screen"
- [ ] **Step 5: Milestone M2 (coordinator).** R1, R2 and R7. The pull request shows the pose sheet beside the reference.

### Task 6: The routine

**Files:** Create everything in `Sources/FrogBrain/`; tests `ActivityMeterTests`, `BrainRoutineTests`, with a helper that advances a `Brain` second by second using a supplied input pattern.

**Interfaces:**

```swift
public enum Activity: String, Sendable { case sitting, laptop, nap, awaySleep, jumping, dragging }
public enum Reason: String, Sendable { case timeUp, ownerAway, ownerReturned, clicked, jumpEnded, dragBegan, dropped, macWoke }
public enum BrainEvent: Equatable, Sendable { case changed(from: Activity, to: Activity, reason: Reason), blink, croak }
public enum OwnerLevel: Sendable { case active, between, quiet }
public struct Timings: Sendable {
    public static let standard: Timings
    public var activityLength = 300.0...600.0, croakGap = 300.0...600.0
    public var awayAfter = 300.0, activityWindow = 120.0, activeShare = 0.5, jumpLength = 3.2
    public var sittingBlinkGap = 4.0...7.0, laptopBlinkGap = 7.0...12.0
    public var checkAllowance = 2.0                                // real seconds; see Timing allowances
    public func weight(_ a: Activity, _ l: OwnerLevel) -> Double   // sitting/laptop/nap: active 2,4,1; between 1,1,1; quiet 2,1,4
    public func spedUp(by factor: Double) -> Timings               // divides activityLength, croakGap, awayAfter and activityWindow only
}
public struct ActivityMeter: Sendable { public init(window: TimeInterval, activeShare: Double); public mutating func record(hadInput: Bool, at: TimeInterval); public func level(at: TimeInterval) -> OwnerLevel; public mutating func clear() }
public struct Brain: Sendable {
    public init(now: TimeInterval, timings: Timings = .standard, seed: UInt64)
    public private(set) var activity: Activity
    public mutating func tick(now: TimeInterval, secondsSinceInput: TimeInterval) -> [BrainEvent]   // about once a second
    public static func choose(after: Activity, level: OwnerLevel, timings: Timings, using random: inout SeededRandom) -> Activity
}
public struct SeededRandom: RandomNumberGenerator, Sendable { public init(seed: UInt64); public mutating func next() -> UInt64 }
```

- [ ] **Step 1: Write the failing tests**
  - Meter: 60 of 120 seconds with input is `.active`; 59 is `.between`; 1 is `.between`; 0 is `.quiet`; an empty meter is `.between`; input from 121 s ago is forgotten.
  - `startsSitting`; `activitiesLast300To600` (300 to 601 s, because of the one-second check); `neverRepeats`. Each over 1,000 simulated activities.
  - `weightsFollowTheTable`: 20,000 calls to `choose` for each starting activity and level. Each share is within 2 points of its weight divided by the two weights on offer; for example, after sitting with an active owner, laptop is 80%.
  - `roughlyEqualOverall`: with input once every 10 s for 2,000 simulated hours, each activity has 31 to 36% of the time.
  - `inputNeverCutsAnActivityShort`: run the same seed twice to the first change, once with no input after 10 s and once with input every second from 10 s on, using `awayAfter = 10_000`. The first change comes at the same time in both.
  - `choiceUsesTheLastTwoMinutes`: the level used is the one at the moment the activity ends.
  - `croaksEvery300To600AwakeSeconds`, never in `.nap`, with nap time not counted. Allow 1 s for the check.
  - `blinkGaps`: 4 to 7 s sitting, 7 to 12 s on the laptop, none asleep. Allow 1 s for the check.
  - `spedUpLeavesBlinksAndJumpsAlone`.
- [ ] **Step 2: Test, fail, build, pass.** `SeededRandom` is SplitMix64. A second has input when `secondsSinceInput` is no more than the time since the previous tick.
- [ ] **Step 3: Commit** "Add the frog's routine"

### Task 7: Priorities, naps and away sleep

**Files:** Modify `Brain.swift`. Test `BrainPriorityTests`, `BrainLifetimeTests`.

**Interfaces:** adds to `Brain`, each `public mutating`, taking `now: TimeInterval` and returning `[BrainEvent]`: `clicked(now:)`, `dragBegan(now:)`, `dropped(now:)`, `macWoke(now:)`. Also `public var jumpEndsAt: TimeInterval?`, so the app can schedule a check for that moment.

- [ ] **Step 1: Write the failing tests.** "Idle" is `secondsSinceInput`.

| Test | Given | Expect |
|---|---|---|
| `awayInterruptsAtOnce` | Sitting, then laptop, 10 s into each; idle 299, then 300 | No change at 299; `.awaySleep`, `.ownerAway` at 300 |
| `awayBeatsTheRoutine` | Activity due to end on the same tick that idle reaches 300 | `.awaySleep`, not a routine choice |
| `inputDoesNotWakeANap` | Nap, input every second | Still `.nap` until its time is up, then `.timeUp` to sitting or laptop |
| `napBecomesAwaySleep` | Nap, idle 300 | `.changed(.nap, .awaySleep, .ownerAway)` |
| `awaySleepHasNoTimeLimit` | Away for 12 hours | Still `.awaySleep`, with no blink or croak |
| `convertedNapWakesOnReturn` | Nap started, idle reaches 300, then input | `.sitting`, `.ownerReturned`, even with nap time left |
| `returningNeverJumps` | Away, then input, 1,000 seeds | Next activity is `.sitting`; `.jumping` never appears |
| `returnStartsAFullSittingPeriod` | As above | Sitting lasts 300 to 600 s from the return |
| `clickWakesANap` | Nap, click | `.jumping`, then `.sitting`, `.jumpEnded` at 3.2 s |
| `clickDuringJumpIsIgnored` | Click, then click 1 s later | One jump, still ending 3.2 s after the first |
| `nothingInterruptsADrag` | Dragging for 400 s, idle 400 | Still `.dragging`; away sleep can begin only after `dropped` |
| `dropStartsSitting` | Drag, drop | `.sitting`, `.dropped` |
| `croakWaitsForAJump` | Croak due mid-jump | No croak until sitting again |
| `macWakeSits` | Nap, laptop and away sleep, each with idle 30,000 when the Mac wakes | `.sitting`, `.macWoke`, and idle counts from the wake, so no away sleep for another 300 s |
| `noBacklogAfterAGap` | Clock jumps 8 hours between ticks | At most one activity change, one blink and one croak |

- [ ] **Step 2: Test, fail, build, pass.** Every entry point does these in order: finish a jump that is over; apply the owner's hand; apply the five-minute rule; end an activity whose time is up; then blink and croak. `macWoke` does nothing during a drag. It clears the activity meter, and from then on idle time is the smaller of `secondsSinceInput` and the time since waking.
- [ ] **Step 3: Simulated days.** `aDayNeverGetsStuck`: 200 seeds × 24 hours of random input, breaks, clicks, drags and Mac wakes. No sitting, laptop or nap lasts over 601 s; every jump ends; `.jumping` follows only a click; and every `.awaySleep` began at 300 s idle or more.
- [ ] **Step 4: Commit** "Separate naps from away sleep and add priorities"

### Task 8: Connect the brain to the frog

**Files:** Create `Sources/FrogApp/InputReader.swift`, `Sources/FrogApp/LogChecker.swift`; tests `LogCheckerTests`, extend `AppControllerTests`. Modify `AppController.swift`, `AppParts.swift`, `Launcher.swift`.

**Interfaces:**

```swift
@MainActor public protocol InputReading { func secondsSinceInput() -> TimeInterval }
public final class SystemInputReader: InputReading { public init() }
// AppParts gains: input: InputReading, timings: Timings, seed: UInt64
public struct LogReport: Equatable, Sendable { public var commit: String?; public var violations: [String]; public var napsWithInput, awaySleeps, lateChecks: Int }
public enum LogChecker { public static func check(_ lines: [String], timings: Timings) -> LogReport }
extension Pose { public init(_ activity: Activity) }   // in FrogBody; .nap and .awaySleep both give .sleeping
```

- [ ] **Step 1: Write the failing tests**
  - `bothSleepsLookTheSame`, and `convertingANapDoesNotRestartTheAnimation`, using a fake input reader and clock. `jumpLengthsAgree`: `Animator.jumpLength` equals `Timings.standard.jumpLength`.
  - Log checker, one good log and one bad log for each rule: a nap ending as `ownerReturned`; an away sleep starting below 300 s or above 302 s idle; one ending without input or a Mac wake, or more than 2 s after input; a jump not caused by a click; an activity that ended as `timeUp` before 300 s or after 602 s; a croak while asleep.
  - `allowanceIsRealSeconds`: at speed 60, 11.9 s is accepted and 12.1 s is a violation. `lateCheckExtendsOneActivity`: a logged 10 s gap extends that activity's limit and no other. `lateCheckExcusesNothingElse`: input ending a nap is still a violation.
- [ ] **Step 2: Test, fail, build, pass.** Check once a second with 0.1 s timer tolerance, plus once at `jumpEndsAt`. Use `ProcessInfo.systemUptime`, which stops while the Mac sleeps. Read input with `CGEventSource.secondsSinceLastEventType(.combinedSessionState, …)`. Call `macWoke` on `NSWorkspace.didWakeNotification`. Log every change with its reason and idle seconds, plus each nap's input count. `--check-log` uses `--speed` to scale its limits and exits 1 on any violation.
- [ ] **Step 3: Commit** "Bring the frog to life"
- [ ] **Step 4: Milestone M3 (coordinator).** R1, R2, R8 and R10, then R9 as described in "The owner's M3 session". It needs the owner's consent first. The checker's summary goes in the record.

### Task 9: Clicking and dragging

**Files:** Create `Sources/FrogBody/PointerGesture.swift`; tests `PointerGestureTests`, extend `PlacementTests`. Modify `FrogView.swift`, `AppController.swift`.

**Interfaces:**

```swift
public struct PointerGesture: Sendable { // screen coordinates
    public init()
    public enum Event: Equatable, Sendable { case click, dragBegan, dragMoved(CGPoint), dropped }   // the point is the new anchor
    public mutating func down(at: CGPoint, anchor: CGPoint)
    public mutating func moved(to: CGPoint) -> [Event]
    public mutating func up(at: CGPoint) -> [Event]
}
extension Placement {
    public static func kept(_ anchor: CGPoint, on screens: [ScreenInfo]) -> CGPoint   // nearest spot where the whole sitting frog fits
    public static func maxLift(anchor: CGPoint, screen: ScreenInfo) -> Int
}
extension FrogPanel { public var onGesture: ((PointerGesture.Event) -> Void)? }   // a stored property on the class
```

- [ ] **Step 1: Write the failing tests**
  - `fourPointsIsAClick`: moving exactly 4 points then releasing gives `[.click]`. `fiveIsADrag`: gives `.dragBegan`, then moves. Returning to the start after a drag still ends in `.dropped`.
  - `gripStaysPut`: press 30 right and 20 up from the anchor, move by (100, 50); the anchor moves by exactly (100, 50).
  - `keptOnScreen`: from beyond each edge and each corner, the 80 × 56 frog is wholly inside a screen's `frame` and below the menu bar (`visible.maxY`). Anchors over the Dock are unchanged. With two screens side by side and a gap below one, the nearest valid spot is used.
  - `jumpLoweredNearTheTop`: full 15 with room for it; 0 when the 68-point jumping body already touches `visible.maxY`.
- [ ] **Step 2: Test, fail, build, pass.** Use `NSEvent.mouseLocation`, because the window moves under the pointer. `acceptsFirstMouse` returns true, so the first click counts.
- [ ] **Step 3: Commit** "Add clicking and dragging"

### Task 10: Remembering its place

**Files:** Create `Sources/FrogApp/PositionStore.swift`; tests `PositionStoreTests`, extend `PlacementTests` and `AppControllerTests`. Modify `AppController.swift`, `AppParts.swift`.

**Interfaces:**

```swift
@MainActor public final class PositionStore { public init(_ defaults: UserDefaults); public func load() -> CGPoint?; public func save(_ p: CGPoint) }
extension Placement { public static func restored(_ saved: CGPoint?, screens: [ScreenInfo]) -> CGPoint }   // main screen first
// AppParts gains: screens: () -> [ScreenInfo], positions: PositionStore
```

- [ ] **Step 1: Write the failing tests:** `savesAndLoads`; `damagedValueIsNil` (text, NaN, infinity, one missing number); `validSpotIsKept`; `missingMonitorGoesToTheStart`; `nothingSavedGoesToTheStart`; `screenChangeWhileRunning` (controller given new screens: an invalid spot moves to the start, a valid one stays); `dockChangeDoesNotMoveIt`.
- [ ] **Step 2: Test, fail, build, pass.** Save on drop only. Check again on `NSApplication.didChangeScreenParametersNotification`, but not during a drag.
- [ ] **Step 3: Commit** "Remember where the frog was left"

### Task 11: Unseen and still

**Files:** Modify `AppController.swift`; extend `AppControllerTests`.

- [ ] **Step 1: Write the failing tests:** `hiddenDrawsNothing`; `hiddenStopsTheBrain` (no ticks; showing starts a new sitting period); `displayAsleepDrawsNothing` while ticks continue, and waking the display resumes; `reduceMotionUpdatesWhileRunning`; `reduceMotionClickHasNoLift`.
- [ ] **Step 2: Test, fail, build, pass.** Use `NSWorkspace.screensDidSleepNotification`, `screensDidWakeNotification`, and `accessibilityDisplayOptionsDidChangeNotification`.
- [ ] **Step 3: Commit** "Rest when unseen and respect Reduce Motion"

### Task 12: Measuring and the final check

**Files:** Create `scripts/measure.sh`, `README.md`.

- [ ] **Step 1: `scripts/measure.sh PID SECONDS LABEL`:** reports memory from `footprint -p`, average processor use from the change in `ps -o time=`, and idle wakeups from `top -l 2 -stats pid,cpu,idlew,power`. Test it on a harmless process that it starts itself.
- [ ] **Step 2: Ask to install (coordinator).** Once the script passes review, do step 1 of the milestone's end. Then ask the owner in chat to install the M4 build and restart Frog for the final checks and measurements, stating the commit. Without a yes, steps that need it stay **not tested**. Ask again for any later build, unless the owner says their yes covers fixed versions too.
- [ ] **Step 3: Measure (coordinator)** the installed Frog, checked with `check-running.sh`, for 60 s each while sitting, on the laptop, napping and hidden. For jumping, click every 4 s for 60 s. Record memory at the start and end of a run of at least 4 hours of the owner's normal use, with `--log` on; the same run serves as M4's R9. Save to `docs/evidence/milestone-4/resources.md` with the commit and commands. **There is no limit to pass.** Point out anything surprising.
- [ ] **Step 4: `README.md`:** what it is, how to build, test, install and quit it, how to remove it completely, and where the record is. Note that the signing certificate on this Mac expires in July 2027, after which rebuilding needs a renewed one.
- [ ] **Step 5: Commit** "Add measurements and README"
- [ ] **Step 6: Milestone M4 (coordinator).** Every check R1–R17 on the installed M4 app commit, including the owner's restart test. Compare the finished app with every line of "How we'll know it works" in the spec, and record where each is proven.
