import json
import numpy as np
from PIL import Image
from palette import EMPTY, WHITE, save

HEIGHT = 7
SPACING = 1
SEPARATORS = ' -_./'
GLYPHS = {
    'A': '.##. #..# #..# #### #..# #..# #..#',
    'B': '###. #..# #..# ###. #..# #..# ###.',
    'C': '.### #... #... #... #... #... .###',
    'D': '###. #..# #..# #..# #..# #..# ###.',
    'E': '#### #... #... ###. #... #... ####',
    'F': '#### #... #... ###. #... #... #...',
    'G': '.### #... #... #.## #..# #..# .###',
    'H': '#..# #..# #..# #### #..# #..# #..#',
    'I': '# # # # # # #',
    'J': '..## ...# ...# ...# ...# #..# .##.',
    'K': '#..# #..# #.#. ##.. #.#. #..# #..#',
    'L': '#.. #.. #.. #.. #.. #.. ###',
    'M': '#...# ##.## #.#.# #.#.# #...# #...# #...#',
    'N': '#...# ##..# ##..# #.#.# #..## #..## #...#',
    'O': '.##. #..# #..# #..# #..# #..# .##.',
    'P': '###. #..# #..# ###. #... #... #...',
    'Q': '.##.. #..#. #..#. #..#. #..#. #.##. .####',
    'R': '###. #..# #..# ###. #.#. #..# #..#',
    'S': '.### #... #... .##. ...# ...# ###.',
    'T': '### .#. .#. .#. .#. .#. .#.',
    'U': '#..# #..# #..# #..# #..# #..# .##.',
    'V': '#...# #...# #...# #...# .#.#. .#.#. ..#..',
    'W': '#...# #...# #...# #.#.# #.#.# ##.## #...#',
    'X': '#...# #...# .#.#. ..#.. .#.#. #...# #...#',
    'Y': '#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..',
    'Z': '#### ...# ..#. ..#. .#.. #... ####',
    '0': '.###. #...# #..## #.#.# ##..# #...# .###.',
    '1': '.#. ##. .#. .#. .#. .#. ###',
    '2': '#### ...# ...# #### #... #... ####',
    '3': '###. ...# ...# .##. ...# ...# ###.',
    '4': '#..# #..# #..# #### ...# ...# ...#',
    '5': '#### #... #... ###. ...# ...# ###.',
    '6': '.##. #... #... ###. #..# #..# .##.',
    '7': '#### ...# ...# ..#. ..#. ..#. ..#.',
    '8': '.##. #..# #..# .##. #..# #..# .##.',
    '9': '.##. #..# #..# .### ...# ...# .##.',
    ' ': '.. .. .. .. .. .. ..',
    '!': '# # # # # . #',
    '"': '#.# #.# ... ... ... ... ...',
    '#': '.#.#. .#.#. ##### .#.#. ##### .#.#. .#.#.',
    '$': '..#.. .#### #.#.. .###. ..#.# ####. ..#..',
    '%': '##..# ##..# ...#. ..#.. .#... #..## #..##',
    '&': '.##.. #..#. #.#.. .#... #.#.# #..#. .##.#',
    "'": '# # . . . . .',
    '(': '.# #. #. #. #. #. .#',
    ')': '#. .# .# .# .# .# #.',
    '*': '... #.# .#. #.# ... ... ...',
    '+': '... ... .#. ### .#. ... ...',
    ',': '.. .. .. .. .. .# #.',
    '-': '.. .. .. ## .. .. ..',
    '.': '. . . . . . #',
    '/': '..# ..# .#. .#. .#. #.. #..',
    ':': '. . # . # . .',
    ';': '.. .. .# .. .# .# #.',
    '<': '... ..# .#. #.. .#. ..# ...',
    '=': '... ... ### ... ### ... ...',
    '>': '... #.. .#. ..# .#. #.. ...',
    '?': '.##. #..# ...# ..#. .#.. .... .#..',
    '@': '.###. #...# #.### #.#.# #.### #.... .####',
    '[': '## #. #. #. #. #. ##',
    '\\': '#.. #.. .#. .#. .#. ..# ..#',
    ']': '## .# .# .# .# .# ##',
    '^': '.#. #.# ... ... ... ... ...',
    '_': '.... .... .... .... .... .... ####',
    '`': '#. .# .. .. .. .. ..',
    '{': '.## .#. .#. #.. .#. .#. .##',
    '|': '.#. .#. .#. .#. .#. .#. .#.',
    '}': '##. .#. .#. ..# .#. .#. ##.',
    '~': '..... ..... .#..# #.##. ..... ..... .....',
    '…': '..... ..... ..... ..... ..... ..... #.#.#',
}


