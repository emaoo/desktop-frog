# Desktop Frog: design

Date: 2026-12-11
Status: approved by the owner on 2026-12-12. The sleep rules, the order of priority and the GitHub workflow were added the same day, at the owner's request.

**How to read this:** decisions marked **[owner]** came from the person this is for. Everything marked **[call]** was filled in by Claude and is open to change.

## What it is and why

A small pixel art frog that lives on the owner's Mac screen and keeps them company while they work. It is part coworker, part quiet roommate: it gets on with its own small life nearby and asks for nothing.

There are two reasons to build it:

1. **To learn the AI development workflow and harness.** This is the main learning objective: how Claude Code takes a project from idea to finished app using skills, subagents, testing and autonomous iteration. Learning Swift or Mac development is not the aim. **[owner]** for the objective, **[call]** for the last sentence
2. **To enjoy using the result.** It has to look good and behave well. **[owner]**

Together these favor a small set of behaviors done very well.

## Goals

- The owner can glance over at any time and see a frog that looks alive and pleasant.
- It never interrupts work.
- Its behavior rules can be tested automatically, without waiting in real time.
- The work splits into small pieces, each of which can be run, seen and reviewed.

## Not in the first version

- The sideways "judging" look. The owner loves it and wants it later. **[owner]** Its pose is in the reference file.
- Drinking tea. Removed. **[owner]**
- Jumping when the owner returns from a break. Removed. **[owner]**
- Wandering or hopping around the screen. **[call]**
- Sounds, hunger, moods that need care, reminders, notifications. **[call]**
- A settings window. **[call]**
- A Windows version. **[owner]**
- A Linux version, the App Store, or sharing it with other people. **[call]**

## What would make it a failure

Even if everything technically works, it has failed if it:

- takes keyboard focus when the owner hasn't touched it, or covers noticeably more of the screen than the frog itself
- moves so often that it pulls the eye away from work
- makes the owner feel guilty or nagged
- noticeably uses battery, or slows the Mac down
- looks blurry, or its poses look like different frogs

## Reference files

- [`reference/frog-poses.html`](reference/frog-poses.html): every pose, animated. **This is the approved look.** The pixel grids and colors in its script are the source for the app's artwork.
- [`reference/on-your-screen.html`](reference/on-your-screen.html): the frog on a pretend Mac screen. The first screen responds to clicking, dragging and the menu. Its routine is sped up.

Where these files and this document disagree, this document wins. They are throwaway mockups, so copy the artwork from them, not the code.

## The experience

1. The owner opens the app. No window appears and nothing shows in the Dock. The frog is sitting in the bottom right corner of the screen.
2. They work as normal. The frog stays visible above other windows as they switch apps.
3. Now and then they glance over. It is sitting, on its laptop, croaking silently or napping.
4. They click it. It jumps, with a heart.
5. It is in the way, so they drag it. It stays where they drop it, including after a restart.
6. They leave for a while. It falls asleep. When they return, it opens its eyes and carries on.
7. They want it gone, so they use the frog icon in the menu bar to hide it or quit.

## Appearance

- Pixel art: a squat frog seen at a three-quarter angle, facing left, in three greens with a dark outline, plain black eyes, a flat mouth, pink cheeks and a pale belly. The style was inspired by a picture the owner shared; the artwork is original and must stay so. **[owner]** for the style, **[call]** for the cheeks and belly
- Each art pixel is drawn as a 4 × 4 point square with hard edges, so the sitting frog is about 80 points wide and 56 tall. It must be sharp on standard and Retina screens. **[call]**
- The sleeping z's are the one exception: three small ones at half that size, appearing one after another. **[owner]**
- Leave out the faint ground shadow seen in the pose sheet. **[call]**

## Behavior

### Activities while the owner is around

| Activity | What it looks like | Lasts |
|---|---|---|
| Sitting | Blinks every 4 to 7 seconds. | 5 to 10 min |
| Laptop | Types, with a rare blink every 7 to 12 seconds. | 5 to 10 min |
| Napping | Slow breathing and z's. | 5 to 10 min |

- Overall, the three are **roughly equal**, tilted by how active the owner has been. **[owner]**
- The frog starts out sitting. When an activity ends, it picks at random between the other two, using the weights below. It never repeats the one it just did. **[call]**

| The owner's last 2 minutes | Sitting | Laptop | Napping |
|---|---|---|---|
| **Active:** input in at least half of those seconds | 2 | 4 | 1 |
| **In between** | 1 | 1 | 1 |
| **Quiet:** no input at all | 2 | 1 | 4 |

