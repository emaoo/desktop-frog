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
| Dec 13, 00:28 | `anthropic-skills:computer-use` | Agent 18, the M2 app evaluator | Looking at Frog Dev on the real screen | It worked in the background, with the one app the owner had allowed |
| Dec 13, 05:51 | `superpowers:subagent-driven-development` | Coordinator, in a new conversation | The owner named it for M3, and the plan is built around it | The same loop as before. New this time: the standing rules for builders and reviewers are in two shared files, so every agent gets identical ones. |
| Dec 13, 09:14 | `superpowers:systematic-debugging` | Agent 27, the Task 8 builder | Finding out why the test command stops early and still says it passed. The coordinator told it to, because this skill was missed twice before. | It reproduced the problem 6 times out of 6, traced it to a message macOS sends when a real menu closes, and tried one idea at a time. Its first fix wasn't enough (1 of 8 runs still stopped early), so it looked again instead of guessing. |
| Dec 13, 19:15 | `anthropic-skills:computer-use` | Agent 33, the M3 app evaluator | Looking at Frog Dev on the real screen | It explains how to ask for permission, but the card went unanswered, so it couldn't be used |

**Three subagents have loaded a skill:** agents 18, 27 and 33. All the others got their rules in their assignments, mostly from the templates in `subagent-driven-development`. *This page first said that no subagent had. That was true when it was written, but it wasn't updated when agent 18 loaded one.*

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
| | 23:39 | woken for fix round 1 | | Five findings | Done, says all five are fixed | 17 | 207,000 | 6 |
| 13 | 23:34 | Reviewer, Task 4 | Opus | Check against plan, then quality | **Approved:** 10 Minor | 11 | 125,000 | 4 |
| 14 | 23:45 | Re-reviewer, Task 4 | Sonnet | Only the five fixes, repeating the breaks | All fixed | 10 | 82,000 | 2 |
| 15 | 23:48 | Builder, Task 5 | Sonnet | Poses play on the screen, and the log | Done, with concerns | 76 | 207,000 | 19 |
| | 00:16 | woken for fix round 1 | | Seven findings | Done, says all seven are fixed | 26 | 250,000 | 6 |
| 16 | 00:09 | Reviewer, Task 5 | Opus | Check against plan, then quality | **Approved:** 11 Minor | 15 | 164,000 | 7 |
| 17 | 00:23 | Re-reviewer, Task 5 | Sonnet | Only the seven fixes, repeating the breaks | All fixed | 11 | 89,000 | 3 |
| 18 | 00:28 | App evaluator, M2 | Opus | Look at the real app, without the builders' claims | R1, R2 passed; **R7 blocked** partway | 38 | 175,000 | 9 |
| 19 | 00:37 | Milestone reviewer, M2 | Opus | The whole branch together | Cut off partway | 27 | | |
| | 03:12 | woken to finish | | Continue the same review | **Ready with fixes:** 2 Important, 10 Minor | 12 | 270,000 | 3 |
| 20 | 03:16 | Re-checker, M2 records | Sonnet | Only the corrected records and the owner's checklist | All corrections right; 7 small wording points | 38 | 140,000 | 3 |

### Milestone 3

