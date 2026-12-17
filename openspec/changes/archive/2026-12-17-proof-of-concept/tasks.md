# Tasks

## 1. Scaffold (feature/poc, before the batches)

- [x] 1.1 Create `project.godot` (Godot 4.8, pixel snap, nearest filter, main scene placeholder) and the folders of design.md; verify `godot --headless --path . --import` ends without errors
- [x] 1.2 Write the model classes in `src/model/` as design.md lists them; verify they load in a test
- [x] 1.3 Write `tests/run.gd` and `scripts/test.sh` with one passing and one deliberately failing test checked locally (the failing one removed after); verify the script exits 0 with the passing test only, 1 with a failure and 1 when a script error is printed
- [x] 1.4 Add a README section with the exact commands to import and to run the tests, run as written

## 2. Art (own worktree)

- [x] 2.1 Write `tools/draw_sprites.gd` with the Sweetie 16 palette and the PNG strip writer; verify a run writes the files and a second run leaves `git status` clean
- [x] 2.2 Draw the mechanic strips (working, waiting, resting); verify in a capture at scale 1 and 3 that the three looks differ in pose and colour
- [x] 2.3 Draw the planes (south, south open, east, shadow), hangars, tower, cone and tiles; verify every file in design.md's table exists with its frame size and count, checked by a test
- [x] 2.4 Write `CREDITS.md` (art drawn for this project by its generator; Sweetie 16 palette by GrafxKid with its source); verify every image under `art/` is covered

## 3. Feed (own worktree)

- [x] 3.1 Check `OS.execute_with_pipe` on macOS with `/bin/echo` and `sleep` (output read, exit code, kill after a timeout); record the outcome in design.md and pick the runner approach
- [x] 3.2 Write `TaxilaneLocator`; verify with tests for the environment variable, `PATH` and fallback order
- [x] 3.3 Write `TaxilaneParser` with invented fixtures under `fixtures/feed/` covering nulls, unknown states, `statusProblem`, missing folders, builds and non-JSON output; verify every scenario of the `taxilane-feed` parsing and failure requirements has a passing test
- [x] 3.4 Write the runner (working directory through `/bin/sh` positional arguments, 20 s timeout) and `run_round` with a fake runner; verify tests for one failing project, `taxilane` missing and a timed-out command
- [x] 3.5 Write `FeedPoller` (one thread, no overlapping rounds, 10 s pause, clean stop); verify a test with a fake runner counts rounds and checks they never overlap
- [x] 3.6 Add "`status` has no path option" under "Gaps found in Taxilane" in AGENTS.md; verify the entry says the workaround

## 4. Scene (feature/poc)

- [x] 4.1 Write `StandMapper` and `AirfieldView`; verify a test per scenario of the `airfield-scene` requirements on states, open panels, holding order, take-off and feed problems
- [x] 4.2 Write the layout and integer scale; verify tests for scale choice at three window sizes and for hangar order
- [x] 4.3 Draw the scene from the view with placeholder rectangles, then with the art once merged; verify in a demo capture
- [x] 4.4 Write the demo feed and `fixtures/demo/timeline.json` covering every state of the `demo-mode` spec; verify a test that walks the timeline through the mapper and finds every state within 60 seconds
- [x] 4.5 Add `--demo`, `--capture` and `--capture-after`; verify a capture is written and that `--capture` without `--demo` exits with 2
- [x] 4.6 Vertical slice: one stand, one plane, one mechanic in its three states, in demo mode; show the owner the captures and wait for their go-ahead before 4.7
- [x] 4.7 Wire the live feed into the scene and merge the art and feed branches into `feature/poc`; verify the tests still pass after each merge
- [x] 4.9 Sort worktrees into active, parked and stored and projects into busy and quiet in the mapper; verify a test per scenario of the new `airfield-scene` requirements, including 30 projects and 80 worktrees
- [x] 4.10 Lay out the shed rows and parking rows and draw parked planes, tails and toolboxes; verify layout tests and that 30 projects and 80 worktrees fit a 1280×720 window at scale 1 or more
- [x] 4.11 Draw `shed`, `tail` and `toolbox` in the art generator (art session) and merge them; verify the art test covers them
- [x] 4.12 Extend the demo fixtures with parked, stored and quiet projects; verify the demo timeline test finds them within 60 seconds
- [x] 4.13 Update AGENTS.md: the mapping row for uncommitted changes, the first PoC criterion, and the multirepo gap under "Gaps found in Taxilane"; verify it matches the `airfield-scene` spec
- [x] 4.8 Document how to run the app, in demo mode and live, in the README; run the commands as written

## 6. Isometric view

- [x] 6.1 Project the layout to isometric and draw in ground-depth order, with placeholder diamonds and boxes for missing sprites; verify tests for the projection and the draw order, and a demo capture
- [x] 6.2 Render every sprite of the isometric table into `art/iso/` from the art pipeline (art session); verify the art test checks sizes and frames against the table
- [x] 6.3 Taxi, holding line and take-off along the isometric runway, with the plane mirrored to face where it moves and a shadow under the take-off; verify in demo captures
- [x] 6.4 Names written on the hangar signs, shed boards and wings from the art's font and plates, full names on hover; verify they stay readable at half-step scales in a demo capture
- [x] 6.5 Draw the pixel font and leave blank plates for names on the planes' wings, the hangars and the shed (art session); verify a test that every plate is clear and contrasts with its ink, and look at the sample scene with names written on it
- [x] 6.6 Project the names on their surface, enlarge the tower, pave under every building and paint the runway, the taxiway and the lines to hangars and stands; verify tests for the surface transform, the paved ground and the lines, and captures of the demo and of 30 invented projects

## 7. Click to open a worktree

- [x] 7.1 Record hit rectangles while drawing, open the clicked worktree with `taxilane open` off the main thread in live mode only, and show a failure briefly; update AGENTS.md's read-only decision and scope; verify tests for hit picking and the opener, and one live click

## 8. Mac app

- [x] 8.1 Add a macOS export preset and `scripts/package_mac.sh`, which builds `Little Airfield.app` and, given a Developer ID identity and a notary profile in environment variables, signs, notarizes and staples it; verify the app runs the demo, opens from Finder with live data, and passes `spctl --assess`

## 5. Checks from AGENTS.md "Checking the work"

- [x] 5.1 Run `scripts/test.sh` headless and read its output as well as the exit code: no `SCRIPT ERROR` or `ERROR:` lines
- [x] 5.2 Look at a capture of demo mode with every state on screen before showing it to the owner
- [x] 5.3 Run once with live data, keeping its captures under `local/`, and check projects, worktrees, agent states and the build line against `taxilane status` in a terminal

## Workflow follow-up

- Run `code-review high` on the change, fix what holds up, archive the change, update from `main`, then open the pull request assigned to the owner.
