# Milestone 3: review findings

Every finding, and what happened to it. C is Critical, I is Important, M is Minor.

## Task 6, first review (`877dec5..f1744a8`): needs fixes

The app code is correct, including with uneven, real-life check times: the reviewer ran 400,000 checks per case at two speeds and nothing came early, or later than one check. The Important finding is in a test helper. Of the reviewer's 18 breaks, 12 passed the tests unseen; two of those were harmless.

| ID | Where | Finding | State |
|---|---|---|---|
| T6-I1 | `BrainDriver` | A shared test helper says it switches off the five-minute rule, and doesn't. A correct Task 7 would have broken at least 10 of Task 6's tests. | **Fixed** in `e10e21f`, confirmed by a new reviewer |
| T6-M1 | `BrainDriver` | Every test starts the clock at 0; the real one starts at a large number. Three breaks that ignore the starting time went unnoticed. | **Fixed** in `e10e21f`, confirmed by a new reviewer |
| T6-M2 | `BrainRoutineTests` | The brain could measure the owner's activity over the wrong time, or with the wrong limit, unnoticed | **Fixed** in `e10e21f`, confirmed by a new reviewer |
| T6-M3 | `BrainRoutineTests` | Four smaller gaps: input counted twice, input ending a laptop period early, lengths leaning short, and only whole seconds | **Fixed** in `e10e21f`, confirmed by a new reviewer |
| T6-M4 | `Timings` | `blinkGap(for:)` needn't be public | **Fixed** in `e10e21f`, confirmed by a new reviewer |
| T6-M5 | `BrainRoutineTests` | Two unclear names and a comment about something that isn't there | **Fixed** in `e10e21f`, confirmed by a new reviewer |

It judged the builder's two extras: comparing `Timings` is justified, and `blinkGap` is in the right place.

**Worth knowing:** at `--speed 60` the "last two minutes" shrink to 2 seconds, so the frog almost never sees "in between". The equal-share rule can only be judged at normal speed.

## Task 6, re-review of fix round 1 (`7edc7d9..e10e21f`): all six fixed

| ID | Where | Finding | State |
|---|---|---|---|
| T6-M6 | `BrainRoutineTests` | The limits for blink gaps are looser than their comment says | **Fixed** in `44085f1`, seen by Task 7's reviewer |
| T6-M7 | `BrainRoutineTests` | One check in a helper is already settled by the lines before it | **Fixed** in `44085f1`, seen by Task 7's reviewer |

It confirmed the builder's claim that one break ("the level read for 60 s earlier") changes nothing: 900,000 comparisons, no difference.

## Task 7, first review (`07fd35c..aaadea3`): needs fixes

The reviewer wrote its own model of the owner's rules from the design and compared the two in 1,200 random runs per setup, with uneven and very late checks, at two speeds. The only differences were T7-I2 and T7-M2. An idle reading that wobbles by a few thousandths of a second does no harm.

| ID | Where | Finding | State |
|---|---|---|---|
| T7-I1 | `BrainLifetimeTests`, `BrainPriorityTests` | Two one-line mistakes would let the routine cut a jump or a drag short, against the owner's top rule, and no test would notice. The code is right today. | **Fixed** in `ca59529`, confirmed by a new reviewer |
| T7-I2 | `Brain` | Letting go when the frog wasn't being dragged should do nothing, but it can wake the frog or end its activity a moment early | **Fixed** in `ca59529`, confirmed by a new reviewer |
| T7-M1 | `Brain` | After a click, that second's input may not be counted | **Fixed** in `ca59529`, confirmed by a new reviewer |
| T7-M2 | `Brain` | Each time the Mac wakes, up to a second of awake time isn't counted toward the next croak | **Fixed** in `ca59529`, confirmed by a new reviewer |
| T7-M3 | `Brain` | The steps are numbered differently from the design's | **Fixed** in `ca59529`, confirmed by a new reviewer |
| T7-M4 | `BrainLifetimeTests` | In the simulated days, every click lands exactly on a check and no check is ever late | **Fixed** in `ca59529`, confirmed by a new reviewer |
| T7-M5 | Both test files | A repeated filter and two badly indented lines | **Fixed** in `ca59529`, confirmed by a new reviewer |

## Task 7, re-review of fix round 1 (`62e406d..ca59529`): all seven fixed

| ID | Where | Finding | State |
|---|---|---|---|
| T7-M6 | `BrainPriorityTests` | If a jump were broken, one test would crash the whole run instead of failing cleanly | **Fixed** in `e95cf9c`, seen by Task 8's reviewer |
| T7-M7 | `BrainLifetimeTests` | The simulated days alone wouldn't notice the five-minute rule being skipped for one check after a jump | Accepted: a test written for exactly that case does notice |

