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
3. *An option that isn't built yet gives a clear error and a failing exit code.* Why: ignoring it silently would look like success. If wrong: nothing lasting, since Tasks 4 and 8 replace it. *Correction: this was done only for `--pose-sheet` and `--check-log`. `--speed` and `--log` are accepted and do nothing yet. The milestone reviewer found this (MR-M2).*
4. *Scripts quit Frog with an ordinary signal, not AppleScript.* Why: AppleScript would make macOS ask for a permission. If wrong: a small script change.
5. *Later milestones are scanned when they start.* Why: the owner said not to prepare later work while M1 is open. If wrong: a conflict is found later than it could have been.

**Agent started: Task 1 builder** (Sonnet). Assignment: tests first, then the Swift package, launch options and the build, check and install scripts. Why this model: the plan spells the task out, but it spans several files and shell scripts, so the cheapest model would likely take more attempts. It was told not to touch `/Applications`.

**Agent returned: Task 1 builder.** Result: done, with concerns. Commits `8d495f5` and `7a24f70`. Claimed, not yet independently reviewed:

- 3 tests (7 cases) pass. Both apps build, sign and pass `check-app.sh`. A wrong commit and a one-byte change are each rejected.
- `check-running.sh` passes for a real launch and fails for a wrong commit and for a program replaced while running. Its first version broke on processes whose names start with `-`; running it for real exposed that, and `7a24f70` fixed it.
- `install.sh` was tried only with a temporary folder in place of `/Applications`.
- `codesign` worked without asking for the Mac password.

**Process note.** The "failing first" run was made by moving `LaunchOptions.swift` away, so the code probably existed before the test was seen to fail. That is weaker than the order the plan asks for. The reviewer was asked to judge the evidence, and later builders get a plainer instruction.

**Agent started: Task 1 reviewer** (Opus). Assignment: check `cdb174b..7a24f70` against the plan and design, then its quality, read-only. Why this model: every later check depends on these scripts, and one replaces an app in Applications.

**Agent returned: Task 1 reviewer.** Result: **needs fixes**. 0 Critical, 2 Important, 7 Minor, all listed in the [review file](../reviews/milestone-1.md). The two Important ones: `check-running.sh` can pass while an old copy is running, and `install.sh` deletes the working app before the new one is known to be good. The builder's own tests had missed both.

**The test-first order wasn't shown.** The reviewer agreed with the doubt above. It can't be repaired afterward, so it stays here as a lapse. Later builders are told to save the failing run before writing the code.

**Decision by the coordinator:** two of the Minor findings, T1-M1 and T1-M2, go into the fix round as well. The skill normally leaves Minor ones out, and the plan says only that they *may* wait. Why: either could make a later check pass when it shouldn't. If wrong: a slightly larger fix. The other five are deferred for the milestone reviewer.

**Fix round 1 of 5 started.** The same builder was resumed with the findings word for word.

**Builder returned from fix round 1.** Commit `c2a48e8`. It reproduced all four problems on the old scripts first, then showed the same steps giving the right result. `install.sh` now checks the new app, copies it beside the old one, swaps them by renaming, and restores the old app if a step fails. `check-running.sh` now also confirms the process is running the very file that is on disk. Builder's claim: 3 tests pass with no warnings. Not tried: a failure while restoring, and the final check failing after the swap.

**Agent started: Task 1 re-reviewer** (Sonnet). Assignment: judge only T1-I1, T1-I2, T1-M1 and T1-M2, and whether the fix broke anything. Why a new agent: the builder can't confirm its own fix. Why this model: the change is small and the questions are specific.

**Agent returned: Task 1 re-reviewer.** Result: all four findings fixed, nothing important broken, one new Minor (T1-M8, deferred). It worked from the code and the saved output and ran nothing, so the coordinator also read the final `install.sh` before relying on it.

**Task 1 done**, after one fix round. Reviewed up to `c2a48e8`.

**Repository published.** `gh repo create desktop-frog --private`, then `gh repo view` reported `PRIVATE` before anything was pushed. `main` and `m1-on-screen` are at <https://github.com/emaoo/desktop-frog>. The tracked files were searched first for keys, tokens and personal email addresses; none were found.

**Decision by the coordinator:** *Task 2's builder opens Frog Dev, not Frog.* Its Step 4 says to look for a process named `Frog`, but "Which app is launched" reserves that for the owner's installed copy. Why: macOS could confuse an extra copy with the installed one in the startup test. If wrong: nothing lost, since both come from the same code.

**Agent started: Task 2 builder** (Sonnet). Assignment: the sitting frog's artwork, the corner position, and the see-through window. Told to save the failing test run before writing any app code.