| # | When | Role | Model | Assignment | Result | Uses | Tokens | Minutes |
|---|---|---|---|---|---|---|---|---|
| 21 | 05:57 | Builder, Task 6 | Sonnet | The routine: what the frog does next, and when | Done | 17 | 101,000 | 7 |
| | 06:08 | woken for fix round 1 | | Six findings | Done, says all six are fixed | 9 | 128,000 | 4 |
| 22 | 06:04 | Reviewer, Task 6 | Opus | Check against plan, then quality | **Needs fixes:** 1 Important, 5 Minor | 9 | 99,000 | 4 |
| 23 | 06:13 | Re-reviewer, Task 6 | Sonnet | Only the six fixes, repeating the breaks | All fixed, after being sent back | 9 | 87,000 | 3 |
| | 06:16 | woken to finish | | Four breaks it hadn't run | Each is noticed | 3 | 92,000 | 1 |
| 24 | 06:18 | Builder, Task 7 | Sonnet | Priorities, naps, away sleep | Done, with one concern | 30 | 155,000 | 16 |
| | 06:45 | woken for fix round 1 | | Seven findings | Done, says all seven are fixed | 12 | 193,000 | 7 |
| 25 | 06:34 | Reviewer, Task 7 | Opus | Check against plan, then quality | **Needs fixes:** 2 Important, 5 Minor | 13 | 145,000 | 10 |
| 26 | 06:52 | Re-reviewer, Task 7 | Sonnet | Only the seven fixes, running every break | All fixed | 18 | 94,000 | 5 |
| 27 | 06:57 | Builder, Task 8 | Sonnet | Connect the brain to the app; log checker; leftovers | Cut off by the usage limit | 34 | | 12 |
| | 08:11 | woken to continue | | The same task, from where it stopped | Done, with concerns | 33 | 292,000 | 19 |
| | 09:14 | woken for fix round 1 | | Twenty findings | Done, says all twenty are fixed | 90 | 488,000 | 70 |
| 28 | 08:40 | Reviewer, Task 8 | Opus | Check against plan, then quality | **Needs fixes:** 5 Important, 15 Minor | 36 | 210,000 | 30 |
| 29 | 10:25 | Re-reviewer, Task 8 | Sonnet | Only the twenty fixes, repeating every break | All fixed, 5 new Minor | 42 | 174,000 | 22 |
| 30 | 10:48 | Builder, installer and startup gaps | Sonnet | Four gaps from M1, and five leftovers from Task 8 | Done, with concerns | 61 | 234,000 | 23 |
| | 11:27 | woken for fix round 1 | | Fourteen findings | Done, says all fourteen are fixed | 22 | 289,000 | 25 |
| | 12:11 | woken for fix round 2 | | Two small findings | Cut off by the usage limit | 2 | | 1 |
| | 19:01 | woken to continue | | The same two findings | Done, says both are fixed | 5 | 301,000 | 5 |
| 31 | 11:11 | Reviewer, installer and startup gaps | Opus | Check against the assignment, then quality | **Needs fixes:** 5 Important, 9 Minor | 24 | 157,000 | 15 |
| 32 | 11:52 | Re-reviewer, installer and startup gaps | Sonnet | Only the fourteen fixes | All fixed, 2 new Minor | 35 | 117,000 | 18 |
| | 19:07 | woken for fix round 2 | | Only the last two fixes | Both fixed, nothing new | 14 | 140,000 | 5 |
| 33 | 19:15 | App evaluator, M3 | Opus | R1, R2, R8 and R10 on the real app | R1 passed; the rest **blocked**, no permission | 19 | 116,000 | 10 |
| 34 | 19:26 | Milestone reviewer, M3 | Opus | The whole branch, the records, and every open finding | **Ready with fixes:** 1 Important, 8 Minor | 41 | 260,000 | 11 |
| 35 | 19:38 | Builder, M3 review fixes | Sonnet | Two unclear messages: the installer's and the log report's | Done, one small concern | 33 | 117,000 | 15 |
| 36 | 19:55 | Re-checker, M3 review fixes | Sonnet | The two messages, and the coordinator's corrections to the records | All fixed, 5 small wording points | 28 | 123,000 | 4 |

## Each subagent, explained

The tables above are a summary. This section says what each agent was asked, what it did, what it found, and what happened next.

**Words used here**

- **Critical, Important, Minor:** how serious a review finding is. Critical and Important must be fixed before moving on. Minor ones may wait, but are written down.
- **Fix round:** the builder fixes the findings, then a *different* agent checks the fixes. Five rounds at most.
- **Deliberate break:** damaging the code on purpose to see whether a test notices. If nothing fails, the test isn't protecting anything.
- **Done, with concerns:** the builder finished, but listed doubts for the coordinator to consider.

**The transcript links open only on the owner's Mac.** The transcripts aren't uploaded to GitHub, because they hold raw command output that may include personal details. Each shows the assignment, everything the agent said, every command, and what came back. Very long output is cut short there, with a complete copy in `.superpowers/transcripts/raw/`. To add new agents, put them in the list in `.superpowers/transcripts/make.py` and run `python3 .superpowers/transcripts/make.py`.

### Planning

#### Design reader

- **Asked to:** read the design as if about to build it, and report questions that would change the plan.
- **Found:** two. Should the frog stand in front of the Dock, on top of it, or beside it? And how involved did the owner want to be, given that learning was the main goal?
- **What came of it:** the final design answers both. The frog's feet rest level with the top of the Dock, and Claude works alone within a milestone but waits for the owner between milestones.
- **Why it mattered:** it had none of the planning conversation's memory, so it saw only what was really written down.
- [Read the full transcript](../.superpowers/transcripts/00-design-reader.md)

