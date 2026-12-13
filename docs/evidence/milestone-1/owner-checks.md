# M1 checks that need the owner

App commit `1dd277c31524a43b9cae13e355b413d5ca0ece93`, installed as `/Applications/Frog.app`. Every result is **not tested** until the owner reports it.

## Part A. Look at the frog (about two minutes)

This finishes R2, and replaces what the screen-control tool couldn't do (R3).

| # | Do this | Expect | Result |
|---|---|---|---|
| A1 | In Finder, open Applications and double-click **Frog** | A frog in the bottom right corner within 3 seconds, feet level with the top of the Dock. No Dock icon, no window, no permission prompt. | not tested |
| A2 | Look closely at the frog | It looks like the approved one: sharp pixels, nothing cut off, no box around it | not tested |
| A3 | Click the small frog in the menu bar | Hide Frog, Open When Mac Starts (no checkmark), Quit Frog. Is the icon's look fine? It's a filled shape. | not tested |
| A4 | Choose **Hide Frog**, then double-click Frog in Applications again | It disappears, then exactly one frog comes back | not tested |
| A5 | Click into any app and type a sentence | All of it arrives; the frog doesn't interrupt | not tested |
| A6 | Make any app full screen, then leave full screen | No frog in full screen; it's there again afterward | not tested |

Clicking or dragging the frog does nothing yet. That comes in M4.

## Part B. Opening at startup (a logout and a restart)

Save your work first. Logging out closes everything, including Claude.

| # | Check | Do this | Expect | Result |
|---|---|---|---|---|
| B1 | R4 | Make sure **Open When Mac Starts** has no checkmark. Apple menu › Log Out. **Untick "Reopen windows when logging back in".** Log in and wait 2 minutes. Don't open Frog. | No frog | not tested |
| B2 | R5 | Open Frog and choose **Open When Mac Starts**. Open its menu again. | A checkmark. Frog is listed in System Settings › General › Login Items & Extensions, under Open at Login. If there's no checkmark, stop and tell Claude. | not tested |
| B3 | R5 | Apple menu › Restart. **Untick "Reopen windows when logging back in".** Log in. Don't open Frog. | The frog appears by itself within 2 minutes, with its feet level with the Dock. Note it if it's lower. | not tested |
| B4 | R5 | **Leave Frog running.** Open this project in Claude and say "resume the frog build". | Claude checks the exact start time | not tested |
| B5 | R6 | In Login Items & Extensions, select Frog under Open at Login and click the minus button. Open Frog's menu. | The checkmark is gone | not tested |

Afterward, turn the setting back on if you want Frog to open by itself.
