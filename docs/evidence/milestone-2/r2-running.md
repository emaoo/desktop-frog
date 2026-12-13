# R2. It really runs: passed

App commit `531c78f6bba5144e049ccf480d135b6675cb215d`. Checked 13 December 2026, 00:29, on the built-in display (1710 × 1107 points, Retina, Dock at the bottom).

The owner's own Frog, from milestone 1, was running in the same corner throughout. Windows were told apart by process, not by how they look.

| Part | Result | Fact |
|---|---|---|
| Visible within 3 s | **passed** | window on screen 0.21 s after the open command |
| No Dock icon | **passed** | macOS reports the app as "accessory", the kind with no Dock icon. The Dock itself wasn't looked at. |
| No other window | **passed** | one frog window, plus its menu bar icon |
| No permission prompt | **passed** | no window from macOS's usual prompt programs in 12 s |
| In front of the Dock, below the menu bar | **passed** | frog layer 21; Dock 20; menu bar 24 |
| Place | **passed** | 40 points from the right edge; feet level with the Dock's top |
| Captured and looked at | **passed** | a complete, sharp sitting frog: [capture](captures/sitting-still.jpg) |

Which app was in front, checked about every 10 ms: Claude before, during and for 12 s after. Frog Dev never came to the front.

## Commands and output

`scripts/check-app.sh "build/Frog Dev.app" COMMIT`, before opening: 5 PASS lines, exit 0, as in [R1](r1-signing.md).

Then a small Swift program sent `open "build/Frog Dev.app"`, with no options, and read the window list until 12 s had passed. These are its lines for Frog Dev, shortened. `y` counts down from the top of the screen:

```
0.000s open sent
0.157s window 946 exists, not on screen                                     front=Claude
0.175s windows 946 and 947 exist, not on screen                             front=Claude
0.210s 946 layer=21 on screen x=1586 y=976 w=84 h=56
       947 layer=25 on screen x=1140 y=0 w=38 h=38  (the menu bar icon)     front=Claude
12.016s end, nothing else changed
```

`scripts/check-running.sh FrogDev COMMIT`:

```
PASS: exactly one FrogDev process is running
PASS: running app was built from commit 531c78f6bba5144e049ccf480d135b6675cb215d
PASS: process is running the program file now on disk
PASS: process started after its program file was put there
exit 0
```

Measurements:

- Right edge: 1586 + 84 = 1670, and 1710 − 1670 = **40 points**.
- Feet: 976 + 56 = 1032 from the top. The Dock takes the bottom 75 points, and 1107 − 75 = **1032**.
- The window is 84 points wide and the sitting frog is 80. The spare 4 points on the left are for the puffed throat.

Frog Dev was then stopped by its process id.
