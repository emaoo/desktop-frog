# M2 checks that need the owner

App commit `531c78f6bba5144e049ccf480d135b6675cb215d`, as `build/Frog Dev.app`. The owner did these checks on Dec 13, from 05:32 to 05:42. The Frog in Applications is still M1's and doesn't change.

## What the owner said

- Asked how the poses and the menu looked, and whether to follow the coordinator's suggestions: "all good." They gave one answer for everything, not one per row.
- Asked which jump they prefer, after watching the app's jump again: "Keep this one". The coordinator had suggested matching the mockup.
- They also asked whether the frog would really blink every 4 seconds and croak every 10, which "seems too rigid". It won't: those are the test mode's timings. From M3 on, each gap is random, within the ranges under part A.

**What macOS's log shows** (process 23006, the jumping frog): the menu was open for 7 seconds at 05:37:21. Hide Frog hid the window at 05:37:40.7 and Show Frog brought it back at 05:37:42.6. So it was hidden for only 2 seconds. An automatic test, `aHiddenFrogStaysHiddenWhateverIsPlayed`, covers staying hidden, with a made-up clock.

## Before you start

- Opened normally, Frog Dev only sits still. Deciding what to do by itself comes in M3. Each command below holds one pose.
- Choose **Hide Frog** in your own frog's menu first. Both frogs sit in the same spot.
- Run the commands in Terminal, from the project folder. Each one closes the previous Frog Dev first, because opening it again doesn't change its pose.

## Part A. Approve the look (about three minutes)

| # | Pose | Command | Look for | Result |
|---|---|---|---|---|
| A1 | Sitting | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose sitting` | Still, with a blink every 4 seconds and a croak every 10 | **Passed**, by the owner's eye |
| A2 | Laptop | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose laptop` | Typing hands; blinks and croaks too | **Passed**, by the owner's eye |
| A3 | Asleep | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose sleeping` | Slow breathing; three z's, one after another | **Passed**, by the owner's eye |
| A4 | Dangling | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose dangling` | Wide eyes, swinging legs | **Passed**, by the owner's eye |
| A5 | Jumping | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose jumping` | Is it smooth? Any flicker just before or after a jump? | **Passed**, by the owner's eye |

From M3 on, it will blink every 4 to 7 seconds while sitting and every 7 to 12 at the laptop, and croak every 5 to 10 **minutes**. These are sped up so that you can see them.

## Part B. The menu (about one minute)

With Frog Dev jumping, click its icon in the menu bar. If you see two frog icons, it's the one whose menu has the greyed-out item.

| # | Expect | Result |
|---|---|---|
| B1 | **Open When Mac Starts (Not in Frog Dev)** is greyed out | **Passed**, by the owner's eye |
| B2 | The frog keeps jumping while the menu is open | **Passed**, by the owner's eye |
| B3 | **Hide Frog** hides it, and it stays hidden for at least 10 seconds. **Show Frog** brings it back. | Hide and Show: **passed**. Staying hidden for 10 seconds: **not tested** |

Then choose **Quit Frog** in that menu, and **Show Frog** in your own.

## Part C. Your choices

| # | Question | Keep it | Change it | The owner chose |
|---|---|---|---|---|
| C1 | The jump isn't quite the mockup's. It rises more slowly and comes down sooner, so it spends less time near the top. The whole jump takes just as long. | Nothing to do | Match the mockup. A small change, and easier now than after M4. | **Keep it** |
| C2 | The heart appears and disappears at once. In the mockup it faded. | Nothing to do | Possible. Hard edges are part of the pixel art look, so a fade would be the only soft edge. | **Keep it** |
| C3 | The crouching frog's right eye looks like a wink. The approved drawing has it too. | Nothing to do | Redraw that eye | **Keep it** |

Worth knowing: the sleeping frog's window leaves about 30 points of empty space above it between z's. You can't see it, but from M4 on, a click there will count as a click on the frog.
