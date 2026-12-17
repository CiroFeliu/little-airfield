# Tasks

The owner has approved the paces. It builds on `keep-last-reading`.

## 1. Reading each project at its own pace

- [ ] 1.1 Write the choice of the next command as a plain function over the last readings, the window's state and the time; verify a test per scenario of the `taxilane-feed` delta
- [ ] 1.2 Use it in `FeedPoller`, on top of the last good reading of each project, and tell it the window's state from the scene; verify the poller tests and that a take-off in a quiet project still shows
- [ ] 1.3 Measure the CPU of Taxilane's commands for 10 minutes in front and in the background; verify it against the estimates of design.md and record the figures there
- [ ] 1.4 Update the README's "Leave it running" with the new paces and cost

## 2. Checks from AGENTS.md "Checking the work"

- [ ] 2.1 Run `scripts/test.sh` and read its output as well as the exit code
- [ ] 2.2 Look at a capture of demo mode before showing it to the owner
- [ ] 2.3 Run once with live data, keeping its captures under `local/`