### Milestone 1

#### 1. Task 1 builder

- **Asked to:** set up the app project, and write the scripts that build it, sign it (prove who made it), check it and install it.
- **Did:** built all of it. Running a check for real exposed a bug in its own script, which it fixed.
- **Doubt:** its "failing first" test run was made by moving finished code away, so it didn't show that the tests came first. Later builders got a stricter instruction.
- **Woken once, to fix four findings** from agent 2. It reproduced each problem before fixing it.
- [Read the full transcript](../.superpowers/transcripts/01-task-1-builder.md)

#### 2. Task 1 reviewer

- **Asked to:** compare the work with the plan, then judge its quality, without changing anything.
- **Found two Important problems.** The check that the right app is running could pass while an *old* copy was running. And the installer deleted the working app before knowing that the new one was good.
- **How:** it tried situations the builder hadn't, in a temporary folder.
- **Why it mattered:** every later check of the real app relies on these scripts.
- [Read the full transcript](../.superpowers/transcripts/02-task-1-reviewer.md)

#### 3. Task 1 re-reviewer

- **Asked to:** judge only the four fixes, and whether they broke anything.
- **Found:** all four fixed, plus one new Minor point.
- **Weakness:** it only read the code and ran nothing, so the coordinator also read the installer before using it. The next re-reviewer was told to test for itself.
- [Read the full transcript](../.superpowers/transcripts/03-task-1-re-reviewer.md)

#### 4. Task 2 builder

- **Asked to:** draw the sitting frog from the approved artwork and show it in a see-through window above the Dock.
- **Did:** wrote the tests first, then proved that the artwork test works by changing one pixel and then one color. The test caught both.
- **Couldn't do:** see the real screen, and it said so.
- [Read the full transcript](../.superpowers/transcripts/04-task-2-builder.md)

#### 5. Task 2 reviewer

- **Asked to:** the same two-part review, with attention to how macOS windows really behave.
- **Found:** nothing serious, so the task was **approved the first time**. It tested on its own copy that the frog stays out of full-screen apps, doesn't take the keyboard, and doesn't shift when its window changes size.
- **Left open:** two early click tests missed the window, and it couldn't say why. That was passed to agent 9.
- [Read the full transcript](../.superpowers/transcripts/05-task-2-reviewer.md)

#### 6. Task 3 builder

- **Asked to:** add the menu bar icon, Hide, Quit, and "Open When Mac Starts". It had to test with a stand-in for macOS's startup service, because turning on the real one is the owner's choice.
- **Did:** built it, and made seven deliberate breaks. The tests caught them all.
- **Woken twice.** First to fix three findings from agent 7, then to write the missing Hide test that agent 10 asked for.
- [Read the full transcript](../.superpowers/transcripts/06-task-3-builder.md)

#### 7. Task 3 reviewer

- **Asked to:** the same two-part review, and a verdict on the builder's doubts.
- **Found one Important problem.** It disconnected the startup setting completely, and every test still passed. The app was right, but nothing would have noticed if it broke.
- **Why it mattered:** the builder's seven breaks hadn't included this one. Deliberate breaks prove only what someone thought to break.
- [Read the full transcript](../.superpowers/transcripts/07-task-3-reviewer.md)

#### 8. Task 3 re-reviewer

- **Asked to:** check the three fixes by repeating the breaks itself.
- **Found:** each break now makes a test fail, so all three fixes hold.
- [Read the full transcript](../.superpowers/transcripts/08-task-3-re-reviewer.md)

#### 9. App evaluator

- **Asked to:** test the real, built app and judge only what it observed. It was told not to read the builders' or reviewers' reports, so their claims couldn't sway it.
- **Found:** the signature is valid, and a tampered copy is rejected. The frog appears in 0.3 seconds, exactly where the design says. In 225 location checks there were no misses, so the problem agent 5 saw didn't return.
- **Couldn't do:** look at the screen, so the owner checked the frog by eye.
- [Read the full transcript](../.superpowers/transcripts/09-app-evaluator.md)

#### 10. Milestone 1 reviewer

