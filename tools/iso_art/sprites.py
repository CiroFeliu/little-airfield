from pathlib import Path
import numpy as np
import buildings
import decor
import handmade
import icon
import lettering
import people
import props
import tiles
from layout import FOOTPRINTS
from palette import COLOURS, EMPTY, INK, RAMP, WHITE, follow, reduce, save
from plane import plane
from render import PPU, project, render
from shapes import PLATES, Vector, bpy, empty

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / 'art' / 'iso'
ICON = ROOT / 'art' / 'icon.png'
COLOUR_LIMIT = 64
PLANE_SCALE = .86
STORED_SCALE = .74
ICON_SCALE = 1.04
TOWER_SCALE = 1.6
SOUTH, NORTH = -45, 135
GROUND_PX = PPU * 2 ** -.5
TAIL_SPOT = 12 / GROUND_PX, -22 / GROUND_PX


def anchor(size, footprint):
    return size[1] - sum(footprint) // 4


def plane_frame(heading, propeller, cowl=False, scale=PLANE_SCALE):
    root = empty((0, 0, 0), (0, 0, heading), scale=scale)
    wheels = empty((0, -.98, 0), (5.5, 0, 0), root)
    plane(empty((0, .58, 0), parent=wheels), cowl, propeller)


def tail_frame():
    root = empty((0, 0, 0), (0, 0, NORTH), scale=STORED_SCALE)
    wheels = empty((0, -3.3, 0), (-6, 0, 0), root)
    plane(empty((0, .78, 0), parent=wheels), False, stored=True)
    buildings.doorway(empty((0, 0, 0), (0, 0, SOUTH)), *TAIL_SPOT)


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
    **{
        f'mechanic_{look}_walk_{side}': [lambda build=build, f=f, turn=turn: person(build, f, turn) for f in range(4)]
        for look, build in (('working', people.worker_walk), ('waiting', people.waiter_walk), ('resting', people.rester_walk))
        for side, turn in (('sw', SOUTH), ('ne', NORTH))
    },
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

FLAT = {'tail': 0}
PALETTE_FOLLOWERS = {name for name in FOOTPRINTS if '_walk' in name} | {'cloud_shadow', 'beacon'}


def draw(name, plates):
    size, footprint = FOOTPRINTS[name]
    row = anchor(size, footprint)
    solid, shadows = [], []
    for build in FRAMES[name]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        people.FACES.clear()
        PLATES.clear()
        build()
        ix, shadow, _ = render(size, row, dither=FLAT.get(name, .5))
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
    if name == 'plane_sw_open':
        return {name: np.hstack(solid)}
    return {name: np.hstack([np.where(ix == EMPTY, shadow, ix) for ix, shadow in zip(solid, shadows)])}


def main():
    drawn = {'tiles': tiles.strip()}
    for name, by_hand in handmade.SHEETS.items():
        drawn[name] = by_hand(FOOTPRINTS[name][0])
    plates = {}
    for name in FRAMES:
        drawn.update(draw(name, plates))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    merged = reduce(np.concatenate([ix.ravel() for name, ix in drawn.items() if name not in PALETTE_FOLLOWERS]), COLOUR_LIMIT, RAMP['orange'] + RAMP['board'] + RAMP['plank'] + [INK, WHITE, RAMP['teal'][0]])
    for name, ix in drawn.items():
        follow(ix, merged)
        save(np.vectorize(lambda v: merged.get(v, v))(ix), OUTPUT / f'{name}.png')
    lettering.write(OUTPUT, plates)
    icon.write(ICON, lambda: plane_frame(SOUTH, 20, scale=ICON_SCALE))


if __name__ == '__main__':
    main()