- More likely to work when the owner is clearly active, and to nap when they are still. **[owner]** The table's exact numbers are **[call]**.
- The owner described this in terms of mouse movement. Typing counts too, so that the frog doesn't nap through a long stretch of writing. **[call]**
- The owner's activity affects only the *next* choice, which waits until the current activity finishes. The frog never drops what it is doing because the mouse moved, unless the owner was away and has returned. **[owner]**
- Napping while the owner works still happens, just less often. **[owner]**
- Keep the durations and weights together in one place so they are easy to adjust after living with the frog.

### What can interrupt what **[owner]**

When more than one thing applies, the higher one wins:

1. **The owner's hand.** A click or a drag interrupts anything, except that clicks during a jump are ignored. Nothing interrupts a jump or a drag; other rules wait until it is over.
2. **The five-minute rule.** After 5 minutes with no input the frog falls asleep at once, without finishing its activity.
3. **The ordinary routine.** Choices based on how active the owner is wait until the current activity finishes.

### The two kinds of sleep **[owner]**

They look the same on screen. They start and end for different reasons.

| | Voluntary nap | Away sleep |
|---|---|---|
| Why it starts | The last activity finished and the routine picked a nap | 5 minutes with no input |
| When it starts | Only between activities | At once, interrupting sitting, laptop or a nap |
| How long it lasts | 5 to 10 minutes, decided when it starts | Until the owner is back, however long that is |
| Does moving the mouse or typing wake it? | **No** | **Yes**, within about a second |
| What else wakes it | A click or a drag; the Mac waking from sleep | The Mac waking from sleep |
| What it does next | Time up: sits or uses its laptop, by the weights. Click: jumps. Drag: dangles. Mac waking: sits. | Opens its eyes and starts a new sitting period. No jump. |

If the owner goes 5 minutes without input during a nap, the nap **becomes** an away sleep. Nothing changes on screen, but its remaining nap time no longer matters, and it wakes when the owner returns. **[call]**

### Croaking

- Silently, at a random moment every **5 to 10 minutes, only while awake**. **[owner]** Its throat puffs up twice.
- It can croak while sitting or on its laptop. Only awake time counts toward the next croak, so naps pause the wait. A croak that comes due during a jump or a drag happens afterward. **[call]**

### Noticing that the owner has left

- The only signal is **how many seconds have passed since the last keyboard, mouse or trackpad input**, which macOS provides for the whole system. Checking it once a second also shows how active the owner has been.
- At **5 minutes or more**, the owner counts as away and the frog falls asleep, whatever it was doing. If it was already napping, it stays asleep and the nap becomes an away sleep.
- When input resumes, the frog opens its eyes and starts a new sitting period. **It does not jump.** **[owner]**
- It can be wrong when the owner is reading, watching or on a call. Dozing off is harmless, so this is accepted.
- Waking the Mac from sleep counts as the owner returning, so the frog starts a new sitting period whatever it was doing before. **[call]** for the last part

### Clicking

- A click makes it crouch, jump about its own height with happy eyes, and land, with a heart floating beside it. The whole thing takes about 3 seconds, as in the reference. **This is the only thing that makes it jump.** **[owner]**
- Clicking works in any activity, including naps. Afterward it starts a new sitting period. **[call]**
- Clicks during a jump are ignored. **[call]**
- Near the top of the screen, the jump is lowered to fit. **[call]**

### Dragging

- Pressing and moving more than 4 points is a drag; anything less is a click. **[call]**
- While dragged, it dangles with wide eyes and swinging legs, and follows the pointer.
- When dropped it stays exactly there, even in the middle of the screen, and starts a new sitting period. It does not fall.
- It cannot be dropped out of reach: the whole sitting frog stays on a screen.

### Where it lives

- It first appears at the bottom right of the main screen, about 40 points from the right edge. If the Dock is at the bottom, its feet rest level with the top of the Dock, whether or not the Dock reaches that far. If the Dock is on the right, it sits just left of the Dock. Otherwise its feet are on the bottom edge of the screen. **[call]**
- The owner can drop it anywhere on a screen, including over the Dock or on the bottom edge beside it. It is drawn in front of the Dock so it can never get lost behind it, and below the menu bar. Covering part of the Dock only happens if the owner puts it there. **[call]**
- It does not move by itself when the Dock changes size. **[call]**
- Its position is remembered across restarts. If that spot no longer exists, for example because a monitor was unplugged, it returns to the starting corner. **[call]**
- It appears on every desktop space, above normal windows and the Dock, and stays out of full-screen apps. **[call]**

