# Milestone 1: review findings

Every finding, and what happened to it. C is Critical, I is Important, M is Minor.

## Task 1, first review (`cdb174b..7a24f70`): needs fixes

| ID | Where | Finding | State |
|---|---|---|---|
| T1-I1 | `check-running.sh` | Reports all PASS while an old copy is running, if the whole app folder was renamed into place. Renaming a folder doesn't change the times of the files in it. Reproduced by the reviewer. | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-I2 | `install.sh` | Deletes the working app before the new one is known to be good. A failed copy, the same path for source and destination, or a badly signed build each leave the owner with no working app. First two reproduced by the reviewer. | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-M1 | `check-app.sh` | An empty commit argument silently skips the commit check | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-M2 | `build-app.sh` | If `git status` fails, the build is stamped as clean | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-M3 | `install.sh` | A running Frog whose app was deleted from disk isn't found or stopped | Fixed in M3, see the M3 review file |
| T1-M4 | `build-app.sh` | A failure other than signing leaves a half-made app in `build/` | Closed: the checks and the installer reject a half-made app |
| T1-M5 | `LaunchOptionsTests` | No test for `--pose-sheet` or `--check-log`, or for their failing exit code | **Closed** in M2: tested in Tasks 4 and 5 |
| T1-M6 | `LaunchOptions` | `--log --check-log` takes the second option as the log's path | **Fixed** in M2, Task 5 (`e47b47f`) |
| T1-M7 | `check-running.sh` | A process started in the same second the file was placed passes | Closed: the fix for T1-I1 catches it |

Also noted, not a code fix: the report doesn't show the failing test being seen *before* the code was written. The tests themselves match the plan.

## Task 1, re-review of fix round 1 (`3ff53a0..c2a48e8`): all four fixed

| ID | Where | Finding | State |
|---|---|---|---|
| T1-M8 | `install.sh` | If putting the old app back ever failed, the script wouldn't say where it had kept it (a hidden `.Frog-previous-…` folder in Applications) | Fixed in M3, see the M3 review file |

The re-reviewer judged the fixes by reading the code and the builder's saved output. It ran nothing itself.

## Task 2, first review (`edc2a9e..a1ceea4`): approved

| ID | Where | Finding | State |
|---|---|---|---|
| T2-M1 | `SpritesTests` | The color test checks that every reference color is present, but not that no extra color was added | **Fixed** in M2, Task 4 (`e088e02`) |
| T2-M2 | Builder's saved output | The failing run stopped at the first test target, so it doesn't show the window and position tests failing first | Noted; later builders show a failure for each target |

Questions it left for the real screen: is the frog visible on a normal desktop, in front of the Dock and below the menu bar; do clicks on empty pixels reach it; and where does it sit if the Dock hides itself?

## Task 3, first review (`4099841..f1bfd9e`): needs fixes

| ID | Where | Finding | State |
|---|---|---|---|
| T3-I1 | `FrogMenuTests`, `Fakes` | All tests pass even when choosing the startup item does nothing, in either direction. Shown by the reviewer, who disconnected each one. The app code is correct; the tests can't tell. | **Fixed** in `39417e8`, confirmed by a new reviewer |
| T3-M1 | `FrogMenuTests` | Hide and Quit can be swapped and all tests still pass. The tests also bypass AppKit's way of choosing a menu item, which works reliably if the application object is created first (10 of 10 runs). | **Fixed** in `39417e8`, confirmed by a new reviewer |
| T3-M2 | `AppControllerTests` | Hiding is checked by the app's own flag, not by whether the window is gone | Raised to **Important** by the milestone reviewer, as MR-I1. It was first deferred on the promise that the app evaluator would check it on screen. That didn't happen. |
| T3-M3 | `FrogMenu` | A rounding mistake draws the menu bar icon one pixel row too tall | **Fixed** in `39417e8`, confirmed by a new reviewer |
| T3-M4 | `FrogMenu` | If macOS refuses a startup change, the owner sees only that the checkmark didn't change | Fixed in M3, see the M3 review file |
| T3-M5 | `AppControllerTests` | One test briefly shows a real frog on the screen | **Fixed** in M3, `e95cf9c`: test frogs now stay far off the screen |

