import numpy as np
from palette import EMPTY, INK, RAMP, SHADOW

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


def cat(size):
    fur = RAMP['hairC']
    key = {'i': INK, 'g': fur[3], 'l': fur[4], 'd': fur[1], 'p': RAMP['rose'][3], 's': SHADOW}
    ix = np.full((size[1], size[0]), EMPTY)
    top, left = size[1] - len(CAT) - 1, (size[0] - len(CAT[0])) // 2
    for y, row in enumerate(CAT):
        for x, c in enumerate(row):
            if c in key:
                ix[top + y, left + x] = key[c]
    return ix
