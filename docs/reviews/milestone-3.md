# Milestone 3: review findings

Every finding, and what happened to it. C is Critical, I is Important, M is Minor.

## Task 6, first review (`877dec5..f1744a8`): needs fixes

The app code is correct, including with uneven, real-life check times: the reviewer ran 400,000 checks per case at two speeds and nothing came early, or later than one check. The Important finding is in a test helper. Of the reviewer's 18 breaks, 12 passed the tests unseen; two of those were harmless.

| ID | Where | Finding | State |
|---|---|---|---|
| T6-I1 | `BrainDriver` | A shared test helper says it switches off the five-minute rule, and doesn't. A correct Task 7 would have broken at least 10 of Task 6's tests. | In fix round 1 |
| T6-M1 | `BrainDriver` | Every test starts the clock at 0; the real one starts at a large number. Three breaks that ignore the starting time went unnoticed. | In fix round 1 |
| T6-M2 | `BrainRoutineTests` | The brain could measure the owner's activity over the wrong time, or with the wrong limit, unnoticed | In fix round 1 |
| T6-M3 | `BrainRoutineTests` | Four smaller gaps: input counted twice, input ending a laptop period early, lengths leaning short, and only whole seconds | In fix round 1 |
| T6-M4 | `Timings` | `blinkGap(for:)` needn't be public | In fix round 1 |
| T6-M5 | `BrainRoutineTests` | Two unclear names and a comment about something that isn't there | In fix round 1 |

It judged the builder's two extras: comparing `Timings` is justified, and `blinkGap` is in the right place.

**Worth knowing:** at `--speed 60` the "last two minutes" shrink to 2 seconds, so the frog almost never sees "in between". The equal-share rule can only be judged at normal speed.