**Agent returned: Task 2 builder.** Result: done, with concerns. Commit `a1ceea4`. Claimed, not yet independently reviewed:

- 11 of 11 tests pass, with no warnings. The failing run was saved before any code was written, with only empty placeholder files so that the package would load.
- It changed one color and then one pixel on purpose. The artwork test failed both times, so it really does compare with the approved reference.
- Both apps pass `check-app.sh`. Frog Dev opened, passed `check-running.sh`, and was closed again. No permission prompt appeared.
- It added two tests the plan didn't list: one for a frame's bounds, and one that renders the view and checks every pixel at standard and Retina scale.
- It couldn't see the real screen, so whether the frog is visible, sits above the Dock and leaves focus alone is **not tested** yet.

The coordinator looked at the rendered picture: the approved sitting frog, right way up, with hard edges.

**Agent started: Task 2 reviewer** (Opus). Assignment: check `edc2a9e..a1ceea4` against the plan and design, then its quality, read-only. Why this model: macOS window settings have effects the tests don't show.

**Agent returned: Task 2 reviewer.** Result: **approved**. 0 Critical, 0 Important, 2 Minor, both deferred. It ran its own experiments on a separate copy. These are its reported results, and their raw output wasn't saved:

- The frog stayed out of a full-screen app. A control window without that setting appeared there.
- The app in front kept the keyboard.
- The frog's body was in the same place in all 2,351 captures it made of its own test window while that window changed size.
- Clicks on empty pixels reached the frog, except in two early runs where nothing did, not even on the body. It didn't find out why, and it didn't happen again in 11 later runs. The app evaluator is asked to look at this.

**Task 2 done**, with no fix round. Reviewed up to `a1ceea4`.

**Agent started: Task 3 builder** (Sonnet). Assignment: the menu bar icon, the three menu items and the startup setting. Its tests use a stand-in for macOS's startup service, and it was told never to turn the real setting on, because that is the owner's choice.

**Agent returned: Task 3 builder.** Result: done, with concerns. Commit `f1bfd9e`. Claimed, not yet independently reviewed:

- 17 of 17 tests pass, ten times in a row, with no warnings. The tests were written first.
- It broke the code on purpose in seven ways, such as remembering the checkmark instead of asking macOS. A test caught each one.
- Both apps pass `check-app.sh`. Opening Frog Dev twice left one process, which passed `check-running.sh`.
- AppKit's own way of triggering a menu item worked only about half the time inside the tests, so they call the item's action directly. A real click on the menu is therefore **not tested** yet.
- The menu bar icon is a solid shape of the frog with the eyes and mouth cut out. It found a thin outline too sparse to read.
- Turning startup on and off for real is **not tested**. It is the owner's choice, and comes in R4–R6.

**Agent started: Task 3 reviewer** (Opus). Assignment: check `4099841..f1bfd9e` against the plan and design, judge the builder's concerns, then its quality, read-only. Why this model: the tests replace macOS's startup service with a stand-in, so judging the real one needs care.

**Agent returned: Task 3 reviewer.** Result: **needs fixes**. 0 Critical, 1 Important, 5 Minor. The app code is right, but the tests still pass with the startup item disconnected in both directions (T3-I1). The builder's seven deliberate breaks hadn't included that one, so "I broke it and the tests noticed" is only as good as the choice of breaks.

**Decision by the coordinator:** two Minor findings join the fix round. T3-M1 is the same gap in the same test file, and T3-M3 is a visible flaw in what the owner is about to be shown. If wrong: a slightly larger fix. The other three are deferred for the milestone reviewer.

**Fix round 1 of 5 started for Task 3.** The same builder was resumed with the findings word for word.

**Builder returned from Task 3 fix round 1.** Commit `39417e8`. It repeated the reviewer's own breaks, and each now makes a test fail. The tests choose menu items the way AppKit does. Builder's claim: 20 of 20 tests pass, 25 runs in a row, with no warnings.

**Agent started: Task 3 re-reviewer** (Sonnet). Assignment: judge only T3-I1, T3-M1 and T3-M3, repeat the breaks on a separate copy, and look for anything the fix broke. Why this model: the change is small and the questions are specific. Task 1's re-reviewer ran nothing; this one was told to run the breaks itself, because the finding is about what the tests can notice.

**Agent returned: Task 3 re-reviewer.** Result: all three findings fixed, nothing new broken. It repeated the breaks itself on a separate copy, and each made a test fail.

**Task 3 done**, after one fix round. Reviewed up to `39417e8`. All three M1 tasks are built and reviewed.