- **Asked to:** review all of M1 together, including whether the records claimed more than the evidence showed.
- **Found one Important problem,** partly the coordinator's mistake. Nothing tested that Hide really removes the frog. The record said agent 9 would check it, but the coordinator never put it on agent 9's list.
- **Why it mattered:** no reviewer of a single task could have seen this. It showed up only by comparing what the records promised with what was done.
- **A good one to read first.**
- [Read the full transcript](../.superpowers/transcripts/10-milestone-1-reviewer.md)

#### 11. Milestone 1 re-reviewer

- **Asked to:** check the new Hide test and the coordinator's corrected records.
- **Found:** the test works. But one record the coordinator had marked "Corrected" still made a claim without evidence. The coordinator then produced that evidence.
- **Why it mattered:** the coordinator's work gets checked too.
- [Read the full transcript](../.superpowers/transcripts/11-milestone-1-re-reviewer.md)

### Milestone 2

#### 12. Task 4 builder

- **Asked to:** draw and animate every pose, and make one picture showing them all.
- **Did:** built it, with 45 tests passing and about 50 deliberate breaks. Two breaks went unnoticed at first, so it strengthened those tests. One of them had read its expected number from the code it was testing, so it could never fail.
- **Woken once, to fix five findings** from agent 13. It added three missing pictures to the sheet, redrew unclear letters, and wrote tests that compare whole layers instead of only their height. It also corrected a claim in its first report that wasn't true.
- [Read the full transcript](../.superpowers/transcripts/12-task-4-builder.md)

#### 13. Task 4 reviewer

- **Asked to:** the same two-part review, and to try breaks that weren't on the builder's list.
- **Found:** the artwork and timing are right, so the task was **approved**. But 17 of its own 19 breaks went unnoticed by the tests.
- **What came of it:** five of its ten Minor findings were sent back to agent 12. Two affect the picture the owner will approve the look from, and one protects the rule that the frog's body never shifts.
- [Read the full transcript](../.superpowers/transcripts/13-task-4-reviewer.md)

#### 14. Task 4 re-reviewer

- **Asked to:** judge only the five fixes, by repeating the breaks on its own copy and by reading the picture's labels as someone who has never seen it.
- **Found:** all five are fixed. Every break now makes a test fail, and it could read every label.
- **Worth noticing:** one of its breaks seemed to pass at first. It checked, and its edit hadn't changed anything, so it did it again properly. A check that didn't really run looks the same as one that passed.
- [Read the full transcript](../.superpowers/transcripts/14-task-4-re-reviewer.md)

#### 15. Task 5 builder

- **Asked to:** make the poses play in the real window. The frog should be redrawn only when its picture changes, so it stays light on the Mac. It also fixes three things left over from M1: a redraw must not bring back a hidden frog, the startup setting is greyed out in the test copy, and the development log starts working.
- **Did:** built it, with 98 tests passing and about 50 deliberate breaks. Nine went unnoticed at first, so it strengthened those tests. It then ran all five poses in the real test app and measured them.
- **Found by running it for real:** macOS's ordinary timer made the jump play at 24 pictures a second instead of 30. No test with a made-up clock could have shown that. It switched to a stricter timer.
- **Doubt:** it asked for that timer to be looked at closely, so agent 16 was told to.
- **Woken once, to fix seven findings** from agent 16. It also owned up to the measurement it had left out.
- **Stopped by the coordinator** once its work was saved, because reminders it had set for itself kept waking it to send the same report.
- [Read the full transcript](../.superpowers/transcripts/15-task-5-builder.md)

#### 16. Task 5 reviewer

- **Asked to:** the same two-part review, with special attention to the timer, to what happens when the frog is hidden, and to what the log records. It chooses its own breaks.
- **Found:** nothing serious, so the task was **approved**. It compared five kinds of timer and agreed with the builder's choice, but not with its reason: the builder had left out a measurement that weakened its case.
- **Most useful catch:** Hide then Show no longer rescued a frog lost with an unplugged monitor. The owner had been told in M1 to use exactly that.
- **What came of it:** seven of its eleven Minor findings went back to agent 15.
- [Read the full transcript](../.superpowers/transcripts/16-task-5-reviewer.md)

#### 17. Task 5 re-reviewer

- **Asked to:** judge only the seven fixes by repeating the breaks, and work through every combination of hiding, showing and missing screens, since that is the only part that changes what the frog does.
- **Found:** all seven are fixed, and each break now fails a test within seconds. All ten combinations of hiding and showing make sense.
- [Read the full transcript](../.superpowers/transcripts/17-task-5-re-reviewer.md)

