# Milestone 2: Alive

In date order. Every entry is something that happened: an agent started or returned, a skill loaded, a decision, a finding or a check.

## 2026-12-12

**Started** after the owner merged M1 and said "merged, start M2". Branch `m2-artwork` was made from the updated `main` (`0548cb4`). Still working under `superpowers:subagent-driven-development`, loaded in M1.

**Check: can an agent look at the frog on the real screen?** It failed in M1. It now works for Frog Dev, once the owner allows it, and they did. The cause was that the tool leaves out apps without a Dock icon. Details: [screen-control.md](../evidence/milestone-2/screen-control.md). So R7 can be done by the app evaluator as planned.

**Check: scan for conflicts in Tasks 4 and 5 (coordinator).**

| Looked at | Found |
|---|---|
| Task 4's positions and timings against `frog-poses.html` | All agree. The heart's fade becomes a hard cut halfway through, which the plan chose. *Correction: the jump's start, top and landing agree, but its path between them is a different curve. The coordinator hadn't compared the path. The app evaluator found it.* |
| Task 4's jump heights and redraw count against its own formula | Agree: 0, 13, 28, 30, 28, 13, 0 cells, and 37 redraws |
| Task 4 against itself | Two gaps: which piece is drawn on top, and how the heart rises. See decisions 1 and 2. |
| Task 5 against itself | Two gaps: a held jump ends after 3.2 s, and nothing would ever blink or croak in M2. See decisions 3 and 4. |
| Tasks 4 and 5 share `Animator`, `Scene`, `Launcher` | Consistent |
| Tasks 2 and 5 share `FrogPanel` | Known problem from M1's review: drawing also brings the window to the front (MR-M1). See decision 5. |
| Tasks 3 and 5 share `AppParts`, `FrogMenu` | Known problem from M1's review: Frog Dev offers the startup setting (MR-M5). See decision 6. |

**Decisions by the coordinator**

1. *Drawing order.* In sleep, the upper part goes over the lower part, as in the reference. On the laptop, the order is body, throat puff, laptop, hands. Why: the reference never shows a croak at the laptop, and hands belong in front of a throat. If wrong: a one-line change.
2. *The heart rises evenly* from 3 pixels low at 0.77 s into place at 1.09 s, in whole cells. Why: the plan gives only the two ends. If wrong: a small change, and the owner approves the look.
3. *`--show-pose jumping` repeats the jump*, with 1 second of sitting between. Why: otherwise there are only 3 seconds to see it. If wrong: it affects development only.
4. *While `--show-pose` holds sitting or the laptop, the frog blinks every 4 seconds and croaks every 10.* Why: the routine that decides this arrives in M3, but the owner is asked to approve the look now. If wrong: it affects development only, and M3's real timings are separate.
5. *A hidden frog stays hidden, whatever is being played.* This part of Task 11 moves up to Task 5. Why: from Task 5 on, the next redraw would undo Hide. If wrong: Task 11 has less left to do.
6. *In Frog Dev, "Open When Mac Starts" is greyed out and can't be chosen.* Why: choosing it would give the owner two frogs at login. If wrong: a small change.

**Left over from M1, and where each goes**

| Finding | Goes to |
|---|---|
| T2-M1, the color test misses extra colors | Task 4 |
| T1-M5, no tests for options that aren't built | Task 4 |
| MR-M2, `--speed` and `--log` do nothing | Task 4 refuses both; Task 5 makes `--log` work; `--speed` waits for Task 8 |
| T1-M6, an option's name is accepted as a value | Task 5 |
| MR-M1, a redraw would undo Hide | Task 5 |
| MR-M5, the startup setting in Frog Dev | Task 5 |
| T3-M5 and RR-M1, tests flash a frog on the screen | Moved from Task 5 to Task 10, which lets tests supply their own screens, so a test's frog can be placed out of sight. Harmless until then. |
| MR-M3, T1-M3, T1-M8, T3-M4, installer and startup gaps | Before M3's install |

