# Design

## Context

The poller runs `FeedRound.run_round`, which builds a fresh `AirfieldModel` every round, and hands it to `main.gd`. `StandMapper.map(model, previous)` decides take-offs by looking for worktrees that were unmerged in `previous`. A project whose `status` failed comes with no worktrees, so in the next round its merged worktrees have no "before" and are dropped without taking off; and `project list` failing empties the whole model.

## Decisions

### The poller keeps the last good reading of each project

`FeedPoller` keeps a dictionary from project id to the last `ProjectModel` whose `status` succeeded, with the time it was read, and the last good project list. A failed `status` yields a copy of the last good reading with `problem` set and `read_at` kept; a failed `project list` or a missing Taxilane yields the last good projects with the tower's problem. A project that drops out of a successful `project list` is forgotten.

Alternative: keep the history in the scene (`main.gd` remembering the last open hangar). It would fix the drawing but not the take-offs, and `optimize-idle-cost` needs the per-project readings in the poller anyway.

### How a stale project is drawn

`ProjectModel` gains `read_at` (Unix seconds, 0 when never read). `StandMapper` closes a hangar only when the project has a problem and `read_at` is 0. Otherwise the hangar is drawn from the reading, marked `stale`, and stays a hangar even with no active worktree, so its cone and tooltip have somewhere to show. The tooltip reads the project's name, the reason and "last read at HH:MM".

Alternative: a different hangar sprite. It needs new art, and a cone already means "something to look at" on the airfield.

### Timeouts

`CommandRunner.run` takes an optional timeout. `FeedRound` passes 90 s to `status`, or `LITTLE_AIRFIELD_STATUS_TIMEOUT` when it holds a positive number; any other value is ignored. 90 s covers the slowest reading reported in issue #3 with room to spare. Since commands run one at a time, a slow project delays the others' readings by that long, which is better than never reading it.

Alternative: no timeout for `status`. A command that hangs would stop the airfield for good.

### Take-offs

`StandMapper` is unchanged: it still compares with the previous model, but the previous model now always holds each project's last good reading, so a failure in between is transparent. A worktree merged during a failure takes off at the first good reading after it.

## Risks / Trade-offs

- [A stale reading shows agents that may have finished] → The cone and the time in the tooltip say the reading is old.
- [A 90 s `status` holds back every other project] → Commands already run one at a time; `optimize-idle-cost` reads quiet projects less often, which shortens the wait for the others.
