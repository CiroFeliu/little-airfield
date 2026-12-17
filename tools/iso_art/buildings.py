import props
from palette import INK, MASK, WHITE
from shapes import *

DOOR, LINTEL, FRONT = 3.05, 2.55, -2.75


def arch(x, half, eaves, rise):
    return eaves + rise * math.sqrt(max(1 - (x / half) ** 2, 0))


def hangar(root, is_open):
    half, front, back, eaves, rise = 4.1, FRONT, 2.75, 1.75, 1.75
    door, lintel = DOOR, LINTEL
    wall, trim, teal = mat('denim'), mat('cream'), mat('teal')
    boards = 30
    step = half * 2 / boards
    for i in range(boards):
        x = -half + step * (i + .5)
        low = lintel if abs(x) < door else 0
        high = arch(x, half, eaves, rise)
        if high - low > .05:
            box((step * .9, .12, high - low), (x, front, (high + low) / 2), wall, .012, parent=root, seg=1)
    for y in np.linspace(front + .12, back - .12, 22):
        for s in (-1, 1):
            box((.12, .23, eaves), (s * (half - .03), y, eaves / 2), wall, .012, parent=root, seg=1)
    box((half * 2, .1, eaves), (0, back, eaves / 2), mat('dark'), .01, parent=root, seg=1)
    box((half * 2 - .2, back - front, .04), (0, 0, .0), mat('sandD'), .005, parent=root, seg=1)
    grid = []
    for y in np.linspace(front - .18, back + .1, 6):
        angles = np.linspace(0, math.pi, 200)
        outer = [(-(half + .16) * math.cos(a), y, eaves + (rise + .08) * math.sin(a) + .035 * math.sin(a * 44)) for a in angles]
        grid.append(outer + [(x * .97, q, z - .1) for x, q, z in outer[::-1]])
    loft(grid, [mat('roof')], parent=root)
    edge = [(-(half + .14) * math.cos(a), front - .2, eaves + (rise + .03) * math.sin(a)) for a in np.linspace(0, math.pi, 60)]
    tube(edge, .10, trim, root, False)
    for s in (-1, 1):
        box((.2, .22, lintel), (s * door, front - .06, lintel / 2), trim, .02, parent=root, seg=1)
        for y in (-1.1, 1.1):
            box((.06, .95, .62), (s * (half + .04), y, 1.02), trim, .02, parent=root, seg=1)
            for d in (-.21, .21):
                box((.06, .34, .44), (s * (half + .07), y + d, 1.02), mat('window'), .01, parent=root, seg=1)
    box((door * 2 + .5, .24, .2), (0, front - .08, lintel), trim, .02, parent=root, seg=1)
    signboard(root, 6.4, .78, (0, front - .34, 3.08), 'board', WHITE, (.094, .08))
    for s in (-1, 0, 1):
        lamp = empty((s * 2.1, front - .56, 4.02), parent=root)
        lathe([(.02, .12), (.09, .10), (.19, 0)], (0, 0, 0), teal, parent=lamp)
        ball(.11, (0, 0, -.04), mat('lamp'), parent=lamp)
        tube([(0, .18, -.4), (0, .18, .22), (0, 0, .22), (0, 0, .1)], .035, mat('cream'), lamp, False)
    if is_open:
        stock(root)
    panels = (-1, 1)
    for s in panels:
        width = door if not is_open else .9
        centre = s * (door / 2 if not is_open else door + .42)
        leaf_ = empty((centre, front - .14 - (.1 if is_open else 0), 0), parent=root)
        count = 8 if not is_open else 3
        for i in range(count):
            box((width / count * .92, .07, lintel - .14), (-width / 2 + width / count * (i + .5), 0, lintel / 2 - .02), teal, .012, parent=leaf_, seg=1)
        for z in (.14, 1.25, lintel - .2):
            box((width - .04, .06, .13), (0, -.05, z), trim, .01, parent=leaf_, seg=1)
        if not is_open:
            box((.07, .1, .5), (-s * (width / 2 - .22), -.07, 1.2), mat('mustard'), .02, parent=leaf_, seg=1)


def doorway(root, x, y):
    mask = mat(MASK)
    box((24, .24, 9), (0, FRONT - y - .08, LINTEL - .1 + 4.5), mask, .001, parent=root, seg=1)
    box((9, .24, 12), (DOOR - .1 - x + 4.5, FRONT - y - .08, 6), mask, .001, parent=root, seg=1)


def stock(root):
    props.drum((2.45, -1.3, 0), 'teal', root)
    props.drum((2.5, -.6, 0), 'rose', root)
    props.crate((-2.35, -.7, 0), 8, .8, .66, root)
    props.crate((-2.40, -.65, .68), -12, .6, .5, root)
    props.crate((-2.35, .2, 0), 0, .7, .6, root)


