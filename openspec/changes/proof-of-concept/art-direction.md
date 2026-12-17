# Art direction

How the isometric sprites in `art/iso/` look and why. The contract (file names, frame sizes, anchors) is in `design.md`, "Art". The flat sprites in `art/` and their rules are at the end, until the scene stops using them.

## The look

A small grass airfield at sunset, seen like a toy set on a table: rounded shapes, big heads, warm light, dense with small things that make it feel lived in. 16-bit pixel art in an isometric view, with a limited palette, ordered dither, ink outlines and light that moves along colour ramps instead of blending.

The owner chose it after rejecting two earlier tries (sprites drawn with rectangles, and voxels): both were coarse because of the method, not because of the view.

## How a sprite is made

1. **Model.** Each thing is a small 3D model written in Python with Blender's modelling tools (`tools/iso_art/`): lofted fuselage and wings, rounded limbs with elbows, remeshed hair. Every surface names a colour ramp, not a colour.
2. **Trace.** `render.py` casts 16 rays per pixel and keeps the ramp that covers most of it, so edges stay hard. Light picks the step of the ramp; a 4×4 Bayer matrix dithers between steps.
3. **Outline.** Ink around the silhouette; the darkest step of the ramp where a part stands in front of another.
4. **By hand.** Eyes are placed pixel by pixel on the traced heads, and the cat and the tiles are drawn as pixels. At this size a traced face is mush.
5. **Palette.** The whole set is reduced together to 64 colours at most.

## Rules

- **Light** comes from the upper left, low and warm. Shadows on the ground fall straight down, so sprites can be mirrored.
- **Ramps** (`palette.py`) shift in hue: shadows go to plum, highlights to cream. No pure greys and no black; the ink is `15111f`.
- **Orange is reserved** for the paddles (`e2520f`, `ff7a12`, `ffa32e`). No other sprite uses those colours.
- **Planes** are cream over teal with a cherry line: the lightest thing on the field.
- **Stored planes** show only their tail, lit at the door against a dark fuselage: the fin is mostly light teal and a bit taller, the plane a bit smaller, without dither. At this size the real livery is a shapeless lump.
- **People set the scale** of buildings: a door is taller than a mechanic, and the tower is the tallest thing on the field.
- **Frames** move by a few pixels, except the paddles, which swing wide.
- **No text** baked into the sprites. Names are written by the scene on blank plates, with the font of "Lettering".

## Lettering

Names belong to the things they name: painted on the wing, on the board over the hangar doors, on the plank of a shed.

- **The font** is drawn pixel by pixel in `lettering.py`: capitals 7 px tall, most of them 3 px wide, `N` 4, `M` and `W` 5, with square tops so `A`, `P` and `R` still read when they lean. Capitals only, because lower case needs descenders and the plates have no room for them.
- **Letters follow their surface**: they lean with a sign and lie flat on a wing, as if painted there. They are drawn at the screen's resolution, the only thing finer than the art's pixels.
- **Inks**: cream on the hangar's dark teal board, ink on the shed's plank, the darkest teal of the livery on the wing.

## The three mechanics

Each one is a person, not a recoloured uniform, so they differ in silhouette, pose, motion and colour at once:

| Look | Who | Pose and motion |
|---|---|---|
| Working | Beard, mustard beanie, teal dungarees | Standing, turned to the plane, a wrench turning fast |
| Waiting for you | Curly hair, ear defenders, hi-vis vest | Facing you, both orange paddles overhead, swinging wide |
| Resting | White moustache, blue cap, olive dungarees | Sitting on a crate with a cup, almost still |

## References

Studied for proportions, gestures and how things read at a distance. Nothing is traced or copied from them.

