# Proposal

## Why

Someone looking at the airfield for the first time said the names can't be read. At the default size one pixel of the art is one point on screen, so the names are 7 points tall, and their letters are mostly 3 pixels wide and squeezed to 80 % when a name is long: `B`, `8` and `E`, `D` and `O`, or `S` and `5` come out alike, and squeezing drops whole columns of a letter. The hover text uses the engine's default font with an outline, which reads, but looks foreign to the art. The decision of the proof of concept stands: names are painted on the things they name, never floating over them. There is no issue for it.

## What Changes

- The pixel font is drawn again so that no two letters look alike, still capitals 7 px tall, and it gains every printable ASCII character.
- The wing, the hangar's board and the shed's plank grow, so that names of about ten letters fit whole and the letters on wings and hangars are drawn larger.
- Letters are never squeezed. A name that doesn't fit its plate is cut at a whole letter, at a word break when one is close, and the whole name stays one hover away.
- The ink of each plate is checked against its surface and darkened or lightened where the contrast is low.
- Hovering a plane, mechanic, hangar or shed shows a small cream tag, like a luggage tag, with its full name and details in the same pixel font, at twice the art's size and at a fixed size on screen, so it reads whatever the airfield's scale or zoom.
- The tower's sign and the notice use the same tag instead of the default font, and the notice moves to the bottom left corner, where it can't cover the sign.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `airfield-scene`: how painted names fit their plates, and what hovering shows and how.

## Impact

- Art, drawn with Claude Fable as AGENTS.md asks: `tools/iso_art/lettering.py`, `art/iso/font.png`, `art/iso/font.json`, the plates in `art/iso/plates.json`, and the plane, hangar and shed models with their sprites. The app's icon shows the same plane, so it is rendered again too.
- `src/scene/iso_sprite.gd` (the shed's frame is wider), `src/scene/lettering.gd` (fitting and cutting), `src/scene/label_layer.gd` (the tag), `src/scene/airfield.gd` (what each tag says).
- It lands after `redraw-only-what-changes`, which turns names into retained nodes and touches `label_layer.gd`; the scene code is written on top of it.

## Out of Scope

- Zoom, which is another change of the MVP's second phase. Names have to read at the default size without it.
- Floating labels over things, or names shown all the time outside their plates.
- The footprint of planes, hangars and sheds, and the layout of the airfield.
- Lower case letters.
