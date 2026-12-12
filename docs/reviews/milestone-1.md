# Milestone 1: review findings

Every finding, and what happened to it. C is Critical, I is Important, M is Minor.

## Task 1, first review (`cdb174b..7a24f70`): needs fixes

| ID | Where | Finding | State |
|---|---|---|---|
| T1-I1 | `check-running.sh` | Reports all PASS while an old copy is running, if the whole app folder was renamed into place. Renaming a folder doesn't change the times of the files in it. Reproduced by the reviewer. | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-I2 | `install.sh` | Deletes the working app before the new one is known to be good. A failed copy, the same path for source and destination, or a badly signed build each leave the owner with no working app. First two reproduced by the reviewer. | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-M1 | `check-app.sh` | An empty commit argument silently skips the commit check | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-M2 | `build-app.sh` | If `git status` fails, the build is stamped as clean | **Fixed** in `c2a48e8`, confirmed by a new reviewer |
| T1-M3 | `install.sh` | A running Frog whose app was deleted from disk isn't found or stopped | Deferred |
| T1-M4 | `build-app.sh` | A failure other than signing leaves a half-made app in `build/` | Deferred |
| T1-M5 | `LaunchOptionsTests` | No test for `--pose-sheet` or `--check-log`, or for their failing exit code | Deferred |
| T1-M6 | `LaunchOptions` | `--log --check-log` takes the second option as the log's path | Deferred |
| T1-M7 | `check-running.sh` | A process started in the same second the file was placed passes | Deferred; the fix for T1-I1 may close it |

Also noted, not a code fix: the report doesn't show the failing test being seen *before* the code was written. The tests themselves match the plan.

## Task 1, re-review of fix round 1 (`3ff53a0..c2a48e8`): all four fixed

| ID | Where | Finding | State |
|---|---|---|---|
| T1-M8 | `install.sh` | If putting the old app back ever failed, the script wouldn't say where it had kept it (a hidden `.Frog-previous-…` folder in Applications) | Deferred |

The re-reviewer judged the fixes by reading the code and the builder's saved output. It ran nothing itself.

## Task 2, first review (`edc2a9e..a1ceea4`): approved

| ID | Where | Finding | State |
|---|---|---|---|
| T2-M1 | `SpritesTests` | The color test checks that every reference color is present, but not that no extra color was added | Deferred |
| T2-M2 | Builder's saved output | The failing run stopped at the first test target, so it doesn't show the window and position tests failing first | Noted; later builders show a failure for each target |

Questions it left for the real screen: is the frog visible on a normal desktop, in front of the Dock and below the menu bar; do clicks on empty pixels reach it; and where does it sit if the Dock hides itself?

## Task 3, first review (`4099841..f1bfd9e`): needs fixes

| ID | Where | Finding | State |
|---|---|---|---|
| T3-I1 | `FrogMenuTests`, `Fakes` | All tests pass even when choosing the startup item does nothing, in either direction. Shown by the reviewer, who disconnected each one. The app code is correct; the tests can't tell. | **Fixed** in `39417e8`, confirmed by a new reviewer |
| T3-M1 | `FrogMenuTests` | Hide and Quit can be swapped and all tests still pass. The tests also bypass AppKit's way of choosing a menu item, which works reliably if the application object is created first (10 of 10 runs). | **Fixed** in `39417e8`, confirmed by a new reviewer |
| T3-M2 | `AppControllerTests` | Hiding is checked by the app's own flag, not by whether the window is gone | Deferred; the app evaluator checks it on screen |
| T3-M3 | `FrogMenu` | A rounding mistake draws the menu bar icon one pixel row too tall | **Fixed** in `39417e8`, confirmed by a new reviewer |
| T3-M4 | `FrogMenu` | If macOS refuses a startup change, the owner sees only that the checkmark didn't change | Deferred |
| T3-M5 | `AppControllerTests` | One test briefly shows a real frog on the screen | Deferred |

On the builder's four concerns: the filled icon is acceptable, and the owner should judge its look; `@MainActor` is right; the other two are T3-M1 and T3-I1.

Passed on to the app evaluator: hide the frog, open the app again, and expect one visible frog. Passed on to the owner's startup test: if the Dock isn't up yet at login, the frog could start lower than usual.

## Task 3, re-review of fix round 1 (`33fbcf2..39417e8`): all three fixed

No new findings. The re-reviewer repeated the breaks on its own copy: turning on does nothing, turning off does nothing, Hide and Quit swapped, and the icon's row rounding removed. Each one made a test fail.
