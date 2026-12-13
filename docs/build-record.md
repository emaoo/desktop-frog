# Build record

How Desktop Frog was made, written for a reader who wasn't in the chat. Failures stay in.

## Planning, 2026-12-11 to 2026-12-12

| Decision | Who | Why |
|---|---|---|
| Build a small desktop frog | Owner | To learn the AI development workflow by taking a real project from idea to finished app |
| Native Mac app in Swift | Owner, recommended by Claude | Expected to be light enough to run all day, with nothing to install. Electron and Tauri were considered. No prototype was built, so the memory advantage is expected, not measured. |
| Two kinds of sleep, with an order of priority | Owner | Moving the mouse shouldn't end a nap the frog chose, but should wake it if it slept because the owner left |
| Four milestones, each a GitHub pull request | Owner | Each is a step the owner can see working and review |
| Whoever builds something never judges it | Owner | A builder checking its own work misses its own mistakes |
| Claude waits between milestones | Owner | The owner approves each one before the next begins |
| Failures are marked blocked, never waived by Claude | Owner | Only the owner can accept a failure |

One mistake worth studying: Claude wrote Swift into the design before the owner had chosen it. The owner noticed, and the choice was reopened. The full story is under "Approaches considered" in the [design](superpowers/specs/2026-12-11-desktop-frog-design.md).

The owner approved the design and the [plan](superpowers/plans/2026-12-12-desktop-frog.md) on 2026-12-12.

## Agents, skills and tools

The [workflow log](workflow-log.md) lists every subagent, skill and tool used, with why and what came of it.

## Milestones

- [Milestone 1: On the screen](record/milestone-1.md)
- [Milestone 2: Alive](record/milestone-2.md)
- [Milestone 3: A life of its own](record/milestone-3.md)
