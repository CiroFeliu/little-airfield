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
Commands SHALL run outside the main thread. A round SHALL NOT start before the previous one has ended, and the app SHALL wait 10 seconds between the end of one round and the start of the next.

#### Scenario: A slow round
- **WHEN** a round takes 4 seconds to finish
- **THEN** the scene keeps animating during those 4 seconds, and the next round starts 10 seconds after it ends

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
A failing command SHALL NOT stop the polling or drop the rest of the round. The model SHALL record, per round, whether `taxilane` was not found, whether `project list` failed, and which projects' `status` failed, with a one-line reason. A command running for more than 20 seconds SHALL be stopped and count as failed.

#### Scenario: Taxilane is not installed
- **WHEN** no `taxilane` command can be found
- **THEN** the round ends with an empty model marked "Taxilane not found", and the next round tries again

#### Scenario: One project fails
- **WHEN** `status --json` exits with code 1 in one of two repositories
- **THEN** the other project is in the model with its worktrees, and the failing one is in it with no worktrees and its reason

#### Scenario: Output that is not JSON
- **WHEN** a command exits with 0 but prints something that is not a JSON object
- **THEN** it counts as failed with the reason "unreadable output"

### Requirement: Real output stays local
The app SHALL NOT write Taxilane's output anywhere except, when asked for while debugging, under `local/`.

#### Scenario: Normal run
- **WHEN** the app runs with live data for an hour
- **THEN** no file outside `local/` is created or changed by the app
