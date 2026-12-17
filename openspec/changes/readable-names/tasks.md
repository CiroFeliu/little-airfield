# Tasks

## 1. Font (with Claude Fable)

- [ ] 1.1 Draw the capitals again in `tools/iso_art/lettering.py`, 7 px tall, 3 to 5 px wide, with `B`/`8`, `D`/`O`/`0`, `S`/`5` and `M`/`N`/`W` told apart, and add every printable ASCII character; check it on a contact sheet rendered by `./scripts/render_art.sh local/art-preview`, upright and leaning, at one and two screen pixels per art pixel
- [ ] 1.2 Set `narrowest` to 1 in the generator, render the art again and import the project; check that `git status` shows only `font.png`, `font.json` and, if an ink changed, `plates.json`

## 2. Fitting names (after `redraw-only-what-changes` is merged and `main` is brought in)

- [ ] 2.1 Make `Lettering.fit` cut at whole characters and at a separator in the last third of the room, and stop `Lettering.surface` from narrowing the line; unit tests for a name that fits, a cut at a separator, a hard cut and a trailing separator, passing in `./scripts/test.sh`
- [ ] 2.2 Add a test that every plate's ink has a contrast ratio of at least 4.5 to 1 with its sprite at the plate's centre, and fix any ink that fails in `plates.json` through the art tools

## 3. The tag

- [ ] 3.1 Draw hover text, the tower's sign and the notice in `LabelLayer` as tags in the pixel font, at an integer screen pixel size that ignores the airfield's scale, kept inside the window; unit tests for the tag's size at two airfield scales and its placement near each edge
- [ ] 3.2 Update the README's line on resting the pointer if what it says changes

## 4. Checks from AGENTS.md

- [ ] 4.1 `./scripts/test.sh` passes, and its output shows no script errors
- [ ] 4.2 Look at a capture of demo mode at the default size and at a small window, with a hovered tag, and check that every name on a plate and every tag reads