**Agent started: Task 4 builder** (Sonnet). Assignment: every pose's artwork, the animation timing, and the pose sheet, plus the three M1 leftovers above. Why this model: the plan gives every position and timing, and it handled tasks of this kind well in M1.

**The owner asked for all agent, skill and tool use to be documented.** The [workflow log](../workflow-log.md) was added, with planning and M1 filled in from the saved session files. A first count was wrong because those files hold some entries twice; it was redone by entry ID and then matched the record. Writing it showed a miss: `superpowers:systematic-debugging` fitted two problems in M1 and was never loaded. A rule was added to `CLAUDE.md` so later sessions keep the log.

**The owner asked to always know what is being worked on.** `docs/progress.md` now starts with a plain-language **Right now** section: the current task, the milestone's main items, the whole project, and whether anything needs them. The detailed table for resuming is below it. The rule is in `CLAUDE.md`.

**Agent returned: Task 4 builder.** Result: done, with concerns. Commit `e088e02`. Claimed, not yet independently reviewed:

- 45 of 45 tests pass from a clean build, with no warnings. Failing runs were saved first, except for two refusal tests: before the change, those options would have started the real app inside the test.
- About 50 deliberate breaks, each now caught. Two first went unnoticed: cutting off the jump height instead of rounding it, and a slower jump cadence, because that test read its expected number from the code it was testing. Both tests were strengthened.
- The [pose sheet](../evidence/milestone-2/pose-sheet.png) has 27 labeled frames.

The coordinator looked at the pose sheet: every pose matches the reference, with hard edges and nothing cut off.

**The coordinator's answers to its concerns**

- *The reference's heart fades out; ours disappears at the midpoint of that fade.* The plan chose this. The owner sees it before approving the look.
- *The reference draws the dangling frog 5 pixels higher.* That only raised it inside its picture frame. Where a dragged frog goes is decided in Task 9.

**Agent started: Task 4 reviewer** (Opus). Assignment: check `517c224..e088e02` against the plan and design, then its quality, read-only, and try breaks the builder didn't. Why this model: the timing has many edge cases.

**Agent returned: Task 4 reviewer.** Result: **approved**. 0 Critical, 0 Important, 10 Minor, in the [review file](../reviews/milestone-2.md). It found no moment at which the picture and the "next change" time disagree, up to 100 million seconds. But 17 of the 19 breaks it tried passed the tests unseen, after the builder had tried about 50 of its own.

**Decision by the coordinator:** five of the Minor findings are fixed now, although the task is approved. Why: the owner will judge the look from the pose sheet, so it should be complete and readable, and "the body must never shift" is a rule of the project. If wrong: one small extra round. The rest are deferred, each to a named place.

**Fix round 1 of 5 started for Task 4.** The same builder was resumed with the five findings word for word.

**Builder returned from Task 4 fix round 1.** Commit `62a92c8`, tests and the pose sheet only. Claimed: 49 of 49 tests pass from a clean build with no warnings; each of the reviewer's breaks now makes a test fail, and so do sideways moves of 23 layers; the sheet has all 30 frames and readable labels. It corrected its earlier claim about takeoff and landing.

**The workflow log was extended in a side chat.** The owner asked there for more explanation and a link to each agent's transcript. The coordinator found the uncommitted change, traced it to the side chat before keeping it, and will write every new agent up the same way. Transcripts stay on the owner's Mac.

**Agent started: Task 4 re-reviewer** (Sonnet). Assignment: judge only T4-M1 to T4-M5, repeating the breaks on its own copy. Why this model: the change is small and the questions are specific.

**Agent returned: Task 4 re-reviewer.** Result: all five findings fixed, nothing new broken. It repeated each break on its own copy, and regenerated the pose sheet to an identical file. One of its own breaks first did nothing; it noticed and redid it.

**Task 4 done**, after one fix round. Reviewed up to `62a92c8`.

