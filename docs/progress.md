# Progress

States: `not started`, `building`, `in review`, `fixing`, `waiting for owner`, `blocked`, `accepted by the owner`, `done`.

| Item | Branch | State | Start commit | Last reviewed commit | Fix round | Depends on | Next action |
|---|---|---|---|---|---|---|---|
| Task 1: Project, signing and app bundle | `m1-on-screen` | done | `cdb174b` | `c2a48e8` | 1 | – | – |
| Publish private repository | `m1-on-screen` | done | – | – | – | Task 1 | – |
| Task 2: A still frog in the corner | `m1-on-screen` | done | `edc2a9e` | `a1ceea4` | 0 | Task 1 | – |
| Task 3: Menu and opening at startup | `m1-on-screen` | done | `4099841` | `39417e8` | 1 | Task 2 | – |
| M1 step 1: app commit and builds | `m1-on-screen` | done | – | `1dd277c` | – | Tasks 1–3 | App commit is `1dd277c` |
| M1 step 2: app evaluation, R1–R3 | `m1-on-screen` | waiting for owner | `1dd277c` | `1dd277c` | 0 | M1 step 1 | R1 passed. R2 measured parts passed, the rest is checklist part A for the owner. R3 failed; fallback in use. |
| M1 step 3: milestone review | `m1-on-screen` | done | `f0c046c` | `157662b` | 1 | M1 step 2 | – |
| M1 steps 4–6: evidence, pull request, tell the owner | `m1-on-screen` | done | – | – | – | M1 step 3 | [Pull request 1](https://github.com/emaoo/desktop-frog/pull/1) |
| M1 startup checks, R4–R6 | `m1-on-screen` | waiting for owner | – | – | – | M1 pull request | Owner follows `docs/evidence/milestone-1/owner-checks.md`, part B. On resuming after the restart, record R5 first, **before opening or closing Frog**: `ps -o lstart= -p $(pgrep -x Frog)` against the login time from `who`. |
| M1 step 7: owner's approval and merge | `m1-on-screen` | waiting for owner | – | – | – | R4–R6 | Only the owner merges. Start nothing from M2 until then. |
| Task 4: All the artwork | `m2-artwork` | not started | – | – | 0 | M1 merged | – |
| Task 5: The frog moves on the screen | `m2-artwork` | not started | – | – | 0 | Task 4 | – |
| M2 end steps 1–7 | `m2-artwork` | not started | – | – | 0 | Tasks 4–5 | – |
| Task 6: The routine | `m3-routine` | not started | – | – | 0 | M2 merged | – |
| Task 7: Priorities, naps and away sleep | `m3-routine` | not started | – | – | 0 | Task 6 | – |
| Task 8: Connect the brain to the frog | `m3-routine` | not started | – | – | 0 | Task 7 | – |
| M3 end steps 1–7 | `m3-routine` | not started | – | – | 0 | Tasks 6–8 | – |
| Task 9: Clicking and dragging | `m4-touch` | not started | – | – | 0 | M3 merged | – |
| Task 10: Remembering its place | `m4-touch` | not started | – | – | 0 | Task 9 | – |
| Task 11: Unseen and still | `m4-touch` | not started | – | – | 0 | Task 10 | – |
| Task 12: Measuring and the final check | `m4-touch` | not started | – | – | 0 | Task 11 | – |
| M4 end steps 1–7 | `m4-touch` | not started | – | – | 0 | Tasks 9–12 | – |
