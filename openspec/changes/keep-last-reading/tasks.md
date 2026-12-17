# Tasks

## 1. Feed

- [ ] 1.1 Give `CommandRunner.run` an optional timeout and read `LITTLE_AIRFIELD_STATUS_TIMEOUT` for `status`, 90 s by default; verify a test for the default, a valid value and an invalid one
- [ ] 1.2 Add `read_at` to `ProjectModel` and keep the last good reading of each project and the last good project list in `FeedPoller`; verify tests for a failed and a timed-out `status`, a failed `project list`, a missing Taxilane and a project removed from the list

## 2. Scene

- [ ] 2.1 Draw a project with a problem and a last reading as an open, stale hangar with a cone and its reason and time in the tooltip; verify `StandMapper` tests for a stale and a never-read project
- [ ] 2.2 Verify with `StandMapper` tests that a take-off neither repeats nor is lost when a round fails between two good ones
- [ ] 2.3 Add a stale project to the demo's timeline; verify it in a capture

## 3. Documentation

- [ ] 3.1 Document `LITTLE_AIRFIELD_STATUS_TIMEOUT` in the README

## 4. Checks from AGENTS.md "Checking the work"

- [ ] 4.1 Run `scripts/test.sh` and read its output as well as the exit code
- [ ] 4.2 Look at a capture of demo mode before showing it to the owner
- [ ] 4.3 Run once with live data, keeping its captures under `local/`