**Milestone step 1 started:** run the tests, then build both apps from the commit that contains this entry.

**Check: milestone step 1 passed.** App commit `1dd277c31524a43b9cae13e355b413d5ca0ece93`. 20 of 20 tests pass with no warnings. Frog, Frog Dev and the saved M1 copy each pass all five lines of `check-app.sh` against that commit. Output: [step-1-build.txt](../evidence/milestone-1/step-1-build.txt), which keeps only the passing lines. *Added later: the complete output of a clean build and test run of the same commit is in [app-commit-clean-build-and-tests.txt](../evidence/milestone-1/app-commit-clean-build-and-tests.txt). It shows 20 of 20 tests and no warnings.*

**Skill loaded: `anthropic-skills:computer-use`.** Why: checks R2 and R3 use the real screen. It sets how to ask for access and says to work in the background unless a step can't be done that way.

**M1 build installed.** `scripts/install.sh build/milestones/M1/Frog.app`, the first run against the real Applications folder, where no Frog existed before. The installed copy passes `check-app.sh` against the app commit. Output: [install.txt](../evidence/milestone-1/install.txt).

**Check R3: failed.** The screen-control tool can't find Frog or Frog Dev under any name, so the owner was never asked to allow them. Details: [r3-screen-control.md](../evidence/milestone-1/r3-screen-control.md). This was one of the things M1 was meant to prove early.

**Decision by the coordinator:** use the plan's fallback. The owner checks by eye, and the evaluator measures what it can without seeing the screen. Capturing the whole screen from the command line was ruled out, because it would skip the app-by-app approval the owner was told about. If wrong: a few extra minutes of the owner's time.

**Found along the way: leftover registrations.** macOS's app registry still listed seven deleted temporary copies of Frog, from the install tests, plus two build copies, all with the installed app's identity. That could have confused the startup test. They were unregistered, leaving the installed Frog and Frog Dev.

**Agent started: app evaluator** (Sonnet). Assignment: R1 in full, and the parts of R2 that can be measured without seeing the screen. It was given the checks and the app, not the builders' reports.

**Agent returned: app evaluator.** Evidence: [R1](../evidence/milestone-1/r1-signing.md), [R2](../evidence/milestone-1/r2-running.md).

| Check | Result |
|---|---|
| R1, signing | **Passed** on the saved copy and the installed app. A copy with one extra byte was rejected. |
| R2, measured parts | **Passed.** On screen in 0.315 s; exactly 40 points from the right edge with its feet on top of the Dock; in front of the Dock and below the menu bar; no Dock icon; a second open left one frog; 225 location checks with no misses. |
| R2, by eye | **Not tested.** Needs the owner, because of R3. |
| R3, screen-control tool | **Failed**, as recorded above |

One oddity, allowed by the design: opening Frog a second time brought it to the front for a few seconds, and the first time didn't. The misses seen during Task 2's review didn't come back, and were never explained.

**Skill loaded: `superpowers:requesting-code-review`.** Why: the main skill uses its template for the whole-branch review.

**Agent started: milestone reviewer** (Opus). Assignment: review the whole branch against the plan and design, read-only, and decide which deferred Minor findings must be fixed before merging. Why this model: the plan asks for the most capable one at this step.

**Agent returned: milestone reviewer.** Result: **ready with fixes**. 0 Critical, 1 Important, 5 Minor, in the [review file](../reviews/milestone-1.md). It also gave a verdict on each deferred finding and found no passwords, keys, tokens or personal email addresses in what's committed.

**A mistake by the coordinator.** T3-M2, that no test shows hiding really removes the frog, was deferred because "the app evaluator checks it on screen". When the screen-control tool failed, the coordinator didn't put it on the evaluator's list or the owner's. The record still read as though it was covered. The milestone reviewer caught it by comparing what the records promised with what the evidence showed. Lesson: a finding deferred to a later check needs a line in that check's instructions, not only a note in the review file.

**Records corrected** for MR-M2 and MR-M4: decision 3, the Task 2 reviewer's results, and the missing output in the R3 evidence.

**Fix round 1 of 5 started for the milestone review.** The Task 3 builder was resumed to write the missing test. Only a test changes, so the app commit should still stand.

**Paused at the owner's request**, because their battery is low. No new agents start until they return. Still running when this was written: the builder adding the test for MR-I1. Left to do in M1: re-check that fix, send the owner the by-eye checklist for R2, open the pull request, then R4–R6 with the owner.

