# The screen-control tool can see the frog after all

2026-12-12. In M1, check R3 failed because the tool couldn't find Frog or Frog Dev. This is the follow-up.

| Tried | Result |
|---|---|
| Listing "frog" after the Mac restarted, with the installed Frog running | Nothing. So an out-of-date list wasn't the cause. |
| A throwaway Frog Dev **with** a Dock icon (`LSUIElement` false, ordinary activation policy), built outside the project | **Listed.** So the tool's list leaves out apps without a Dock icon. |
| Asking for access to it | The owner was shown the request and allowed Frog Dev only |
| Capturing the throwaway copy's window | Worked |
| Capturing the **real** Frog Dev, unmodified, at `1dd277c` | **Worked**: one window, 80 × 56, showing the frog |
| Reaching its menu bar icon | Refused: "does not expose a menu bar (agent process…)" |

**What this means.** The throwaway copy is needed only to make the request appear. After the owner allows `local.desktop-frog.dev`, the real Frog Dev can be captured. Permission lasts for one Claude session, so a new session has to repeat this. The menu still has to be checked by hand or by automatic tests.

**To repeat it:** clone the project into a temporary folder, set `LSUIElement` to false in `App/Info.plist` and `.accessory` to `.regular` in `Launcher.swift`, run `scripts/build-app.sh --dev`, open the result, and ask for access to "Frog Dev". Then quit and delete it.

Clicking, dragging and other apps' focus haven't been tried yet. They matter from M3 on.
