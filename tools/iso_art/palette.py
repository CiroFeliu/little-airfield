import numpy as np
from PIL import Image

RAMPS = {
    'cream': '54405f 8a6a80 bf9290 e8bf9f fbe0b6 fff6da',
    'creamD': '3a2c4c 6f5470 a87d86 d0a08c e8bf9f fbe0b6',
    'teal': '17283a 1d4352 2b666f 468d8a 7dbca8 c3e3c0',
    'mint': '468d8a 7dbca8 7dbca8 c3e3c0',
    'cherry': '3b1a33 6b1f3b a83045 d9525250 f08a6c'.replace('5250', '52'),
    'mustard': '5a3438 93592f c98d35 eebd4c ffe38a',
    'wood': '3a2433 653a3b 96583f c48653 e8b878 fbdc9f',
    'glass': '131c30 1b3247 2c5a6b 5b9a9f b9e2cf fff6da',
    'steel': '2a2840 4c4a64 7b7a90 acaab4 dcd6d0 fff6da',
    'dark': '15111f 231d33 352d49 4c4264 6b6080',
    'green': '1e2c34 2d4a3f 4a6b45 76904d aeb95f dfdc86',
    'olive': '27283a 434a45 66704f 8f9862 bdc07c e4dc9c',
    'denim': '1c1d38 2a3358 3f5280 5f7ba5 8fabc2 c9d8d6',
    'rose': '3e1f3f 702f55 a94868 d9707a f4a090 fcc9a4',
    'curls': '1b1426 2d1f36 44304a 63475c 8a6a76',
    'beanie': '5a3438 93592f c98d35 eebd4c ffe38a',
    'lime': '3c4a3a 72823c aebb44 dfe25e f8f7a0',
    'skinA': '6b3344 a85a55 d98c70 f2b68e fcd9ae ffedc8',
    'skinB': '3c1f33 5f3038 874a44 ad6b54 cf8f6c e8b48a',
    'hairA': '2c1a2c 3d2230 5a3036 7a4539 9a5f46',
    'hairB': '1b1426 2d1f36 44304a 63475c 8a6a76',
    'hairC': '5d5370 8c8296 b8adb3 dcd2c8 f7eeda',
    'orange': 'a8321f e2520f ff7a12 ffa32e ffd45e',
    'sand': '6a4d5f 8d6a6e b48c80 d0aa90 e4c4a0 f3dcb4',
    'sandD': '2a2038 3c2c48 5a4158 7d5b64 a67c70',
    'white': 'bf9290 fbe0b6 fff6da fff6da',
    'grass': '2b3a3f 40574a 5f7549 86934f b3b25c dccf78',
    'roof': '3e1f3f 5f2a4c 853a59 a94868 c96070 e58a80',
    'asphalt': '241f38 35304c 4a4562 625c78 807891',
    'lamp': 'c98d35 eebd4c ffe38a fff6da',
    'window': '5a3438 c98d35 ffe38a fff6da',
    'board': '1d4352',
    'plank': 'fbe0b6',
}
EMPTY = 65535
SHADOW = 65534
MASK = 'mask'
SHADOW_RGBA = (42, 32, 64, 110)
INDEX = {}
COLOURS = []


def index(code):
    if code not in INDEX:
        INDEX[code] = len(COLOURS)
        COLOURS.append([int(code[i:i + 2], 16) for i in (0, 2, 4)])
    return INDEX[code]


RAMP = {name: [index(code) for code in codes.split()] for name, codes in RAMPS.items()}
INK = index('15111f')
WHITE = index('fff6da')
CLOSENESS = np.array([.55, .75, .45])
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32


def bayer(height, width):
    y, x = np.mgrid[0:height, 0:width]
    return BAYER[y % 4, x % 4]


def reduce(ix, n, keep=()):
    c, k = np.unique(ix[ix < SHADOW], return_counts=True)
    P = np.array(COLOURS, float)
    live = dict(zip(c.tolist(), k.tolist()))
    to = {i: i for i in live}
    keep = set(keep)
    while len(live) > n:
        ks = list(live)
        A = P[ks] * CLOSENESS
        d = ((A[:, None] - A[None]) ** 2).sum(2)
        d += np.eye(len(ks)) * 1e9
        for i, q in enumerate(ks):
            if q in keep:
                d[i] = d[:, i] = 1e9
        s = np.array([live[q] for q in ks], float)
        d *= np.sqrt(np.minimum(s[:, None], s[None]) + 30)
        i, j = np.unravel_index(d.argmin(), d.shape)
        a, b = (ks[i], ks[j]) if s[i] >= s[j] else (ks[j], ks[i])
        live[a] += live.pop(b)
        for q in to:
            if to[q] == b:
                to[q] = a
    return to


def follow(ix, merged):
    kept = sorted(set(merged.values()))
    P = np.array(COLOURS, float) * CLOSENESS
    for q in np.unique(ix[ix < SHADOW]).tolist():
        if q not in merged:
            merged[q] = kept[int(((P[kept] - P[q]) ** 2).sum(1).argmin())]


def picture_of(ix):
    out = np.zeros((*ix.shape, 4), np.uint8)
    solid = ix < SHADOW
    out[solid, :3] = np.array(COLOURS, np.uint8)[ix[solid]]
    out[solid, 3] = 255
    out[ix == SHADOW] = SHADOW_RGBA
    return Image.fromarray(out, 'RGBA')


def save(ix, path):
    picture_of(ix).save(path)
