# taxilane-feed Specification

## Purpose

Turns Taxilane's read commands into a model of projects, worktrees, agents and builds that the airfield draws, without ever slowing the scene or writing anything.

## Requirements

### Requirement: Only Taxilane's read commands are run
The app SHALL run only `taxilane project list --json` and `taxilane status --json`, the latter with each project's repository as working directory. It SHALL NOT run any other command, write to any repository or read agents' transcripts.

#### Scenario: One round of reading
- **WHEN** a polling round starts with two registered projects
- **THEN** the app runs `taxilane project list --json` once and `taxilane status --json` once in each of the two repositories, and nothing else

### Requirement: Polling never overlaps and never blocks the scene
Commands SHALL run outside the main thread, one at a time. Between readings the scene SHALL keep showing each project's last one.

#### Scenario: A slow round
- **WHEN** a command takes 4 seconds to finish
- **THEN** the scene keeps animating during those 4 seconds and no other reading starts until it ends

### Requirement: Finding the taxilane command
The app SHALL use the path in the `LITTLE_AIRFIELD_TAXILANE` environment variable when it is set, otherwise `taxilane` on `PATH`, otherwise the first of `/opt/homebrew/bin/taxilane`, `/usr/local/bin/taxilane` and `~/.local/bin/taxilane` that exists.

#### Scenario: Started from the Dock without the shell's PATH
- **WHEN** `PATH` does not contain `taxilane` and `/opt/homebrew/bin/taxilane` exists
- **THEN** the app runs `/opt/homebrew/bin/taxilane`

### Requirement: Parsing tolerates nulls and unknown values
The parser SHALL accept any field documented as nullable being `null`, extra fields it does not know, and unknown agent states, without failing. A missing or wrongly typed field SHALL be read as `null`.

#### Scenario: Worktree whose status could not be read
- **WHEN** a worktree has `"status": null` and a `statusProblem`
- **THEN** the worktree is kept in the model with no changes count, not merged, and its problem recorded

#### Scenario: Unknown agent state
- **WHEN** an agent has `"state": "thinking"`
- **THEN** the agent is kept with an unknown state

### Requirement: Failures are part of the model
A failing command SHALL NOT stop the polling or drop the rest of the round. The model SHALL record whether `taxilane` was not found, whether `project list` failed, and which projects' `status` failed, with a one-line reason. `status` SHALL be stopped after 90 seconds, or after the number of seconds in `LITTLE_AIRFIELD_STATUS_TIMEOUT` when it holds a positive number, and `project list` after 20 seconds; a stopped command counts as failed.

#### Scenario: Taxilane is not installed
- **WHEN** no `taxilane` command can be found and no project has been read yet
- **THEN** the round ends with an empty model marked "Taxilane not found", and the next round tries again

#### Scenario: One project fails
- **WHEN** `status --json` exits with code 1 in one of two repositories that have never been read
- **THEN** the other project is in the model with its worktrees, and the failing one is in it with no worktrees and its reason

#### Scenario: Output that is not JSON
- **WHEN** a command exits with 0 but prints something that is not a JSON object
- **THEN** it counts as failed with the reason "unreadable output"

#### Scenario: A slow status within its time
- **WHEN** `status --json` takes 50 seconds and exits with 0
- **THEN** its project is in the model with its worktrees

#### Scenario: A longer time from the environment
- **WHEN** `LITTLE_AIRFIELD_STATUS_TIMEOUT` is `180`
- **THEN** `status` is stopped only after 180 seconds

### Requirement: Real output stays local
The app SHALL NOT write Taxilane's output anywhere except, when asked for while debugging, under `local/`.

#### Scenario: Normal run
- **WHEN** the app runs with live data for an hour
- **THEN** no file outside `local/` is created or changed by the app

### Requirement: The last good reading is kept
The feed SHALL keep the last successful reading of each project and the last successful project list. When a project's `status` fails, the model SHALL carry that project's last good worktrees with the failure's reason and the time of that reading. When `project list` fails or Taxilane is not found, the model SHALL carry the last good projects with the problem. A project missing from a successful `project list` SHALL be forgotten.

#### Scenario: A status that times out after a good one
- **WHEN** a project was read with two worktrees and its next `status` is stopped after its time
- **THEN** the model has the project with the same two worktrees, the reason "timed out" and the time of the good reading

#### Scenario: Project list fails after a good round
- **WHEN** `project list` exits with code 1 after a round that read three projects
- **THEN** the model has the three projects as last read and the `project list` problem

#### Scenario: A project is unregistered
- **WHEN** a successful `project list` no longer lists a project read before
- **THEN** the model doesn't have it

### Requirement: Each project is read at its own pace
A project with an active worktree or whose last `status` failed SHALL be read every 15 seconds while the window is in front and every 30 seconds while it isn't. A quiet project, or one whose last `status` ran out of time, SHALL be read every 2 minutes in front and every 5 minutes otherwise. `project list` SHALL be read every 5 minutes. The most overdue reading SHALL go first.

#### Scenario: One active project among quiet ones
- **WHEN** the window is in front for 2 minutes with one active project and nine quiet ones
- **THEN** the active project is read about eight times and each quiet one about once

#### Scenario: A status that keeps running out of time
- **WHEN** a project's `status` is stopped after its time
- **THEN** it is read again 2 minutes later, not 15 seconds, so the other projects keep their pace

#### Scenario: A quiet project wakes up
- **WHEN** an agent starts in a quiet project while the window is in front
- **THEN** it is a hangar within about 2 minutes, and is read every 15 seconds from then on

### Requirement: Nothing is read while the window is minimised
No command SHALL start while the window is minimised. When the window comes to the front, every reading older than its pace in front SHALL be due at once.

#### Scenario: Minimised and back
- **WHEN** the window is minimised for 10 minutes and then brought back
- **THEN** no command starts while it is minimised, and every project is read again when it comes back
