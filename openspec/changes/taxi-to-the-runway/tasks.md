# Tasks

## 1. Art, in a Fable session (can start before `redraw-only-what-changes` merges)

- [ ] 1.1 Draw the mechanic's two-frame walk, the cat's two-frame walk, a cloud shadow and the beacon's two frames in `tools/iso_art/`, render them into `art/iso/` and add them to `IsoSprite.TABLE`; verify `tests/unit/test_iso_art.gd` and a preview sheet looked at by eye

## 2. Start from the retained scene

- [ ] 2.1 Once the pull request of `feature/mvp-redraw` is merged (`gh pr list --state merged`), merge `main` into this branch and re-import the project; verify `scripts/test.sh` passes
- [ ] 2.2 Run the benchmark from `redraw-only-what-changes` on this branch before any scene change; verify its figures are recorded in design.md as the baseline

## 3. Taxi routes

- [ ] 3.1 Add `TaxiRoutes` built from the layout, sharing its points with `GroundMarkings.lead_lines`; verify unit tests that every route between stand, parking spot, hangar door, holding place and runway slot stays on paved ground and joins the painted lines
- [ ] 3.2 Move planes along their route with the taxi pace, the set time and re-routing from where they are; verify unit tests for heading per segment, arrival within the set time and a target change mid-way
- [ ] 3.3 Decide what taxis and what is placed (first reading, hangar moved, worktree changed) and hide a plane that reaches its hangar's door; verify unit tests for each case of the `airfield-scene` delta

## 4. Take-off

- [ ] 4.1 Split the take-off into a taxi to the start of the runway and the roll; verify a unit test that the roll starts only when the taxi ends, and a demo capture mid-taxi

## 5. Mechanics walking

- [ ] 5.1 Walk mechanics that appear or go between the hangar's door and their place, taking their look on arrival; verify unit tests and a demo capture of a mechanic walking

## 6. Ambience

- [ ] 6.1 Add `AirfieldAmbience` with the cloud shadow, the cat, the beacon and the windsock's pace, seeded so demo runs repeat; verify unit tests that two runs give the same positions at the same second and that clicks go through the cat
- [ ] 6.2 Run the benchmark with and without ambience; verify the difference stays under half a point of one core and record it in design.md

## 7. Demo and documentation

- [ ] 7.1 Extend the demo timeline with invented rounds that show a plane leaving its hangar, going to the holding line and the runway, coming back, going into its hangar and taking off after a taxi; verify `tests/unit/scene/test_demo_timeline.gd` and a demo run watched end to end
- [ ] 7.2 Update the README's "Leave it running" with what the drawing costs now; verify the figures match 6.2

## 8. Checks from AGENTS.md "Checking the work"

- [ ] 8.1 Run `scripts/test.sh` headless and read its output as well as the exit code
- [ ] 8.2 Look at demo captures of taxiing, walking and ambience before showing them to the owner

## Workflow follow-up

- Run `code-review high`, archive the change, bring the branch up to date with `main` and open the pull request assigned to the owner.