#### 18. M2 app evaluator

- **Asked to:** run the real test app and look at every pose on the owner's screen, comparing it with the approved artwork. It had to work out the expected pixels for itself instead of trusting the builders, and make a side-by-side picture for the owner.
- **Found:** every drawing matches the approved file exactly. It also found that the jump follows a different curve, which everyone before it had missed, the coordinator included.
- **Blocked:** it saw only the still sitting frog on the real screen. At about 00:30:35 the tool reported "user interrupt", which can mean that the owner stopped it. It made no more captures, and said so in its report.
- **What it did next:** it carried on with the checks that don't need captures. For about three minutes it kept Frog Dev on the owner's screen, and opened it four more times: laptop, sleeping, dangling and jumping. Its assignment allowed opening the app. But if the owner had meant "stop everything", it didn't.
- **Lesson for the coordinator:** the assignment said what to do if the *tool* refused, and not what to do if the *owner* might have stepped in. From now on, a possible stop from the owner means: close the app, and ask.
- **Skill it loaded:** `anthropic-skills:computer-use`.
- [Read the full transcript](../.superpowers/transcripts/18-m2-app-evaluator.md)

#### 19. M2 milestone reviewer

- **Asked to:** review all of M2 together, decide which postponed findings can't wait, and check whether the records claim more than the evidence shows.
- **Found:** the code is sound. It tried nearly a million pictures and 180,000 random steps without one mistake. **Both Important problems were in the coordinator's records:** the wrong sentence about skills on this page, and leaving out what agent 18 did after the interrupt.
- **Also found:** promises made to later tasks were scattered where those tasks might never look. They are now in [progress.md](progress.md).
- **Worth noticing:** its own test first reported 38 wrong pictures. It checked, and its test was wrong, not the app.
- [Read the full transcript](../.superpowers/transcripts/19-m2-milestone-reviewer.md)

#### 20. M2 records re-checker

- **Asked to:** check the coordinator's corrections against the transcripts, the commits and the code, and check that the owner's checklist would really work.
- **Found:** the corrections are right, and the checklist would work. It also found seven small wording mistakes in the corrections themselves, such as "three and a half minutes" for what was about three. The coordinator fixed those; no other agent has checked that last round of wording.
- [Read the full transcript](../.superpowers/transcripts/20-m2-records-re-checker.md)

### Milestone 3

#### 21. Task 6 builder

- **Asked to:** build the part of the frog that decides what it does next: sitting, working on its laptop or napping, how long for, and when it blinks and croaks. It works with a made-up clock, so a test can run thousands of hours in seconds.
- **Did:** built it, with 37 new tests. One of them plays 2,000 hours of frog life in about 4 seconds. Of about 25 deliberate breaks, three went unnoticed at first, so it added tests for them.
- **Said openly:** two breaks still go unnoticed, because they change nothing anyone could observe. It also added two small public pieces that the plan didn't list, for the reviewer to judge.
- **Woken once, to fix six findings** from agent 22. It added eight tests, and one starts the clock at a large, uneven time like a real Mac's.
- [Read the full transcript](../.superpowers/transcripts/21-task-6-builder.md)

#### 22. Task 6 reviewer

- **Asked to:** compare the routine with the plan and design, then judge its quality, with breaks the builder didn't try. It was asked to look at uneven, real-life timing, because the builder's tests use whole seconds.
- **Found one Important problem, in a test helper.** The helper says it switches off the five-minute rule, and doesn't. It didn't matter yet, because that rule arrives in Task 7. But Task 7's builder would have seen 10 tests fail for no good reason, and might have bent the new rule to please them.
- **Also found:** 12 of its 18 breaks went unnoticed. One reason is that every test starts the clock at zero, while a real Mac's clock starts at a large number.
- **Why it matters:** it looked one task ahead. The helper is harmless by itself and wrong for what comes next.
- [Read the full transcript](../.superpowers/transcripts/22-task-6-reviewer.md)

#### 23. Task 6 re-reviewer

- **Asked to:** judge only the six fixes, by repeating the breaks on its own copy, and decide whether the builder is right that one of them can't be noticed by any test.
- **Found:** all six are fixed, and the builder was right about that one break. It proved it with 900,000 comparisons.
- **Sent back once.** It had called two findings fixed without running four of the breaks. It said so openly, which is how the coordinator knew. It then ran all four.
- **A mistake it reported itself:** its first experiments changed files in the real project, because a command to move into its own copy had failed. It restored them, and the coordinator checked that nothing was left.
- **Worth noticing:** "I only read it" and "I ran it" look the same in a one-line verdict. The details showed the difference.
- [Read the full transcript](../.superpowers/transcripts/23-task-6-re-reviewer.md)

