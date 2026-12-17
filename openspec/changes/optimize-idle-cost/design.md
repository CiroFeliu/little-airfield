# Design

## Context

Measured on 2026-12-17 on an Apple M4 Pro with 12 cores, Godot 4.8 and Taxilane 1.3.0. Other work was running on the machine, so small differences in CPU mean little. Percentages are of one core.

The Godot figures were taken at `1cc358c`, before the painted names, ground markings and new layout of `418b287`. They have to be repeated before and after the drawing work. The benchmark scripts weren't committed.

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

### Godot

Window of 2560×1440 at 15 frames per second, median of three runs of 6 s. "Large" is an invented airfield with 30 projects and 80 worktrees.

| Variant | Demo | Large |
|---|---|---|
| Empty window | 1.3 % | |
| Today | 4.2 % | 11.5 % |
| Scenery list cached | 3.5 % | 11.0 % |
| Ground painted into one texture | 3.8 % | not measured |
| One node per thing | 2.3 % | not measured |
| One node per thing and painted ground | 1.5 % | 2.1 % |

- `_draw` in `airfield.gd` takes 1.6 ms per frame with the demo and 3.8 to 5.4 ms with the large airfield. It is most of the cost.
- The ground is drawn once per plan, but its 16,000 to 21,000 tiles stay as commands the renderer walks on every frame. Painting it into a texture takes the render CPU from 0.24 to 0.05 ms and GPU time from 1.33 to 0.65 ms with the demo.
- The prototype didn't move planes or handle hover and clicks, so the real gain will be somewhat smaller.

### Memory

| Renderer | Footprint, demo at 1280×720 | Footprint, large at 2560×1440 | Video memory, large |
|---|---|---|---|
| Forward+ (today) | 495 MB | 534 MB | 225 MB |
| Mobile | 481 MB | not measured | not measured |
| Compatibility | 244 MB | 346 MB | 42 MB |

An empty Forward+ window already takes 475 MB, and the art only a few, so the memory is the engine's. Resident memory, the 275 MB first reported, leaves out most of what the GPU holds.

### Window state

A minimised window stops drawing, and `Window.can_draw()` turns false, but `_process` keeps running and so would the poller. In the one trial with another window placed over it, `can_draw()` stayed true. That the other window covered it fully wasn't checked by eye.

## Goals / Non-Goals

**Goals:**

- Reading Taxilane costs a fraction of today's with the window in the background, and no longer grows with every quiet project at the same rate.
- Godot stays close to the cost of an empty window, whatever the number of projects.

**Non-Goals:**

- Matching the freshness of today's rounds for quiet projects.

## Decisions

### Each project has its own pace

| | Window in front | In the background | Minimised |
|---|---|---|---|
| Project with an active worktree or a failed `status` | 15 s | 30 s | not read |
| Quiet project | 2 min | 5 min | not read |
| `project list` | 5 min | 5 min | not read |

The poller keeps the last reading of each project with when it was taken. It runs the most overdue command, still one at a time, and hands over a whole model built from the last readings. When the window comes to the front, everything older than its pace in front is due at once.

| Estimate | Today | In front | Background |
|---|---|---|---|
| 7 projects, 2 of them active | 61 % | 23 % | 11 % |
| 30 projects and 80 worktrees, 6 active | 130 % | 80 % | 40 % |

The owner accepted that a quiet project takes up to 2 minutes to wake up on screen, or 5 in the background.

Alternatives considered:

- **A longer pause between full rounds.** Simpler, but it delays the agents that matter as much as the projects where nothing happens. Reaching 11 % takes a round every 80 s.
- **Reading only active projects.** A quiet project would never be seen waking up.
- **Reading projects in parallel.** It shortens the round and saves no CPU.
- **Java options through the environment.** Taxilane runs on Java, and `-XX:TieredStopAtLevel=1` saved 15 to 20 % of `status`. It ties the app to how Taxilane is built and adds a line to standard error, which the feed shows as the reason of a failure. Sharing a class archive broke the JSON output.
- **Watching the repositories' Git files.** Taxilane is the only source of data, and Git doesn't know about agents.

### One node per thing, and the ground in a texture

Each plane, mechanic, building and tree becomes a node that changes only when its frame, position or text does. The ground and its markings are painted into one image when the plan or the window changes. Order by depth, names, hover and clicks keep working as they do.

Alternatives considered: caching only the scenery list, which gained nothing that stands out from the noise; `MultiMesh` for the trees, unnecessary once nodes bring the cost to the floor; `low_processor_mode`, which gained nothing visible while a mechanic moves.

### The renderer is decided after measuring again

Two captures of the demo, one with each renderer, looked the same by eye; they weren't compared pixel by pixel. Compatibility spends more CPU preparing each frame (2.0 ms against 0.4 ms with the large airfield). The total came out higher too, 17.6 % against 11.5 %, but in a busier moment of the machine, when the empty window also measured higher. It also relies on OpenGL, which Apple has deprecated. It's adopted only if a clean run shows no loss of CPU.

## Risks / Trade-offs

- [A quiet project takes minutes to wake up on screen] → The paces are constants in one place, and bringing the window to the front refreshes what is overdue.
- [Projects read at different moments disagree about the build line] → It already happens within a round, and ties are broken the same way. Projects with builds count as active, so they are 15 to 30 s apart at most, unless a build starts in a quiet one.
- [A take-off is missed] → It compares each project with its own previous reading. A branch merged in a quiet project takes off when that project is next read.
- [Painting the ground stalls a frame] → The prototype took 15 to 36 ms, about the same as drawing the tiles today, and only when the plan changes.

## Open Questions

- The `taxilane-feed` spec of `proof-of-concept` says 5 seconds between rounds and the code waits 10. It should be corrected there before archiving.
- Does Godot report a window fully covered by another one?
