# R2. It really runs, measured parts (milestone 1)

- App commit under test: 1dd277c31524a43b9cae13e355b413d5ca0ece93
- Date: 2026-12-12, about 16:03 to 16:05 Pacific time
- App opened: `/Applications/Frog.app`, using `open /Applications/Frog.app` (process `Frog`, pid 7042). The saved copy and `Frog Dev.app` were not opened. No other frog was running before or after.
- How I measured: a small Swift program (in `/private/tmp/claude-501/s/554197337642/scratchpad/eval1/probe.swift`) that asks macOS for window facts (`CGWindowListCopyWindowInfo`, `NSScreen`, `NSWorkspace`, `NSWindow.windowNumber(at:belowWindowWithWindowNumber:)`) and `lsappinfo`. There were no screenshots, no clicks, no AppleScript. I did not see the screen. I record only facts about the frog, the Dock and the menu bar, plus the name of the app in front.

## Overall: the measured parts below all **passed**. The by-eye part is **not tested**, so R2 as a whole is not yet confirmed. See the last section.

## Checks that prove which app ran

Run before opening, on the installed app: `scripts/check-app.sh /Applications/Frog.app 1dd277c...` gave exit 0, with all five PASS lines (signature valid, Apple Development, team and not ad hoc, settings valid, built from commit 1dd277c...). It was run again after opening (exit 0, same lines) and a third time after quitting.

Run after opening: `scripts/check-running.sh Frog 1dd277c31524a43b9cae13e355b413d5ca0ece93` gave exit 0:
```
PASS: exactly one Frog process is running
PASS: running app was built from commit 1dd277c31524a43b9cae13e355b413d5ca0ece93
PASS: process is running the program file now on disk
PASS: process started after its program file was put there
```
(One ordering note: I ran check-running.sh about a second after `open` returned, not before. It needs the process to exist, so it can only run after.)

## Screen facts

Main screen frame (0, 0, 1710 x 1107), visibleFrame (0, 67, 1710 x 1001) in AppKit coordinates (origin bottom left). So the Dock is at the bottom and 67 points tall, and the menu bar takes the top 39 points. Only one screen. Scale 2.0.
The Dock has several full-screen-sized windows (1710 x 1107), at least one on screen at layer 20. They are the Dock's own overlay windows. This matters for the hit test below.
The menu bar window belongs to the Window Server, at layer 24, 1710 x 38.

## 1. Time to appear: **passed**

I started polling for an on-screen Frog window wider than 40 points (to ignore the small menu bar item), then recorded the time just before `open`.
- `open` was issued at 1797120190.996 (epoch seconds) and returned at 1797120191.081.
- The first on-screen frog window was seen at 1797120191.311.
- That is **0.315 s** after the open started. The limit is under 3 s.
`lsappinfo` also says the app took 0.19 s from launch to check-in.

## 2. Windows the process has: **passed**

Asked with `kCGWindowListOptionAll`, so off-screen windows would also show. Owner `Frog`, pid 7042:

| Window | Bounds (x, y, width x height; y from top) | Layer | On screen |
|---|---|---|---|
| 19180 (the frog) | (1590, 984) 80 x 56 | 21 | yes |
| 19181 (menu bar item) | (1190, 0) 38 x 38 | 25 | yes |

Exactly two windows: one frog window and the menu bar item, nothing else (no hidden, off-screen or extra windows). Neither has a title. Alpha 1 for both.

## 3. Where the frog is: **passed**

Expected, worked out from the design ("about 40 points from the right edge, feet level with the top of the Dock") and the real frames:
- Right edge: 1710 - 40 = 1670, so the window spans x = 1590 to 1670 for 80 points of width.
- Feet level with the top of the Dock: the visible frame starts 67 above the bottom, so the bottom of the window is at y = 1107 - 67 = 1040 (from the top), so the top is at 1040 - 56 = 984.
- Expected window: (1590, 984, 80 x 56).

Measured: (1590, 984, 80 x 56). That is an exact match: 40 points from the right edge, bottom edge exactly at the top of the Dock.
This assumes the window's bottom edge is where the feet are. The window is exactly 80 x 56, so the art has no spare margin to hide a gap. Whether the feet look level is for the owner's eyes.

## 4. In front of the Dock, below the menu bar, size: **passed**

- Layers: Dock 20 < frog 21 < menu bar 24 < frog's own menu bar item 25. The frog is in front of the Dock and below the menu bar.
- Size: the window is 80 x 56, which is 0 points larger than the 80 x 56 frog on every side (limit 8).
- Position check: the frog's top (984 from top) is far below the menu bar (bottom at 38 to 39).

