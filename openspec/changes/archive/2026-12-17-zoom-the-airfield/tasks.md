# Tasks

## 1. Before starting

- [x] 1.1 Check with `gh pr list` that `redraw-only-what-changes` is merged, bring `main` into this branch and re-read this design against `airfield.gd` and `painted_ground.gd`; verify `openspec validate zoom-the-airfield` no longer reports the missing requirement
- [x] 1.2 Print the input events that a trackpad pinch, a two-finger scroll and a mouse wheel send in Godot 4.8 on macOS; verify they match the Input section of design.md, or update it and the spec

## 2. Camera

- [x] 2.1 Add `src/scene/airfield_camera.gd` with Fit and Free modes, whole steps, zoom around a point, pan, clamp, following a new size and the return to Fit; verify unit tests for each scenario of the spec's zoom, pan and stays-put requirements
- [x] 2.2 Drive the airfield's transform from the camera in `main.gd` instead of `_fit()`; verify the scene tests pass and a demo capture in Fit mode matches one taken before

## 3. Input

- [x] 3.1 Zoom with the pinch, the wheel and Cmd/Ctrl `=` `-` `0`, ignoring the pointer's events without focus; verify with tests that feed the events to the scene, with and without focus
- [x] 3.2 Pan with two-finger scroll, a left drag and the arrow keys, and open a worktree on release only without a drag; verify tests for a click, a drag over a plane and the click while opening

## 4. Ground

- [x] 4.1 Paint the ground at the art's size and let the airfield's transform scale it; verify the paint counter doesn't move while zooming and panning, and a pixel comparison of Fit captures before and after

## 5. Documentation

- [x] 5.1 Add the zoom and pan controls to the README

## 6. Checks from AGENTS.md "Checking the work"

- [x] 6.1 Run `scripts/test.sh` and read its output as well as the exit code
- [x] 6.2 Look at demo captures in Fit mode and zoomed in at two scales, with hover over a plane, before showing them to the owner
- [x] 6.3 No live run: this change doesn't touch how the app runs Taxilane, polls it or reads its output