def matrix(glyph):
    return np.array([[cell == '#' for cell in row] for row in GLYPHS[glyph].split()])


def font():
    strip = np.full((HEIGHT, sum(matrix(g).shape[1] + SPACING for g in GLYPHS)), EMPTY)
    table, x = {}, 0
    for glyph in GLYPHS:
        cells = matrix(glyph)
        width = cells.shape[1]
        strip[:, x:x + width][cells] = WHITE
        table[glyph] = {'x': x, 'width': width}
        x += width + SPACING
    return strip, {'height': HEIGHT, 'spacing': SPACING, 'fallback': '?', 'glyphs': table}


def measure(text):
    return sum(matrix(g).shape[1] + SPACING for g in text) - SPACING


def plate(centre, right, up, half, ink):
    centre, right, up = (np.array(p, float) for p in (centre, right, up))
    right, down = right - centre, centre - up
    right, down = right * np.sign(right[0]), down * np.sign(down[1])
    return {
        'centre': centre.round(2).tolist(),
        'right': right.round(3).tolist(),
        'down': down.round(3).tolist(),
        'length': int(half * 2),
        'ink': ink,
    }


def fit(text, length):
    if measure(text) <= length:
        return text
    kept = next(n for n in range(len(text), -1, -1) if n == 0 or measure(text[:n]) <= length)
    text, after = text[:kept], text[kept]
    if after in SEPARATORS:
        return text.rstrip(SEPARATORS)
    whole = text[:max(text.rfind(s) for s in SEPARATORS) + 1].rstrip(SEPARATORS)
    return whole if whole and measure(whole) * 3 >= length * 2 else text.rstrip(SEPARATORS)


def mirror(spot, frame_width):
    return {
        **spot,
        'centre': [frame_width - spot['centre'][0], spot['centre'][1]],
        'right': [spot['right'][0], -spot['right'][1]],
        'down': [-spot['down'][0], spot['down'][1]],
    }


def paint(image, text, spot, scale):
    text = fit(text, spot['length'])
    width = measure(text)
    cells = np.zeros((HEIGHT, width), bool)
    cursor = 0
    for glyph in text:
        shape = matrix(glyph)
        cells[:, cursor:cursor + shape.shape[1]] = shape
        cursor += shape.shape[1] + SPACING
    inverse = np.linalg.inv(np.column_stack([spot['right'], spot['down']]))
    y, x = np.mgrid[0:image.height, 0:image.width]
    offset = np.stack([x + .5, y + .5]) / scale - np.array(spot['centre'])[:, None, None]
    column, row = np.einsum('ij,jyx->iyx', inverse, offset)
    column, row = np.floor(column + width / 2).astype(int), np.floor(row + HEIGHT / 2).astype(int)
    inside = (column >= 0) & (column < width) & (row >= 0) & (row < HEIGHT)
    pixels = np.array(image)
    pixels[inside & cells[row.clip(0, HEIGHT - 1), column.clip(0, width - 1)]] = (*bytes.fromhex(spot['ink']), 255)
    return Image.fromarray(pixels, 'RGBA')


def write(folder, plates):
    strip, table = font()
    save(strip, folder / 'font.png')
    for name, data in (('font', table), ('plates', plates)):
        (folder / f'{name}.json').write_text(json.dumps(data, indent='\t', ensure_ascii=False) + '\n')