It looked into the builder's exemption: it covers one check, after a jump, in a case that needs a check almost five minutes late. It hides nothing that another test doesn't catch.

## Task 8, first review (`95e56be..0aef665`): needs fixes

The frog itself behaves correctly everywhere the reviewer looked. The trouble is in what is meant to prove it: the test command and the log checker. The reviewer fooled the checker in several ways, and also ran 162 honest made-up lives through it, none of which it called bad.

| ID | Where | Finding | State |
|---|---|---|---|
| T8-I1 | `AppControllerTests` | One test opens the real menu, which often ends the whole test run early. `swift test` then still reports success, even if tests had failed. **It has done this since milestone 1.** The coordinator repeated it: 3 of 4 runs stopped early. | Fixed in round 1, confirmed |
| T8-I2 | `LogChecker` | A sleeping frog whose one-second check has died passes, because its animation keeps writing lines. It would never wake. | Fixed in round 1, confirmed |
| T8-I3 | `LogChecker` | A frog that ignores the five-minute rule passes | Fixed in round 1, confirmed |
| T8-I4 | `LogChecker` and its test | One impossible "late" line excuses everything, and the test for that checks nothing | Fixed in round 1, confirmed |
| T8-I5 | `Routine` | No test would notice if blinks or croaks never reached the frog on the screen | Fixed in round 1, confirmed |
| T8-M1 to M5 | `LogChecker` | Too lenient in five smaller ways: how a run begins, how often it croaks, unknown lines, the wrong `--speed`, and an impossible idle time | Fixed in round 1, confirmed |
| T8-M6 to M8 | `Routine`, `LogChecker` | Three rare cases where an honest log would be called bad | Fixed in round 1, confirmed |
| T8-M9 to M14 | Tests | Six gaps, two of them tests that could fail because the Mac is busy or someone types | Fixed in round 1, confirmed |
| T8-M15 | `InputReader`, `Routine` | The same cleaning-up is done twice | Fixed in round 1, confirmed |

**Does T8-I1 undo earlier results?** No. A run that stops early doesn't print the last line, "Test run with N tests passed". The coordinator looked up every recorded full run in M1, M2 and M3: each has that line. Breaks judged only by the exit code could be wrong, so Task 8's builder must redo any of those. It redid all 27.

### Task 8 re-review

Reviewed `b8f5371..37bcd29`. **All 20 fixed, nothing new broken.** The re-reviewer switched off each new checker rule in turn, and a named test failed every time. It ran the whole test suite six times, and every run finished with 335 tests passed. T8-M10 to M13 and M15 it checked by reading, not by a break.

| ID | Where | New finding, all Minor | State |
|---|---|---|---|
| T8R-M1 | `LogChecker` | A small "late" line can switch off one of the new rules. Only a made-up log can do this. | **Fixed** in `768ce67`, confirmed by the installer reviewer |
| T8R-M2 | Tests | An empty message crashes the test run instead of naming the failed test. It still counts as a failure. | **Fixed** in `768ce67`, confirmed by the installer reviewer |
| T8R-M3 | `scripts/test.sh` | "0 tests passed" would count as a pass | **Fixed** in `768ce67`, confirmed by the installer reviewer |
| T8R-M4 | `AppControllerTests` | A leftover function nothing uses | **Fixed** in `768ce67`, confirmed by the installer reviewer |
| T8R-M5 | `LogChecker` | Some long silences are either an honest stall or a fault, and the log can't tell which. The report doesn't mention them. | **Fixed** in `768ce67`, confirmed by the installer reviewer |

## Installer and startup gaps

Reviewed `6ecdad7..25d4d7f`. **Needs fixes:** 0 Critical, 5 Important, 9 Minor. Single interruptions and ordinary failures were safe in every try, including 120 tries of closing a real terminal in the middle.

| ID | Where | Finding | State |
|---|---|---|---|
| IG-I1 | `install.sh` | A second interruption right after the first, or one just after a failure, can leave no Frog and say nothing. 9 of 41 tries. | Fixed in round 1, confirmed |
| IG-I2 | `install.sh` | If something else appears where Frog belongs during the swap, it is deleted without a word | Fixed in round 1, confirmed |
| IG-I3 | `install.sh` | It can say "the running Frog was stopped" while it is still running | Fixed in round 1, confirmed |
| IG-I4 | `FrogMenu` | If macOS refuses but the setting changed anyway, the menu says "Couldn't Change" | Fixed in round 1, confirmed |
| IG-I5 | `test-install.sh` | The rule for which Frog to stop, as it will really run, has no test. The rule itself is right. | Fixed in round 1, confirmed |
| IG-M1 to M8 | `install.sh` | A name clash with an old leftover, messages that leave something out, one more way to interrupt, leftovers that aren't mentioned, an unused variable | Fixed in round 1, confirmed |
| IG-M9 | Tests | Seven breaks in the installer and one in the log checker that no test noticed | Fixed in round 1, confirmed |

