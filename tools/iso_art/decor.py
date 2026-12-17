import props
from shapes import *


def tree(root, seed=1):
    rnd = random.Random(seed)
    tube([(0, 0, 0), (.04, 0, .7), (-.02, .02, 1.3)], [.17, .12, .11], mat('wood'), root)
    crown = [((0, 0, 1.9), (.78, .74, .70))]
    for i in range(11):
        a = i * 2.4
        z = 1.5 + rnd.random() * .95
        r = .62 * math.sqrt(max(1 - ((z - 1.9) / .85) ** 2, .1))
        crown.append(((r * math.cos(a), r * math.sin(a), z), .30 + rnd.random() * .12))
    blob(crown, mat('green'), .04, 2, root)


def bush(root):
    blob([((-.3, 0, .24), (.32, .3, .28)), ((.1, .1, .34), (.38, .34, .36)), ((.42, -.05, .2), (.28, .26, .24))], mat('green'), .035, 2, root)
    for x, y, z in ((-.35, -.25, .38), (.05, -.22, .5), (.4, -.28, .3), (.2, -.1, .66)):
        ball(.06, (x, y, z), mat('white'), parent=root, seg=10)


def drums(root):
    props.drum((-.36, .05, 0), 'teal', root)
    props.drum((.34, .2, 0), 'rose', root)
    props.tyre((.12, -.5, .10), .36, .2, parent=root)


def corner(root):
    cream, teal = mat('cream'), mat('teal')
    tilt = empty((.15, .25, 0), (6, -6, 0), root)
    cyl(.26, .1, (0, 0, .05), mat('steel'), parent=tilt)
    cyl(.035, 2.1, (0, 0, 1.05), cream, parent=tilt)
    slices, steps, rings = 10, 8, 11
    v, f, idx = [], [], []
    for j in range(rings):
        t = j / (rings - 1)
        for i in range(slices * steps):
            a = 2 * math.pi * i / (slices * steps)
            r = 1.15 * t * (1 - .055 * math.sin(math.pi * (i % steps) / steps) * t)
            v.append((r * math.cos(a), r * math.sin(a), 2.15 - .5 * t ** 1.7))
    for j in range(rings - 1):
        for i in range(slices * steps):
            k, b = (i + 1) % (slices * steps), slices * steps
            f.append((j * b + i, j * b + k, (j + 1) * b + k, (j + 1) * b + i))
            idx.append((i // steps) % 2)
    mesh(v, f, [cream, teal], idx, tilt).modifiers.new('s', 'SOLIDIFY').thickness = .03
    ball(.06, (0, 0, 2.2), mat('cherry'), parent=tilt)
    props.crate((-.45, -.45, 0), 14, .62, .44, root)
    props.mug(root, (-.55, -.5, .46))
    props.plant((.55, -.5, 0), root, 5, .6)


def pump(root):
    red, cream, dark = mat('cherry'), mat('cream'), mat('dark')
    box((.72, .54, .12), (0, 0, .06), mat('steel'), .03, parent=root)
    box((.56, .40, 1.25), (0, 0, .72), red, .07, parent=root)
    box((.40, .06, .34), (0, -.2, 1.04), cream, .02, parent=root)
    box((.40, .06, .08), (0, -.2, .62), cream, .02, parent=root)
    ball(.24, (0, 0, 1.58), cream, (1, .6, 1), parent=root)
    tube([(.28, -.05, .95), (.5, -.1, .85), (.54, -.1, .35), (.4, -.12, .2), (.32, -.12, .6)], .035, dark, root)


def windsock(root, frame):
    cyl(.16, .14, (0, 0, .07), mat('steel'), parent=root)
    cyl(.05, 2.7, (0, 0, 1.35), mat('cream'), parent=root)
    o = empty((0, 0, 2.55), parent=root)
    grid = []
    for i in range(50):
        t = i / 49
        r = .27 - .13 * t
        drop = -.16 * t - .3 * t * t + .09 * math.sin(t * 6 - frame / 4 * 2 * math.pi) * t
        a = np.linspace(0, 2 * np.pi, 24, endpoint=False)
        grid.append(np.stack([np.full(24, .06 + t * 1.3), r * np.cos(a), drop + r * np.sin(a)], 1))
    loft(grid, [mat('cherry'), mat('white')], lambda p, n: (int((p[0] - .06) / .27) % 2, 0), o)
