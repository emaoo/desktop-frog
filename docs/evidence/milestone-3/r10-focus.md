# R10. Focus: blocked

App commit: `3f8c45db4740b12d63569d657ea111dc3609643b`. Date: 2026-12-13. Checked by the app evaluator, which did not build the app.

The screen-control tool gave no access. Its exact words, at about 19:21, after an approval card for "Frog Dev" and "TextEdit" went unanswered:

> No response to the app access request within the time limit, and its approval card has closed. The user did not decline it, and may not be at the computer. Tell the user what you need access to and why, and that replying here brings up a new card. Do not call request_access again until they reply.

Nothing was declined. Because of the last sentence the request was not repeated, and no other way of sending input or taking pictures was tried. So there are no captures.

TextEdit was never opened and nothing was typed. The partial run in `r8-routine.md` has no `becameActive` event in 120.9 s and 9 changes of activity, but nothing was being typed into a test document, so it does not answer this check.

# Not for the evaluator: not tested

Closing the lid, locking the screen, and the two-hour session.
