# R7. Looks right: passed, partly by the owner's eye

**Added by the coordinator on Dec 13, after the owner's checks.** The evaluator's report below is unchanged. Everything it marks blocked is about seeing the moving poses on the real screen. The owner then watched all five poses there and said "all good". Nobody captured the screen again. Details: [owner-checks.md](owner-checks.md).

The jump, the heart and the wink differ from the mockup or looked odd. The owner chose to keep all three, so they are **accepted by the owner**.

---

## The evaluator's report: blocked


App commit `531c78f6bba5144e049ccf480d135b6675cb215d`. Checked 13 December 2026, 00:29 to 00:35.

**The check is not finished.** The app's artwork matches the reference exactly, but only the still sitting frog was seen on the real screen. Screen captures stopped when the screen-control tool answered:

> Batch aborted after 0 of 16 actions (user interrupt).

That can mean someone deliberately stopped it, so it wasn't tried again and no other way of capturing the screen was used. **To finish:** ask the owner whether they stopped it and whether captures may go on, then do part 2 and the parts below marked blocked.

| Part | Result | Fact |
|---|---|---|
| 1. Pose sheet, the drawings | **passed** | 0 differing pixels in every drawing |
| 2. Real screen: sitting, still | **passed** | matches the reference; hard edges |
| 2. Real screen: blink and croak | **blocked** | not captured |
| 2. Real screen: laptop, sleeping, jumping, dangling | **blocked** | not captured |
| 3. Body doesn't shift, from window positions | **passed** | body's left edge at 1590 and feet at 1032 in every pose |
| 3. Body doesn't shift, from captures | **blocked** | only the still sitting frog confirmed |
| 4. Motion, timing in the logs | **passed** | every expected redraw happened, at most 14 ms from its time |
| 4. Motion, how it looks | **blocked** | not seen moving |
| 5. One and the same frog, on the pose sheet | **passed** | same face, colors and markings throughout |
| 5. One and the same frog, on the real screen | **blocked** | see part 2 |

For the owner: [side-by-side.png](side-by-side.png). Its app side is the app's own drawing, **not** photos of the screen.

*Added by the coordinator:* after the interrupt, at about 00:30:35, no more captures were made. But Frog Dev stayed on the screen until about 00:34, and was opened four more times (laptop, sleeping, dangling, jumping) for the measurements in parts 3 and 4.

## Every visible difference from the reference

1. **The jump's path.** The app rises and falls on a different curve. Crouch, height of the jump, and landing time are the same.

   | Time into the jump | App's height | Reference's height | App is lower by |
   |---|---|---|---|
   | 0.60 s | 1 art pixel | 2.37 | 1.4 (5 points) |
   | 0.80 s | 8.5 | 11.72 | 3.2 (13 points) |
   | 1.22 s, the top | 15 | 15.00 | 0 |
   | 1.50 s | 11.5 | 13.27 | 1.8 (7 points) |

   Only these moments are on the sheet, so the largest difference may be at another moment. *Added by the coordinator: the milestone reviewer worked out the whole path. The app is about 3.5 art pixels lower at most on the way up, at 0.73 s, and about 3 on the way down, at 1.66 s.*
2. **The heart doesn't fade.** In the reference it fades in from 0.77 to 1.09 s and out from 2.30 to 2.82 s, drifting up as it goes. On the app's sheet it is already solid at 0.80 s, when the reference's is 9% visible. The app's only late redraw is at 2.56 s, so it seems to vanish at once there.
3. **The jump moves in small steps**, about 29 a second and in half art pixels on the sheet. A browser moves the reference smoothly.
4. **Dangling height.** The reference draws the dangling frog 5 art pixels above the ground. Held in place by this test, the app's has its feet at ground level.
5. **No ground shadow.** The design asks for this.
6. **Extra pictures.** Blinking while croaking, and croaking at the laptop, aren't in the reference. The app builds them from the reference's parts.

The design leaves exact in-between frames to the builder, so 1 to 3 are for the owner to accept or not.

## Part 1. The pose sheet

`FrogDev --pose-sheet PATH` made a new sheet that is byte for byte the same as [pose-sheet.png](pose-sheet.png).

To get the expected pixels, a small program ran the reference file's own script, painted the rectangles it produces, and compared them with the sheet:

```
sitting: still, blink, croak, blink croak             0 differing pixels each
laptop: a, b, each also with blink, croak, both       0 differing pixels each
sleeping: a and b, each with 0, 1, 2 and 3 z's        0 differing pixels each
dangling: legs a, legs b                              0 differing pixels each
jumping: 8 moments, frog and heart                    0 differing pixels, 0 stray pixels
```