### Staying out of the way

Ordinary app behavior is fine here. **[owner]**

- Clicking or dragging the frog may give its app keyboard focus. The owner clicks back into their editor to resume typing.
- The clickable area may be a small rectangle around the frog. Clicks inside it go to the frog, even on empty pixels. Pixel-perfect click-through is not required.
- The window stays close to the artwork: no more than 8 points of empty space beyond the current pose on any side. **[owner]** for staying close, **[call]** for 8 points
- Poses differ in size, so the window may change size with them, for example to fit the laptop or the z's. It may grow for the few seconds of a jump, then shrinks back. The frog's body must not shift when this happens. **[call]**
- The frog never takes focus by itself, such as when it changes activity, falls asleep or wakes. Opening the app may take focus, as with any app. **[call]**

### The menu

A small frog icon in the menu bar opens a menu with:

- **Hide Frog**, which becomes **Show Frog** while hidden
- **Open When Mac Starts**, with a checkmark when on. Off until the owner turns it on.
- **Quit Frog**

Opening the app always shows the frog, even if it was hidden when it last quit. **[call]** for the whole menu

### Reduced motion

If the owner has macOS's Reduce Motion setting on, the frog holds still poses. Clicking shows its happy face and the heart with no jump. **[call]**

## Privacy

- It reads only the seconds since the last input, and remembers the last 2 minutes of it while running. It never reads keystrokes, screen contents, or which apps are open.
- It makes no network connections and collects nothing. It stores only its position on the Mac; macOS itself tracks whether it opens at startup.
- It should need no macOS permissions. If macOS ever asks for one, stop and raise it with the owner.

## Approaches considered

| Approach | For | Against |
|---|---|---|
| **A. Native Mac app in Swift** | Expected to be lightest. Builds and tests on this Mac today with nothing to install. | Mac only. Swift is less widely used than web code. |
| B. Electron | Common web skills. Could run on Windows. | Much more memory for one small frog that runs all day. |
| C. Tauri | Lighter than Electron, with web drawing. | Adds Rust, which isn't installed, and some Mac window behavior takes extra work. |

**Chosen: A, native macOS app in Swift. [owner]**, 2026-12-12.

How the choice was made:

- Claude recommended A throughout, and at one point wrote it into this document before the owner had chosen. The owner caught this and the choice was reopened.
- The owner narrowed it to A or B. Claude proposed building a throwaway frog in each to compare how they handled keyboard focus and clicks.
- The owner then relaxed those requirements, which removed the main reason for the comparison, so neither prototype was built.
- Claude's remaining case for A was that it should be lighter to run all day and needs nothing installed. B's higher memory use was expected, not measured. The owner then chose A.

Checked on this Mac (Apple silicon, macOS 15.6, Swift 6.1 command line tools, no full Xcode): a throwaway Swift package compiled, its test passed using Swift Testing, and the seconds since last input could be read.

## Constraints

- Must build, test and package from the command line, without full Xcode.
- macOS 15 or later, Apple silicon. Only needs to run on the owner's Mac.
- No third-party dependencies.
- Sign with the Apple Development certificate already on this Mac. Don't create certificates or change the developer account; ask the owner if that is ever needed. **[call]**
- The finished thing is a normal `Frog.app` the owner can double-click and keep in Applications. "Frog" is a placeholder name. **[call]**

## How the work is run

