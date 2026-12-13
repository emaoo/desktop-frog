# Workflow log: agents, skills and tools

What was used to build Desktop Frog, when, why, and what it changed. The [build record](build-record.md) tells the story in date order; this page is for looking things up.

**Terms**

- **Coordinator:** the main Claude conversation. It assigns work and keeps the records. It doesn't write app code.
- **Subagent:** a separate Claude with its own empty memory. It knows only what its assignment says, does one job, reports back and stops. It can be woken again with its memory intact, which is how fixes were done.
- **Skill:** written instructions that Claude loads when they're needed. A skill changes *how* the work is done. It doesn't do anything itself.
- **Tool:** something Claude can act with, such as running a command or reading a file.

Counts come from the saved session files, with duplicate entries removed. Tokens (roughly, pieces of words read and written) and minutes are what the app reported when each agent returned. Only the conversations that planned or built the frog are counted.

## Skills

| When | Skill | Loaded by | Why | What it changed |
|---|---|---|---|---|
| Start of each conversation | `superpowers:using-superpowers` | Automatically | The plugin adds it | Claude must check for a fitting skill before acting |
| Dec 11, 12:04 | `superpowers:brainstorming` | Planning | Turning an idea into a design | Questions and mockups first, then a written design for approval |
| Dec 12, 12:56 | `superpowers:writing-plans` | Planning | The design was approved | Twelve small tasks, each with its tests written out |
| Dec 12, 13:38 | `superpowers:receiving-code-review` | Planning | Feedback on the plan | Each point is checked before it is accepted |
| Dec 12, 15:20 | `superpowers:subagent-driven-development` | Coordinator | The plan is built around it | A new builder per task, a different agent to review, at most five fix rounds |
| Dec 12, 15:58 | `anthropic-skills:computer-use` | Coordinator | Checks on the real screen | Ask for each app; work in the background |
| Dec 12, 16:05 | `superpowers:requesting-code-review` | Coordinator | Whole-branch review of M1 | Supplied the reviewer's instructions |
| Dec 12, 18:08 | `superpowers:verification-before-completion` | Coordinator | Before opening M1's pull request | Every claim was checked again with a fresh run |

**No subagent has loaded a skill.** The builders and reviewers got their rules in their assignments, mostly from the templates in `subagent-driven-development`.

**Skills that could have been used and weren't**

| Skill | Why not |
|---|---|
| `superpowers:test-driven-development` | Its main rule, see the test fail first, was written into each builder's assignment. Task 1's builder still didn't show it, so the wording was made stricter. |
| `superpowers:systematic-debugging` | It fitted two moments: the screen-control tool not finding the frog, and the startup popup. The coordinator investigated both without loading it. That was a miss, not a decision. |
| `superpowers:using-git-worktrees` | The plan says to work on branches in this folder |
| `superpowers:finishing-a-development-branch` | The plan already says how a milestone ends: a pull request that only the owner merges |

## Subagents

All were the general-purpose type. "Uses" is how many times the agent used a tool.

### Planning

| When | Job | Model | Uses | Result |
|---|---|---|---|---|
| Dec 11, 18:43 | Read the design as a builder would, looking for gaps | Opus | 5 | Reported to the planning conversation |

### Milestone 1

