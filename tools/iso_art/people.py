from shapes import *
import props

FACES = []


def face(h, skin, shut=False, moustache=None):
    FACES.append((h, shut))

    def on(x, z, off=0):
        return (x, -.40 * math.sqrt(max(1 - (x / .43) ** 2 - (z / .39) ** 2, 0)) - off, z)

    for k in (-1, 1):
        ball(.09, (k * .425, .03, -.04), mat(skin), (.55, .85, 1.1), parent=h)
    if moustache:
        blob([(on(k * x, -.20 - x * .12, .012), (.085, .05, .06)) for k in (-1, 1) for x in (.03, .09, .15)], mat(moustache), .012, 4, h)


def head(parent, loc, rot, skin):
    h = empty(loc, rot, parent)
    blob([((0, 0, 0), (.43, .40, .39)), ((0, -.04, -.14), (.35, .32, .25))], mat(skin), .025, 10, h)
    return h


def hand(p, skin, parent, glove=None):
    ball(.105, p, mat(glove or skin), (1, 1, 1), parent=parent)


def arm(parent, sh, target, bend, sleeve, skin, glove=None, rolled=True, reach=.27):
    e, w = ik(sh, target, reach, reach, bend)
    sh = Vector(sh)
    sm = mat(sleeve)
    if rolled:
        tube([w, e.lerp(w, .3), e], [.066, .07, .075], mat(skin), parent)
        q = e.lerp(w, .18)
        tube([sh, sh.lerp(e, .6), e, q], [.125, .12, .105, .108], sm, parent)
        tube([e.lerp(w, .10), e.lerp(w, .34)], .118, sm, parent, False)
    else:
        tube([sh, sh.lerp(e, .6), e, e.lerp(w, .5), e.lerp(w, .86)], [.125, .12, .108, .1, .105], sm, parent)
        tube([e.lerp(w, .78), e.lerp(w, .95)], .112, sm, parent, False)
    hand(w, skin, parent, glove)
    return w


def leg(parent, hip, foot, bend, cloth, boot, toe=0):
    k, a = ik(hip, foot, .27, .27, bend)
    m = mat(cloth)
    hip = Vector(hip)
    tube([hip, hip.lerp(k, .6), k, k.lerp(a, .5), a], [.165, .155, .14, .135, .14], m, parent)
    tube([k.lerp(a, .72), k.lerp(a, .98)], .155, m, parent, False)
    b = empty(a, (0, 0, toe), parent)
    bm = mat(boot)
    blob([((0, 0, -.06), (.125, .13, .10)), ((0, -.11, -.09), (.12, .15, .075)), ((0, -.17, -.09), (.115, .1, .07))], bm, .018, 6, b)
    box((.25, .40, .05), (0, -.085, -.155), mat('dark'), .024, parent=b)


def torso(parent, shirt, over, lean=0, vest=None, bib=True, accent='cream', round_=1):
    t = empty((0, 0, .50), (lean, 0, 0), parent)
    sh, ov = mat(shirt), mat(over)
    parts = [((0, 0, .02), (.27 * round_, .235 * round_, .20)), ((0, 0, .2), (.275 * round_, .225 * round_, .22)), ((0, 0, .38), (.225, .18, .16))]

    def p(x, y, z):
        if vest:
            return 0 if abs(x) < .035 and y < 0 else 2 if abs(z - .16) < .032 or (abs(abs(x) - .15) < .028 and z > .16) else 1
        if z < .1 or (bib and y < 0 and abs(x) < .155 and z < .34):
            return 1
        if abs(abs(x) - .125) < .035 and z > .1:
            return 1
        return 0

    blob(parts, sh, .016, 6, t, paint=p, mats=[sh, ov if not vest else mat(vest), mat('cream')])
    if bib and not vest:
        for k in (-1, 1):
            ball(.026, (k * .118, -.208, .315), mat('mustard'), (1, .5, 1), parent=t)
        box((.17, .035, .13), (0, -.238 * round_, .18), ov, .016, (4, 0, 0), t)
        tube([(.03, -.262 * round_, .19), (.035, -.25, .29)], .012, mat(accent), t, False)
    torus(.145, .045, (0, 0, .49), sh, parent=t, scale=(1, .9, 1))
    return t


def beanie(h, colour):
    k = mat(colour)
    blob([((0, .04, .17), (.425, .41, .30)), ((0, .1, .3), (.30, .30, .22))], k, .022, 8, h)
    torus(.405, .062, (0, .035, .155), k, (-7, 0, 0), h, (1.03, .99, 1.1))
    ball(.1, (0, .14, .56), mat('cream'), parent=h)


def worker(root, f=0):
    w = empty((0, 0, 0), parent=root)
    skin = 'skinA'
    for k in (-1, 1):
        leg(w, (k * .13, 0, .50), (k * .15, -.02 + k * .05, .17), (0, -1, 0), 'teal', 'wood', k * 8)
    t = torso(w, 'cream', 'teal', -12)
    arm(t, (-.24, -.02, .38), (-.24, -.58, .20), (-.6, 0, -1), 'cream', skin)
    arm(t, (.24, -.02, .38), (.26, -.50, .80 + [0, .05, .1, .05][f % 4]), (1, 0, -.6), 'cream', skin)
    props.wrench(t, (.30, -.56, .95 + [0, .05, .1, .05][f % 4]), (25, [-34, -12, 14, -10][f % 4], 0), 1.5)
    worker_head(t, (-4, 0, -14))


def worker_head(t, rot):
    skin = 'skinA'
    h = head(t, (0, -.06, .86), rot, skin)
    face(h, skin)
    br = mat('hairA')
    blob([((k * .3, -.12, -.16), (.14, .2, .16)) for k in (-1, 1)] + [((k * .17, -.25, -.28), (.15, .13, .12)) for k in (-1, 1)] + [((0, -.28, -.32), (.16, .12, .11)), ((0, .12, -.1), (.42, .30, .3))], br, .02, 5, h)
    beanie(h, 'beanie')


