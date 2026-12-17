import numpy as np
from palette import EMPTY, RAMP, WHITE, bayer

NAMES = ['grass', 'grass_variant', 'apron', 'stand', 'taxiway', 'taxiway_line', 'runway', 'runway_centreline', 'grass_flowers', 'grass_tall', 'apron_cracked', 'apron_worn', 'runway_edge_north', 'runway_edge_south', 'runway_skid']
WIDTH, HEIGHT = 32, 16
TUFT = ['h.h', 'mhm', '.d.']
TALL = ['.h..h', 'h.hm.', 'mhmmh', '.mdm.']


def ground():
    y, x = np.mgrid[0:HEIGHT, 0:WIDTH]
    a, b = x + .5 - WIDTH / 2, (y + .5) * 2
    inside = np.abs(a) / 16 + np.abs(y + .5 - 8) / 8 < 1
    return (a + b) / 2, (b - a) / 2, inside


def paint(tile, art, x, y, key, inside):
    for j, row in enumerate(art):
        for i, c in enumerate(row):
            if c in key and 0 <= y + j < HEIGHT and 0 <= x + i < WIDTH and inside[y + j, x + i]:
                tile[y + j, x + i] = key[c]


def grass(name, inside, rng):
    g = RAMP['grass']
    noise = rng.random((HEIGHT, WIDTH))
    tile = np.where(noise < .10, g[2], g[3])
    tile[noise > .95] = g[4]
    key = {'h': g[4], 'm': g[4], 'd': g[2]}
    if name == 'grass_variant':
        for x, y in ((9, 4), (18, 8), (13, 11)):
            paint(tile, TUFT, x, y, key, inside)
    if name == 'grass_flowers':
        paint(tile, TUFT, 14, 9, key, inside)
        for x, y, ramp in ((10, 6, 'white'), (19, 5, 'rose'), (17, 10, 'white')):
            paint(tile, ['.c.', 'cyc', '.c.'], x, y, {'c': WHITE if ramp == 'white' else RAMP['rose'][4], 'y': RAMP['mustard'][3]}, inside)
    if name == 'grass_tall':
        for x, y in ((8, 5), (16, 3), (19, 8), (13, 10)):
            paint(tile, TALL, x, y, {'h': g[5], 'm': g[4], 'd': g[1]}, inside)
    return tile


def slab(name, gx, gy, rng):
    s = RAMP['sand']
    noise = rng.random((HEIGHT, WIDTH))
    tile = np.where(noise < .05, s[2], s[3])
    tile[noise > .95] = s[4]
    if name == 'apron_worn':
        spot = (gx - 8) ** 2 + (gy - 8) ** 2 < 26
        tile[spot & (bayer(HEIGHT, WIDTH) < .6)] = s[2]
    tile[(gx < 2) | (gy < 2)] = s[4]
    tile[(gx < 1) | (gy < 1)] = s[2]
    if name == 'apron_cracked':
        for x, y in ((12, 5), (13, 5), (14, 6), (15, 6), (15, 7), (16, 8), (17, 8), (18, 9), (16, 9), (15, 10)):
            tile[y, x] = s[1]
        g = RAMP['grass']
        for x, y, c in ((18, 7, g[4]), (19, 8, g[3]), (20, 7, g[4]), (19, 7, g[3])):
            tile[y, x] = c
    if name == 'stand':
        worn = noise > .08
        tile[(np.abs(gx - 8) < 1.5) & worn] = RAMP['mustard'][3]
    return tile


def tarmac(name, gx, gy, rng):
    a = RAMP['asphalt']
    base = 2 if name.startswith('taxiway') else 1
    noise = rng.random((HEIGHT, WIDTH))
    tile = np.where(noise < .07, a[base - 1], a[base])
    tile[noise > .93] = a[base + 1]
    if name == 'taxiway_line':
        tile[(np.abs(gy - 8) < 1.1) & (noise > .06)] = RAMP['mustard'][3]
    if name == 'runway_centreline':
        tile[(np.abs(gy - 8) < 1.6) & (noise > .06)] = WHITE
    if name == 'runway_edge_north':
        tile[gy < 1] = a[0]
        tile[(np.abs(gy - 4) < 1.1) & (noise > .06)] = WHITE
    if name == 'runway_edge_south':
        tile[gy > 15] = a[0]
        tile[(np.abs(gy - 12) < 1.1) & (noise > .06)] = WHITE
    if name == 'runway_skid':
        for lane in (5, 11):
            tile[(np.abs(gy - lane) < 1.1) & (bayer(HEIGHT, WIDTH) < .6)] = a[0]
    return tile


def strip():
    gx, gy, inside = ground()
    tiles = []
    for number, name in enumerate(NAMES):
        rng = np.random.default_rng(100 + number)
        if name.startswith('grass'):
            tile = grass(name, inside, rng)
        elif name.startswith(('apron', 'stand')):
            tile = slab(name, gx, gy, rng)
        else:
            tile = tarmac(name, gx, gy, rng)
        tiles.append(np.where(inside, tile, EMPTY))
    return np.hstack(tiles)
