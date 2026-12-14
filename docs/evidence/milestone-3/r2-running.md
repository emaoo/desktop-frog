# R2. It really runs: blocked

App commit: `3f8c45db4740b12d63569d657ea111dc3609643b`. Date: 2026-12-13. Checked by the app evaluator, which did not build the app. Times: 19:15 to 19:24.

The screen-control tool gave no access. Its exact words, at about 19:21, after an approval card for "Frog Dev" and "TextEdit" went unanswered:

> No response to the app access request within the time limit, and its approval card has closed. The user did not decline it, and may not be at the computer. Tell the user what you need access to and why, and that replying here brings up a new card. Do not call request_access again until they reply.

Nothing was declined. Because of the last sentence the request was not repeated, and no other way of sending input or taking pictures was tried. So there are no captures.

## What was measured without permission (not enough to pass)

Commands: `scripts/check-app.sh "build/Frog Dev.app" COMMIT` (5 PASS), `open "build/Frog Dev.app"`, `scripts/check-running.sh FrogDev COMMIT` (4 PASS), and a small Swift program reading `CGWindowListCopyWindowInfo`. Done at 19:15, 19:23 and 19:24.

| Fact | Result |
|---|---|
| Windows of FrogDev | Two within 1 s of opening: the frog, 84 x 56 at (1586, 976) and later (1586, 978), layer 21; and the 38 x 38 menu bar icon, layer 25. No other window |
| Dock icon | Activation policy "accessory", which has none. Not seen by eye |
| Became the front app | No |
| **On screen** | **No.** macOS reported the frog's window as not on screen in all three runs. The icon was on screen for about 1.5 s of the first run only |

**Why it wasn't on screen:** at 19:23 and 19:24 a window from another app filled the screen, with no Dock and no menu bar icons showing, so a full-screen space was in front. The design says the frog stays out of those. At 19:15 the same cause is likely but the space wasn't measured correctly then. So this is no sign of a fault, but the frog has **not** been seen visible in the corner.

## Not tested

Looking at the frog, opening the real menu and reading its three items, Hide Frog, Show Frog, and Quit. Frog Dev was closed from the command line instead.

## A throwaway copy was used

As `docs/evidence/milestone-2/screen-control.md` describes, a copy with a Dock icon was built outside the project so that the access request could be shown. It was opened twice (19:16 to 19:21, and 19:24 for 3 s). The second time it came to the front and switched the screen away from the full-screen space for a moment. None of the results above come from it. It has been deleted.
