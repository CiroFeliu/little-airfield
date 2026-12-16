# Credits

## Art

Every image under `art/` is drawn for Little Airfield by `tools/draw_sprites.gd`, from pixel matrices written in that script, and is covered by the repository's [Apache-2.0](LICENSE) licence. No asset pack, traced image or third-party sprite is used. The references studied for proportions and gestures are listed in `openspec/changes/proof-of-concept/art-direction.md`; nothing was copied from them.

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