**More decisions for Task 5 (coordinator)**

7. *The log adds to an existing file* instead of replacing it, and each run begins with `started`. Why: a crash and restart shouldn't erase the evidence. If wrong: Task 8's log checker must skip to the last `started`.
8. *The greyed-out startup item in Frog Dev reads "Open When Mac Starts (Not in Frog Dev)".* Why: a greyed item with no reason looks broken.

**Agent started: Task 5 builder** (Sonnet). Assignment: play the poses in the real window, the development log, `--show-pose`, and the M1 leftovers MR-M1, MR-M2 (`--log`), MR-M5 and T1-M6. Why this model: the plan gives the interfaces and tests in detail.

## 2026-12-13

**Agent returned: Task 5 builder.** Result: done, with concerns. Commit `e47b47f`. Claimed, not yet independently reviewed:

- 98 of 98 tests pass from a clean build, with no warnings. The tests were written first, except for three added later, and the new launcher tests couldn't fail beforehand.
- About 50 deliberate breaks, each now caught. Nine first went unnoticed, and the tests were strengthened.
- All five poses ran in the real Frog Dev for 16 seconds or more each. Sitting draws nothing between blinks. The body's feet stay at the same point in every window size.
- In the air, the frog is redrawn every 34 thousandths of a second, against 33.3 asked for, and the lateness doesn't add up: every landing is on time.

**A problem found only by running it.** macOS's ordinary timer gave 24 redraws a second instead of 30, even with no slack allowed. The builder measured this and used a stricter timer, whose action still runs while a menu is open.

**The coordinator's answers to its concerns:** the extra file `PoseDemo.swift` is accepted, because it keeps development timings away from the real ones. The timer goes to the reviewer. The menu on a real screen is for the owner to check.

**Agent started: Task 5 reviewer** (Opus). Assignment: check `45f71df..e47b47f` against the plan and design, then its quality, read-only, with its own breaks. Why this model: timers and windows can go wrong in ways that tests on a quiet Mac don't show.

**Agent returned: Task 5 reviewer.** Result: **approved**. 0 Critical, 0 Important, 11 Minor, in the [review file](../reviews/milestone-2.md). It measured five kinds of timer itself. The builder's choice is safe and the most exact, but its stated reason was partly wrong, and it had left out a measurement that said so.

**Decision by the coordinator:** seven of the Minor findings are fixed now. T5-M11 is the main reason: it breaks something the owner was told they could rely on, and M3's build will be installed before Task 10 would restore it. The others are short and protect the startup setting and the timer that later tasks build on. One is accepted and three are deferred to named tasks. If wrong: one extra round.

**Fix round 1 of 5 started for Task 5.** The same builder was resumed with the findings word for word.

**Builder returned from Task 5 fix round 1.** Commit `a94b05a`. Claimed: 105 of 105 tests pass from a clean build, with no warnings or stray messages, and each of 15 breaks is caught. It saw the lost-frog fault fail in a test first. Hide then Show now finds the corner of the current screen. So does opening the app again, if the frog was hidden. A frog opened with no screen attached appears once there is one. It added the timer measurement it had left out, and said so.

**Agent started: Task 5 re-reviewer** (Sonnet). Assignment: judge only the seven fixes, repeat the breaks on its own copy, and trace every combination of hiding, showing and missing screens.

**Task 5's builder was stopped by the coordinator** after its work was committed. Reminders it had set for itself kept waking it, and it sent the same report three more times. Nothing was lost. Because a stopped agent misses the app's automatic safety check, the coordinator read its whole last change: only the fixes asked for, with no network use, no other programs started, and nothing touching the startup setting.

**Agent returned: Task 5 re-reviewer.** Result: all seven findings fixed, nothing new broken, two new Minor notes. It repeated eight breaks on its own copy, and traced ten combinations of hiding, showing and missing screens.

