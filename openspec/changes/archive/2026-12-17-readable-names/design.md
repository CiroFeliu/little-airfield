# Design

## Context

Measured on a capture of demo mode at 2560×1440 on a Retina screen, at `9a09f7b`. The window opens at 1280×720 points and the airfield fits it at a scale of 2 pixels per art pixel, so one art pixel is one point. The font in `tools/iso_art/lettering.py` has capitals 7 px tall, most 3 px wide. `Lettering.fit` lets a name narrow to 80 % before cutting it (`narrowest` in `font.json`), and `Lettering.surface` narrows the whole line to the plate's length. A wing holds 37 px, a hangar board 65 px and a shed plank 29 px. Hover text, the tower's sign and the notice are drawn by `LabelLayer` with `ThemeDB.fallback_font` and an outline.

`redraw-only-what-changes` is still in progress in its own worktree: it draws each named thing in its own node, still through `Lettering.write`, and makes `LabelLayer` skip redrawing when nothing changed. This change is written on top of it.

A first version of this change kept the plates as they were. Rendered on the real sprites, the clearer font cut too much: `KITE-SH`, `WINDMIL`, `RAIN-GAUG`. The owner saw a prototype with larger plates next to it and chose that.

## Goals / Non-Goals

**Goals:**

- Each name on a plate reads at one point per art pixel, at arm's length, without hovering.
- What doesn't fit is one hover away, in a tag that reads whatever the airfield's scale.

**Non-Goals:**

- Changing footprints, the layout or the scale the airfield picks.

## Decisions

### A new font, drawn for telling letters apart

Fable draws the capitals again in `lettering.py`, still 7 px tall so they fit the wing's chord, with widths from 3 to 5 px wherever a letter needs it: `B` with a notch that `8` lacks, `D` with a rounded corner `O` lacks, `0` with a dot, `S` and `5` with different tops, `M`, `N` and `W` wide enough to show their diagonals. It adds every printable ASCII character, so an error's punctuation never turns into `?`. A contact sheet of every character, upright and leaning as on a wing, is rendered by `render_art.sh` into `local/` to judge them.

Alternatives considered: a font from a licensed pack, which would look foreign to the rest of the art and add a credit; lower case, which reads better in long text but needs descenders the plates don't have room for.

`I`, `T`, `L` and the dash stay narrow, since they can't be mistaken for others and save the room the rest need.

### Larger plates on the same footprints

| Plate | Room in font pixels | Letters |
|---|---|---|
| Wing | 37 to 46 | 12 % taller |
| Hangar's board | 65 to 63 | 25 % larger |
| Shed's plank | 29 to 41 | 7 % larger |

The wing is 10 % longer, the board spans almost the whole front and the plank sticks out on both sides, as a shop's sign does. The shed's frame goes from 64 to 80 px wide to hold it, and the plane's from 72 to 76 px tall, with the four rows below the anchor, for the longer wing's shadow. The plane in the app's icon is scaled down so its longer wing keeps its margin.

Alternative considered: two lines per plate, which needs taller boards that would cover the doors and breaks names without a separator.

### Cut, never squeeze

`narrowest` goes away, and the line is never scaled to its plate. Squeezing a 3 px letter to 2.4 px drops a column when it's drawn, which is what makes several letters alike. A name that doesn't fit is cut at a whole character; if a separator falls in the last third of the room, the cut goes there, so `OLD-RECIPES-INDEX` becomes `OLD-RECIPES` rather than `OLD-RECIPES-I`. Shorter names on wings are the cost, and the tag carries the rest.

Alternative considered: abbreviating words (dropping vowels), which saves room but produces names nobody typed.

### A luggage tag drawn on screen

`LabelLayer` draws each text as a tag: a cream card from `Palette`, a one-pixel dark edge, the pixel font in dark ink, with the pixel size an integer number of screen pixels, twice the art pixel at the default scale (`2 × DisplayServer.screen_get_scale()` screen pixels). It doesn't follow the airfield's `scale`, so zoom or a small window doesn't shrink it. It is placed above the hovered thing and moved inside the window when it would leave it. The tower's sign, in red ink above its roof, and the notice, at the bottom left, use the same tag. Long lines wrap inside the window, three rows at most, and then end in an ellipsis. Accented letters are written without their accent and typographic marks as their ASCII ones; other scripts still come out as `?`. Hovering counts only where the sprite is opaque in any of its frames, so a moving paddle doesn't make the tag blink and the empty corner of one frame doesn't hide the tag of the thing behind it.

Alternatives considered: keeping the default font with an outline, which reads but looks out of place; drawing the tag in the airfield's own pixels, which would shrink with the scale.

### Ink contrast is checked, not assumed

A test computes the contrast ratio of each plate's `ink` against the colour of its surface in the sprite, read at every pixel a name can cover. The three inks pass: dark navy on a cream wing, cream on a dark teal board and near-black on a cream plank. The test keeps a future change of the art from breaking it.

## Risks / Trade-offs

- [Names longer than the plate are cut sooner than when they were squeezed] → Cutting at separators keeps whole words, and the tag shows the whole branch.
- [Longer wings and planks cover more of their neighbours] → Checked in captures of demo mode.
- [The font is art and needs Fable] → The font and the scene code are separate tasks; the scene code only needs `font.json` to keep its format.
- [Conflict with `redraw-only-what-changes` in `label_layer.gd`] → The scene code starts after it is merged, on top of it.
- [Conflict with the zoom change] → The tag ignores the airfield's scale by design; the zoom session can leave it alone.