def waiter(root, f=0):
    w = empty((0, 0, 0), parent=root)
    skin = 'skinB'
    for k in (-1, 1):
        leg(w, (k * .13, 0, .50), (k * .20, 0, .17), (0, -1, 0), 'denim', 'dark', k * 16)
    t = torso(w, 'denim', 'denim', 0, vest='lime')
    sw = math.sin(f / 8 * 2 * math.pi)
    for k in (-1, 1):
        hnd = (k * (.58 - .20 * sw), -.06, 1.18 + .12 * sw)
        arm(t, (k * .24, 0, .38), hnd, (k, 0, -.2), 'denim', skin, 'cream', rolled=False, reach=.48)
        props.paddle(t, (hnd[0], -.08, hnd[2] + .04), (0, k * (24 - 30 * sw), 0))
    waiter_head(t, (-14, -5, 0))


def waiter_head(t, rot):
    skin = 'skinB'
    h = head(t, (0, -.02, .86), rot, skin)
    face(h, skin)
    hm = mat('curls')
    curls = [((0, .10, .12), (.44, .38, .34))]
    for i in range(15):
        a = -.25 + i * (math.pi + .5) / 14
        curls.append(((.40 * math.cos(a), .04, .06 + .36 * math.sin(a)), .125))
    for i in range(7):
        a = .35 + i * (math.pi - .7) / 6
        curls.append(((.30 * math.cos(a), -.20, .16 + .17 * math.sin(a)), .115))
    blob(curls, hm, .018, 3, h)
    for k in (-1, 1):
        cyl(.135, .10, (k * .56, -.02, -.03), mat('teal'), (0, 90, 0), h)
        cyl(.10, .05, (k * .62, -.02, -.03), mat('cream'), (0, 90, 0), h)
    tube([(.57 * math.cos(a), .0, -.03 + .63 * math.sin(a)) for a in np.linspace(.18, math.pi - .18, 14)], .024, mat('dark'), h)


def rester(root, f=0):
    props.crate((0, .10, 0), 0, .78, .40, root)
    w = empty((0, 0, -.06), parent=root)
    skin = 'skinA'
    for k in (-1, 1):
        leg(w, (k * .15, -.10, .56), (k * .20, -.66, .24), (0, -.3, 1), 'olive', 'wood', k * 14)
    t = torso(w, 'rose', 'olive', 5, round_=1.12 + .03 * (f % 16 in range(3, 11)))
    arm(t, (-.25, 0, .36), (-.30, -.30, .02), (-1, .3, 0), 'rose', skin)
    arm(t, (.25, 0, .36), (.16, -.40, .30), (1, 0, -.6), 'rose', skin)
    props.mug(t, (.12, -.50, .27), (0, 0, 20), 'cherry')
    rester_head(t, .86 - .035 * (f % 16 in (0, 1, 2, 13, 14, 15)), (-12, 0, 4), True)


def rester_head(t, height, rot, shut):
    skin = 'skinA'
    h = head(t, (0, -.01, height), rot, skin)
    face(h, skin, shut=shut, moustache='hairC')
    gr = mat('hairC')
    blob([((k * .36, .10, -.02), (.13, .22, .2)) for k in (-1, 1)] + [((0, .2, 0), (.40, .25, .28))], gr, .02, 5, h)
    cap = mat('denim')
    blob([((0, .06, .22), (.43, .40, .24))], cap, .02, 5, h)
    blob([((0, -.36, .23), (.28, .19, .035), (-6, 0, 0))], cap, .014, 4, h)
    ball(.03, (0, .03, .445), cap, parent=h)


STRIDE = .25
STEP_LIFT = .13


def stride(root, f, cloth, boot):
    w = empty((0, 0, .035 * (f % 2)), parent=root)
    swing = [1, 0, -1, 0][f]
    for k in (-1, 1):
        raised = STEP_LIFT if f % 2 and k == f - 2 else 0
        leg(w, (k * .13, 0, .50), (k * .13, -k * swing * STRIDE, .17 + raised - .035 * (f % 2)), (0, -1, 0), cloth, boot, k * 4)
    return w, swing


def swinging_arm(t, side, swing, sleeve, skin, **look):
    hand_at = (side * .33, -.10 + side * swing * .26, .0 + .05 * abs(swing))
    return arm(t, (side * .25, 0, .38), hand_at, (side * .5, 1, 0), sleeve, skin, **look)


def worker_walk(root, f):
    w, swing = stride(root, f, 'teal', 'wood')
    t = torso(w, 'cream', 'teal', 5)
    for side in (-1, 1):
        swinging_arm(t, side, swing, 'cream', 'skinA')
    worker_head(t, (-8, 0, 0))


def waiter_walk(root, f):
    w, swing = stride(root, f, 'denim', 'dark')
    t = torso(w, 'denim', 'denim', 5, vest='lime')
    for side in (-1, 1):
        swinging_arm(t, side, swing, 'denim', 'skinB', glove='cream', rolled=False)
    waiter_head(t, (-8, 0, 0))


def rester_walk(root, f):
    w, swing = stride(root, f, 'olive', 'wood')
    t = torso(w, 'rose', 'olive', 5, round_=1.12)
    swinging_arm(t, -1, swing, 'rose', 'skinA')
    arm(t, (.25, 0, .36), (.16, -.40, .30), (1, 0, -.6), 'rose', 'skinA')
    props.mug(t, (.12, -.50, .27), (0, 0, 20), 'cherry')
    rester_head(t, .86, (-8, 0, 0), False)
