# R4 and R5: opening at startup

2026-12-12. App commit `1dd277c31524a43b9cae13e355b413d5ca0ece93`, installed as `/Applications/Frog.app`. The owner did the steps. The times come from macOS's own log, read afterward with `/usr/bin/log show`. Times are Pacific. Lines about other apps are left out.

| Time | What macOS recorded |
|---|---|
| 22:10:52 | Frog opened. Startup setting: not registered. |
| 22:14:09 | **Turned on** from Frog's menu. Popup "Login Item Added" posted. |
| 22:14:18 | **Turned off** from Frog's menu. State: `disabled`. |
| 22:18:07 | Logged out |
| 22:18:20 | Logged in. Login items were opened at 22:18:21; Frog was not one of them. |
| 22:19:31 | macOS tidied away the leftover record of the turned-off item |
| 22:21:50 | Owner opened Frog by hand |
| 22:21:53 | **Turned on** again. macOS logged that it should show the popup again. |
| 22:23 | Restarted |
| 22:25:39 | Logged in |
| 22:25:41 | macOS opened Frog by itself |

## R4, startup off: **passed**

The setting was off at logout. For 3 min 30 s after login, until the owner opened it, macOS recorded no launch of Frog. The check asks for 2 minutes.

## R5, startup on: **passed**

`who` gives the login as 22:25. The log gives 22:25:39, and then:

```
22:25:41.328 loginwindow  performAutolaunch, launching: /Applications/Frog.app
$ ps -o pid=,lstart=,comm= -p $(pgrep -x Frog)
650 Sat Dec 12 22:25:41 2026 /Applications/Frog.app/Contents/MacOS/Frog
$ scripts/check-running.sh Frog 1dd277c31524a43b9cae13e355b413d5ca0ece93
PASS: exactly one Frog process is running
PASS: running app was built from commit 1dd277c31524a43b9cae13e355b413d5ca0ece93
PASS: process is running the program file now on disk
PASS: process started after its program file was put there
```

Frog started 2 seconds after login, well within 2 minutes. `loginwindow` opened it, so it wasn't opened by hand.

## The popup the owner asked about

"“Frog” will open automatically when you log in" is macOS's normal notice when an app is added to the login items. It came twice because the setting was turned on twice, at 22:14:09 and 22:21:53. In between, macOS had deleted the turned-off record, so the second time counted as new. Nothing was logged to show it at login or at the restart.

It's a notice, not a permission request: Frog works without any answer to it. The app can't turn it off.

## One confusing detail

macOS's log sometimes calls this process `FrogDev`. It is the installed Frog: same process number, and its path is `/Applications/Frog.app`. Both apps contain the same compiled program, with the same internal ID (`AB9CAEC0-…`), and the log tool looks names up by that ID. Frog Dev was not running.