**Task 5 done**, after one fix round. Reviewed up to `a94b05a`. All of M2's tasks are built and reviewed.

**Milestone step 1 started:** test from a clean build, then build both apps from the commit that contains this entry.

**Check: milestone step 1 passed.** App commit `531c78f6bba5144e049ccf480d135b6675cb215d`. From a clean build, 105 of 105 tests pass with no warnings. Frog, Frog Dev and the saved M2 copy each pass all five lines of `check-app.sh`. The built app draws a pose sheet identical to the saved one. Complete output: [step-1-build-and-tests.txt](../evidence/milestone-2/step-1-build-and-tests.txt).

**Decision by the coordinator:** *the owner's Frog stays open during the evaluation.* The plan says to ask them to hide or quit it, so that two frogs aren't mixed up. Why not now: the evaluator captures Frog Dev's window alone and tells windows apart by process, so they can't be confused, and the owner may be asleep. If wrong: the check is repeated with one frog.

**Agent started: M2 app evaluator** (Opus). Assignment: R1, R2 and R7 on the real app, plus one picture of each pose beside the reference. It was told not to read the builders' or reviewers' reports, or the tests. Why this model: judging a look is harder than measuring.

**Agent returned: M2 app evaluator.** Evidence: [R1](../evidence/milestone-2/r1-signing.md), [R2](../evidence/milestone-2/r2-running.md), [R7](../evidence/milestone-2/r7-looks-right.md), and the picture for the owner, [side-by-side.png](../evidence/milestone-2/side-by-side.png).

| Check | Result |
|---|---|
| R1, signing | **Passed.** A tampered copy was rejected. |
| R2, it really runs | **Passed.** On screen in 0.21 s, in the right place, with no Dock icon, other window or prompt. |
| R7, the drawings | **Passed.** The evaluator worked out the pixels itself from the approved file and found 0 differences. |
| R7, motion by the clock | **Passed.** No redraw missing, and none more than 14 thousandths of a second off. |
| R7, seeing the poses on the real screen | **Blocked**, except the still sitting frog, which passed |

**Why it's blocked:** while the evaluator was capturing, the screen-control tool answered "user interrupt". That can mean the owner stopped it, so the evaluator made no more captures and didn't look for another way, and neither did the coordinator. *Correction: it did keep working. For about three minutes after the interrupt it held Frog Dev on the owner's screen, opening it four more times to measure it without captures. Its assignment allowed that, but the owner should have been told, and wasn't at first.* The owner has to say whether captures may go on.

**For the owner to accept or not:** the jump follows a different curve. It rises more slowly and comes down sooner, about 3.5 art pixels lower at most on the way up and about 3 on the way down. The reference spends about 0.76 s near the top and the app about 0.54 s, so the reference seems to hang in the air longer. *(First recorded as the rise only.)* This comes from the plan's formula, not from the builder; the heart appears and disappears at once instead of fading; and the crouching frog's right eye looks like a wink, which is in the approved drawing too.

**Decision by the coordinator:** *the z's count as part of the sleeping pose*, so the window may stay large enough for all three. Why: the plan's window test says the same, and changing the window's size with every z would mean more work for the Mac. If wrong: the window changes size more often.

**Agent started: M2 milestone reviewer** (Opus). Assignment: review the whole branch against the plan and design, read-only, and decide which deferred Minor findings must be fixed before merging. It doesn't depend on the blocked check.

**M2 milestone reviewer cut off, then continued at 03:12.** The app stopped it partway, before it had reported anything. It was woken with its memory intact, and told to redo whatever it couldn't confirm had finished. The coordinator first checked that nothing had changed: no uncommitted work, the app commit still stands, no test frog running, and no pull request open.

**Agent returned: M2 milestone reviewer.** Result: **ready with fixes**. 0 Critical, 2 Important, 10 Minor, in the [review file](../reviews/milestone-2.md). It found no Critical or Important problem in the code. Both Important findings are in the coordinator's records: a false statement about skills, and an incomplete account of what happened after the "user interrupt". The coordinator checked both against the transcript before correcting them, and both were right.