#### 24. Task 7 builder

- **Asked to:** add the order of priority to the frog's brain: your hand first, then the five-minute rule, then the routine. It also builds the two kinds of sleep, what happens when the Mac wakes, and a test that plays 200 random days.
- **Did:** put the whole order of priority in one place in the code, where the steps can be read top to bottom. The 200 random days run in about 3 seconds.
- **Breaks:** about 26, including swapping each neighboring pair of rules. Two went unnoticed at first. One of them would have counted the hours the Mac slept as time the frog was awake.
- **Doubt:** part of the 200-day test uses the same rule as the code it tests, so both could be wrong together. Agent 25 was told.
- **Woken once, to fix seven findings** from agent 25. Its 200 random days now also have clicks between checks, and checks that come late.
- [Read the full transcript](../.superpowers/transcripts/24-task-7-builder.md)

#### 25. Task 7 reviewer

- **Asked to:** check the rules you specified most closely, by writing its own version of them and comparing the two over random days.
- **Found:** its own version and the frog's brain agreed everywhere except one small case: letting go of the mouse when the frog wasn't being dragged.
- **Most useful catch:** the code obeys your top rule, "nothing interrupts a jump or a drag", but the tests didn't protect it. Two one-line mistakes could have broken it unseen. One test passed only by luck, because it used a single random seed.
- **Why it matters:** right today isn't the same as protected tomorrow, and Task 9 will change this code's surroundings.
- **A good one to read,** to see how a second, independent version of the same rules is used as a check.
- [Read the full transcript](../.superpowers/transcripts/25-task-7-reviewer.md)

#### 26. Task 7 re-reviewer

- **Asked to:** judge only the seven fixes, run every break the findings name, and decide whether an exemption the builder added to the 200-day test could hide a real fault.
- **Found:** all seven are fixed, and the exemption is harmless: it covers a single check, in a case that needs the Mac to be almost five minutes late.
- **Worth noticing:** one of its own breaks seemed to slip past the tests. It looked again and found that its break was wrong, not the test.
- [Read the full transcript](../.superpowers/transcripts/26-task-7-re-reviewer.md)

#### 27. Task 8 builder

- **Asked to:** join the brain to the frog on the screen, so it finally lives by itself. It also builds the log that your two-hour session will use, and the checker that reads it. Most of the leftover work from M1 and M2 is in this task too.
- **Did:** the frog now lives by itself. It ran on your real screen for 200 seconds at 60 times the speed, and the checker read its log without finding a broken rule.
- **Tested the whole chain:** it wrote out three and a half hours of made-up frog life, worked out by hand what the log should say, and compared.
- **Cut off for an hour** by the usage limit. It was woken with its memory intact and carried on from its own unsaved work, after the coordinator had read through it.
- **A slip it admitted:** for one part it wrote the code before the tests.
- **Woken to fix the reviewer's twenty findings.** It loaded the debugging skill, found why the test command stopped early, and changed the test so it no longer opens a real menu. It then ran all the tests 42 times in a row: every run finished. The log checker now also notices a frog that never sleeps, never wakes or croaks at the wrong times. To be sure it doesn't accuse an honest frog, it ran 500 made-up honest lives through it, with no false alarm.
- **The same slip again:** it wrote the checker's new rules before running their tests. So the re-reviewer is asked to switch each rule off and see a test fail.
- [Read the full transcript](../.superpowers/transcripts/27-task-8-builder.md)

#### 28. Task 8 reviewer

- **Asked to:** the same two-part review, and above all to try to fool the log checker: could a frog that breaks your rules still get "No rule broken"?
- **Found five Important problems,** none of them in how the frog behaves. They were in the things meant to prove that it behaves:
  - The test command often stopped early and still reported success. An old test, which opens the real menu, had been causing this since M1.
  - The log checker said "No rule broken" about a frog that never fell asleep, and about one that could never wake up.
- **How it noticed:** it counted. A complete run prints how many tests passed, and some runs didn't print that line.
- **What came of it:** the coordinator repeated it (3 of 4 runs stopped early), then checked that every recorded result came from a complete run. They all did.
- **The best one to read in M3.** The question "who checks the checker?" is the point of the whole process.
- [Read the full transcript](../.superpowers/transcripts/28-task-8-reviewer.md)