| Reference | What we take | What we leave |
|---|---|---|
| [Pixel Agents](https://pixel-agents.com) | The idea of a cosy pixel scene you leave open, where one look tells who is working, done or waiting for you. | Everything else: its office, desks, characters, speech bubbles, layout and art. Our world is an airfield and our "waiting" signal is a gesture, not a bubble. |
| [Slynyrd, Pixelblog 22: top-down character sprites](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites) | Characters one tile wide and two tall (16×32 on 16 px tiles); the head takes a third to half of the sprite; block the figure in flat colour first, details last; the top half may overlap what is behind. | Its characters and walk cycles (our mechanics don't walk in the PoC). |
| [Slynyrd, Pixelblog 47: tiny pixels](https://www.slynyrd.com/blog/2023/11/26/pixelblog-47-tiny-pixels) | At tiny sizes expression comes from animation: one pixel of movement per frame is enough, and dropping detail is what makes it read. | Its 8×8 scale and its sci-fi subjects. |
| [Sweetie 16 on Lospec](https://lospec.com/palette-list/sweetie-16), by [GrafxKid](https://grafxkid.tumblr.com/palettes) | The palette of the flat sprites, unchanged. Its warm greens, soft blues and one strong orange suit a sunny airfield. | Nothing else from the author. |
| [Aircraft marshalling (Wikipedia)](https://en.wikipedia.org/wiki/Aircraft_marshalling), [UK CAA, SERA marshalling signals](https://regulatorylibrary.caa.co.uk/923-2012/Content/Regs/03830_4._MARSHALLING_SIGNALS.htm) | The marshaller stands facing the pilot, signals with both hands, and in daylight holds high-visibility paddles; the hi-vis vest. Both arms up with the paddles meeting above the head is the strongest silhouette a figure can make. | The exact meaning of each signal: ours means only "I need you". |
| [Cessna 172 fact sheet (AOPA)](https://www.aopa.org/go-fly/aircraft-and-ownership/aircraft-fact-sheets/cessna-172) | Proportions of a high-wing trainer seen from above: span about 11 m, length about 8.2 m, so the wing is the widest thing and runs across the fuselage just behind the cowling; the wing hides the cabin from above. | Livery, logos, registration marks. Our plane is a generic high-wing single, not a model of any type. |
| [FAA AIM 2-3, airport marking aids](https://www.faa.gov/air_traffic/publications/atpubs/aim_html/chap2_section_3.html) | Runway markings are white, taxiway and holding markings yellow. | Precision markings, numbers and signs: a small visual strip has none of them. |
| [Lemo-opuscar, 16-bit Pixel RPG](https://lemomo-ai.github.io/lemo-opuscar/styles/pixel-rpg/) | The grammar of the style: indexed colours, ordered dither, light as steps of a ramp, ink outlines, hand-placed heads. | Its code, palette, characters, scenes and prompts (CC BY-NC 4.0): none of them is in this repository. |


## The flat sprites

These rules are for `tools/draw_sprites.gd` and go away with the sprites in `art/`.

### Proportions

- **Tiles**: 16×16. Grass is two greens with a few darker blades, so a field of it doesn't look like a flat fill or a checkerboard. The apron is grey concrete; the runway is darker asphalt with a white dashed centreline and white edges; the taxiway line and stand markings are yellow.
- **Mechanics**: 16×32 frames, but the figure is short: about 20 px tall standing, with a 7 px head (a third of the figure), feet on the bottom row. The extra height leaves room above the head for raised paddles. Blue overalls, a light-grey cap, dark outline. Arms 1–2 px wide.
- **Plane**: 48×32 frames, three tiles by two. Facing south (nose down the screen), the wing spans almost the full 48 px and sits in the upper third, the fuselage runs down the middle about 8 px wide, the tailplane is about 20 px wide near the top. White body with a blue stripe and a red nose, so it stands out on grey and green. Facing east, the same shape rotated: the wing becomes a band about 30 px tall across the middle.
- **Buildings**: the hangar (96×64) is a wide pale-blue shed with a darker roof and doors that fill most of its front; open, the inside is near-black so a plane in the doorway reads against it. The tower (32×64) is a narrow column with a glass cab on top.
- **Cone**: a 16×16 warning cone. It is red and white, not orange, so the orange stays with the paddles.

### Reading at a glance

The three mechanic looks must be told apart at scale 1, from across the room, without reading text. Each differs in three ways at once:

| Look | Pose | Motion | Colour |
|---|---|---|---|
| Working | Back to the viewer, facing the plane, one arm out holding a wrench | Fast: the wrench turns through four frames | Nothing unusual |
| Waiting for you | Facing the viewer, both arms up above the head | Wide: the paddles swing from a V to crossed and back | Two orange paddles, the only orange on the field |
| Resting | Sitting on a crate, a cup in hand, smaller silhouette | Almost still: one pixel of breathing | A red-brown crate under the figure |

The orange of the paddles is reserved: no other sprite uses `ef7d57`. Its silhouette is also unique: nothing else on the field sticks out above a head.

### Rules for the generator

- Only the 16 colours of Sweetie 16 plus transparency. Every sprite has a dark outline (`1a1c2c` or `333c57`) where it meets the ground, so it reads on grass and on concrete.
- Light comes from the top left: tops and left edges a step lighter, a soft shadow (`333c57` or the darker green) to the lower right.
- Frames move by one or two pixels; nothing jumps.
- No text in the sprites.
