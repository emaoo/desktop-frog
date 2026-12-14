# R1. Signing: passed

App commit: `3f8c45db4740b12d63569d657ea111dc3609643b`. Date: 2026-12-13. Checked by the app evaluator, which did not build the app. Time: 19:21.

| App | `scripts/check-app.sh APP COMMIT` | `codesign --verify --strict APP` | `codesign -dvv APP` |
|---|---|---|---|
| `build/milestones/M3/Frog.app` (never opened) | 5 PASS, exit 0 | exit 0 | `Authority=Apple Development` (holder left out), a team is present, no `Signature=adhoc`, identifier `local.desktop-frog` |
| `build/Frog Dev.app` | 5 PASS, exit 0 | exit 0 | the same, identifier `local.desktop-frog.dev` |

**Can the script fail?** A copy of the milestone app in a scratch folder, with one byte added by `printf x >> t.app/Contents/MacOS/Frog`: "FAIL: signature is valid and sealed", exit 1.
