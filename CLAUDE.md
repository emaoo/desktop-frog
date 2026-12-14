# Desktop Frog

A small pixel art frog that lives on the owner's Mac screen. Native Swift, command line tools only, no third-party code.
The owner is building it mainly to learn how to run a project with Claude Code.

**To continue the build, follow *Resuming* in `docs/superpowers/plans/2026-12-12-desktop-frog.md`.** It says what to reread, how to check it, and how to pick the next action.

- Design, which wins if the two disagree: `docs/superpowers/specs/2026-12-11-desktop-frog-design.md`
- Where the build is now: `docs/progress.md`
- What happened and why: `docs/build-record.md`
- Every agent, skill and tool used: `docs/workflow-log.md`

Rules that are easy to miss:

- Work one milestone at a time. Never start the next one until the owner has approved and merged the current one. Only the owner merges into `main`.
- The main session coordinates and never writes app code. Whoever builds something never judges it.
- Never weaken, skip or delete a check to make it pass. Only the owner can accept a failure.
- Never type a password.
- The owner decided on 2026-12-14 to make the GitHub repository public. Treat everything pushed, and every pull request and comment, as readable by anyone: no personal email, certificate holder's name, logs, transcripts, or captures showing anything but the frog.
- The owner studies how this is built. Log every subagent, skill and tool in `docs/workflow-log.md` as it is used, including skills that fitted but weren't loaded.
- The owner should always know what is being worked on. Update **Right now** at the top of `docs/progress.md` at every change of state, and say in chat what is done, in progress and next.