## 5. No Dock icon: **passed**

`lsappinfo` reports `ApplicationType = "UIElement"` for pid 7042 (bundle `/Applications/Frog.app`, `local.desktop-frog`). `LSUIElement` is also set in the app settings. UIElement apps have no Dock icon.

## 6. Which app is in front: **passed**, with one oddity

| Moment | App in front |
|---|---|
| Before the first open | Claude |
| Just after the first open (about 0.3 s) | Claude |
| 3 s after the first open | Claude |
| Before the second open | Claude |
| 2 s after the second open | **Frog** |
| About 6 s later (the next probe) and for the rest of the run | Claude |

The frog did not take focus on the first open, and did not take it by itself at any time after that. The only time it was in front was right after the second open, which is the owner "opening the app", and the design allows that.
Oddity: the same action (`open`) took focus the second time but not the first. Also, I did not touch focus, yet Claude was in front again by the next probe, so something other than me gave focus back within about 6 s. I did not find out what. It might be the app handing it back, or my own host app. I cannot tell from these facts alone, so I record it and do not claim the frog did or did not do it.

## 7. Opening a second time: **passed**

`open /Applications/Frog.app` again while it ran:
- Still one process: `pgrep -lx Frog` gave only `7042 Frog`.
- Still the same two windows (19180 and 19181), the same numbers, in the same place: frog at (1590, 984, 80 x 56), layer 21.
- A second open did not start a second copy and did not move the frog.

## 8. Hit testing: **passed**

For each run the program took the frog window's current bounds and asked macOS what window is at each point, in two ways: (a) scanning the on-screen window list from front to back for the first window containing the point, and (b) `NSWindow.windowNumber(at:belowWindowWithWindowNumber:)`. The points: the middle, the four corners 2 points inside, and four points 12 points outside the middle of each side. A point inside passes only if both ways say it is the frog window. A point outside passes only if neither does.

- Runs: 1 first run (just after the second open), then 24 runs from 16:03:28 to 16:04:28 (about 2.5 s apart, one minute). That is 25 runs of 9 points = 225 point checks.
- Misses: **0**. All inside points hit the frog window in both ways, every run. All outside points hit something other than the frog in every run.
- What was hit outside the frog window: scan method named the Dock (its full-screen overlay window) for left, right and top; the AppKit method returned the app in front (Claude) for those three, and the Dock for the bottom point. This is expected. The Dock's overlay window is layer 20 and is transparent.
- Full-screen app in front: no. In every run, the front app had no window the size of a screen (`frontmostHasScreenSizedWindow=false`). So the earlier "points inside briefly hit something else" problem did not show up here, but it was also not tested against a full-screen app, so this says nothing about that case.
- Front app during the runs: Frog in the first run, Claude in the other 24.
- Mouse events were not simulated, so this shows where macOS says the windows are. It does not prove a click is received. (The clickable-area rule is also not shown by this: a point inside the window is the frog window's, and that is all that was checked.)

Run log is in `/private/tmp/claude-501/s/554197337642/scratchpad/eval1/hitall.out` and `hit1.out`.

## Summary of parts

| Part | Result | Key fact |
|---|---|---|
| 1. Time to appear | **passed** | 0.315 s |
| 2. Windows | **passed** | 2: frog window and menu bar item |
| 3. Position | **passed** | (1590, 984, 80 x 56), exactly as worked out |
| 4. Layer and size | **passed** | layer 21 (Dock 20, menu bar 24), 0 points extra |
| 5. No Dock icon | **passed** | UIElement |
| 6. Focus | **passed** | took focus only after the second open, and not on the first (oddity noted) |
| 7. Second open | **passed** | one process, same two windows, same place |
| 8. Hit testing | **passed** | 25 runs, 0 misses of 225 checks, no full-screen app in front |
| No permission prompt | **not tested** | I cannot see the screen. No prompt showed up in any window or app fact. I did not look for a dialog window. |
| Visible in the corner, looks right | **not tested** | by eye only |
| Whole R2 | **not tested** | measured parts passed, by-eye parts left |

## What is left for the owner's eyes

- The frog is seen in the bottom right corner, looks like the frog (not cut off, no stray background), and its feet look level with the top of the Dock.
- No permission prompt or dialog appeared from macOS.
- The menu bar icon is visible and shows the menu (Hide Frog, Open When Mac Starts, Quit Frog). I only saw that a 38 x 38 window exists at layer 25.
- A real click on the frog and on its empty pixels, and a click just outside it, go where they should.
- The frog stays out of full-screen apps (not tested here).

The app was stopped by its process id (7042) when I finished. No frog is running.