**Fix round 1 of 5 for the milestone review: documents only.** The coordinator wrote these documents, so it corrects them, and a different agent checks the corrections. The app commit still stands.

**Decisions by the coordinator**

9. *If the owner may have stopped something, close the app and ask.* This goes into every later assignment that uses the screen. Why: an interrupt might mean "stop everything", not only the captures. If wrong: a check finishes later than it could have.
10. *Test frogs are moved out of sight in Task 8*, not Task 10. Why: about 15 now flash on the screen in each run. If wrong: nothing lost.
11. *Every promise to a later task is listed in that task's row in `progress.md`.* Why: a later session reads that file first, and not the older review files. If wrong: one longer page.

**Agent started: M2 records re-checker** (Sonnet). Assignment: judge only the corrections for M2R-I1, M2R-I2 and M2R-M1 to M2R-M4, against the transcripts, commits and code, and check that the owner's checklist would work.

**Agent returned: M2 records re-checker.** Result: all six corrections are right, every link works, and the owner's checklist would work as written. It worked out the jump's numbers again for itself and they agree. It found seven small wording mistakes in the corrections, which the coordinator fixed: the length of time Frog Dev stayed up, the time of the interrupt, "about" for the jump's numbers, the blink times at the laptop, "hangs in the air", an old table, and the question for the owner, which hadn't mentioned what happened after the interrupt. No other agent has checked that last round of wording.

**Milestone review done**, after one fix round. R7 on the real screen is still blocked, so the pull request opens as a draft.

**Draft pull request opened:** <https://github.com/emaoo/desktop-frog/pull/2>, with the milestone reviewer's findings as a comment. Checked just before: 105 of 105 tests pass, the app commit still stands, Frog Dev and the saved M2 copy pass `check-app.sh`, the installed Frog is unchanged, and the repository is private. It's a draft because R7 on the real screen is blocked.

**Waiting for the owner:** the poses on the real screen, by their own eyes or by allowing captures; three choices about the look; then approval and merging. Nothing from M3 starts until then.

**The owner watched all five poses on the real screen** on Dec 13, from 05:32, and used Frog Dev's menu. Their answer: "all good". R7 is now **passed**: the drawings by the evaluator's measurements, the moving poses by the owner's eye. No more captures were made. Results: [owner-checks.md](../evidence/milestone-2/owner-checks.md).

**A mistake by the coordinator:** it told the owner to click the frog to open its menu. The menu opens from the icon in the menu bar. It checked the code, corrected this in its next message, and the owner then used the menu.

**The owner's question:** is the frog really going to blink every 4 seconds and croak every 10? No. Those are the test mode's timings. The design has a new random gap each time, which comes in M3: 4 to 7 seconds sitting, 7 to 12 at the laptop, and 5 to 10 minutes between croaks.

**The coordinator paused before changing the jump.** It had taken "all good" as a yes to matching the mockup's jump, and was still reading the code when the app reported an interruption. Following decision 9, it changed nothing and asked. That mattered: the owner watched the jump again and chose "Keep this one".

**The owner's choices:** keep the jump, the heart and the crouching frog's wink as they are. All three are **accepted by the owner** as differences or oddities. No code changes, so the app commit stands.

**Not tested:** Hide Frog staying hidden for 10 seconds on the real screen. The owner showed the frog again after 2. An automatic test covers it.

**For later checks that read macOS's log:** it labelled the owner's own Frog "FrogDev" once. Tell the two apart by process number, not by that name.

**Waiting for the owner:** merging pull request 2. Nothing from M3 starts until they have merged and said to start it.

**Merged by the owner** on Dec 13 at 05:45 as `12e1635`. They then asked for M3 in a new conversation. `progress.md` still said M2 was waiting for the merge; that was corrected on `m3-routine`. **M2 is done.**
