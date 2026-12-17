from palette import RAMP
from shapes import *

CREAM, TEAL, DEEP, CHERRY = 'cream', 'teal', 'teal', 'cherry'
DEEP_INK = RAMP['teal'][0]


def superring(w, zt, zb, n, M):
    t = np.linspace(0, 2 * np.pi, M, endpoint=False)
    c, s = np.cos(t), np.sin(t)
    x = w * np.sign(c) * np.abs(c) ** (2 / n)
    z = (zt + zb) / 2 + (zt - zb) / 2 * np.sign(s) * np.abs(s) ** (2 / n)
    return x, z


def hull(keys, N, M):
    out = []
    for y, w, zt, zb, n in spline(keys, N):
        x, z = superring(w, zt, zb, n, M)
        out.append(np.stack([x, np.full(M, y), z], 1))
    return out


def wing(span, chord, thick, N, M, tip=.5, sweep=0):
    g = []
    for s in np.sin(np.linspace(-np.pi / 2, np.pi / 2, N)) * span:
        e = max(0, (abs(s) - (span - tip)) / tip)
        k = math.sqrt(max(1 - e * e, .0004))
        c, th = chord * (.35 + .65 * k), thick * (.12 + .88 * k)
        t = np.linspace(0, 2 * np.pi, M, endpoint=False)
        u = (1 - np.cos(t)) / 2
        y = (u - .42) * c
        prof = 2.6 * (.2969 * np.sqrt(u) - .126 * u - .3516 * u**2 + .2843 * u**3 - .1015 * u**4) + .12 * np.sin(np.pi * u)
        z = np.where(t < np.pi, 1, -.45) * prof * th
        g.append(np.stack([np.full(M, s), y + sweep * abs(s), z], 1))
    return g


def groove(d, w=.014, depth=-.014):
    return depth if abs(d) < w else 0


