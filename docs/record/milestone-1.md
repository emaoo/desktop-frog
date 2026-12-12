# Milestone 1: On the screen

In date order. Every entry is something that happened: an agent started or returned, a skill loaded, a decision, a finding or a check.

## 2026-12-12

**Approval.** The owner approved the design and the plan, and in a new conversation authorized milestone 1: creating the private `desktop-frog` repository, pushing, opening its pull request and comments, and installing M1's `Frog.app`. They asked Claude to stop at the pull request and said only they merge.

**Skill loaded: `superpowers:subagent-driven-development`.** Why: the plan is built around it. It gives each task to a new builder agent, then has a different agent review the result. Where it differs from the plan, the plan wins: no separate worktree, failures are never set aside, and the milestone ends in a pull request.

**Check: starting state.** Git, GitHub, toolchain, certificate and installed apps all matched the execution handoff.

**Check: scan for conflicts in the plan, Tasks 1–3 (coordinator).** Done before any building, as the skill requires.

| Looked at | Found |
|---|---|
| Task 1 against itself | **Conflict.** Step 7 expects the app to pass against the current commit, but Step 8 is the commit. Until then the build is stamped `-modified`, which must not match. See decision 1. |
| Task 2 against itself | Positions in the tests agree with the 40-point margin and the 2-point cell. "Main screen" could be read two ways in AppKit. See decision 2. |
| Task 3 against itself | Consistent |
| Tasks 1 and 2 share `Package.swift`, `AppController` | Consistent. Task 2 adds its libraries. |
| Tasks 1 and 3 share `Launcher`, `AppController` | `AppController.init()` becomes `init(parts:)`. The plan says so. |
| Tasks 2 and 3 share `AppController`, `FrogPanel`, `Sprites.idle` | Consistent |
| Tasks 1–3 against the overall rules | `--pose-sheet` and `--check-log` are accepted in Task 1 but built in Tasks 4 and 8. See decision 3. |

**Decisions by the coordinator**

1. *Commit before checking the build.* Task 1's builder commits, then runs Step 7, and commits again if that turns up a fix. Why: the stamp can only be exact on committed work. If wrong: one extra commit.
2. *"Main screen" is the one with the menu bar*, `NSScreen.screens.first`, not `NSScreen.main`, which is whichever screen has keyboard focus. Why: the design describes a fixed starting corner. If wrong: a one-line change.
3. *An option that isn't built yet gives a clear error and a failing exit code.* Why: ignoring it silently would look like success. If wrong: nothing lasting, since Tasks 4 and 8 replace it.
4. *Scripts quit Frog with an ordinary signal, not AppleScript.* Why: AppleScript would make macOS ask for a permission. If wrong: a small script change.
5. *Later milestones are scanned when they start.* Why: the owner said not to prepare later work while M1 is open. If wrong: a conflict is found later than it could have been.

**Agent started: Task 1 builder** (Sonnet). Assignment: tests first, then the Swift package, launch options and the build, check and install scripts. Why this model: the plan spells the task out, but it spans several files and shell scripts, so the cheapest model would likely take more attempts. It was told not to touch `/Applications`.
