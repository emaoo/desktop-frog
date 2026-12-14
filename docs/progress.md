# Progress

## Right now

*Updated Dec 14, 15:16*

**Working on:** milestone 3, "A life of its own". The code is built, and the review of the whole milestone found no fault in the frog. Its fixes are made and checked. Both apps are built again. Still missing: three checks on the real app.

**Needs you:** are you at your Mac and ready for about 25 minutes? Leave any full-screen app, click Allow on the card for Frog Dev and TextEdit, then keep your hands off the mouse and keyboard until chat says it's done. Installing is a separate question, later.

**Also yours:** changing the GitHub repository to public. The files and history were checked first, and the docs are updated. [What was found](record/milestone-3.md).

### Milestone 3: A life of its own

| | Item | What you get |
|---|---|---|
| ✅ | Start the branch, record the M2 merge, assign leftover work | Gaps in the plan found and decided before building |
| ✅ | Task 6: the routine | The frog chooses between sitting, working and napping. Built, reviewed, fixed and checked. |
| ✅ | Task 7: priorities and the two sleeps | It notices when you leave, and moving the mouse doesn't end a nap. Built, reviewed, fixed and checked. |
| ✅ | Task 8: connect it to the real frog | You can watch it live its day, sped up if you like. Built, reviewed, fixed and checked. |
| ✅ | Installer and startup gaps | Safe to install. Built, reviewed, fixed twice and checked. |
| ✅ | Review of the whole milestone | No fault in the frog. Its nine findings are settled and checked. |
| ⛔ | Checks on the real app | Signing (R1) passed, and is run again on each new build. Waiting for your permission card: it runs (R2), routine (R8), never steals your keyboard (R10). |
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
| Publish private repository | `m1-on-screen` | done | – | – | – | Task 1 | Created private. The owner decided on Dec 14 to make it public. |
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
| Task 8: Connect the brain to the frog | `m3-routine` | done | `95e56be` | `37bcd29` | 1 | Task 7 | – |
| Installer and startup gaps | `m3-routine` | done | `6ecdad7` | `24cd1f3` | 2 | Task 8 | – |
| M3 end steps 1–7 | `m3-routine` | waiting for owner | `12e1635` | `8b85d47` | 1 | Tasks 6–8, installer and startup gaps | Step 1 done again after the review: app commit `f4632d4`. Step 2: R1 passed; R2, R8 and R10 blocked, because the permission card went unanswered. Step 3, the milestone review, came first (decision 32): ready with fixes (M3R-I1, M1 to M8). Fix round 1 (`19fe724`, `e5a3cf6`) is confirmed.  Then step 2 again, after the owner says they're ready: a new app evaluator, with `.superpowers/sdd/2026-12-12-desktop-frog/m3-evaluator-brief.md`. The owner said yes (Dec 13) to screen use for R2, R8 and R10, Frog Dev and TextEdit only; but first **ask whether they're at the Mac and ready**: they must click Allow on the card before keeping hands off, and have no full-screen app in front. **Ask separately in chat** before installing or starting R9, and follow the plan's corrected R9 steps exactly: a break of 6 to 9 minutes, charger, lid open, a complete log path, any silence over about a minute looked into (decision 29), and the startup setting compared before and after (promised in M1). No log is ever committed. M3's pull request repeats: if a monitor is unplugged and the frog is lost, choose Hide, then Show. Any agent using the screen: if the owner may have stopped it, close the app and ask (decision 9). |
| Task 9: Clicking and dragging | `m4-touch` | not started | – | – | 0 | M3 merged | **Include in its brief:** a way to move the window without a new picture (M2R-M6); test a window that changes while the picture doesn't (T5-M6); test lifts below 0 and the window's height at low lifts (T4-M8); even with no lift the jump window is 88 points tall, because of the heart; connect `AppController.clicked()`; decide what a drag that begins during a jump does (M3 decision 16) |
| Task 10: Remembering its place | `m4-touch` | not started | – | – | 0 | Task 9 | **Include in its brief:** a Mac with no screen at launch, and what the menu says then (T5-M12); `screens` replaces `startingScreen` (M2R-M7); say what replaces `aVisibleFrogIsNotMovedWhenTheScreenChanges` (M2R-M8) |
| Task 11: Unseen and still | `m4-touch` | not started | – | – | 0 | Task 10 | **Include in its brief:** keep the reasons for pausing apart (M2R-M5); hiding is already done (decision 5); test the two still pictures for Reduce Motion (T4-M8); **stopping the brain while hidden collides with M3** (M3R-M3): the log checker then misses "alive" lines after 62 s and refuses any new kind of line, `aHiddenFrogStaysHiddenWhateverIsPlayed` expects changes while hidden, and there is no reason for "shown again"; decide whether a frog covered by a full-screen app should stop drawing |
| Task 12: Measuring and the final check | `m4-touch` | not started | – | – | 0 | Task 11 | – |
| M4 end steps 1–7 | `m4-touch` | not started | – | – | 0 | Tasks 9–12 | – |