**Cannot verify without touching the owner's Frog:** the real swap in `/Applications`. The reviewer compared that path with the tested one: only the place, one check of that place, and the wider rule for stopping a Frog differ.

### Re-review of the installer and startup gaps

Reviewed `f8e6702..d771098`. **All 14 fixed.** It placed single interruptions before nearly every line of the installer, then 720 pairs and 900 triples. Every time, the old Frog was back, the new one was in place and checked, or the message said where the old one was. Not covered: Ctrl-C before line 120 of the script, where the tests ran in a way that ignores it.

| ID | Where | New finding, both Minor | State |
|---|---|---|---|
| IG-R1 | `install.sh` | The command for getting the old Frog back is printed with a full stop after it, so pasting it gives the wrong name | Fixed in round 2, confirmed |
| IG-R2 | `install.sh` | If two installs run at the very same moment, one can delete the app the other just installed. The old Frog comes back. | Fixed in round 2, confirmed |

**Fix round 2,** `d7561e4..24cd1f3`: both fixed, nothing new broken. The re-reviewer pasted the printed command and ran it, also with awkward folder names, and got the old Frog back every time.

## Milestone review (whole branch)

Reviewed `12e1635..c6f0e11`. **Ready with fixes:** 0 Critical, 1 Important, 8 Minor. It found no fault in how the frog behaves, and the parts fit together. The important finding is in the instructions for the owner's session.

| ID | Where | Finding | State |
|---|---|---|---|
| M3R-I1 | The plan's R9 steps | They could have wasted the owner's two hours: a break of over 10 minutes lets the Mac sleep, and then no away sleep counts; the log's path didn't work; two promises weren't written where the session is run | Fixed in the plan and `progress.md`, confirmed |
| M3R-M1 | `LogChecker` | If macOS slowed the app's check by more than about 10 seconds while its pictures went on, an honest log would be called bad. Not seen on this Mac. | Accepted for M3, and written into the R9 steps (decision 34) |
| M3R-M2 | Records | macOS slowing apps that nobody is looking at ("App Nap") wasn't mentioned | Recorded, confirmed |
| M3R-M3 | Task 11's row | Stopping the hidden frog's brain will collide with the log checker and one test | Added to the row, confirmed |
| M3R-M4 | `install.sh` | It never says that the install worked, or that a stopped Frog must be reopened | Fixed by the builder, confirmed |
| M3R-M5 | M1 and M2 review files | Nine finished findings still looked unfinished | Corrected, confirmed |
| M3R-M6 | Evidence | A two-minute log showing when the owner used the Mac was committed, though the plan says logs never are | Removed from the branch. It is still in the branch's history, which anyone can read once the repository is public. It holds the frog's events and idle times, nothing typed. Erasing it is the owner's decision. |
| M3R-M7 | `progress.md` | "Everything is checked" claimed too much | Corrected, confirmed |
| M3R-M8 | `LogChecker` | The report line "Away sleeps" doesn't say what it counts | Fixed by the builder, confirmed |

**Every older finding:** it judged each open, deferred or accepted one. All those meant for Task 8 or "before M3's install" were really done. Still to come: T4-M8, T5-M6 and M2R-M6 in Task 9; T5-M12, M2R-M7 and a third of M2R-M8 in Task 10; T4-M8 and M2R-M5 in Task 11. All are in those tasks' rows. The rest can be closed, including the croak at the moment of waking: it looks like a yawn, about once in 450 sleeps at normal speed.

**Set aside by the reviewer, and the coordinator's ruling on each:**

| Not judged | Ruling |
|---|---|
| The look on the real screen, and whether it takes the keyboard | R2, R8 and R10, after the owner is ready |
| Closing the lid, locking, switching users, display sleep, battery use | Not tested in M3, and said so in the pull request. Display sleep and measuring belong to Tasks 11 and 12. |
| Whether the startup setting survives an install | Asked before and after M3's install, now in the plan's R9 steps |
| The real swap in Applications | Happens once, at the install the owner agrees to |
| Drawing while a full-screen app covers the frog | Added to Task 11's row to decide |
| A drag that starts during a jump | Task 9 (decision 16) |
| Falling asleep during a video or call | As designed |

### Check of the milestone review's fixes

Checked `c6f0e11..8b85d47`, by an agent that made none of them. **All fixed, nothing new broken.** It read the corrected session steps as if it had to carry them out, opened each commit named as a fix, and found no log, key or email address in the branch's files. It found five small wording points, such as a time that differed by a minute between two files and a missing command in the session steps. The coordinator corrected them.
