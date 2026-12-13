# Progress

## Right now

*Updated Dec 13, 08:11*

**Working on:** milestone 3, "A life of its own". Task 8 is being built: it connects the frog's brain to the frog on your screen. The builder was stopped by the usage limit from 07:09 to 08:10 and has carried on. A test frog, Frog Dev, may appear on your screen for a few minutes.

**Needs you:** nothing yet. Near the end I'll ask before using your screen and before installing anything.

### Milestone 3: A life of its own

| | Item | What you get |
|---|---|---|
| ✅ | Start the branch, record the M2 merge, assign leftover work | Gaps in the plan found and decided before building |
| ✅ | Task 6: the routine | The frog chooses between sitting, working and napping. Built, reviewed, fixed and checked. |
| ✅ | Task 7: priorities and the two sleeps | It notices when you leave, and moving the mouse doesn't end a nap. Built, reviewed, fixed and checked. |
| 🔨 | **Task 8: connect it to the real frog** | You can watch it live its day, sped up if you like |
| ⬜ | Installer and startup gaps | Safe to install |
| ⬜ | Checks on the real app | Routine (R8), signing (R1), it runs (R2), never steals your keyboard (R10) |
| ⬜ | Review of the whole milestone | |
| ⬜ | Pull request 3 | Yours to review and merge |
| ⬜ | Your two-hour session (R9) | Only if you say yes |

### The whole project

| | Milestone | What it adds |
|---|---|---|
| ✅ | M1. On the screen | A still frog, a menu and a startup setting. Merged Dec 12. |
| ✅ | M2. Alive | Every pose, moving. Merged Dec 13. |
| 🔨 | **M3. A life of its own** | It sits, works, naps and croaks by itself, and notices when you leave |
| ⬜ | M4. Yours | Click it, drag it, and it remembers its place |

✅ done · 🔨 in progress · ⛔ blocked · ⬜ not started

**More:** [what happened and why](build-record.md) · [agents, skills and tools](workflow-log.md) · [M3 review findings](reviews/milestone-3.md)

## Details, for resuming

States: `not started`, `building`, `in review`, `fixing`, `waiting for owner`, `blocked`, `accepted by the owner`, `done`.

