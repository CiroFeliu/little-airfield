import numpy as np
from palette import EMPTY, INK, RAMP, SHADOW, bayer

CAT = [
    '..ii.....ii.......',
    '.iggi...iggi......',
    '.igpgiiigpgi......',
    '.igdggdggdgiiiii..',
    'iggggggggggggdgdi.',
    'igiigggiigggdgdgdi',
    'iggggpgggggggdgdgi',
    'igllllllgggggggggi',
    '.illllllgglggggddi',
    '..iiiillllgggddis.',
    '....ssiiiiiiiiss..',
]
WALKING_CAT = [
    '..i..i..........ii..',
    '.igiigi........igdi.',
    '.igggggi........igi.',
    'igiggiggi.......igi.',
    'igggggdgiiiiiiiiggi.',
    'iplggggggdggdggdgi..',
    '.illlgggggdggdgggi..',
    '..iigggggggggggggi..',
    '....iglllllllllggi..',
]
CAT_LEGS = [
    ['...igiigi....igiigi.', '..igi..igi..igi..igi', '..ii....ii..ii....ii'],
    ['....igigi....igigi..', '....igidi....igidi..', '....iiii.....iiii...'],
    ['...igiidi....idiigi.', '..idi..igi..igi..idi', '..ii....ii..ii....ii'],
    ['....igdgi....igdgi..', '.....igigi....igigi.', '.....iiii.....iiii..'],
]
CLOUD = [(.46, .50, .27, .33), (.27, .42, .19, .25), (.66, .56, .23, .29), (.40, .72, .20, .22), (.56, .28, .17, .21), (.83, .44, .13, .19), (.13, .54, .10, .15), (.70, .80, .12, .14)]
CLOUD_EDGE = .34
BEACON = [
    ['.iii.', 'iddki', 'idddi', 'idddi', '.iii.'],
    ['....w....', '....y....', '....y....', '...ywy...', 'wyywwwyyw', '...ywy...', '....y....', '....y....', '....w....'],
]


def fur_key():
    fur = RAMP['hairC']
    return {'i': INK, 'g': fur[3], 'l': fur[4], 'd': fur[1], 'p': RAMP['rose'][3], 's': SHADOW}


def paint(rows, key, size, left, top):
    ix = np.full((size[1], size[0]), EMPTY)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in key:
                ix[top + y, left + x] = key[c]
    return ix


def cat(size):
    return paint(CAT, fur_key(), size, (size[0] - len(CAT[0])) // 2, size[1] - len(CAT) - 1)


def cat_walking(size):
    frames = []
    for legs in CAT_LEGS:
        rows = WALKING_CAT + legs
        ix = paint(rows, fur_key(), size, (size[0] - len(rows[0])) // 2, size[1] - len(rows) - 1)
        shadow = ix[-2]
        shadow[4:20] = np.where(shadow[4:20] == EMPTY, SHADOW, shadow[4:20])
        frames.append(ix)
    return np.hstack(frames)


def cloud_shadow(size):
    width, height = size
    y, x = np.mgrid[0:height, 0:width]
    cover = np.zeros((height, width))
    for cx, cy, rx, ry in CLOUD:
        far = ((x / width - cx) / rx) ** 2 + ((y / height - cy) / ry) ** 2
        cover = np.maximum(cover, 1 - far)
    return np.where(cover / CLOUD_EDGE > bayer(height, width), SHADOW, EMPTY)


def beacon(size):
    cherry, lamp = RAMP['cherry'], RAMP['lamp']
    key = {'i': INK, 'd': cherry[2], 'k': cherry[4], 'y': lamp[2], 'w': lamp[3]}
    return np.hstack([paint(rows, key, size, size[0] // 2 - len(rows) // 2, size[1] // 2 - len(rows) // 2) for rows in BEACON])


SHEETS = {'cat': cat, 'cat_walking': cat_walking, 'cloud_shadow': cloud_shadow, 'beacon': beacon}
