import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from layout import FOOTPRINTS
from lettering import GLYPHS, mirror, paint
from tiles import NAMES

ART = Path(__file__).resolve().parents[2] / 'art' / 'iso'
GRID = 26, 24
TILE = 16
PROJECTS = ['LITTLE-AIRFIELD', 'KITE-SHOP', 'PAPER-BOATS', 'WINDMILL']
BRANCHES = ['ART-CRAFT', 'FIX-LOGIN', 'SEARCH-2', 'RAIN-GAUGE', 'PAPER-QUEUE', 'DARK-MODE']


def sheet(name):
    return Image.open(ART / f'{name}.png')


def scene(scale, path):
    columns, rows = GRID
    size = (columns + rows) * TILE, (columns + rows) * TILE // 2 + 60
    canvas = Image.new('RGBA', size, '#40574a')
    tiles = sheet('tiles')
    rng = np.random.default_rng(2)

    def screen(x, y):
        return int(x - y + rows * TILE), int((x + y) / 2 + 60)

    def kind(c, r):
        if r >= 20 and r <= 22:
            return 'runway_centreline' if r == 21 else 'runway'
        if r in (17, 18):
            return 'taxiway_line' if r == 17 else 'taxiway'
        if 3 <= c <= 21 and 7 <= r <= 15:
            if c in (8, 14) and 8 <= r:
                return 'stand'
            return rng.choice(['apron', 'apron_cracked', 'apron_worn'], p=[.84, .06, .10])
        return rng.choice(['grass', 'grass_variant', 'grass_flowers', 'grass_tall'], p=[.60, .22, .07, .11])

    for r in range(rows):
        for c in range(columns):
            n = NAMES.index(kind(c, r))
            x, y = screen(c * TILE, r * TILE)
            canvas.alpha_composite(tiles.crop((n * 32, 0, n * 32 + 32, 16)), (x - 16, y))
    canvas = canvas.resize((size[0] * scale, size[1] * scale), Image.NEAREST)
    things = [
        ('tower', 0, 3, 5, 0), ('hangar_open', 0, 8.5, 4.5, 0), ('hangar_closed', 0, 16.5, 4.5, 0), ('shed', 0, 4, 1, 0), ('shed', 0, 23.2, 3, 0),
        ('tail', 0, 8.19, 5.88, 0), ('tail', 0, 9.25, 5.88, 0),
        ('plane_sw_open', 0, 8.5, 10.5, 0), ('plane_sw', 0, 14.5, 10.5, 0), ('plane_sw_open', 0, 4.8, 13.2, 0),
        ('mechanic_working', 1, 6.9, 12.2, 0), ('mechanic_waiting', 0, 12.6, 13.2, 0), ('mechanic_resting', 0, 17.6, 12.6, 0), ('mechanic_waiting', 1, 10.4, 14.4, 0),
        ('toolbox', 0, 8.1, 13.8, 0), ('cone', 0, 20.6, 14.2, 0), ('cone', 0, 3.6, 10.2, 0),
        ('tree', 0, 1.5, 6, 0), ('tree', 0, 2.2, 9.5, 0), ('tree', 0, 1.2, 13, 0), ('tree', 0, 12.6, 1.6, 0), ('tree', 0, 20.8, .9, 0), ('tree', 0, 24.6, 7.5, 0), ('tree', 0, 24.4, 12, 0),
        ('bush', 0, 2.4, 11.4, 0), ('bush', 0, 23.4, 9.6, 1), ('bush', 0, 11, 16.1, 0), ('bush', 0, 18, 16.1, 1), ('bush', 0, 7, 19.4, 0), ('bush', 0, 15, 19.4, 1),
        ('drums', 0, 12.6, 6.4, 0), ('corner', 0, 18.9, 12.2, 0), ('cat', 0, 17.4, 14.2, 0), ('pump', 0, 4.0, 8.6, 0), ('windsock', 1, 23.6, 15.6, 0),
        ('plane_sw', 1, 11, 21.5, 1), ('plane_ne', 1, 5, 17.8, 1), ('plane_ne', 0, 20, 17.8, 0),
    ]
    plates = json.loads((ART / 'plates.json').read_text())
    written = {'plane': 0, 'building': 0}
    for pass_ in ('shadow', 'solid'):
        for name, frame, c, r, mirrored in sorted(things, key=lambda t: t[2] + t[3]):
            base = name.replace('_open', '') if name.startswith('plane') else name
            source = f'{base}_shadow' if pass_ == 'shadow' else name
            if not (ART / f'{source}.png').exists():
                continue
            (w, h), footprint = FOOTPRINTS[name]
            x, y = screen(c * TILE, r * TILE)
            image = sheet(source)
            if pass_ == 'solid':
                image = image.crop((frame * w, 0, frame * w + w, h))
            if mirrored:
                image = image.transpose(Image.FLIP_LEFT_RIGHT)
            image = image.resize((image.width * scale, image.height * scale), Image.NEAREST)
            if pass_ == 'solid' and name in plates:
                group, texts = ('plane', BRANCHES) if name.startswith('plane') else ('building', PROJECTS)
                spot = mirror(plates[name], w) if mirrored else plates[name]
                image = paint(image, texts[written[group] % len(texts)], spot, scale)
                written[group] += 1
            canvas.alpha_composite(image, ((x - w // 2) * scale, (y - h + sum(footprint) // 4) * scale))
    canvas.save(path)


def contact(scale, path):
    images = [sheet(p.stem) for p in sorted(ART.glob('*.png'))]
    canvas = Image.new('RGBA', (560, 640), '#d0aa90')
    x = y = line = 0
    for image in images:
        if x + image.width > canvas.width:
            x, y, line = 0, y + line + 2, 0
        canvas.alpha_composite(image, (x, y))
        x, line = x + image.width + 4, max(line, image.height)
    canvas.resize((canvas.width * scale, canvas.height * scale), Image.NEAREST).save(path)


def letters(scale, path):
    glyphs = [g for g in GLYPHS if g != ' ']
    lines = [''.join(glyphs[i:i + 14]) for i in range(0, len(glyphs), 14)]
    canvas = Image.new('RGBA', (240 * scale, len(lines) * 64 * scale), '#fbe0b6')
    for row, line in enumerate(lines):
        for x, right, down in ((55, (1, 0), (0, 1)), (175, (1.049, .524), (-1.466, .732))):
            spot = {'centre': (x, row * 64 + 32), 'right': right, 'down': down, 'length': 200, 'ink': '17283a'}
            canvas = paint(canvas, line, spot, scale)
    canvas.save(path)


if __name__ == '__main__':
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    contact(3, folder / 'contact.png')
    letters(1, folder / 'letters_x1.png')
    letters(2, folder / 'letters_x2.png')
    scene(1, folder / 'scene_x1.png')
    scene(2, folder / 'scene_x2.png')
    scene(3, folder / 'scene_x3.png')
