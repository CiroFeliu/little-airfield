import bpy, math, random
import numpy as np
from mathutils import Vector, Euler

PLATES = []


def mat(ramp):
    return bpy.data.materials.get(ramp) or bpy.data.materials.new(ramp)


def link(o, parent=None):
    bpy.context.scene.collection.objects.link(o)
    if parent:
        o.parent = parent
    return o


def empty(loc=(0, 0, 0), rot=(0, 0, 0), parent=None, scale=1):
    o = link(bpy.data.objects.new('e', None), parent)
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    o.scale = (scale,) * 3
    return o


def lettered(parent, half, loc, right, up, ink):
    points = [empty(q, parent=parent) for q in (loc, Vector(loc) + Vector(right), Vector(loc) + Vector(up))]
    PLATES.append((points, half / Vector(right).length, ink))


def signboard(root, width, height, loc, ramp, ink, cell):
    board = empty(loc, parent=root)
    box((width + .2, .08, height + .2), (0, 0, 0), mat('cream'), .02, parent=board, seg=1)
    box((width, .06, height), (0, -.04, 0), mat(ramp), .005, parent=board, seg=1)
    lettered(board, width / 2 - .1, (0, -.07, 0), (cell[0], 0, 0), (0, 0, cell[1]), ink)


def mesh(verts, faces, mats, idx=None, parent=None, smooth=True, loc=(0, 0, 0), rot=(0, 0, 0)):
    me = bpy.data.meshes.new('m')
    me.from_pydata(verts, [], faces)
    for m in (mats if isinstance(mats, (list, tuple)) else [mats]):
        me.materials.append(m)
    if idx is not None:
        me.polygons.foreach_set('material_index', idx)
    me.polygons.foreach_set('use_smooth', [smooth] * len(me.polygons))
    me.update()
    o = link(bpy.data.objects.new('m', me), parent)
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return o


def box(size, loc, m, r=.04, rot=(0, 0, 0), parent=None, seg=4):
    x, y, z = (s / 2 for s in size)
    v = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    o = mesh(v, f, m, parent=parent, loc=loc, rot=rot)
    b = o.modifiers.new('b', 'BEVEL')
    b.width = min(r, min(size) * .49)
    b.segments = seg
    b.limit_method = 'NONE'
    return o


def lathe(profile, loc, m, rot=(0, 0, 0), parent=None, seg=48, scale=(1, 1, 1)):
    v, f = [], []
    n = len(profile)
    for i in range(seg):
        a = 2 * math.pi * i / seg
        v += [(r * math.cos(a), r * math.sin(a), z) for r, z in profile]
    for i in range(seg):
        j = (i + 1) % seg
        for k in range(n - 1):
            f.append((i * n + k, j * n + k, j * n + k + 1, i * n + k + 1))
    o = mesh(v, f, m, parent=parent, loc=loc, rot=rot)
    o.scale = scale
    e = o.modifiers.new('w', 'WELD')
    e.merge_threshold = .0005
    b = o.modifiers.new('b', 'BEVEL')
    b.width = .012
    b.segments = 3
    b.angle_limit = math.radians(40)
    return o


def cyl(r, h, loc, m, rot=(0, 0, 0), parent=None, r2=None, seg=40):
    r2 = r if r2 is None else r2
    return lathe([(0, -h / 2), (r, -h / 2), (r2, h / 2), (0, h / 2)], loc, m, rot, parent, seg)


def ball(r, loc, m, scale=(1, 1, 1), rot=(0, 0, 0), parent=None, seg=40):
    p = [(r * math.sin(math.pi * i / 24), -r * math.cos(math.pi * i / 24)) for i in range(25)]
    o = lathe(p, loc, m, rot, parent, seg, scale)
    o.modifiers.clear()
    return o


def torus(R, r, loc, m, rot=(0, 0, 0), parent=None, scale=(1, 1, 1)):
    p = [(R + r * math.cos(2 * math.pi * i / 20), r * math.sin(2 * math.pi * i / 20)) for i in range(21)]
    o = lathe(p, loc, m, rot, parent, 56, scale)
    o.modifiers.clear()
    return o


