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
| T4-M7 | `PoseSheet` | Scales 1 to 3 give the same image, unlike the comment says. Only 4 is used. | Deferred to the milestone review |
| T4-M8 | `AnimatorTests` | Two Reduce Motion pictures, the limit on negative lift, and the jump window's height at low lifts aren't tested | Deferred: Task 9 for the lift, Task 11 for Reduce Motion |
| T4-M9 | `Animator` | A blink or croak given a start time in the future is reported late. Nothing does this. | Deferred to Task 5, which starts them |
| T4-M10 | `LauncherTests` | If a refused option were accepted by mistake, the test would start the real app and hang | Deferred: goes away as Tasks 5 and 8 build those options |

For Task 9's brief: even with no lift, the jump window is 88 points tall, because the heart floats above the frog.

## Task 4, re-review of fix round 1 (`1783167..62a92c8`): all five fixed

| ID | Where | Finding | State |
|---|---|---|---|
| T4-M11 | `PoseSheetTests` | The tests count exact pixels, so any change to the artwork would break them, though the messages do say what was being counted | Accepted: the artwork is meant to change only with the owner's approval |