On the builder's four concerns: the filled icon is acceptable, and the owner should judge its look; `@MainActor` is right; the other two are T3-M1 and T3-I1.

Meant for the app evaluator: hide the frog, open the app again, and expect one visible frog. **This was never done**: the screen-control tool failed, and the coordinator left it off the evaluator's list. It is now covered by MR-I1 and the owner's checklist. Passed on to the owner's startup test: if the Dock isn't up yet at login, the frog could start lower than usual.

## Task 3, re-review of fix round 1 (`33fbcf2..39417e8`): all three fixed

No new findings. The re-reviewer repeated the breaks on its own copy: turning on does nothing, turning off does nothing, Hide and Quit swapped, and the icon's row rounding removed. Each one made a test fail.

## Milestone review of the whole branch (`f0c046c..c1554c2`): ready with fixes

| ID | Where | Finding | State |
|---|---|---|---|
| MR-I1 | `AppControllerTests`, this file | No test shows that hiding removes the frog, or that opening the app again brings it back. The reviewer disconnected hiding and the test still passed. The record also said the evaluator would check this, and it never did. The app itself behaves correctly. | **Fixed** in `157662b`, confirmed by a new reviewer |
| MR-M1 | `FrogPanel` | Drawing the frog also brings it to the front, so any redraw would undo Hide. Harmless in M1, which draws only when showing. From Task 5 on, the next blink could bring a hidden frog back. | **Fixed** in M2, Task 5 (`e47b47f`) |
| MR-M2 | `Launcher`, `AppParts` | `--speed` and `--log` are accepted and do nothing, though decision 3 says an unbuilt option gives an error | **Fixed** in M2: `--log` works, and `--speed` works since M3 |
| MR-M3 | `install.sh` | If interrupted in the instant between moving the old app aside and putting the new one in, it leaves no Frog in Applications. The old app survives in a hidden folder. A failed first install also says "the old app was restored" when there wasn't one. | Fixed in M3, see the M3 review file |
| MR-M4 | Records | Some claims had no saved evidence | Fixed. It was first marked "Corrected" too early: the re-reviewer found one claim still without evidence, which was then produced. |
| MR-M5 | `LoginItem` | Frog Dev also offers "Open When Mac Starts". Choosing it there would give two frogs at login. | **Fixed** in M2, Task 5 (`e47b47f`): greyed out, and never calls macOS |

### Its verdict on every deferred finding

*As it stood at the end of M1. The State columns above are the current ones.*

| ID | Verdict | Do it by |
|---|---|---|
| T3-M2 | **Fix before merge** | Now, as MR-I1 |
| T1-M3, T1-M8, T3-M4 | Can wait | Before M3's install |
| T1-M5 | Can wait | Tasks 4 and 8 |
| T1-M6, T3-M5 | Can wait | Task 5 |
| T2-M1 | Can wait | Task 4 |
| T1-M4 | Can wait | No deadline; a half-made app is rejected by the checks |
| T1-M7 | Closed | The fix for T1-I1 already catches it |

### What it set aside, and the coordinator's answer

| Set aside | Answer |
|---|---|
| A monitor is unplugged while Frog runs | Task 10. Until then, Hide then Show brings the frog back, and the pull request says so. |
| The Dock isn't ready at login, so the frog starts too low | Added to the owner's startup steps |
| Where the frog sits if the Dock hides itself | Covered by a geometry test; not seen on a real screen |
| Hide then Show puts the frog back in the corner | Fine until Task 10 remembers its place |
| No screen at all when Frog starts | Task 10 |
| `install.sh` doesn't reopen Frog | Not asked for |
| The menu bar icon is filled, not an outline | The owner decides, in the checklist |
| The unexplained missed clicks in Task 2's review | R11–R13 in M4 use real clicks |
| Whether the startup setting survives replacing the app | Check the menu after M3's install |

## Milestone re-review (`661b385..157662b`, and the record corrections in `661b385`)

MR-I1 fixed, MR-M2's record fixed, MR-M4 fixed except for one claim, which the coordinator then settled. No new Critical or Important findings.

| ID | Where | Finding | State |
|---|---|---|---|
| RR-M1 | `AppControllerTests` | If the menu test failed partway, an icon or open menu might stay until the test process ends. Not verified. | **Fixed** in M3, `6cf007e`: no test opens a real menu now |