def tube(points, radii, m, parent=None, smooth=True, cyclic=False):
    cu = bpy.data.curves.new('c', 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = 1
    cu.bevel_resolution = 8
    cu.use_fill_caps = True
    s = cu.splines.new('NURBS' if smooth else 'POLY')
    s.points.add(len(points) - 1)
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * len(points)
    for p, q, r in zip(s.points, points, radii):
        p.co = (*q, 1)
        p.radius = r
    if smooth:
        s.order_u = min(4, len(points))
        s.use_endpoint_u = True
        s.resolution_u = 12
    s.use_cyclic_u = cyclic
    cu.materials.append(m)
    return link(bpy.data.objects.new('c', cu), parent)


def blob(parts, m, voxel=.022, smooth=8, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), paint=None, mats=None):
    v, f = [], []
    for p in parts:
        c, r = p[0], p[1]
        r = (r, r, r) if not isinstance(r, (tuple, list)) else r
        e = Euler([math.radians(a) for a in (p[2] if len(p) > 2 else (0, 0, 0))])
        b = len(v)
        N, M = 16, 24
        for i in range(N + 1):
            t = math.pi * i / N
            for j in range(M):
                a = 2 * math.pi * j / M
                q = Vector((r[0] * math.sin(t) * math.cos(a), r[1] * math.sin(t) * math.sin(a), r[2] * math.cos(t)))
                q.rotate(e)
                v.append(tuple(q + Vector(c)))
        for i in range(N):
            for j in range(M):
                k = (j + 1) % M
                f.append((b + i * M + j, b + (i + 1) * M + j, b + (i + 1) * M + k, b + i * M + k))
    o = mesh(v, f, mats or m, parent=parent, loc=loc, rot=rot)
    w = o.modifiers.new('w', 'WELD')
    w.merge_threshold = .0005
    r = o.modifiers.new('r', 'REMESH')
    r.mode = 'VOXEL'
    r.voxel_size = voxel
    r.use_smooth_shade = True
    s = o.modifiers.new('s', 'SMOOTH')
    s.iterations = smooth
    s.factor = .5
    if paint:
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
        o.modifiers.clear()
        o.data = me
        me.materials.clear()
        for q in mats:
            me.materials.append(q)
        me.polygons.foreach_set('material_index', [paint(*p.center) for p in me.polygons])
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    return o


def spline(keys, n):
    k = np.array(keys, float)
    t = np.r_[0, np.cumsum(np.abs(np.diff(k[:, 0])) + 1e-6)]
    d = np.gradient(k, t, axis=0)
    s = np.linspace(0, t[-1], n)
    i = np.clip(np.searchsorted(t, s, 'right') - 1, 0, len(t) - 2)
    h = (t[i + 1] - t[i])[:, None]
    u = ((s - t[i])[:, None]) / h
    return (2 * u**3 - 3 * u**2 + 1) * k[i] + (u**3 - 2 * u**2 + u) * h * d[i] + (3 * u**2 - 2 * u**3) * k[i + 1] + (u**3 - u**2) * h * d[i + 1]


def loft(grid, mats, paint=None, parent=None, caps=True):
    g = np.asarray(grid, float)
    N, M, _ = g.shape
    du = np.gradient(g, axis=0)
    dv = np.roll(g, -1, 1) - np.roll(g, 1, 1)
    nrm = np.cross(dv, du)
    nrm /= np.linalg.norm(nrm, axis=2, keepdims=True) + 1e-9
    centre = g.mean(1, keepdims=True)
    if (nrm * (g - centre)).sum() < 0:
        nrm = -nrm
    base = g.copy()
    if paint:
        depth = np.array([[paint(p, q)[1] for p, q in zip(r, s)] for r, s in zip(base, nrm)])
        g = g + nrm * depth[..., None]
    v = g.reshape(-1, 3).tolist()
    f, idx = [], []
    for i in range(N - 1):
        for j in range(M):
            k = (j + 1) % M
            c = (base[i, j] + base[i + 1, j] + base[i, k] + base[i + 1, k]) / 4
            m = paint(c, nrm[i, j])[0] if paint else 0
            if m < 0:
                continue
            f.append((i * M + j, i * M + k, (i + 1) * M + k, (i + 1) * M + j))
            idx.append(m)
    if caps:
        for i in (0, N - 1):
            f.append([i * M + j for j in range(M)])
            idx.append(0)
    return mesh(v, f, mats, idx, parent)


def rrect(x, y, cx, cy, hx, hy, r):
    qx, qy = abs(x - cx) - hx + r, abs(y - cy) - hy + r
    return math.hypot(max(qx, 0), max(qy, 0)) + min(max(qx, qy), 0) - r


def ik(a, b, l1, l2, bend):
    a, b, bend = Vector(a), Vector(b), Vector(bend)
    d = b - a
    L = min(d.length, (l1 + l2) * .999)
    d.normalize()
    b = a + d * L
    x = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    h = math.sqrt(max(l1 * l1 - x * x, 0))
    p = bend - d * bend.dot(d)
    p.normalize()
    return a + d * x + p * h, b