- "0 differing" for the jump covers the drawings. Their height at each moment is difference 1 above.
- The sheet has 17 colors: the reference's 14, plus the sheet's own page, background and label colors. There are no blended colors, so no soft edges.
- While croaking at the laptop with the hand raised, the hand is in front of the puffed throat. The reference doesn't show this case.

## Part 2. The real screen

**Sitting, still:** [captures/sitting-still.jpg](captures/sitting-still.jpg), taken at full Retina detail, where one art pixel is 8 × 8 screen pixels.

- Shapes and layering match the reference.
- Edges are hard. Inside any one art pixel, brightness varies by at most 6 of 255, which is JPEG compression.
- The capture looks slightly paler than the reference. **That is the capture tool, not the app.** It saves the display's own color numbers without converting them. For example, `#8BDF7B` should be (158, 221, 134) on this display, and the capture has (159, 221, 135). Allowing for that and the JPEG, the largest difference anywhere is 7 of 255.

**Not caught on screen:** shut eyes, puffed throat, both typing hands, both breaths, the z's, both sets of dangling legs, and the jump's crouch, air, heart and landing. The sheet shows that the app draws them correctly. The log shows redraws at the right times, but not which picture was drawn.

## Part 3. The body doesn't shift

Window positions in points, read every few milliseconds while each pose was held. `y` counts down from the top:

| Pose | Window x, y | Size | Body's left edge | Feet |
|---|---|---|---|---|
| Sitting | 1586, 976 | 84 × 56 | 1586 + 4 for the throat = 1590 | 1032 |
| Laptop | 1542, 976 | 128 × 56 | 1542 + 48 for the laptop = 1590 | 1032 |
| Sleeping | 1590, 962 | 94 × 70 | 1590 | 1032 |
| Dangling | 1590, 964 | 68 × 68 | 1590 | 1032 |
| Jumping | 1590, 904 | 100 × 128 | 1590 | 1032 |

Each window is exactly as big as its pose's artwork, which is how the body's place inside it was worked out. Only sitting was confirmed by a capture.

Between jumps the window went from 100 × 128 to 84 × 56 and back, always to the same two positions, in 8 full cycles. Whether there is a flicker at the moment it changes size is **not tested**.

## Part 4. The motion

Each pose was opened with, for example, `open "build/Frog Dev.app" --args --show-pose laptop --log PATH`. `check-app.sh` before and `check-running.sh` after passed every time, with the same lines as in [R2](r2-running.md).

| Motion | App, from the log | Reference |
|---|---|---|
| Blink | 0.18 s | 0.175 s sitting, 0.18 s laptop |
| Croak: puff, gap, puff | 0.47, 0.21, 0.58 s | 0.468, 0.216, 0.576 s |
| Typing | changes every 0.25 s | 0.25 s |
| Breathing | changes every 1.70 s | 1.70 s |
| The z's | 0.54, 1.44, 2.34 s; gone at 3.96 s; repeats every 4.5 s | the same |
| Dangling legs | change every 0.45 s | 0.45 s |
| Jump: crouch, takeoff, landing, sitting up, end | 0.32, 0.58, 1.79, 1.98, 3.20 s | 0.320, 0.576, 1.792, 1.984, 3.200 s |

```
sitting:   42 redraws in 50.00 s, none missing, none unexpected, at most 9.9 ms off, longest still stretch 4.001 s
laptop:   161 redraws in 33.50 s, none missing, at most 14.1 ms off; 6 beyond blinks and typing, all of them croaks
sleeping:  50 redraws in 32.94 s, none missing, none unexpected, at most 2.9 ms off
dangling:  75 redraws in 33.30 s, none missing, none unexpected, at most 3.2 ms off
jumping:   8 full cycles, 36 redraws each, steps 26 to 36 ms apart while moving
```

- **A sitting frog stays still between blinks and croaks:** it isn't redrawn at all.
- Nothing in the logs is frozen or stuttering. Whether the jump looks smooth, or anything looks too busy, needs to be seen.
- The time between blinks and croaks was not compared, because held poses use test timings.

## Part 5. Overall

On the pose sheet it is plainly one frog: same greens, outline, cheeks, belly and flat mouth.

Two things a newcomer might notice:

- **In the crouch, the right eye is lopsided.** The left eye is a neat "^", but the right one has its tip to one side and nearly touches the mouth, like a wink. The reference has the same drawing, so the app copies it correctly. It shows for about a quarter of a second before the jump and a fifth after.
- **The sleeping window has spare room when no z's show:** about 30 points above the frog and 10 to its right. The design allows 8 points beyond the current pose. If the z's count as part of the pose, it fits exactly. This is see-through and belongs to a later check of the clickable area.
