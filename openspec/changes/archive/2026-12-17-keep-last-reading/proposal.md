# Proposal

## Why

[Issue #3](https://github.com/CiroFeliu/little-airfield/issues/3): a user's repository with 9 worktrees takes 38 to 57 s to answer `taxilane status --json`. The app stops every command after 20 s, counts it as failed and draws that project as a closed hangar, so its agents never show. The slowness itself is Taxilane's (CiroFeliu/Taxilane#436), but the airfield shouldn't hide a project because one reading failed.

The proof of concept's pull request left a second fault on record: a take-off is decided by comparing a round with the one before it, so a failed round in between can make a take-off repeat or be missed.

## What Changes

- The feed keeps the last good reading of each project. When a later `status` fails or runs out of time, the model carries that reading with the failure's reason and when it was taken, instead of an empty project.
- A project that has a last good reading keeps its hangar open with its planes and mechanics, a warning cone by its doors, and the reason with the time of that reading in its tooltip. Only a project never read successfully shows a closed hangar.
- When `project list` fails or Taxilane isn't found, the tower shows the reason and the last known projects stay on the airfield.
- `status` gets 90 seconds before it is stopped, and `LITTLE_AIRFIELD_STATUS_TIMEOUT` (seconds) changes it. `project list` keeps 20 seconds.
- Since every model the scene receives carries every project's last good reading, a take-off compares a worktree with its last good reading: a failed round in between neither repeats nor loses it.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `taxilane-feed`: what a failed command leaves in the model, and how long `status` may run.
- `airfield-scene`: how a project whose reading failed is drawn, and take-offs across a failed reading.

## Impact

- `src/feed/feed_poller.gd`, `src/feed/feed_round.gd`, `src/feed/process_runner.gd`, `src/feed/command_runner.gd`, `src/model/project_model.gd`, `src/scene/stand_mapper.gd`, `src/scene/airfield_view.gd` and a few lines of `src/scene/airfield.gd` (the cone and the tooltip of a hangar).
- README: the new variable.
- `optimize-idle-cost` builds on the per-project last reading added here.

## Out of Scope

- Making `status` faster, which is Taxilane's (CiroFeliu/Taxilane#436).
- Scaling the timeout with the number of worktrees: one variable is enough until Taxilane is faster.
- The plane jumping to the runway instead of taxiing to it, which is for the MVP's second phase.
