# Execution handoff: Desktop Frog

Written 2026-12-12 by the planning conversation, for a fresh conversation in this same project folder.

**If `docs/progress.md` exists, this handoff is out of date.** Work has started, so follow "Resuming" in the plan instead.

## Approval

The owner approved the revised implementation plan on 2026-12-12, after approving the design the same day. Planning is finished. Don't reopen settled decisions; if something in the plan can't work, record it and ask.

## Documents

| What | Path |
|---|---|
| Design (wins if the two disagree) | `docs/superpowers/specs/2026-12-11-desktop-frog-design.md` |
| Implementation plan | `docs/superpowers/plans/2026-12-12-desktop-frog.md` |
| Approved artwork | `docs/superpowers/specs/reference/frog-poses.html` |
| Pretend screen, for feel only | `docs/superpowers/specs/reference/on-your-screen.html` |

## Current state, checked 2026-12-12

- The folder holds only these documents and `.superpowers/`, which has throwaway planning files. **No app code exists.**
- It is **not a Git repository yet**. There are no commits, branches or pull requests.
- GitHub: `gh` is signed in. No `desktop-frog` repository exists on the owner's account.
- This Mac: macOS 15.6.1, Apple silicon, Swift 6.1.2 command line tools, no full Xcode. One valid Apple Development certificate, expiring July 2027.
- `/Applications/Frog.app` doesn't exist and no Frog is running.
- `CLAUDE.md`, `docs/progress.md` and the build record don't exist yet. Task 1 creates them.

**Not proven yet:** signing an app with the certificate, opening at startup, and using the screen-control tool on the frog. M1 tests all three.

## Next action: execute milestone 1

Milestone 1 is Tasks 1 to 3, then "Every milestone ends the same way".

1. Read the design and the whole plan.
2. Load `superpowers:subagent-driven-development` and announce it. The owner has approved using separate agents to build, review and evaluate.
3. Start Task 1, Step 1. Include this handoff in the first commit, and note the approval in the build record.

Where the skills and the plan differ, **the plan wins**:

- Work on branches in this folder, starting with `m1-on-screen`. No separate worktree is needed.
- A milestone ends in a pull request. Don't offer other ways to finish the branch.
- Failures that survive five fix rounds are marked blocked, never set aside.
- Stop after each milestone, and keep the skill's `.superpowers/sdd/` workspace until M4 is merged.

## What the owner has approved

- Creating the **private** GitHub repository `desktop-frog`
- Pushing work to it, and opening pull requests and comments there
- Installing **M1's** `Frog.app` in Applications

**Not approved. Ask in chat each time:**

- Installing the M3 or M4 build, or starting the owner's M3 session
- Starting any milestone after M1
- Any password, new permission, download, or change to something marked [owner]
- Accepting a failure

Claude never merges into `main`.

## What the owner needs to do for M1

1. Allow the screen-control tool to use Frog, Frog Dev and TextEdit, when asked.
2. Type the Mac password if macOS asks to let `codesign` use the certificate. Claude never types it.
3. Do the startup checks when asked, following R4 to R6 in the plan: log out and back in with the setting **off**, restart with it **on**, then turn it off in System Settings and look at the menu. The restart ends the conversation. Afterward, open this folder in Claude and say "resume the frog build".
4. Review the pull request, approve it and merge it.

Later milestones are listed in the plan under "What the owner will be asked to do".

## When to stop

- **Within M1:** keep going between tasks. Stop only for something the owner must provide or approve, or when everything left needs the owner or depends on blocked work.
- **At the end of M1:** open the pull request, say what to look at and which checks are still **not tested**, then wait. Don't start, prepare or assign any M2 work.
- **M2 may start** only after the owner has approved M1 **and** merged it. Silence or an unrelated reply isn't approval.

## How to report

- Use plain language. The owner is learning the AI workflow, and will study the record with an outside mentor.
- Announce real events: a skill loaded or switched, an agent started or finished. Say separately when still following a skill that is already loaded.
- Record failures as well as passes.
- Use they/them for the owner unless they say otherwise.
