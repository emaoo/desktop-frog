# R3: can the screen-control tool use the frog?

2026-12-12, app commit `1dd277c31524a43b9cae13e355b413d5ca0ece93`. Result: **failed**.

Accessibility and Screen Recording were both granted to Claude on the Mac. The tool then has to be given each app by name.

| Tried | State at the time | Answer |
|---|---|---|
| `Frog Dev`, `Frog` | Neither running, Frog not installed | "don't match any installed or running application" |
| `Frog Dev`, `Frog` | Frog Dev running (confirmed by `check-running.sh`), Frog in Applications | Same |
| `local.desktop-frog.dev`, `local.desktop-frog` | Same | Same |
| `/Applications/Frog.app` | Same, after clearing old copies from macOS's registry and waiting 90 s | Same |
| Listing apps that match "frog" | Same | Empty list |

Frog Dev was checked before and after it was opened for the second row:

```
$ scripts/check-app.sh "build/Frog Dev.app" 1dd277c31524a43b9cae13e355b413d5ca0ece93
PASS: signature is valid and sealed
PASS: signed by an Apple Development authority
PASS: has a team and is not ad hoc
PASS: app settings are valid
PASS: built from commit 1dd277c31524a43b9cae13e355b413d5ca0ece93
$ scripts/check-running.sh FrogDev 1dd277c31524a43b9cae13e355b413d5ca0ece93
PASS: exactly one FrogDev process is running
PASS: running app was built from commit 1dd277c31524a43b9cae13e355b413d5ca0ece93
PASS: process is running the program file now on disk
PASS: process started after its program file was put there
exit 0
```

The owner was never shown a request, so nothing was refused by them.

What is known: macOS itself knows both apps. `lsappinfo` lists Frog Dev as running, with type `UIElement`, which means no Dock icon. Spotlight finds both. The tool's list of running apps held only ordinary apps with Dock icons.

Likely, not proven: the tool leaves out running apps without a Dock icon, and reads its list of installed apps only now and then.

Consequence: the fallback in the plan applies. The owner does the by-eye checks by hand. Later milestones planned to use this tool for R7, R8 and R10–R17, so this matters beyond M1.

## Later

In M2 the cause was found, and a way around it: the tool leaves out apps without a Dock icon. See [screen-control.md](../milestone-2/screen-control.md). The result for M1 stays **failed**.
