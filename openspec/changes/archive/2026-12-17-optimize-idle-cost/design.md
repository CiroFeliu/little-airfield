# Design

## Context

Measured on 2026-12-17 on an Apple M4 Pro with 12 cores, Godot 4.8 and Taxilane 1.3.0. Other work was running on the machine, so small differences in CPU mean little. Percentages are of one core.

### Taxilane

Median of four runs per command, 7 projects with 15 worktrees, CPU including child processes:

| Command | Wall | CPU |
|---|---|---|
| `taxilane --version` (start-up only) | 0.22 s | 0.39 s |
| `taxilane project list --json` | 0.25 s | 0.44 s |
| `taxilane status --json`, 1 worktree (5 projects) | 0.51 to 0.63 s | 0.95 to 1.14 s |
| `taxilane status --json`, 7 worktrees | 0.55 s | 1.44 s |
| The seven `status` together | 4.07 s | 8.34 s |

- A round costs 8.8 s of CPU. With the 10 s pause in the code it repeats about every 14 s: **about 61 % of a core**.
- The cost is per command, not per worktree. A worktree adds roughly 0.06 s, from comparing one project with the others.
- 30 projects and 80 worktrees would cost about 36 s of CPU every 27 s or so: **about 130 % of a core**. This is an estimate, not a measurement.
- The Git part is small: `git worktree list` in each project and `git status` in the 15 worktrees cost 0.34 s of CPU. That is the order of magnitude a process that stayed running would pay. It doesn't count finding agents, which wasn't measured.

### Window state

A minimised window stops drawing, and `Window.can_draw()` turns false, but `_process` keeps running and so would the poller. In the one trial with another window placed over it, `can_draw()` stayed true. That the other window covered it fully wasn't checked by eye.

## Goals / Non-Goals

**Goals:**

- Reading Taxilane costs a fraction of today's with the window in the background, and no longer grows with every quiet project at the same rate.

**Non-Goals:**

- Matching the freshness of today's rounds for quiet projects.

## Decisions

### Each project has its own pace

| | Window in front | In the background | Minimised |
|---|---|---|---|
| Project with an active worktree or a failed `status` | 15 s | 30 s | not read |
| Quiet project | 2 min | 5 min | not read |
| `project list` | 5 min | 5 min | not read |

A project whose `status` ran out of time goes at the quiet pace: with commands one at a time, retrying a 90 s command every 15 s would leave every other project waiting.

The poller keeps the last reading of each project with when it was taken, as `keep-last-reading` adds it. It runs the most overdue command, still one at a time, and hands over a whole model built from the last readings. When the window comes to the front, everything older than its pace in front is due at once.

| Estimate | Today | In front | Background |
|---|---|---|---|
| 7 projects, 2 of them active | 61 % | 23 % | 11 % |
| 30 projects and 80 worktrees, 6 active | 130 % | 80 % | 40 % |

The owner accepted that a quiet project takes up to 2 minutes to wake up on screen, or 5 in the background.

Measured after implementing it, on 2026-12-17, with 8 registered projects, 3 of them active, and the window in the background for 10 minutes: 69 commands (2 `project list`, about 20 `status` for each active project and 2 for each quiet one), 102 s of CPU, **about 17 % of a core**. The same projects read in rounds would have cost well over half a core. A `status` took up to 4.3 s and 2.6 s of CPU, as other work was running on the machine. The window in front wasn't measured, since it needs the window focused for 10 minutes; its paces are covered by the tests.

Alternatives considered:

- **A longer pause between full rounds.** Simpler, but it delays the agents that matter as much as the projects where nothing happens. Reaching 11 % takes a round every 80 s.
- **Reading only active projects.** A quiet project would never be seen waking up.
- **Reading projects in parallel.** It shortens the round and saves no CPU.
- **Java options through the environment.** Taxilane runs on Java, and `-XX:TieredStopAtLevel=1` saved 15 to 20 % of `status`. It ties the app to how Taxilane is built and adds a line to standard error, which the feed shows as the reason of a failure. Sharing a class archive broke the JSON output.
- **Watching the repositories' Git files.** Taxilane is the only source of data, and Git doesn't know about agents.

## Risks / Trade-offs

- [A quiet project takes minutes to wake up on screen] → The paces are constants in one place, and bringing the window to the front refreshes what is overdue.
- [Projects read at different moments disagree about the build line] → It already happens within a round, and ties are broken the same way. Projects with builds count as active, so they are 15 to 30 s apart at most, unless a build starts in a quiet one.
- [A take-off is missed] → It compares each project with its own previous reading. A branch merged in a quiet project takes off when that project is next read.

## Open Questions

- Does Godot report a window fully covered by another one?
