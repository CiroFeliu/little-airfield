import numpy as np
from PIL import Image, ImageDraw
from palette import EMPTY, picture_of
from render import render
from shapes import bpy
from tiles import HEIGHT, NAMES, WIDTH, strip

PIXELS, ZOOM = 128, 8
SIDE = PIXELS * ZOOM
PLATE, RADIUS, SMOOTH = 824, 185, 4
PLANE_ROW = 82
NUDGE = 3, 4
CENTRE = 64, 62
RUNWAY = {-2: 'runway_edge_north', -1: 'runway', 0: 'runway_centreline', 1: 'runway', 2: 'runway_edge_south'}
MEADOW = ['grass', 'grass_variant', 'grass_flowers', 'grass_tall']


def field():
    tiles = strip()
    rng = np.random.default_rng(7)
    out = np.full((PIXELS, PIXELS), EMPTY)
    for across in range(-9, 10):
        for along in range(-9, 10):
            name = RUNWAY.get(across) or rng.choice(MEADOW, p=[.55, .22, .12, .11])
            if across == 0 and along > 0:
                name = 'runway'
            n = NAMES.index(name)
            tile = tiles[:, n * WIDTH:(n + 1) * WIDTH]
            if across in RUNWAY:
                tile = tile[:, ::-1]
            left = CENTRE[0] + (across - along) * WIDTH // 2 - WIDTH // 2
            top = CENTRE[1] + (across + along) * HEIGHT // 2 - HEIGHT // 2
            for y, x in zip(*np.nonzero(tile != EMPTY)):
                if 0 <= top + y < PIXELS and 0 <= left + x < PIXELS:
                    out[top + y, left + x] = tile[y, x]
    return out


def plate():
    side = SIDE * SMOOTH
    edge = (SIDE - PLATE) // 2 * SMOOTH
    mask = Image.new('L', (side, side))
    ImageDraw.Draw(mask).rounded_rectangle((edge, edge, side - edge - 1, side - edge - 1), RADIUS * SMOOTH, 255)
    return mask.resize((SIDE, SIDE), Image.LANCZOS)


def write(path, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    solid, shadow, _ = render((PIXELS, PIXELS), PLANE_ROW)
    picture = picture_of(field())
    for layer in (shadow, solid):
        picture.alpha_composite(picture_of(np.roll(layer, NUDGE, (0, 1))))
    picture = picture.resize((SIDE, SIDE), Image.NEAREST)
    picture.putalpha(plate())
    picture.save(path)
