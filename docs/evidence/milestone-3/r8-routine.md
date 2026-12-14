# R8. Routine: blocked

App commit: `3f8c45db4740b12d63569d657ea111dc3609643b`. Date: 2026-12-13. Checked by the app evaluator, which did not build the app. Time: 19:21 to 19:23.

The screen-control tool gave no access. Its exact words, at about 19:21, after an approval card for "Frog Dev" and "TextEdit" went unanswered:

> No response to the app access request within the time limit, and its approval card has closed. The user did not decline it, and may not be at the computer. Tell the user what you need access to and why, and that replying here brings up a new card. Do not call request_access again until they reply.

Nothing was declined. Because of the last sentence the request was not repeated, and no other way of sending input or taking pictures was tried. So there are no captures.

## A partial run, with no input sent (not enough to pass)

Commands: `open "build/Frog Dev.app" --args --speed 60 --log FILE`, `scripts/check-running.sh FrogDev COMMIT` (4 PASS), then `"build/Frog Dev.app/Contents/MacOS/FrogDev" --check-log FILE --speed 60`. Log: `build/logs/m3-r8-partial.log (on this Mac only; logs are never committed)`. It lasted 120.9 s, not 5 minutes. **The input in it is the owner's own, not the evaluator's**, so the kinds of input are unknown. A full-screen space was in front, so nothing was compared with the screen.

| Fact from the log | Result |
|---|---|
| Activities | Sitting, laptop and nap all seen; 4 croaks |
| Fell asleep | Twice, at 5.19 s (during a nap) and 5.71 s (on the laptop) without input |
| Woke | Once, to sitting, no jump in the log, at most 0.6 s after the input (worked out from two clocks) |
| Nap with input | One nap got input in 4 checks and went on until its time was up |
| `--check-log` | "No rule broken", exit 0. Late checks 0, longest 0.0 s |
| `becameActive` | None |
| Processor, asleep | 0.13 s in 30 s, about 0.4% |

## Noticed

- The second croak has the same time as the waking at 20.53 s, so the frog croaks at the very moment it opens its eyes. No rule was broken, but it was not seen, and may look odd.
- `--check-log` says "Away sleeps: 1", while the log shows two starting. The second had not ended when the app was closed. Whether the count means finished sleeps is not known. *Coordinator, later: it counts only those that the owner's return ended, and the report now says so.*

## Not tested

Five minutes with input; three or more sleeps and wakings on purpose; which of mouse movement, click, scroll and key wakes it; whether the tool's input resets macOS's idle time; every capture; flicker or jumps in place; processor use while awake for 30 s.
