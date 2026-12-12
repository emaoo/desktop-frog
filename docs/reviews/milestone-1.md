# Milestone 1: review findings

Every finding, and what happened to it. C is Critical, I is Important, M is Minor.

## Task 1, first review (`cdb174b..7a24f70`): needs fixes

| ID | Where | Finding | State |
|---|---|---|---|
| T1-I1 | `check-running.sh` | Reports all PASS while an old copy is running, if the whole app folder was renamed into place. Renaming a folder doesn't change the times of the files in it. Reproduced by the reviewer. | Fix round 1 |
| T1-I2 | `install.sh` | Deletes the working app before the new one is known to be good. A failed copy, the same path for source and destination, or a badly signed build each leave the owner with no working app. First two reproduced by the reviewer. | Fix round 1 |
| T1-M1 | `check-app.sh` | An empty commit argument silently skips the commit check | Fix round 1 |
| T1-M2 | `build-app.sh` | If `git status` fails, the build is stamped as clean | Fix round 1 |
| T1-M3 | `install.sh` | A running Frog whose app was deleted from disk isn't found or stopped | Deferred |
| T1-M4 | `build-app.sh` | A failure other than signing leaves a half-made app in `build/` | Deferred |
| T1-M5 | `LaunchOptionsTests` | No test for `--pose-sheet` or `--check-log`, or for their failing exit code | Deferred |
| T1-M6 | `LaunchOptions` | `--log --check-log` takes the second option as the log's path | Deferred |
| T1-M7 | `check-running.sh` | A process started in the same second the file was placed passes | Deferred; the fix for T1-I1 may close it |

Also noted, not a code fix: the report doesn't show the failing test being seen *before* the code was written. The tests themselves match the plan.
