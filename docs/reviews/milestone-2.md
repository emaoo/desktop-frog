# Milestone 2: review findings

Every finding, and what happened to it. C is Critical, I is Important, M is Minor.

## Task 4, first review (`517c224..e088e02`): approved

The artwork and timing are correct everywhere the reviewer looked. Most findings are about mistakes the tests wouldn't notice: of 19 breaks it tried, 17 passed unseen.

| ID | Where | Finding | State |
|---|---|---|---|
| T4-M1 | `AnimatorTests` | The rule that treats a millionth of a second early as on time isn't tested for takeoff, landing, blink or croak. The builder's report said takeoff and landing were covered; they weren't. | **Fixed** in `62a92c8`, confirmed by a new reviewer |
| T4-M2 | `AnimatorTests` | Moving the airborne body, the airborne legs or the sleeping frog's lower part sideways goes unnoticed. The body must never shift. | **Fixed** in `62a92c8`, confirmed by a new reviewer |
| T4-M3 | `PoseSheet` | Three frames are missing: blink and croak together, once sitting and twice at the laptop | **Fixed** in `62a92c8`, confirmed by a new reviewer |
| T4-M4 | `LauncherTests` | Only the image's rough size is checked. A sheet with no frogs, or upside-down ones, would pass. | **Fixed** in `62a92c8`, confirmed by a new reviewer |
| T4-M5 | `PoseSheet` | The letter N looks like "Π" | **Fixed** in `62a92c8`, confirmed by a new reviewer |
| T4-M6 | `PoseSheet` | Larger than its job needs, with its own font and drawing loop | Accepted: it's a development aid, and R7 checks the real window |
| T4-M7 | `PoseSheet` | Scales 1 to 3 give the same image, unlike the comment says. Only 4 is used. | Closed: only 4 is used. The comment gets corrected when the file is next changed. |
| T4-M8 | `AnimatorTests` | Two Reduce Motion pictures, the limit on negative lift, and the jump window's height at low lifts aren't tested | Deferred: Task 9 for the lift, Task 11 for Reduce Motion |
| T4-M9 | `Animator` | A blink or croak given a start time in the future is reported late. Nothing does this. | Closed: blinks and croaks always start "now", so a future start can't happen |
| T4-M10 | `LauncherTests` | If a refused option were accepted by mistake, the test would start the real app and hang | **Fixed** in `a94b05a`, as T5-M8 |

For Task 9's brief: even with no lift, the jump window is 88 points tall, because the heart floats above the frog.

## Task 4, re-review of fix round 1 (`1783167..62a92c8`): all five fixed

| ID | Where | Finding | State |
|---|---|---|---|
| T4-M11 | `PoseSheetTests` | The tests count exact pixels, so any change to the artwork would break them, though the messages do say what was being counted | Accepted: the artwork is meant to change only with the owner's approval |

## Task 5, first review (`45f71df..e47b47f`): approved

Everything asked for is there, and the timer, hiding and log behave correctly. All eight of the reviewer's own breaks passed the tests unseen; three of those were harmless.

