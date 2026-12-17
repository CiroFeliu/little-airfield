from shapes import *


def toolbox(loc, rot, parent=None):
    o = empty(loc, (0, 0, rot), parent)
    red, dk, st = mat('cherry'), mat('dark'), mat('steel')
    box((.74, .40, .30), (0, 0, .17), red, .04, parent=o)
    box((.66, .32, .04), (0, 0, .315), dk, .01, parent=o)
    for k in (-1, 1):
        box((.74, .20, .05), (0, k * .30, .42), red, .02, (k * 28, 0, 0), o)
        box((.06, .03, .09), (k * .2, -.205, .22), st, .01, parent=o)
    for i, (x, l) in enumerate([(-.24, .4), (-.1, .46), (.05, .38), (.2, .44)]):
        tube([(x, -.06, .3), (x + .03, .02, .3 + l * .62)], .02, st, o, False)
        cyl(.036, .16, (x + .035, .035, .3 + l * .7), mat(['teal', 'mustard', 'cream', 'teal'][i]), (-12, 6, 0), o)
    tube([(-.27, 0, .36), (-.27, 0, .60), (.27, 0, .60), (.27, 0, .36)], .022, st, o, False)


def wrench(parent, loc, rot, s=1):
    o = empty(loc, rot, parent, s)
    st = mat('steel')
    box((.075, .036, .50), (0, 0, 0), st, .016, parent=o)
    for z, a in ((.30, 0), (-.29, 180)):
        h = empty((0, 0, z), (0, a, 0), o)
        for k in (-1, 1):
            tube([(k * .01, 0, -.07), (k * .095, 0, -.02), (k * .10, 0, .05), (k * .062, 0, .115)], [.035, .04, .036, .026], st, h)


def crate(loc, rot, s=.62, h=.5, parent=None):
    o = empty(loc, (0, 0, rot), parent)
    a, b = mat('wood'), mat('wood')
    box((s * .92, s * .92, h * .94), (0, 0, h / 2), mat('wood'), .01, parent=o)
    n = 3
    for f in range(4):
        e = empty((0, 0, 0), (0, 0, f * 90), o)
        for i in range(n):
            box((s * .98, .035, h / n - .022), (0, -s / 2 + .01, h * (i + .5) / n), a, .012, parent=e)
        for k in (-1, 1):
            box((.075, .05, h), (k * (s / 2 - .035), -s / 2 - .005, h / 2), b, .014, parent=e)
    for i in range(4):
        box((s / 4 - .014, s, .04), (-s / 2 + s * (i + .5) / 4, 0, h), a, .012, parent=o)


def tyre(loc, r=.36, w=.2, rot=(0, 0, 0), parent=None):
    p = [(r * .56 + r * .44 * abs(math.sin(math.pi * i / 24)) ** .6, -w / 2 * math.cos(math.pi * i / 24)) for i in range(25)]
    p.append(p[0])
    return lathe(p, loc, mat('dark'), rot, parent)


def plant(loc, parent=None, seed=1, s=1):
    rnd = random.Random(seed)
    o = empty(loc, parent=parent, scale=s)
    lathe([(0, 0), (.2, 0), (.27, .36), (.30, .36), (.30, .43), (.24, .43), (.23, .36), (0, .36)], (0, 0, 0), mat('rose'), parent=o)
    greens = [mat(c) for c in ('green', 'green', 'green')]
    for i in range(17):
        a, l, up = i * 2.4 + rnd.random() * .5, .34 + rnd.random() * .3, .25 + rnd.random() * .55
        leaf(o, (0, 0, .38), a, l, up, greens[i % 3])


def leaf(parent, base, a, l, up, m, w=.085):
    pts = []
    N = 9
    for i in range(N):
        t = i / (N - 1)
        r = l * t
        z = up * math.sin(t * 2.1)
        ww = w * math.sin(math.pi * min(t * .92 + .08, 1)) ** .8
        for k in (-1, 0, 1):
            x, y = r, k * ww
            pts.append((base[0] + x * math.cos(a) - y * math.sin(a), base[1] + x * math.sin(a) + y * math.cos(a), base[2] + z + abs(k) * ww * .35))
    f = []
    for i in range(N - 1):
        for k in range(2):
            b = i * 3 + k
            f.append((b, b + 1, b + 4, b + 3))
    o = mesh(pts, f, m, parent=parent)
    s = o.modifiers.new('s', 'SOLIDIFY')
    s.thickness = .012
    q = o.modifiers.new('q', 'SUBSURF')
    q.levels = q.render_levels = 1


def mug(parent, loc, rot=(0, 0, 0), colour='cherry'):
    o = empty(loc, rot, parent)
    m = mat(colour)
    lathe([(0, 0), (.075, 0), (.085, .17), (.072, .17), (.066, .13), (0, .13)], (0, 0, 0), m, parent=o)
    cyl(.068, .006, (0, 0, .135), mat('hairA'), parent=o)
    torus(.05, .015, (.098, 0, .085), m, (90, 0, 0), o)


def drum(loc, colour, parent=None):
    m = mat(colour)
    p = [(0, 0), (.29, 0), (.31, .02), (.30, .05), (.29, .28), (.31, .30), (.29, .32), (.29, .58), (.31, .60), (.29, .62), (.30, .86), (.31, .89), (.29, .91), (.27, .88), (0, .88)]
    o = lathe(p, loc, m, parent=parent)
    cyl(.05, .04, (loc[0] + .12, loc[1] - .08, loc[2] + .895), mat('steel'), parent=parent)
    return o


def paddle(parent, loc, rot):
    o = empty(loc, rot, parent)
    cyl(.032, .24, (0, 0, .04), mat('dark'), parent=o)
    og = mat('orange')
    lathe([(0, -.022), (.235, -.022), (.25, 0), (.235, .022), (0, .022)], (0, 0, .34), og, (90, 0, 0), o)
    for y in (-.025, .025):
        cyl(.12, .008, (0, y, .34), mat('white'), (90, 0, 0), o)
