# Progress

## Right now

*Updated Dec 13, 03:21*

**Working on:** nothing. Milestone 2 is waiting for you: [draft pull request 2](https://github.com/emaoo/desktop-frog/pull/2).

**Needs you:** look at the moving poses, with the [M2 checklist](evidence/milestone-2/owner-checks.md), or say that an agent may go on capturing Frog Dev's window. The screen tool reported a "user interrupt" at about 00:30:35, which may have been you. No more captures were made, but the test frog stayed on your screen for about three more minutes.

### Milestone 2: Alive

| | Item | What you get |
|---|---|---|
| ✅ | Start the branch, settle how to check a moving frog | An agent can look at the frog on your real screen |
| ✅ | Task 4: all the artwork | [One picture of every pose](evidence/milestone-2/pose-sheet.png). Built, reviewed, fixed and checked. |
| ✅ | Task 5: the frog moves on your screen | All five poses play in the real window. Built, reviewed, fixed and checked. |
| ⛔ | **Checks on the real app** | R1 signing and R2 it runs: passed. R7 it looks right: drawings passed, real screen blocked. |
| ✅ | · Build the M2 app from one exact commit | Done, 105 tests pass |
| ⛔ | · App evaluator looks at each pose on your real screen | Only the sitting frog so far; waiting for your answer |
| ✅ | Review of the whole milestone | The code is sound. Two mistakes in my records. |
| ✅ | · Records corrected, then checked by another agent | Done |
| ⛔ | **[Pull request 2](https://github.com/emaoo/desktop-frog/pull/2)** | A draft until the real-screen check is settled. **Your turn:** look at the poses, make three choices, then merge. |

### The whole project

| | Milestone | What it adds |
|---|---|---|
| ✅ | M1. On the screen | A still frog, a menu and a startup setting. Merged Dec 12. |
| 🔨 | **M2. Alive** | Every pose, moving |
| ⬜ | M3. A life of its own | It sits, works, naps and croaks by itself, and notices when you leave |
| ⬜ | M4. Yours | Click it, drag it, and it remembers its place |

✅ done · 🔨 in progress · ⛔ blocked · ⬜ not started

**More:** [what happened and why](build-record.md) · [agents, skills and tools](workflow-log.md) · [M2 review findings](reviews/milestone-2.md)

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
| M2 step 2: app evaluation, R1, R2, R7 | `m2-artwork` | waiting for owner | `531c78f` | `531c78f` | 0 | M2 step 1 | R1 and R2 passed. R7 blocked: the capture tool reported a user interrupt. Ask the owner before capturing again. |
| M2 step 3: milestone review | `m2-artwork` | done | `0548cb4` | `a7f0b69` | 1 | M2 step 1 | – |
| M2 steps 4–6: evidence, pull request, tell the owner | `m2-artwork` | done | – | – | – | M2 step 3 | [Pull request 2](https://github.com/emaoo/desktop-frog/pull/2), a draft titled [Blocked] |
| M2 step 7: owner's approval of the look, and merge | `m2-artwork` | waiting for owner | – | – | – | R7 | Record `docs/evidence/milestone-2/owner-checks.md` results and the three choices. When R7 is settled, remove [Blocked] and mark the pull request ready. Only the owner merges. Start nothing from M3. |
| Task 6: The routine | `m3-routine` | not started | – | – | 0 | M2 merged | – |
| Task 7: Priorities, naps and away sleep | `m3-routine` | not started | – | – | 0 | Task 6 | – |
| Task 8: Connect the brain to the frog | `m3-routine` | not started | – | – | 0 | Task 7 | **Include in its brief:** let long waits be loose so the Mac can save power, which changes `Schedule` (T5-M4); the log checker starts at the last `started` (decision 7), survives a damaged line (T5-M9), and needs proof that the log was still being written (M2R-M10); make `--speed` and `--check-log` real; move test frogs out of sight (T3-M5, RR-M1, M2R-M9); tests must not leave stray files (T5-M13); say what replaces `normalLaunchPlaysSittingWithNoLog` and `aHiddenFrogStaysHiddenWhateverIsPlayed` (M2R-M8) |
| M3 end steps 1–7 | `m3-routine` | not started | – | – | 0 | Tasks 6–8 | **Before installing M3's build,** fix the installer and startup gaps: T1-M3, T1-M8, MR-M3, T3-M4. M3's pull request repeats: if a monitor is unplugged and the frog is lost, choose Hide, then Show. Any agent using the screen: if the owner may have stopped it, close the app and ask (decision 9). |
| Task 9: Clicking and dragging | `m4-touch` | not started | – | – | 0 | M3 merged | **Include in its brief:** a way to move the window without a new picture (M2R-M6); test a window that changes while the picture doesn't (T5-M6); test lifts below 0 and the window's height at low lifts (T4-M8); even with no lift the jump window is 88 points tall, because of the heart |
| Task 10: Remembering its place | `m4-touch` | not started | – | – | 0 | Task 9 | **Include in its brief:** a Mac with no screen at launch, and what the menu says then (T5-M12); `screens` replaces `startingScreen` (M2R-M7); say what replaces `aVisibleFrogIsNotMovedWhenTheScreenChanges` (M2R-M8) |
| Task 11: Unseen and still | `m4-touch` | not started | – | – | 0 | Task 10 | **Include in its brief:** keep the reasons for pausing apart (M2R-M5); hiding is already done (decision 5); test the two still pictures for Reduce Motion (T4-M8) |
| Task 12: Measuring and the final check | `m4-touch` | not started | – | – | 0 | Task 11 | – |
| M4 end steps 1–7 | `m4-touch` | not started | – | – | 0 | Tasks 9–12 | – |