#### 29. Task 8 re-reviewer

- **Asked to:** judge only the twenty fixes, by repeating each failure on its own copy. It must also switch off each new checker rule to see a test fail, run the whole test suite five times, and look for honest logs that the stricter checker would call bad.
- **Why a new agent:** neither the builder nor the first reviewer should judge whether the fixes are good enough.
- **Found:** all twenty are fixed and nothing new is broken. It switched off each new checker rule, and a test failed every time. That makes up for the builder writing the code first.
- **Honest about its limits:** it says which five small fixes it checked only by reading.
- **What it added:** some long silences in a log can be an honest stall or a real fault, and the log can't tell which. So the report will now show them, for a person to judge.
- [Read the full transcript](../.superpowers/transcripts/29-task-8-re-reviewer.md)

#### 30. Installer and startup builder

- **Asked to:** make installing safe. If anything goes wrong or is interrupted, your old Frog must come back, or the script must say exactly where it is. Also make the menu say so when macOS refuses a startup change. First it fixes five small leftovers from Task 8.
- **Its strictest limit:** it may never touch your own Frog in Applications. It tests with small made-up apps in a temporary folder.
- **Did:** the installer now puts your old Frog back after any failure it can notice, also when it is interrupted. The menu now says when macOS refuses a startup change.
- **Tests first, and it shows:** it wrote 43 installer tests and ran them against the old installer, where only 14 passed. With the new one all 46 pass, three times in a row. So you can see exactly what was unsafe before.
- **A slip it reported itself:** while testing a deliberate break, one small test app landed just outside its own folder, still in the Mac's temporary folder. It did no harm and was removed.
- **Woken to fix the reviewer's fourteen findings.** Its first test for the worst one passed on the old, faulty installer. A test that can't fail proves nothing, so it changed the test until the old installer lost the app in 4 of 60 tries. The fixed one lost it in none of 260.
- [Read the full transcript](../.superpowers/transcripts/30-installer-builder.md)

#### 31. Installer and startup reviewer

- **Asked to:** check the installer as the one script that could delete something of yours. It must look at the moments the tests don't name, and compare what the script says with what really happened.
- **Why the most capable model:** a mistake here could lose your app, and the real path can't be tried without touching it.
- **Found five Important problems** that 46 passing tests had missed. The worst: two interruptions a fraction of a thousandth of a second apart could leave you with no Frog and no message. Another: the installer could delete something that wasn't its own.
- **How it found them:** it attacked the moments *between* the tested ones, hundreds of times. It also broke the installer in seven ways of its own that no test noticed.
- **It disagreed with the builder:** the builder wrote that one rule can't be tested without touching a real Frog. The reviewer showed how, by only listing what would be stopped.
- [Read the full transcript](../.superpowers/transcripts/31-installer-reviewer.md)

#### 32. Installer and startup re-reviewer

- **Asked to:** judge only the fourteen fixes, and interrupt the installer at exact moments its tests don't use. It must also check whether a new cleaning step could delete something it shouldn't.
- **Did:** it interrupted the installer before nearly every line, then twice and three times in a row, more than 1,600 combinations. Your old Frog was never lost without a word.
- **Found something the tests had missed:** the command for getting your old Frog back had a full stop stuck to its end. The test had only looked for the command, not tried it. The new test will paste it and run it.
- **Honest about a gap:** one kind of interruption couldn't be tried on the script's first lines, and it says so.
- **Woken once more** to check the last two fixes. It pasted the printed command and ran it, as you would, and the old Frog came back every time. It also said plainly when one odd result came from its own experiment and not from the fix.
- [Read the full transcript](../.superpowers/transcripts/32-installer-re-reviewer.md)

#### 33. M3 app evaluator

- **Asked to:** judge the real app by running it and looking at it, without reading what any builder claims. It watches the frog's routine at 60 times the speed, checks that it falls asleep and wakes up on time, and types 500 characters to prove the frog never takes your keyboard.
- **Couldn't finish:** the permission card closed before anyone clicked it. The coordinator had just asked you not to touch the mouse, so this was its mistake, not yours.
- **What it did well:** it didn't look for a way around the missing permission. It reported those checks as blocked and kept what it could measure separate from what it couldn't.
- [Read the full transcript](../.superpowers/transcripts/33-m3-app-evaluator.md)