| Item | Branch | State | Start commit | Last reviewed commit | Fix round | Depends on | Next action |
|---|---|---|---|---|---|---|---|
| Task 1: Project, signing and app bundle | `m1-on-screen` | done | `cdb174b` | `c2a48e8` | 1 | – | – |
| Publish private repository | `m1-on-screen` | done | – | – | – | Task 1 | – |
| Task 2: A still frog in the corner | `m1-on-screen` | done | `edc2a9e` | `a1ceea4` | 0 | Task 1 | – |
| Task 3: Menu and opening at startup | `m1-on-screen` | done | `4099841` | `39417e8` | 1 | Task 2 | – |
| M1 step 1: app commit and builds | `m1-on-screen` | done | – | `1dd277c` | – | Tasks 1–3 | App commit is `1dd277c` |
| M1 step 2: app evaluation, R1–R3 | `m1-on-screen` | done | `1dd277c` | `1dd277c` | 0 | M1 step 1 | R1 and R2 passed. R3 failed; the plan's fallback was used. |
| M1 step 3: milestone review | `m1-on-screen` | done | `f0c046c` | `157662b` | 1 | M1 step 2 | – |
| M1 steps 4–6: evidence, pull request, tell the owner | `m1-on-screen` | done | – | – | – | M1 step 3 | [Pull request 1](https://github.com/emaoo/desktop-frog/pull/1) |
| M1 startup checks, R4–R6 | `m1-on-screen` | done | – | `1dd277c` | – | M1 pull request | All passed |
| M1 step 7: owner's approval and merge | `m1-on-screen` | done | – | – | – | – | Merged by the owner as `0548cb4` |
| Task 4: All the artwork | `m2-artwork` | done | `517c224` | `62a92c8` | 1 | M1 merged | – |
| Task 5: The frog moves on the screen | `m2-artwork` | done | `45f71df` | `a94b05a` | 1 | Task 4 | – |
| M2 step 1: app commit and builds | `m2-artwork` | done | – | `531c78f` | – | Tasks 4–5 | App commit is `531c78f` |
| M2 step 2: app evaluation, R1, R2, R7 | `m2-artwork` | done | `531c78f` | `531c78f` | 0 | M2 step 1 | R1, R2 and R7 passed, R7's moving poses by the owner's eye. Ask the owner before capturing the screen again. |
| M2 step 3: milestone review | `m2-artwork` | done | `0548cb4` | `a7f0b69` | 1 | M2 step 1 | – |
| M2 steps 4–6: evidence, pull request, tell the owner | `m2-artwork` | done | – | – | – | M2 step 3 | [Pull request 2](https://github.com/emaoo/desktop-frog/pull/2) |
| M2 step 7: owner's approval of the look, and merge | `m2-artwork` | done | – | – | – | R7 | Look approved; jump, heart and wink kept. Merged by the owner as `12e1635` |
| Task 6: The routine | `m3-routine` | done | `877dec5` | `e10e21f` | 1 | M2 merged | – |
| Task 7: Priorities, naps and away sleep | `m3-routine` | done | `07fd35c` | `ca59529` | 1 | Task 6 | – |
| Task 8: Connect the brain to the frog | `m3-routine` | building | `0aed540` | – | 0 | Task 7 | **Include in its brief:** let long waits be loose so the Mac can save power, which changes `Schedule` (T5-M4); the log checker starts at the last `started` (decision 7), survives a damaged line (T5-M9), and needs proof that the log was still being written (M2R-M10); make `--speed` and `--check-log` real; move test frogs out of sight (T3-M5, RR-M1, M2R-M9); tests must not leave stray files (T5-M13); say what replaces `normalLaunchPlaysSittingWithNoLog` and `aHiddenFrogStaysHiddenWhateverIsPlayed` (M2R-M8). Also decisions 17 to 24. |
| Installer and startup gaps | `m3-routine` | not started | – | – | 0 | Task 8 | T1-M3, T1-M8, MR-M3 and T3-M4; decisions 25 and 26. Must be done and reviewed before asking the owner to install. Never touch the owner's installed Frog while testing. |
| M3 end steps 1–7 | `m3-routine` | not started | – | – | 0 | Tasks 6–8, installer and startup gaps | **Ask in chat** before capturing or controlling the screen (R8, R10), and separately before installing or starting R9. M3's pull request repeats: if a monitor is unplugged and the frog is lost, choose Hide, then Show. Any agent using the screen: if the owner may have stopped it, close the app and ask (decision 9). |
| Task 9: Clicking and dragging | `m4-touch` | not started | – | – | 0 | M3 merged | **Include in its brief:** a way to move the window without a new picture (M2R-M6); test a window that changes while the picture doesn't (T5-M6); test lifts below 0 and the window's height at low lifts (T4-M8); even with no lift the jump window is 88 points tall, because of the heart; connect `AppController.clicked()`; decide what a drag that begins during a jump does (M3 decision 16) |
| Task 10: Remembering its place | `m4-touch` | not started | – | – | 0 | Task 9 | **Include in its brief:** a Mac with no screen at launch, and what the menu says then (T5-M12); `screens` replaces `startingScreen` (M2R-M7); say what replaces `aVisibleFrogIsNotMovedWhenTheScreenChanges` (M2R-M8) |
| Task 11: Unseen and still | `m4-touch` | not started | – | – | 0 | Task 10 | **Include in its brief:** keep the reasons for pausing apart (M2R-M5); hiding is already done (decision 5); test the two still pictures for Reduce Motion (T4-M8) |
| Task 12: Measuring and the final check | `m4-touch` | not started | – | – | 0 | Task 11 | – |
| M4 end steps 1–7 | `m4-touch` | not started | – | – | 0 | Tasks 9–12 | – |
