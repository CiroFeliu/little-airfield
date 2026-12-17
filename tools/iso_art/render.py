import math
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from palette import EMPTY, INK, MASK, RAMP, SHADOW, bayer

PPU = 15
PITCH = math.radians(30)
BACK = np.array([0, -math.cos(PITCH), math.sin(PITCH)])
RIGHT = np.array([1, 0, 0])
UP = np.cross(BACK, RIGHT)
SUN = Vector((-.62, -.42, .66)).normalized()
SAMPLES = 4
GLOWING = {'lamp', 'window'}


def project(point, width, anchor):
    p = np.array(point)
    return width / 2 + p @ RIGHT * PPU, anchor - p @ UP * PPU


def triangles():
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    points, tris, ramps, normals, offset = [], [], [], [], 0
    for o in bpy.context.scene.objects:
        if o.type not in ('MESH', 'CURVE'):
            continue
        e = o.evaluated_get(graph)
        me = e.to_mesh()
        me.calc_loop_triangles()
        world = np.array(o.matrix_world)
        v = np.empty(len(me.vertices) * 3)
        n = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get('co', v)
        me.vertices.foreach_get('normal', n)
        v = v.reshape(-1, 3) @ world[:3, :3].T + world[:3, 3]
        n = n.reshape(-1, 3) @ np.linalg.inv(world[:3, :3])
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        t = np.empty(len(me.loop_triangles) * 3, int)
        k = np.empty(len(me.loop_triangles), int)
        me.loop_triangles.foreach_get('vertices', t)
        me.loop_triangles.foreach_get('material_index', k)
        t = t.reshape(-1, 3)
        names = [m.name for m in me.materials]
        points.append(v)
        tris.append(t + offset)
        ramps += [names[min(i, len(names) - 1)] for i in k]
        normals.append(n[t].mean(1))
        offset += len(v)
        e.to_mesh_clear()
    return np.vstack(points), np.vstack(tris), ramps, np.vstack(normals)


def cells(a, height, width):
    s = SAMPLES
    return a.reshape(height, s, width, s, *a.shape[2:]).swapaxes(1, 2).reshape(height, width, s * s, *a.shape[2:])


def render(size, anchor, ambient=.20, dither=.5, crease=.35):
    width, height = size
    points, tris, ramps, normals = triangles()
    tree = BVHTree.FromPolygons([Vector(v) for v in points], tris.tolist(), all_triangles=True)
    names = sorted(set(ramps))
    ramp_of = np.array([names.index(r) for r in ramps])
    shape = (height * SAMPLES, width * SAMPLES)
    ramp, depth, sun = np.full(shape, -1), np.full(shape, 1e3), np.zeros(shape)
    normal, shade = np.zeros((*shape, 3)), np.zeros(shape)
    look, overhead = Vector(-BACK), Vector((0, 0, 1))
    for j in range(shape[0]):
        for i in range(shape[1]):
            u = ((i + .5) / SAMPLES - width / 2) / PPU
            v = (anchor - (j + .5) / SAMPLES) / PPU
            start = Vector(RIGHT * u + UP * v + BACK * 40)
            hit, _, face, distance = tree.ray_cast(start, look)
            if hit is None:
                ground = start + look * (start.z / BACK[2])
                above = tree.ray_cast(ground + overhead * .002, overhead)[2]
                shade[j, i] = above is not None and ramps[above] != MASK
                continue
            n = Vector(normals[face])
            if n.dot(look) > 0:
                n = -n
            ramp[j, i], depth[j, i], normal[j, i] = ramp_of[face], distance, n
            lit = max(n.dot(SUN), 0)
            if lit and tree.ray_cast(hit + n * .02 + SUN * .02, SUN)[0] is None:
                sun[j, i] = lit
    ramp, depth, sun, normal, shade = (cells(a, height, width) for a in (ramp, depth, sun, normal, shade))
    out = np.full((height, width), EMPTY)
    material = np.full((height, width), -1)
    near = np.full((height, width), 1e3)
    threshold = bayer(height, width)
    for j in range(height):
        for i in range(width):
            hit = ramp[j, i] >= 0
            if hit.sum() < SAMPLES * SAMPLES / 2:
                continue
            k = np.bincount(ramp[j, i][hit]).argmax()
            same = ramp[j, i] == k
            material[j, i], near[j, i] = k, np.median(depth[j, i][same])
            if names[k] == MASK:
                continue
            n = normal[j, i][same].mean(0)
            tones = RAMP[names[k]]
            light = ambient + .16 * n[2] - .10 * n[0] + .64 * sun[j, i][same].mean()
            if names[k].startswith('skin'):
                light += .16
            if names[k] in GLOWING:
                light = .72
            tone = min(max(light, 0), .999) * (len(tones) - 1) + .55 + (threshold[j, i] - .5) * dither
            out[j, i] = tones[int(min(max(tone, 0), len(tones) - 1))]
    masked = names.index(MASK) if MASK in names else None
    for j in range(height):
        for i in range(width):
            if material[j, i] == masked:
                continue
            for y, x in ((j, i + 1), (j + 1, i), (j, i - 1), (j - 1, i)):
                if not (0 <= y < height and 0 <= x < width) or material[y, x] in (-1, masked):
                    continue
                if material[j, i] < 0:
                    out[j, i] = INK
                elif near[y, x] - near[j, i] < -crease:
                    out[j, i] = RAMP[names[material[j, i]]][0]
    shadow = np.where(shade.mean(2) > .5, SHADOW, EMPTY)
    return out, shadow, [names[m] if m >= 0 else '' for m in material.ravel()]
