# M2 checks that need the owner

App commit `531c78f6bba5144e049ccf480d135b6675cb215d`, as `build/Frog Dev.app`. Every result is **not tested** until the owner reports it. The Frog in Applications is still M1's and doesn't change.

## Before you start

- Opened normally, Frog Dev only sits still. Deciding what to do by itself comes in M3. Each command below holds one pose.
- Choose **Hide Frog** in your own frog's menu first. Both frogs sit in the same spot.
- Run the commands in Terminal, from the project folder. Each one closes the previous Frog Dev first, because opening it again doesn't change its pose.

## Part A. Approve the look (about three minutes)

| # | Pose | Command | Look for | Result |
|---|---|---|---|---|
| A1 | Sitting | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose sitting` | Still, with a blink every 4 seconds and a croak every 10 | not tested |
| A2 | Laptop | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose laptop` | Typing hands; blinks and croaks too | not tested |
| A3 | Asleep | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose sleeping` | Slow breathing; three z's, one after another | not tested |
| A4 | Dangling | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose dangling` | Wide eyes, swinging legs | not tested |
| A5 | Jumping | `pkill -x FrogDev; sleep 1; open "build/Frog Dev.app" --args --show-pose jumping` | Is it smooth? Any flicker just before or after a jump? | not tested |

From M3 on, it will blink every 4 to 7 seconds while sitting and every 7 to 12 at the laptop, and croak every 5 to 10 **minutes**. These are sped up so that you can see them.

## Part B. The menu (about one minute)

With Frog Dev jumping, click its icon in the menu bar. If you see two frog icons, it's the one whose menu has the greyed-out item.

| # | Expect | Result |
|---|---|---|
| B1 | **Open When Mac Starts (Not in Frog Dev)** is greyed out | not tested |
| B2 | The frog keeps jumping while the menu is open | not tested |
| B3 | **Hide Frog** hides it, and it stays hidden for at least 10 seconds. **Show Frog** brings it back. | not tested |

Then choose **Quit Frog** in that menu, and **Show Frog** in your own.

## Part C. Your choices

| # | Question | Keep it | Change it |
|---|---|---|---|
| C1 | The jump isn't quite the mockup's. It rises more slowly and comes down sooner, so it spends less time near the top. The whole jump takes just as long. | Nothing to do | Match the mockup. A small change, and easier now than after M4. |
| C2 | The heart appears and disappears at once. In the mockup it faded. | Nothing to do | Possible. Hard edges are part of the pixel art look, so a fade would be the only soft edge. |
| C3 | The crouching frog's right eye looks like a wink. The approved drawing has it too. | Nothing to do | Redraw that eye |

Worth knowing: the sleeping frog's window leaves about 30 points of empty space above it between z's. You can't see it, but from M4 on, a click there will count as a click on the frog.
