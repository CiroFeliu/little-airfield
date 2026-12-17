# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
