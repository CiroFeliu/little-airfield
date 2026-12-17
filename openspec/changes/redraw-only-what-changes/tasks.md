# Tasks

## 1. Measure

- [ ] 1.1 Commit a benchmark under `tools/` with an invented airfield of 30 projects and 80 worktrees; verify it prints CPU, `_draw` time and memory, and ends on its own
- [ ] 1.2 Repeat the drawing table of design.md on the current code with the machine idle; verify the new figures replace the old ones

## 2. Drawing only what changes

- [ ] 2.1 Turn each drawn thing into a retained node, with depth order, names, hover and clicks; verify the existing scene tests and two demo captures
- [ ] 2.2 Paint the ground and its markings into one texture when the plan or the window changes; verify two demo captures and the benchmark
- [ ] 2.3 Compare demo captures before and after pixel by pixel at the same moments of the timeline; verify they match

## 3. Renderer

- [ ] 3.1 Compare Forward+ and compatibility with the machine idle; verify CPU, memory and a pixel comparison of captures, and record the decision in design.md

## 4. Documentation

- [ ] 4.1 Update the README's "Leave it running" with what the drawing costs now

## 5. Checks from AGENTS.md "Checking the work"

- [ ] 5.1 Run `scripts/test.sh` and read its output as well as the exit code
- [ ] 5.2 Look at a capture of demo mode before showing it to the owner