- **Autonomous execution. [owner]** After the plan is approved, Claude builds, tests and fixes without stopping at every piece.
- **Claude waits between milestones. [owner]** Within a milestone it works without stopping. At the end it waits, and starts nothing from the next milestone until the owner has approved the current one.
- **Failures aren't waived. [owner]** If a blocking failure survives every attempt to fix it, it is marked blocked. Only the owner can accept it.
- **The agent that builds something never judges it. [owner]** Separate agents evaluate the work, and their findings go back to be fixed and checked again.
- **Milestones are GitHub pull requests. [owner]** Each is a meaningful step the owner can see working. A reviewer agent reviews it first, then the owner reviews it. Nothing is merged before the owner has reviewed it.
- **A written record. [owner]** It covers agent assignments, decisions, reviews and verification results. The owner will study it with an outside mentor, so it must make sense to someone who was not in the chat.
- **Skill and subagent events are announced and recorded as they happen. [owner]** A skill being loaded or switched, and a subagent being launched or returning, are events. Continuing to follow a skill that is already loaded is not, and must be described differently.
- The record also says why each skill, subagent or check was used and what it changed, because the workflow is what the owner is studying. **[call]**
- Results are recorded as they happened, including failures, with the command that was run and what it showed. **[call]**
- The record starts at `docs/build-record.md` with the planning decisions already made, and links to one file per milestone, each in date order. **[call]**
- The project becomes a git repository with a commit for each reviewed piece, so the record can point to exact changes. It is kept in a **public** GitHub repository. **[owner]** for public, decided 2026-12-14; it was created private. Personal details, logs and transcripts stay out of it. **[call]**
- Claude stops and asks if it needs a permission, a download, or a change to anything marked [owner]. **[call]**

## How it fits together

Four parts, kept separate so each can be understood and tested alone:

1. **Brain:** decides what the frog is doing. It takes in the time, the seconds since last input, events such as a click, a drag or a drop, and a source of randomness. It gives back the current activity and moments such as a blink or croak. It knows nothing about windows or drawing.
2. **Artwork:** the pixel grids, the colors, and which frames make up each animation.
3. **Body:** the see-through window that draws the frog, stays close to the artwork, and handles clicking and dragging.
4. **App:** starts everything, runs the menu, remembers the position, and reads the seconds since last input.

Because time and randomness are handed to the brain, a test can run a whole day of frog life instantly and get the same result every time.

## How we'll know it works

**Automatic tests**

- Brain: activity lengths stay in range; no activity repeats back to back; choices follow the weights for active, in-between and quiet owners; over a long in-between run the three activities get roughly equal time; it croaks every 5 to 10 awake minutes and never while asleep; it sleeps at 5 minutes away and not before; it wakes without jumping; input ends an away sleep but not a nap; a nap becomes an away sleep at 5 minutes; input never cuts an activity short; it jumps only on a click; a click during a jump is ignored; every interruption ends in sitting.
- A simulated day, repeated with many random seeds, never gets stuck or reaches an impossible state.
- Position: the starting corner with the Dock at the bottom, right, left or hidden; saving and restoring; keeping the frog on screen; and recovering when a monitor is gone.
- Artwork: every frame uses only known colors, and every animation refers to frames that exist.

**Checks by eye**

- A command draws every frame onto one image, so Claude can compare it with the reference during development and the owner can approve the final look.
- A speed setting for development runs the frog's day much faster than real time, so every activity can be seen within a couple of minutes.

**Checks on the real Mac**

- Clicking the frog makes it jump. Clicking back into an editor lets typing resume as normal.
- The frog can be dragged from anywhere in its window, follows the pointer, and stays where it is dropped.
- In every pose, the window extends no more than 8 points beyond the artwork, apart from the few seconds of a jump. Clicks outside it reach the app underneath.
- While the owner types without touching the frog, every keystroke reaches their editor, including when the frog changes activity.
- It appears on all spaces and stays out of full-screen apps.
- Its position survives a restart of the app.
- While hidden, or with the display asleep, nothing animates.
- The app's signature is valid and comes from the Apple Development certificate.
- With "Open When Mac Starts" on, the frog appears by itself after a real restart. With it off, it does not.

**Measured and reported, with no pass or fail limit [owner]**

- Memory and processor use while sitting, on the laptop, napping, jumping and hidden, plus memory at the start and end of a longer run to show whether it grows.
- The numbers go in the build record with how they were measured. Anything surprising is pointed out to the owner, who decides whether it matters.

## Things to prove early

1. **Testing on the real screen.** The command line on this Mac cannot capture other apps' windows or send clicks. The separate screen-control tool, which the owner approves app by app, has not been tried with the frog. Prove it works before any long autonomous run; if it doesn't, the owner does the real-Mac checks by hand.
2. **Opening at startup** from an app built without full Xcode. The owner has a paid Apple developer account, and this Mac already has a working Apple Development certificate, so sign the app with that. If opening at startup still proves unreliable, raise it with the owner, because leaving it out is acceptable.

## Left to the builder

- Drawing technique, file layout, and how animation frames are scheduled.
- Exact in-between frames, as long as they match the reference poses.
- The order of work, as long as a frog visible on the real screen comes early and each piece can be reviewed separately.