| # | When | Role | Model | Assignment | Result | Uses | Tokens | Minutes |
|---|---|---|---|---|---|---|---|---|
| 1 | 15:22 | Builder, Task 1 | Sonnet | App project, signing, scripts | Done, with concerns | 14 | 78,000 | 3 |
| | 15:28 | woken for fix round 1 | | Four findings | All fixed | 18 | 104,000 | 7 |
| 2 | 15:26 | Reviewer, Task 1 | Opus | Check against plan, then quality | **Needs fixes:** 2 Important, 7 Minor | 4 | 79,000 | 2 |
| 3 | 15:35 | Re-reviewer, Task 1 | Sonnet | Only the four fixes | All fixed | 2 | 62,000 | under 1 |
| 4 | 15:36 | Builder, Task 2 | Sonnet | Still frog in a window | Done, with concerns | 17 | 82,000 | 3 |
| 5 | 15:40 | Reviewer, Task 2 | Opus | Check against plan, then quality | **Approved:** 2 Minor | 14 | 103,000 | 5 |
| 6 | 15:46 | Builder, Task 3 | Sonnet | Menu and startup setting | Done, with concerns | 28 | 93,000 | 4 |
| | 15:53 | woken for fix round 1 | | Three findings | All fixed | 8 | 104,000 | 3 |
| | 16:11 | woken for the milestone fix | | Missing Hide test | Fixed | 12 | 119,000 | 3 |
| 7 | 15:51 | Reviewer, Task 3 | Opus | Check against plan, then quality | **Needs fixes:** 1 Important, 5 Minor | 9 | 88,000 | 2 |
| 8 | 15:56 | Re-reviewer, Task 3 | Sonnet | Only the three fixes, repeating the breaks | All fixed | 3 | 62,000 | 1 |
| 9 | 16:02 | App evaluator | Sonnet | Test the real app, without the builders' claims | R1 and measured R2 passed | 11 | 74,000 | 3 |
| 10 | 16:06 | Milestone reviewer | Opus | The whole branch together | **Ready with fixes:** 1 Important, 5 Minor | 21 | 162,000 | 5 |
| 11 | 18:07 | Re-reviewer, milestone | Sonnet | The Hide test and corrected records | Test fixed; one record still wrong | 7 | 73,000 | 1 |

**What it adds up to**

- Reviews found 4 Important problems, all after the builders' own tests had passed.
- Reviewers got the stronger model and builders the cheaper one. Finding what someone missed is harder than following a detailed plan.
- The two builders with findings were woken rather than replaced, because they already knew the code. The agent that checked each fix was always new.

### Milestone 2

| # | When | Role | Model | Assignment | Result | Uses | Tokens | Minutes |
|---|---|---|---|---|---|---|---|---|
| 12 | 23:20 | Builder, Task 4 | Sonnet | All the artwork and animation | Done, with concerns | 39 | 164,000 | 14 |
| | 23:39 | woken for fix round 1 | | Five findings | Working | | | |
| 13 | 23:34 | Reviewer, Task 4 | Opus | Check against plan, then quality | **Approved:** 10 Minor | 11 | 125,000 | 4 |

## Tools

### Used by the coordinator, from the start of building to 23:25 on Dec 12

| Tool | Times | Used for |
|---|---|---|
| Terminal commands (`Bash`) | 74 | Almost everything: Git, GitHub (`gh`), building and testing (`swift`), signing checks, reading macOS's log, writing records |
| Task list (`update_plan`) | 21 | The progress list under the messages |
| Start an agent (`Agent`) | 12 | The agents above |
| Message an agent (`SendMessage`) | 3 | Waking a builder to fix findings |
| Load a skill (`Skill`) | 4 | The skills above |
| Find more tools (`ToolSearch`) | 3 | Some tools have to be looked up before use |
| View a file (`Read`) | 2 | Looking at pictures: the rendered frog and the menu icon |
| Screen control: list apps, ask for access | 12 | Finding out why the tool couldn't see the frog |
| Screen control: list windows, capture, menu | 5 | Capturing the frog on the real screen |
| Pull request status (`get_status`) | 1 | Confirming the app was tracking the pull request |

### Used by subagents

Nearly everything went through terminal commands: 152 of 168 uses in M1. The rest were 15 file reads and 1 file edit. None could start another agent; their assignments forbade it.

### Used in planning

64 terminal commands, 26 task list updates, 15 file reads, 5 uses of the built-in browser to check the mockups, 1 file write, 1 agent and 3 skills.

## Keeping this up to date

The coordinator adds a row when an agent starts, fills in the result when it returns, adds each skill when it loads, and recounts the tools at the end of each milestone.