**Builder returned from milestone fix round 1**, after the pause was requested. Commit `157662b`, tests only. One new test checks the frog's real window after launching, hiding and reopening. Another clicks the real menu bar button and checks that the menu opens. Builder's claim: each of four deliberate breaks made a test fail, and 22 of 22 tests pass, 20 runs in a row. Full output of a clean build and test run: [clean-build-and-tests.txt](../evidence/milestone-1/clean-build-and-tests.txt). Its concern: a frog, an icon and an open menu flash on the screen while the tests run.

**Not yet re-checked by another agent.** That is the first thing to do when the owner returns.

**Resumed at 18:06**, in the same conversation, when the owner said "resume the frog build". Everything in `progress.md` matched the commits: the finished tasks have their commits and reviews, 22 of 22 tests pass, the app commit still stands, the installed Frog passes `check-app.sh`, and no pull request was open. Next task: check the fix for MR-I1, because no one but its builder has looked at it.

**Agent started: milestone re-reviewer** (Sonnet). Assignment: judge MR-I1 by repeating the breaks on its own copy, judge the record corrections for MR-M2 and MR-M4, and look for anything the fix broke.

**Agent returned: milestone re-reviewer.** Result: **MR-I1 is fixed**. It repeated the four breaks on its own copy, and each made a new test fail. The tests' Escape key goes only to the test's own process, never to another app. MR-M2's record is right. MR-M4 was **not** fully fixed: the coordinator had marked it "Corrected", but the "no warnings" claim for the app commit still had no evidence.

**MR-M4 fixed by the coordinator.** The app commit was extracted into an empty folder, then built and tested cleanly, and the complete output was saved. It's a record fix for a Minor finding, so no other agent has checked it. It also noted one slip in the builder's report: breaking the reopen made one test fail, not two.

**Skill loaded: `superpowers:verification-before-completion`.** Why: it applies before opening a pull request. It requires a fresh run of every check that is claimed.

**Decision by the coordinator:** *the pull request isn't a draft, although R3 failed.* R3 asks whether the tool works, and the plan says what to do if it doesn't. No requirement of the app failed. The failure is listed first in the pull request's results. If wrong: the owner can ask for it to be marked blocked.

**Milestone review done**, after one fix round.

**Pull request opened:** <https://github.com/emaoo/desktop-frog/pull/1>, with the milestone reviewer's findings as a comment. Checked just before: 22 of 22 tests pass, the app commit still stands, the installed Frog passes `check-app.sh`, and the repository is private.

**Waiting for the owner.** Not tested yet: R2 by eye, and R4–R6. Nothing from M2 starts until they have approved and merged M1.

**Resumed after the owner's logout and restart**, in the same conversation. Frog's start time was read first, before anything touched it.

**Owner's checks, part A: passed.** The owner reported that all six by-eye steps work, so R2 is now **passed** as a whole.

**Checks R4 and R5: passed.** The owner did the steps, and macOS's log confirms them: no Frog for 3 min 30 s after a login with the setting off, and Frog opened by macOS 2 seconds after a login with it on. Evidence: [r4-r5-startup.md](../evidence/milestone-1/r4-r5-startup.md).

**The owner's question: is the "Login Item Added" popup expected?** Yes. macOS shows it when an app is added to the login items. It came twice because the setting was turned on twice. This was settled from the log rather than assumed, because a popup with the setting *off* would have meant R4 was not a fair test. The checklist should have warned about it, which was the coordinator's oversight.

**A failed attempt along the way.** The first three searches of macOS's log came back empty. In this shell, `log` is a different built-in command, and its error message was being hidden. Taking "no output" to mean "nothing happened" would have been wrong.

**R6 is still not tested.** The owner's report that part B worked could be read as covering it, but the log shows no change to the setting since the restart.

**Check R6: passed.** The owner removed Frog's login item in System Settings and reported that the checkmark was gone. macOS's log agrees, and shows they did it twice. The second removal, 4 seconds after the setting was turned back on, was looked into in case the setting had been lost by itself; it was the same System Settings request both times. Evidence: [r6-real-setting.md](../evidence/milestone-1/r6-real-setting.md).

**All of M1's checks are done.** R1, R2, R4, R5 and R6 passed. R3 failed, and the plan's fallback was used. Opening at startup from an app built without full Xcode, one of the two things the design wanted proven early, works.

**Waiting for the owner's review and merge.** Reporting that a check worked isn't approval, so nothing from M2 has started.

## 2026-12-12, after review

**Approved and merged by the owner.** They said there were no changes, merged pull request 1 themselves at 23:15 with a merge commit (`0548cb4`), and said "merged, start M2". Milestone 1 is done. The record continues in [milestone 2](milestone-2.md).
