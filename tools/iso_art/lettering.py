import json
import numpy as np
from palette import EMPTY, WHITE, save

HEIGHT = 5
SPACING = 1
GLYPHS = {
    'A': '.#. #.# ### #.# #.#',
    'B': '##. #.# ##. #.# ##.',
    'C': '.## #.. #.. #.. .##',
    'D': '##. #.# #.# #.# ##.',
    'E': '### #.. ##. #.. ###',
    'F': '### #.. ##. #.. #..',
    'G': '.### #... #.## #..# .###',
    'H': '#.# #.# ### #.# #.#',
    'I': '# # # # #',
    'J': '..# ..# ..# #.# .#.',
    'K': '#.# #.# ##. #.# #.#',
    'L': '#.. #.. #.. #.. ###',
    'M': '#...# ##.## #.#.# #...# #...#',
    'N': '##. #.# #.# #.# #.#',
    'O': '.#. #.# #.# #.# .#.',
    'P': '##. #.# ##. #.. #..',
    'Q': '.##. #..# #..# #.#. .#.#',
    'R': '##. #.# ##. #.# #.#',
    'S': '.## #.. .#. ..# ##.',
    'T': '### .#. .#. .#. .#.',
    'U': '#.# #.# #.# #.# ###',
    'V': '#.# #.# #.# #.# .#.',
    'W': '#...# #...# #.#.# ##.## #...#',
    'X': '#.# #.# .#. #.# #.#',
    'Y': '#.# #.# .#. .#. .#.',
    'Z': '### ..# .#. #.. ###',
    '0': '### #.# #.# #.# ###',
    '1': '.# ## .# .# .#',
    '2': '##. ..# .#. #.. ###',
    '3': '##. ..# .#. ..# ##.',
    '4': '#.# #.# ### ..# ..#',
    '5': '### #.. ##. ..# ##.',
    '6': '.## #.. ### #.# ###',
    '7': '### ..# .#. .#. .#.',
    '8': '### #.# ### #.# ###',
    '9': '### #.# ### ..# ##.',
    ' ': '.. .. .. .. ..',
    '-': '.. .. ## .. ..',
    '/': '..# ..# .#. #.. #..',
    '.': '. . . . #',
    '_': '... ... ... ... ###',
    ':': '. # . # .',
    ',': '.. .. .. .# #.',
    "'": '# # . . .',
    '(': '.# #. #. #. .#',
    ')': '#. .# .# .# #.',
    '+': '... .#. ### .#. ...',
    '#': '.#.#. ##### .#.#. ##### .#.#.',
    '@': '.###. #.#.# #.### #.... .####',
    '!': '# # # . #',
    '?': '##. ..# .#. ... .#.',
    '…': '..... ..... ..... ..... #.#.#',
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


def plate(start, end, ink):
    x, length = round(start[0]), int(end[0] - start[0])
    return {'x': x, 'y': round(start[1] - HEIGHT / 2), 'length': length, 'slope': 1, 'ink': ink}


def fit(text, length):
    while measure(text) > length:
        text = text[:-1].rstrip('-_./ ')
    return text


def place(text, spot):
    text = fit(text, spot['length'])
    cursor = (spot['length'] - measure(text)) // 2
    for glyph in text:
        cells = matrix(glyph)
        width = cells.shape[1]
        drop = (cursor + width // 2) // 2 * spot['slope']
        yield cells, spot['x'] + cursor, spot['y'] + drop
        cursor += width + SPACING


def mirror(spot, frame_width):
    end = spot['y'] + spot['length'] // 2 * spot['slope']
    return {**spot, 'x': frame_width - spot['x'] - spot['length'], 'y': end, 'slope': -spot['slope']}


def write(folder, plates):
    strip, table = font()
    save(strip, folder / 'font.png')
    for name, data in (('font', table), ('plates', plates)):
        (folder / f'{name}.json').write_text(json.dumps(data, indent='\t', ensure_ascii=False) + '\n')
