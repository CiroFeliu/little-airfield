from pathlib import Path
import numpy as np
import buildings
import decor
import handmade
import lettering
import people
import props
import tiles
from layout import FOOTPRINTS
from palette import COLOURS, EMPTY, INK, RAMP, WHITE, reduce, save
from plane import plane
from render import project, render
from shapes import PLATES, Vector, bpy, empty

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / 'art' / 'iso'
COLOUR_LIMIT = 64
PLANE_SCALE = .86
TOWER_SCALE = 1.6
SOUTH, NORTH = -45, 135


def anchor(size, footprint):
    return size[1] - sum(footprint) // 4


def plane_frame(heading, propeller, cowl=False):
    root = empty((0, 0, 0), (0, 0, heading), scale=PLANE_SCALE)
    wheels = empty((0, -.98, 0), (5.5, 0, 0), root)
    plane(empty((0, .58, 0), parent=wheels), cowl, propeller)


def tail_frame():
    root = empty((0, 0, 0), (0, 0, NORTH), scale=PLANE_SCALE)
    plane(empty((0, -2.6, -.75), parent=root), False, tail_only=True)


def eyes(ix, size, row):
    for head, shut in people.FACES:
        world = head.matrix_world
        for side in (-1, 1):
            if (world.to_3x3() @ Vector((side * .36, -.93, 0))).normalized().y > -.2:
                continue
            x, y = (int(round(v)) for v in project(world @ Vector((side * .185, -.36, -.02)), size[0], row))
            if shut:
                ix[y, x - 1:x + 1] = INK
            else:
                ix[y - 1:y + 1, x if side > 0 else x - 1] = INK


def plate(size, row):
    points, half, ink = PLATES[0]
    centre, right, up = (project(p.matrix_world.translation, size[0], row) for p in points)
    return lettering.plate(centre, right, up, half, bytes(COLOURS[ink]).hex())


def person(build, frame, turn=0):
    build(empty((0, .1, 0), (0, 0, turn)), frame)


FRAMES = {
    'plane_sw': [lambda: plane_frame(SOUTH, 20), lambda: plane_frame(SOUTH, 110)],
    'plane_sw_open': [lambda: plane_frame(SOUTH, 20, True)],
    'plane_ne': [lambda: plane_frame(NORTH, 20), lambda: plane_frame(NORTH, 110)],
    'mechanic_working': [lambda f=f: person(people.worker, f, 38) for f in range(4)],
    'mechanic_waiting': [lambda f=f: person(people.waiter, f) for f in (6, 2)],
    'mechanic_resting': [lambda f=f: person(people.rester, f, 34) for f in (0, 6)],
    'hangar_open': [lambda: buildings.hangar(empty((0, 0, 0), (0, 0, SOUTH)), True)],
    'hangar_closed': [lambda: buildings.hangar(empty((0, 0, 0), (0, 0, SOUTH)), False)],
    'shed': [lambda: buildings.shed(empty((0, 0, 0), (0, 0, SOUTH)))],
    'tower': [lambda: buildings.tower(empty((0, 0, 0), (0, 0, SOUTH), scale=TOWER_SCALE))],
    'tail': [tail_frame],
    'tree': [lambda: decor.tree(empty())],
    'bush': [lambda: decor.bush(empty())],
    'drums': [lambda: decor.drums(empty())],
    'corner': [lambda: decor.corner(empty())],
    'pump': [lambda: decor.pump(empty((0, 0, 0), (0, 0, 14)))],
    'windsock': [lambda f=f: decor.windsock(empty(), f) for f in range(4)],
    'cone': [lambda: buildings.cone(empty((0, 0, 0), (0, 0, 20)))],
    'toolbox': [lambda: props.toolbox((0, 0, 0), 18)],
}


def draw(name, plates):
    size, footprint = FOOTPRINTS[name]
    row = anchor(size, footprint)
    solid, shadows = [], []
    for build in FRAMES[name]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        people.FACES.clear()
        PLATES.clear()
        build()
        ix, shadow, _ = render(size, row)
        eyes(ix, size, row)
        if PLATES:
            plates[name] = plate(size, row)
        border = np.concatenate([ix[0], ix[-1], ix[:, 0], ix[:, -1]])
        if (border != EMPTY).any():
            print(f'{name}: touches the edge of its frame')
        solid.append(ix)
        shadows.append(shadow)
    if name in ('plane_sw', 'plane_ne'):
        return {name: np.hstack(solid), f'{name}_shadow': shadows[0]}
    if name == 'plane_sw_open' or name == 'tail':
        return {name: np.hstack(solid)}
    return {name: np.hstack([np.where(ix == EMPTY, shadow, ix) for ix, shadow in zip(solid, shadows)])}


def main():
    drawn = {'tiles': tiles.strip()}
    drawn['cat'] = handmade.cat(FOOTPRINTS['cat'][0])
    plates = {}
    for name in FRAMES:
        drawn.update(draw(name, plates))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    merged = reduce(np.concatenate([ix.ravel() for ix in drawn.values()]), COLOUR_LIMIT, RAMP['orange'] + RAMP['board'] + RAMP['plank'] + [INK, WHITE, RAMP['teal'][0]])
    for name, ix in drawn.items():
        save(np.vectorize(lambda v: merged.get(v, v))(ix), OUTPUT / f'{name}.png')
    lettering.write(OUTPUT, plates)


if __name__ == '__main__':
    main()
