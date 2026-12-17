# Tasks

Nothing is implemented. The owner has approved the paces. It starts once `proof-of-concept` is archived.

## 1. Measure again

- [ ] 1.1 Commit a benchmark under `tools/` with an invented airfield of 30 projects and 80 worktrees; verify it prints CPU, `_draw` time and memory, and ends on its own
- [ ] 1.2 Repeat the Godot table of design.md on the current code with the machine idle; verify the new figures replace the old ones

## 2. Reading each project at its own pace

- [ ] 2.1 Write the choice of the next command as a plain function over the last readings, the window's state and the time; verify a test per scenario of the `taxilane-feed` delta
- [ ] 2.2 Use it in `FeedPoller`, keeping the last reading of each project, and tell it the window's state from the scene; verify the poller tests and that a take-off in a quiet project still shows
- [ ] 2.3 Measure the CPU of Taxilane's commands for 10 minutes in front and in the background; verify it against the estimates of design.md

## 3. Drawing only what changes

- [ ] 3.1 Turn each drawn thing into a retained node, with depth order, names, hover and clicks; verify the existing scene tests and two demo captures
- [ ] 3.2 Paint the ground and its markings into one texture when the plan or the window changes; verify two demo captures and the benchmark

## 4. Renderer

- [ ] 4.1 Compare Forward+ and compatibility with the machine idle; verify CPU, memory and a pixel comparison of captures, and record the decision in design.md

## 5. Checks from AGENTS.md "Checking the work"

- [ ] 5.1 Run `scripts/test.sh` and read its output as well as the exit code
- [ ] 5.2 Look at a capture of demo mode before showing it to the owner
- [ ] 5.3 Run once with live data, keeping its captures under `local/`
