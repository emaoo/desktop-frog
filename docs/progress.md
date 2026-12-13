# Progress

## Right now

*Updated Dec 13, 03:12*

**Working on:** Milestone 2, the review of the whole milestone. An agent is reading all of it together. It was cut off partway and is now continuing. [See the app beside the approved artwork](evidence/milestone-2/side-by-side.png).

**Time left:** about 25 minutes until the M2 pull request, if the reviews find nothing big. This is an estimate from how long M1's steps took.

**Needs you:** one answer. The screen-control tool was interrupted while an agent was looking at Frog Dev. Did you stop it, and may it go on? Until then, seeing the poses on your real screen is ⛔ blocked.

### Milestone 2: Alive

| | Item | What you get |
|---|---|---|
| ✅ | Start the branch, settle how to check a moving frog | An agent can look at the frog on your real screen |
| ✅ | Task 4: all the artwork | [One picture of every pose](evidence/milestone-2/pose-sheet.png). Built, reviewed, fixed and checked. |
| ✅ | Task 5: the frog moves on your screen | All five poses play in the real window. Built, reviewed, fixed and checked. |
| ⛔ | **Checks on the real app** | R1 signing and R2 it runs: passed. R7 it looks right: drawings passed, real screen blocked. |
| ✅ | · Build the M2 app from one exact commit | Done, 105 tests pass |
| ⛔ | · App evaluator looks at each pose on your real screen | Only the sitting frog so far; waiting for your answer |
| 🔨 | **Review of the whole milestone** | *in progress* |
| ⬜ | Pull request | **Your turn:** approve the look, then merge |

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
| M2 step 3: milestone review | `m2-artwork` | in review | `0548cb4` | – | 0 | M2 step 1 | Milestone reviewer is working |
| M2 steps 4–6: evidence, pull request, tell the owner | `m2-artwork` | not started | – | – | – | M2 step 3 | – |
| M2 step 7: owner's approval of the look, and merge | `m2-artwork` | not started | – | – | – | M2 pull request | Needs the owner |
| Task 6: The routine | `m3-routine` | not started | – | – | 0 | M2 merged | – |
| Task 7: Priorities, naps and away sleep | `m3-routine` | not started | – | – | 0 | Task 6 | – |
| Task 8: Connect the brain to the frog | `m3-routine` | not started | – | – | 0 | Task 7 | – |
| M3 end steps 1–7 | `m3-routine` | not started | – | – | 0 | Tasks 6–8 | – |
| Task 9: Clicking and dragging | `m4-touch` | not started | – | – | 0 | M3 merged | – |
| Task 10: Remembering its place | `m4-touch` | not started | – | – | 0 | Task 9 | – |
| Task 11: Unseen and still | `m4-touch` | not started | – | – | 0 | Task 10 | – |
| Task 12: Measuring and the final check | `m4-touch` | not started | – | – | 0 | Task 11 | – |
| M4 end steps 1–7 | `m4-touch` | not started | – | – | 0 | Tasks 9–12 | – |