def shed(root):
    half, wall, ridge = 1.12, 1.15, 1.95
    wood, trim = mat('wood'), mat('cream')
    for s in (-1, 1):
        for i in range(9):
            x = -half + half * 2 / 9 * (i + .5)
            top = ridge - (ridge - wall) * abs(x) / half
            box((half * 2 / 9 * .88, .08, top), (x, s * half, top / 2), wood, .012, parent=root, seg=1)
            box((.08, half * 2 / 9 * .88, wall), (s * half, x, wall / 2), wood, .012, parent=root, seg=1)
        slope = math.degrees(math.atan2(ridge - wall, half))
        for i in range(5):
            q = (i + .5) / 5
            run = math.hypot(half, ridge - wall) + .2
            x, z = s * (half + .16) * q, ridge + .08 - (ridge - wall + .12) * q
            box((run / 5 * 1.08, half * 2 + .45, .09), (x, 0, z + .03 * (1 - q)), mat('rose'), .012, (0, s * (slope + 4), 0), root, 1)
    tube([(0, -half - .22, ridge + .12), (0, half + .22, ridge + .12)], .07, mat('rose'), root, False)
    box((.74, .08, 1.02), (-.22, -half - .05, .51), trim, .02, parent=root, seg=1)
    box((.60, .08, .92), (-.22, -half - .08, .46), mat('teal'), .02, parent=root, seg=1)
    ball(.05, (.0, -half - .14, .46), mat('mustard'), parent=root)
    box((.07, .72, .58), (half + .04, 0, .68), trim, .02, parent=root, seg=1)
    box((.07, .56, .42), (half + .07, 0, .68), mat('glass'), .01, parent=root, seg=1)
    box((.08, .05, .42), (half + .09, 0, .68), trim, .01, parent=root, seg=1)
    props.plant((.72, -half - .28, 0), root, 5, .55)
    signboard(root, 2.8, .64, (.14, -half - .30, 1.40), 'plank', INK, (.088, .075))


def tower(root):
    wall, trim, teal, dark = mat('cream'), mat('steel'), mat('teal'), mat('dark')
    box((1.7, 1.7, .22), (0, 0, .11), trim, .04, parent=root, seg=1)
    box((1.3, 1.3, 3.2), (0, 0, 1.7), wall, .03, parent=root, seg=1)
    for s in (-1, 1):
        box((.16, 1.42, 3.2), (s * .60, 0, 1.7), mat('creamD'), .02, parent=root, seg=1)
    box((.74, .1, 1.36), (0, -.67, .86), trim, .02, parent=root, seg=1)
    box((.60, .1, 1.26), (0, -.70, .82), teal, .02, parent=root, seg=1)
    box((.8, .34, .07), (0, -.78, 1.60), mat('rose'), .02, parent=root, seg=1)
    for z in (2.16, 2.80):
        box((.40, .08, .34), (0, -.66, z), mat('glass'), .02, parent=root, seg=1)
    for i, z in enumerate((1.16, 1.98, 2.80)):
        box((.08, .40, .34), (.69, 0, z), mat('glass' if i == 1 else 'window'), .02, parent=root, seg=1)
    box((2.3, 2.3, .16), (0, 0, 3.36), teal, .03, parent=root, seg=1)
    for s in (-1, 1):
        for i in range(7):
            q = -1.08 + .36 * i
            tube([(q, s * 1.08, 3.4), (q, s * 1.08, 3.74)], .025, wall, root, False)
            tube([(s * 1.08, q, 3.4), (s * 1.08, q, 3.74)], .025, wall, root, False)
        tube([(-1.08, s * 1.08, 3.76), (1.08, s * 1.08, 3.76)], .04, wall, root, False)
        tube([(s * 1.08, -1.08, 3.76), (s * 1.08, 1.08, 3.76)], .04, wall, root, False)
    glass = empty((0, 0, 0), (0, 0, 45), root)
    lathe([(0, 3.44), (1.0, 3.44), (1.0, 3.62), (0, 3.62)], (0, 0, 0), wall, parent=glass, seg=4)
    lathe([(0, 3.62), (.98, 3.62), (1.22, 4.42), (0, 4.42)], (0, 0, 0), mat('glass'), parent=glass, seg=4)
    for i in range(4):
        a = math.pi / 2 * i
        b = a + math.pi / 2
        for t in (0, .5):
            low = [.98 * ((1 - t) * f(a) + t * f(b)) for f in (math.cos, math.sin)]
            high = [1.23 * ((1 - t) * f(a) + t * f(b)) for f in (math.cos, math.sin)]
            tube([(*low, 3.6), (*high, 4.44)], .045, wall, glass, False)
    box((2.02, 2.02, .16), (0, 0, 4.50), mat('rose'), .04, parent=root, seg=1)
    box((1.1, 1.1, .18), (0, 0, 4.64), dark, .03, parent=root, seg=1)
    tube([(-.3, .3, 4.7), (-.3, .3, 5.6)], .035, trim, root, False)
    ball(.10, (-.3, .3, 5.6), mat('cherry'), parent=root)
    dish = empty((.30, -.15, 4.98), (50, 0, 30), root)
    lathe([(0, 0), (.14, .03), (.24, .12), (.22, .13), (.13, .05), (0, .03)], (0, 0, 0), trim, parent=dish)
    tube([(.30, -.15, 4.7), (.30, -.15, 4.98)], .04, trim, root, False)


def cone(root):
    box((.56, .56, .08), (0, 0, .04), mat('cherry'), .03, parent=root)
    for z0, z1, ramp in ((.08, .28, 'cherry'), (.28, .46, 'white'), (.46, .62, 'cherry'), (.62, .74, 'white'), (.74, .86, 'cherry')):
        r0, r1 = (.24 - .2 * (z - .08) / .78 for z in (z0, z1))
        lathe([(0, z0), (r0, z0), (r1, z1), (0, z1)], (0, 0, 0), mat(ramp), parent=root)
