# Credits

## Isometric art

Every image under `art/iso/`, and the app's icon `art/icon.png`, is made for Little Airfield by the scripts in `tools/iso_art/`, from models and pixel matrices written in those scripts, and is covered by the repository's [Apache-2.0](LICENSE) licence. No asset pack, downloaded model, traced image or image generator is used. Its palette is also made for this project.

- Planes: `plane_sw`, `plane_sw_open`, `plane_ne`, `plane_sw_shadow`, `plane_ne_shadow`, `tail`
- Mechanics: `mechanic_working`, `mechanic_waiting`, `mechanic_resting`, and their walks `mechanic_working_walk_sw`, `mechanic_working_walk_ne`, `mechanic_waiting_walk_sw`, `mechanic_waiting_walk_ne`, `mechanic_resting_walk_sw`, `mechanic_resting_walk_ne`
- Buildings: `hangar_open`, `hangar_closed`, `shed`, `tower`
- Ground: `tiles`
- Lettering: `font`, a pixel font drawn letter by letter in `tools/iso_art/lettering.py`
- Things around: `cone`, `toolbox`, `tree`, `bush`, `drums`, `corner`, `cat`, `cat_walking`, `pump`, `windsock`, `beacon`, `cloud_shadow`
- App icon: `art/icon.png`, the plane's model on the same ground tiles

The scripts use [Blender](https://www.blender.org)'s Python module (GPL-3.0-or-later) as a tool. It isn't included in the repository or the app, and its licence doesn't cover the images made with it.

To draw them again you need [uv](https://docs.astral.sh/uv/). The folder is optional; it gets a sheet with every sprite and a sample scene at scales 1 to 3:

```sh
./scripts/render_art.sh local/iso
```

## Flat art

Every image directly under `art/`, except `icon.png`, is drawn for Little Airfield by `tools/draw_sprites.gd`, from pixel matrices written in that script, and is covered by the repository's [Apache-2.0](LICENSE) licence. No asset pack, traced image or third-party sprite is used. The references studied for proportions and gestures are listed in `openspec/changes/archive/2026-12-17-proof-of-concept/art-direction.md`; nothing was copied from them.

- `art/mechanic_working.png`, `art/mechanic_waiting.png`, `art/mechanic_resting.png`
- `art/plane_south.png`, `art/plane_south_open.png`, `art/plane_east.png`, `art/plane_shadow_east.png`
- `art/hangar_open.png`, `art/hangar_closed.png`, `art/tower.png`, `art/cone.png`
- `art/shed.png`, `art/tail.png`, `art/toolbox.png`
- `art/tiles.png`

To draw them again, and to look at them in a window at scale 1 or 3:

```sh
godot --headless --path . -s tools/draw_sprites.gd
godot --path . -s tools/preview_sprites.gd -- 3 "$PWD/local/preview.png"
```

## Palette

The sprites use only the 16 colours of [Sweetie 16](https://lospec.com/palette-list/sweetie-16), a palette by [GrafxKid](https://grafxkid.tumblr.com/palettes), shared on Lospec and used, among others, as the default palette of TIC-80.