def plane(parent, open_cowl=True, prop=20, stored=False):
    cream = mat('creamD' if stored else CREAM)
    tail = mat('white' if stored else CREAM)
    tips = mat('mint' if stored else TEAL)
    teal = mat(TEAL)
    deep = mat(DEEP)
    cherry = mat(CHERRY)
    line = mat('creamD')
    glass = mat('glass')
    dark = mat('dark')
    rubber = mat('dark')
    steel = mat('steel')
    iron = mat('steel')
    copper = mat('wood')

    def body(p, n):
        x, y, z = p
        if stored and y < 1.9:
            return 5, 0
        if open_cowl and -2.12 < y < -1.12 and z > 1.36:
            return -1, 0
        wave = 1.3 + .10 * math.sin((y + .6) * .9)
        m = 0
        if z < wave:
            m = 1
        elif z < wave + .07:
            m = 2
        d = 0
        for g in (-1.08, 1.0, 2.0):
            d = min(d, groove(y - g))
        door = abs(rrect(y, z, -.12, 1.42, .40, .62, .12))
        if abs(n[0]) > .5:
            d = min(d, groove(door))
        if abs(n[0]) > .5 and m == 0 and door < .02:
            m = 4
        return m, d

    loft(hull([(-2.34, .26, 1.50, .98, 2.1), (-2.27, .44, 1.66, .84, 2.2), (-2.05, .58, 1.77, .73, 2.4), (-1.5, .67, 1.84, .64, 2.6),
               (-1.0, .71, 1.88, .60, 2.7), (0, .73, 1.92, .58, 2.8), (.9, .62, 1.88, .68, 2.6), (1.8, .40, 1.76, .92, 2.4),
               (2.6, .20, 1.66, 1.16, 2.2), (2.95, .07, 1.60, 1.30, 2)], 420, 220), [cream, teal, cherry, deep, line, dark], body, parent)

    def tailp(p, n):
        return (1 if abs(p[0]) > .86 else 0), (groove(p[1] - .22) if abs(p[0]) > .12 else 0)

    t = empty((0, 2.55, 1.55), parent=parent)
    loft(wing(1.18, .82, .15, 160, 80, .4), [tail, tips], tailp, t)

    fin, rise = [], 1.25 if stored else 1
    livery = 1.92 if stored else 2.2
    for h, y0, y1, th in spline([(1.5, 1.75, 3.05, .05), (1.75, 2.0, 3.12, .075), (2.15, 2.28, 3.16, .07), (2.5, 2.44, 3.12, .06), (2.66, 2.58, 3.0, .04), (2.71, 2.72, 2.88, .012)], 90):
        a = np.linspace(0, 2 * np.pi, 80, endpoint=False)
        fin.append(np.stack([th * np.sin(a) * 1.1, (y0 + y1) / 2 - (y1 - y0) / 2 * np.cos(a), np.full(80, 1.5 + (h - 1.5) * rise)], 1))

    def finp(p, n):
        h = 1.5 + (p[2] - 1.5) / rise
        m = 1 if h > livery + .08 else 2 if h > livery else 0
        return m, groove(p[1] - 2.78) if p[2] > 1.7 else 0

    loft(fin, [tail, tips, cherry], finp, parent)

    tube([(0, 2.5, 1.2), (0, 2.75, .86)], .045, steel, parent, False)
    wheel(.15, .11, (0, 2.8, .80), parent, rubber, steel, steel)

    if stored:
        return

    def cabin(p, n):
        x, y, z = p
        s = 1
        if n[1] < -.35 and abs(n[0]) < .75:
            s = max(rrect(x, z, 0, 2.1, .47, .225, .09), .028 - abs(x))
        elif abs(n[0]) > .6:
            s = min(rrect(y, z, -.30, 2.12, .235, .20, .07), rrect(y, z, .27, 2.12, .25, .20, .07), rrect(y, z, .80, 2.08, .19, .13, .07))
        return (1, -.03) if s < 0 else (0, 0)

    loft(hull([(-1.12, .52, 1.80, 1.3, 2.6), (-1.02, .58, 1.92, 1.3, 2.8), (-.72, .63, 2.34, 1.3, 3.2), (-.5, .65, 2.46, 1.3, 3.4),
               (.5, .62, 2.46, 1.3, 3.2), (.85, .55, 2.38, 1.3, 2.9), (1.5, .34, 2.02, 1.3, 2.5), (2.0, .2, 1.75, 1.3, 2.3)], 360, 240), [cream, glass], cabin, parent)

    def top(p, n):
        a = abs(p[0])
        m = 1 if a > 2.52 else 2 if 2.40 < a < 2.46 else 0
        d = 0
        if n[2] > 0:
            hinge = groove(p[1] - .40) if .75 < a < 2.9 else 0
            cut = groove(a - 1.75) if p[1] > .40 else 0
            rib = -.004 if abs((a % .42) - .21) < .02 and a > .7 else 0
            d = min(hinge, cut, rib)
            if m == 0 and ((abs(p[1] - .36) < .022 and .7 < a) or (abs(a - 1.6) < .022 and p[1] > .36) or (abs(p[1] + .42) < .018)):
                m = 3
        return m, d

    w = empty((0, -.05, 2.50), parent=parent)
    loft(wing(3.05, 1.45, .30, 420, 160, .55), [cream, teal, cherry, line], top, w)
    lettered(w, 2.15, (0, .135, .03), (.115, 0, 0), (0, .143, -.0138), DEEP_INK)
    for s in (-1, 1):
        tube([(s * .70, -.25, .82), (s * 1.75, -.28, 2.46)], .045, cream, parent, False)
        tube([(s * .70, .22, .84), (s * 1.75, .24, 2.46)], .038, cream, parent, False)
        ball(.06, (s * 3.0, -.2, 2.53), mat('cherry' if s < 0 else 'green'), parent=parent)

    for s in (-1, 1):
        tube([(s * .52, -.72, .82), (s * .86, -.78, .42)], [.085, .06], cream, parent, False)
        wheel(.36, .26, (s * .98, -.78, .36), parent, rubber, cream, cherry)
    if open_cowl:
        box((.62, .86, .42), (0, -1.6, 1.20), dark, .08, parent=parent)
        box((.44, .80, .26), (0, -1.6, 1.46), iron, .06, parent=parent)
        for i in range(3):
            for s in (-1, 1):
                y = -1.88 + i * .29
                for k in range(4):
                    cyl(.115, .022, (s * (.2 + k * .042), y, 1.50 + k * .022), steel, (0, s * 62, 0), parent)
                ball(.085, (s * .37, y, 1.60), copper, parent=parent)
                tube([(s * .36, y, 1.66), (s * .25, y + .05, 1.80), (0, y + .06, 1.72)], .016, cherry, parent)
        cyl(.13, .12, (0, -1.4, 1.66), mat('mustard'), parent=parent)
        cyl(.05, .07, (0, -1.4, 1.75), dark, parent=parent)
        hatch = empty((.60, -1.62, 1.42), (0, 62, 0), parent)
        g = []
        for y in np.linspace(-.48, .48, 60):
            a = np.linspace(0, 1, 60)
            ang = np.pi * (1 - a)
            outer = np.stack([-.6 + .6 * np.cos(ang[::-1]), np.full(60, y), .42 * np.sin(ang)], 1)
            inner = outer[::-1] * [.94, 1, .9] + [-.035, 0, 0]
            g.append(np.r_[outer, inner])
        loft(g, [cream], None, hatch)
    sp = empty((0, -2.36, 1.24), (0, prop, 0), parent)
    lathe([(0, .34), (.07, .32), (.15, .22), (.2, .08), (.21, 0), (0, 0)], (0, 0, 0), cherry, (90, 0, 0), sp)
    wood = mat('wood')
    for s in (0, 180):
        b = empty((0, -.07, 0), (0, s, 0), sp)
        g = []
        for z, c, th, tw in spline([(.1, .07, .05, 50), (.3, .11, .035, 35), (.65, .13, .025, 22), (.95, .1, .018, 16), (1.06, .03, .008, 14)], 60):
            a = np.linspace(0, 2 * np.pi, 40, endpoint=False)
            x, y = c * np.cos(a), th * np.sin(a)
            tw = math.radians(tw)
            g.append(np.stack([x * math.cos(tw) - y * math.sin(tw), x * math.sin(tw) + y * math.cos(tw), np.full(40, z)], 1))
        loft(g, [wood, cream], lambda p, n: (1 if p[2] > .86 else 0, 0), b)


def wheel(r, w, loc, parent, rubber, hub, cap):
    o = empty(loc, (0, 90, 0), parent)
    p = []
    for i in range(33):
        a = math.pi * i / 32
        p.append((r * .56 + (r * .44) * abs(math.sin(a)) ** .55, -w / 2 * math.cos(a)))
    lathe(p, (0, 0, 0), rubber, parent=o)
    lathe([(0, -w * .46), (r * .5, -w * .46), (r * .6, -w * .3), (r * .6, w * .3), (r * .5, w * .46), (0, w * .46)], (0, 0, 0), hub, parent=o)
    ball(r * .2, (0, 0, w * .46), cap, (1, 1, .6), parent=o)
    ball(r * .2, (0, 0, -w * .46), cap, (1, 1, .6), parent=o)