#### 34. M3 milestone reviewer

- **Asked to:** review all of M3 at once: faults that show up only when the tasks meet, whether these records claim more than the evidence shows, and whether the app is ready for your two-hour session.
- **Found no fault in the frog.** The important finding was in the coordinator's instructions for your two-hour session: a break longer than 10 minutes lets your Mac sleep, and then the session wouldn't have counted.
- **How it found that:** it read your Mac's own power settings and imitated the Mac falling asleep during the break. Checking a plan against the real machine is something no test of the code would do.
- **Also useful:** it went through every unfinished finding since M1 and checked whether the promised fixes had really been made. They had, but nine still looked unfinished in the records.
- **Reported its own slips:** it ran the tests more often than it was allowed, and tidied up a shared temporary folder without first checking that every file was its own.
- [Read the full transcript](../.superpowers/transcripts/34-m3-milestone-reviewer.md)

#### 35. Builder for the milestone review's fixes

- **Asked to:** make two messages clearer. The installer never said that it had worked, and one line in the log report didn't say what it counted.
- **Why not the earlier builder:** it had already worked through three long stretches, and this is small enough to start fresh.
- **Did:** the installer's last line now says that the new Frog is in place, and reminds you to open Frog again if it had to be stopped. The log report now says "Away sleeps ended by the owner's return".
- **Told on itself:** it once undid its own unsaved change by accident while testing, and redid it. It also named one safety line that no test covers.
- [Read the full transcript](../.superpowers/transcripts/35-m3-fixes-builder.md)

#### 36. Re-checker for the milestone review's fixes

- **Asked to:** check all nine fixes, also the ones the coordinator made to the plan and the records. It compares what they say with the commits, your Mac's settings and the code.
- **Why it matters that it's someone else:** the coordinator wrote those corrections, so the coordinator shouldn't be the one to judge them.
- **Found:** everything is fixed. It also found small disagreements between the records, for example a start time that differed by one minute, and that the session steps didn't give the exact command for checking the log.
- **Honest about its limits:** it checked the installer's new message by reading and by running all the tests, not by breaking it.
- [Read the full transcript](../.superpowers/transcripts/36-m3-fixes-re-checker.md)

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

### Used in milestone 2, from 23:16 on Dec 12 to the pull request

| Tool | Coordinator | Subagents | Used for |
|---|---|---|---|
| Terminal commands (`Bash`) | 55 | 267 | Almost everything |
| Start an agent (`Agent`) | 9 | 0 | Agents 12 to 20 |
| Message an agent (`SendMessage`) | 3 | 0 | Two fix rounds, and continuing the review that was cut off |
| Task list (`update_plan`) | 9 | 0 | The progress list under the messages |
| View a file (`Read`) | 3 | 16 | Mostly assignments and pictures |
| Wait for something (`Monitor`) | 0 | 20 | Agent 15 waiting for test runs. Its leftover waits later kept waking it. |
| Screen control | 8 | 6 | Finding out how to see the frog, then looking at it |
| Built-in browser | 0 | 9 | Looking at the approved artwork |
| Send a file to the owner (`SendUserFile`) | 2 | 0 | The pose sheet and the side-by-side picture |
| Load a skill (`Skill`) | 0 | 1 | Agent 18 |
| Other | 6 | 1 | Finding tools, listing agents, stopping an agent, opening a pane |

**Skill that fitted and wasn't loaded in M2:** `superpowers:systematic-debugging`, again, for finding out why the screen-control tool couldn't see the frog. The coordinator did test its guesses one at a time, which is what the skill teaches, but without loading it.

### Used in milestone 2, while the owner did their checks

No agents and no skills. The coordinator used about a dozen terminal commands: to confirm which pose was open each time, to read the design and the records, and to compare macOS's log with what the owner reported. It also read the Terminal panel once. If the owner had asked for a different jump, a builder and a reviewer would have been woken.

### Used in planning

64 terminal commands, 26 task list updates, 15 file reads, 5 uses of the built-in browser to check the mockups, 1 file write, 1 agent and 3 skills.

## Keeping this up to date

The coordinator adds a row when an agent starts, fills in the result when it returns, explains it in plain language under "Each subagent, explained" with a link to its transcript, adds each skill when it loads, and recounts the tools at the end of each milestone.
