# Tasks

## 1. Font (with Claude Fable)

- [x] 1.1 Draw the capitals again in `tools/iso_art/lettering.py`, 7 px tall, 3 to 5 px wide, with `B`/`8`, `D`/`O`/`0`, `S`/`5` and `M`/`N`/`W` told apart, and add every printable ASCII character; check it on a contact sheet rendered by `./scripts/render_art.sh local/art-preview`, upright and leaning, at one and two screen pixels per art pixel
- [x] 1.2 Remove `narrowest` from the generator, render the art again and import the project; check that `git status` shows no sprite other than the font and those of 1.3
- [x] 1.3 Enlarge the wing, the hangar's board and the shed's plank in the models, with the shed's new frame in `iso_sprite.gd` and the icon's margin kept; check that `test_iso_art.gd` passes and that a capture of demo mode shows every name whole

## 2. Fitting names (after `redraw-only-what-changes` is merged and `main` is brought in)

- [x] 2.1 Make `Lettering.fit` cut at whole characters and at a separator in the last third of the room, and stop `Lettering.surface` from narrowing the line; unit tests for a name that fits, a cut at a separator, a hard cut and a trailing separator, passing in `./scripts/test.sh`
- [x] 2.2 Add a test that every plate's ink has a contrast ratio of at least 4.5 to 1 with its sprite at the plate's centre, and fix any ink that fails in `plates.json` through the art tools

## 3. The tag

- [x] 3.1 Draw hover text, the tower's sign and the notice in `LabelLayer` as tags in the pixel font, at an integer screen pixel size that ignores the airfield's scale, kept inside the window; unit tests for the tag's size at two airfield scales and its placement near each edge
- [x] 3.2 Update the README's line on resting the pointer if what it says changes

## 4. Checks from AGENTS.md

- [x] 4.1 `./scripts/test.sh` passes, and its output shows no script errors
- [x] 4.2 Look at a capture of demo mode at the default size and at a small window, with a hovered tag, and check that every name on a plate and every tag reads