| ID | Where | Finding | State |
|---|---|---|---|
| T5-M1 | `AppParts` | If the live app were wired so that Frog Dev used macOS's real startup service, no test would notice | **Fixed** in `a94b05a`, confirmed by a new reviewer |
| T5-M2 | `AppParts`, `AppController` | `--show-pose` could stop working, or stop after one blink or jump, unnoticed | **Fixed** in `a94b05a`, confirmed by a new reviewer |
| T5-M3 | `AppParts` | The comment says an ordinary timer gives 24 redraws a second. In a real app like Frog it is about 28. The builder had measured this and didn't report it. The stricter timer is still better: 0.1 thousandths of a second late, against about 2. | **Fixed** in `a94b05a`, confirmed by a new reviewer |
| T5-M4 | `AppParts` | Long waits are as strict as short ones, so macOS can't group the frog's wakeups with others to save power. Small cost: about 0.3% of the processor while asleep. | **Fixed** in M3, `b744be6` |
| T5-M5 | `AppPartsTests` | Cancelling an action that is already waiting to run isn't tested | **Fixed** in `a94b05a`, confirmed by a new reviewer |
| T5-M6 | `FrogPlayerTests` | A window that changes size while the picture stays the same isn't tested | Deferred to Task 9, the first time this can happen |
| T5-M7 | `Launcher` | `--log` given with `--pose-sheet` is ignored without a word | Accepted: `--pose-sheet` writes one picture and ends, so there is nothing to log |
| T5-M8 | `LauncherTests` | If a refused option were accepted by mistake, the test would start the real app and hang. Same as T4-M10. | **Fixed** in `a94b05a`, confirmed by a new reviewer |
| T5-M9 | `EventLog` | If the disk fills up, a half-written line is joined to the next one | **Fixed** in M3, `0aef665` |
| T5-M10 | `Launcher` | The message for a log that can't be opened is raw and misleading | **Fixed** in `a94b05a`, confirmed by a new reviewer |
| T5-M11 | `AppController` | Hide then Show no longer brings back a frog lost when a monitor is unplugged. **M1's pull request told the owner to do exactly that.** | **Fixed** in `a94b05a`, confirmed by a new reviewer |

For Task 10's brief: cover a Mac with no screen at launch. For the owner's checks: the greyed-out startup item in Frog Dev, and animation while the menu is open.

## Task 5, re-review of fix round 1 (`718a73f..a94b05a`): all seven fixed

| ID | Where | Finding | State |
|---|---|---|---|
| T5-M12 | `AppController` | With no screen attached, the menu can say "Hide Frog" although nothing is visible | Deferred to Task 10, which handles screens |
| T5-M13 | `LauncherTests` | If a refusal is ever broken, the failing test leaves two stray files in the project folder | **Fixed** in M3, `e95cf9c` |

## Milestone review of the whole branch (`0548cb4..b7f8023`): ready with fixes

No Critical or Important problem in the code. Both Important findings are in the records.

| ID | Where | Finding | State |
|---|---|---|---|
| M2R-I1 | `workflow-log.md` | It said no subagent had loaded a skill. Agent 18 had. | **Corrected**, confirmed by a new agent |
| M2R-I2 | `workflow-log.md`, the record, R7 | They said the evaluator stopped after the "user interrupt". It stopped capturing, but kept opening Frog Dev on the owner's screen for about three minutes. | **Corrected**, confirmed by a new agent |
| M2R-M1 | The record | The jump's difference was only half described: it also comes down sooner. The cause is the plan's formula. | Corrected; the owner chooses |
| M2R-M2 | The record | "Opening the app again" moves the frog to the right corner only if it was hidden | Corrected |
| M2R-M3 | Both review files | Some findings were settled but still read as open | Corrected |
| M2R-M4 | `progress.md` | Promises to later tasks were easy to miss, and the owner's checks weren't written down | Corrected: listed in `progress.md`, and in [owner-checks.md](../evidence/milestone-2/owner-checks.md) |
| M2R-M5 | `FrogPlayer`, `AppController` | One on/off switch means both "hidden" and "no screen". Adding "display asleep" to it would let reopening the app draw on a sleeping display. | Deferred to Task 11 |
| M2R-M6 | `AppController` | The frog can't be moved without a new picture, which dragging needs | Deferred to Task 9 |
| M2R-M7 | `AppController` | `startingScreen` is a second place for tests to swap parts | Deferred to Task 10, which replaces it |
| M2R-M8 | `AppControllerTests` | Three tests describe behavior that M3 and M4 will change on purpose | Task 8's part is **done** in M3: two tests were replaced. The third is deferred to Task 10. |
| M2R-M9 | The tests | About 15 frogs flash on the screen in each run, up from about 3 | **Fixed** in M3, `e95cf9c` |
| M2R-M10 | `EventLog` | If the log stopped working, a check that looks for *no* events would seem to pass | **Fixed** in M3, `0aef665`: the log says "alive" every minute |

It confirmed that every other deferred finding can wait, and closed nine older ones. It suggested telling the owner about the sleeping frog's window, which has about 30 points of empty space above it when no z's show. The z's count as part of the pose.
