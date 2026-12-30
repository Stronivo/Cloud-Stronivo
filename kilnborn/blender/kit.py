"""Modelling kit for the KILNBORN meshes.

Everything is authored in Roblox space: studs, Y up, forward is -Z. Organic
shapes are carved from distance fields, leaves are real folded blades, and
every vertex carries its own colour, darkened where the shape shades itself.
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

V = lambda *a: np.array(a, float)
rng = np.random.default_rng(7)


def seed(n):
    global rng
    rng = np.random.default_rng(n)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def rgb(c):
    return np.array(c, float) / 255


def mix(a, b, t):
    t = np.clip(np.asarray(t, float), 0, 1)[..., None]
    return a * (1 - t) + b * t


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rot(x=0, y=0, z=0):
    """Roblox CFrame.fromEulerAnglesYXZ, in degrees."""
    x, y, z = map(math.radians, (x, y, z))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return ry @ rx @ rz


# Value noise -----------------------------------------------------------------
_lattice = np.random.default_rng(3).random((32, 32, 32)) * 2 - 1


def noise(p, scale=1.0, shift=0.0):
    q = np.asarray(p, float) / scale + 100.37 + shift * 7.13
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (
                    np.where(dx, f[..., 0], 1 - f[..., 0])
                    * np.where(dy, f[..., 1], 1 - f[..., 1])
                    * np.where(dz, f[..., 2], 1 - f[..., 2])
                )
                out = out + w * _lattice[(i[..., 0] + dx) % 32, (i[..., 1] + dy) % 32, (i[..., 2] + dz) % 32]
    return out


def fbm(p, scale=1.0, shift=0.0):
    return noise(p, scale, shift) * 0.6 + noise(p, scale / 2, shift + 1) * 0.28 + noise(p, scale / 4, shift + 2) * 0.12


# Meshes ----------------------------------------------------------------------
class Mesh:
    def __init__(self, v=None, f=None, n=None, c=None, t=None):
        self.v = np.zeros((0, 3)) if v is None else np.asarray(v, float)
        self.f = np.zeros((0, 3), int) if f is None else np.asarray(f, int)
        self.n = np.zeros_like(self.v) if n is None else np.asarray(n, float)
        self.c = np.ones_like(self.v) if c is None else np.asarray(c, float)
        # place in the texture; where it is missing the game projects one
        self.t = np.full((len(self.v), 2), np.nan) if t is None else np.asarray(t, float)

    def __add__(self, other):
        return join([self, other])

    def paint(self, fn):
        self.c = np.clip(fn(self.v, self.n), 0, 1)
        return self

    def move(self, at=(0, 0, 0), r=None, s=1.0):
        r = np.eye(3) if r is None else r
        return Mesh(self.v * s @ r.T + np.asarray(at, float), self.f, self.n @ r.T, self.c, self.t)

    def mirror(self):
        k = np.array([-1, 1, 1.0])
        return Mesh(self.v * k, self.f[:, ::-1], self.n * k, self.c, self.t)

    def flat(self):
        """Hard facets: every triangle gets its own corners."""
        v = self.v[self.f].reshape(-1, 3)
        t = v.reshape(-1, 3, 3)
        n = unit(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]))
        c = self.c[self.f].reshape(-1, 3)
        return Mesh(v, np.arange(len(v)).reshape(-1, 3), np.repeat(n, 3, 0), c, self.t[self.f].reshape(-1, 2))

    def smooth(self):
        t = self.v[self.f]
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        out = np.zeros_like(self.v)
        for k in range(3):
            np.add.at(out, self.f[:, k], n)
        self.n = unit(out)
        return self


def join(parts):
    v, f, n, c, t, base = [], [], [], [], [], 0
    for m in parts:
        v.append(m.v), n.append(m.n), c.append(m.c), t.append(m.t), f.append(m.f + base)
        base += len(m.v)
    return Mesh(*map(np.concatenate, (v, f, n, c, t))) if v else Mesh()


def to_blender(m, name="m"):
    """Roblox space to Blender's Z-up space."""
    me = bpy.data.meshes.new(name)
    v = np.stack([m.v[:, 0], -m.v[:, 2], m.v[:, 1]], 1)
    me.from_pydata(v.tolist(), [], m.f.tolist())
    me.update()
    return me


def decimate(m, target):
    if len(m.f) <= target:
        return m
    me = to_blender(m)
    ob = bpy.data.objects.new("d", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = target / len(m.f)
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new()
    bm.from_mesh(ev.to_mesh())
    bmesh.ops.triangulate(bm, faces=bm.faces)
    v = np.array([q.co[:] for q in bm.verts])
    f = np.array([[q.index for q in t.verts] for t in bm.faces])
    bm.free()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return Mesh(np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1), f)


def shade(meshes, reach, depth=0.55, rays=20, others=()):
    """Bakes self-shadowing of all given meshes into their vertex colours."""
    solid = join(list(meshes) + list(others))
    tree = BVHTree.FromPolygons(solid.v.tolist(), solid.f.tolist())
    k = np.arange(rays) + 0.5
    phi, z = k * 2.399963, 1 - k / rays
    r = np.sqrt(1 - z * z)
    dome = np.stack([r * np.cos(phi), r * np.sin(phi), z], 1)
    for m in meshes:
        n = unit(m.n)
        side = unit(np.cross(n, np.where(np.abs(n[:, :1]) < 0.8, [[1.0, 0, 0]], [[0, 1.0, 0]])))
        up = np.cross(n, side)
        for i in range(len(m.v)):
            basis = np.stack([side[i], up[i], n[i]])
            hits = 0
            start = Vector(m.v[i] + n[i] * reach * 0.03)
            for d in dome @ basis:
                hit = tree.ray_cast(start, Vector(d), reach)
                if hit[0] is not None:
                    hits += 1 - hit[3] / reach
            m.c[i] *= 1 - depth * min(1, hits / rays * 1.6)


# Distance fields -------------------------------------------------------------
def ell(c, r, q=None):
    c, r = np.asarray(c, float), np.asarray(r, float)

    def d(p):
        o = p - c
        if q is not None:
            o = o @ q
        k0 = np.linalg.norm(o / r, axis=-1)
        k1 = np.linalg.norm(o / (r * r), axis=-1)
        return np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -r.min())

    d.box = (c - r.max(), c + r.max()) if q is not None else (c - r, c + r)
    return d


def cone(a, b, ra, rb):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ba = b - a

    def d(p):
        pa = p - a
        h = np.clip(pa @ ba / max(ba @ ba, 1e-9), 0, 1)
        return np.linalg.norm(pa - h[..., None] * ba, axis=-1) - (ra + (rb - ra) * h)

    m = max(ra, rb)
    d.box = (np.minimum(a, b) - m, np.maximum(a, b) + m)
    return d


def box(c, half, r=0.1, q=None):
    c, half = np.asarray(c, float), np.asarray(half, float)

    def d(p):
        o = p - c
        if q is not None:
            o = o @ q
        e = np.abs(o) - half + r
        return np.linalg.norm(np.maximum(e, 0), axis=-1) + np.minimum(e.max(-1), 0) - r

    m = np.linalg.norm(half) if q is not None else half
    d.box = (c - m, c + m)
    return d


def _boxed(fn, parts, pad=0.0):
    fn.box = (np.min([p.box[0] for p in parts], 0) - pad, np.max([p.box[1] for p in parts], 0) + pad)
    return fn


def blend(k, *parts):
    def d(p):
        out = parts[0](p)
        for q in parts[1:]:
            e = q(p)
            h = np.maximum(k - np.abs(out - e), 0) / k
            out = np.minimum(out, e) - h * h * k / 4
        return out

    return _boxed(d, parts, k * 0.3)


def carve(k, a, *cuts):
    def d(p):
        out = a(p)
        for q in cuts:
            e = -q(p)
            h = np.maximum(k - np.abs(out - e), 0) / k
            out = np.maximum(out, e) + h * h * k / 4
        return out

    d.box = a.box
    return d


def rough(a, fn, pad=0.0):
    """Pushes the surface out by fn(p)."""
    d = lambda p: a(p) - fn(p)
    d.box = (a.box[0] - pad, a.box[1] + pad)
    return d


def path(points, radii, k=0.0):
    seg = [cone(points[i], points[i + 1], radii[i], radii[i + 1]) for i in range(len(points) - 1)]
    return seg[0] if len(seg) == 1 else blend(k or max(radii) * 0.4, *seg)


def curve(points, n):
    """Catmull-Rom through the points."""
    p = [np.asarray(q, float) for q in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for t in np.linspace(0, len(p) - 3, n):
        i = min(int(t), len(p) - 4)
        u, a, b, c, d = t - i, p[i], p[i + 1], p[i + 2], p[i + 3]
        out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u**3))
    return np.array(out)


def carved(sdf, tris, res=52):
    """Surface nets over the field, thinned to about `tris` triangles."""
    lo, hi = sdf.box
    h = (hi - lo).max() / res
    lo, hi = lo - 2.5 * h, hi + 2.5 * h
    n = np.ceil((hi - lo) / h).astype(int) + 1
    axes = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    g = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    if res < 60:
        val = sdf(g.reshape(-1, 3)).reshape(n)
    else:  # a rough look first, then only the points near the surface
        near = [np.minimum(np.round(np.arange(k) / 4).astype(int), (k - 1) // 4) for k in n]
        few = g[::4, ::4, ::4]
        val = sdf(few.reshape(-1, 3)).reshape(few.shape[:3])[np.ix_(*near)]
        close = np.abs(val) < 7 * h
        val[close] = sdf(g[close])
    val = np.where(np.abs(val) < 1e-7, 1e-7, val)
    total, count = np.zeros((*(n - 1), 3)), np.zeros(n - 1)
    corner = lambda o: val[o[0] : n[0] - 1 + o[0], o[1] : n[1] - 1 + o[1], o[2] : n[2] - 1 + o[2]]
    for axis in range(3):
        for a in (0, 1):
            for b in (0, 1):
                o = [0, 0, 0]
                o[(axis + 1) % 3], o[(axis + 2) % 3] = a, b
                e = list(o)
                e[axis] = 1
                x, y = corner(o), corner(e)
                cross = (x < 0) != (y < 0)
                t = np.where(cross, x / np.where(cross, x - y, 1), 0)
                pos = np.zeros((*x.shape, 3))
                pos[...] = o
                pos[..., axis] += t
                total += pos * cross[..., None]
                count += cross
    used = count > 0
    index = -np.ones(n - 1, int)
    index[used] = np.arange(used.sum())
    cell = np.stack(np.nonzero(used), -1)
    verts = lo + (cell + total[used] / count[used][:, None]) * h
    quads = []
    for axis in range(3):
        a, b = (axis + 1) % 3, (axis + 2) % 3
        s0, s1 = [slice(None)] * 3, [slice(None)] * 3
        s0[axis], s1[axis] = slice(0, -1), slice(1, None)
        x, y = val[tuple(s0)], val[tuple(s1)]
        where = np.stack(np.nonzero((x < 0) != (y < 0)), -1)
        flip = x[tuple(where.T)] < 0
        ok = (where[:, a] > 0) & (where[:, b] > 0) & (where[:, a] < n[a] - 1) & (where[:, b] < n[b] - 1)
        where, flip = where[ok], flip[ok]
        ring = []
        for da, db in ((1, 1), (0, 1), (0, 0), (1, 0)):
            w = where.copy()
            w[:, a] -= da
            w[:, b] -= db
            ring.append(index[tuple(w.T)])
        ring = np.stack(ring, 1)
        ring[~flip] = ring[~flip][:, ::-1]
        quads.append(ring)
    q = np.concatenate(quads)
    m = decimate(Mesh(verts, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])), tris)
    e = h * 0.6
    grad = np.stack([sdf(m.v + np.eye(3)[i] * e) - sdf(m.v - np.eye(3)[i] * e) for i in range(3)], -1)
    m.n = unit(grad)
    m.c = np.ones_like(m.v)
    return m


# Growing things --------------------------------------------------------------
def tube(points, radii, sides=9, bumps=None, cap=True, grain=None):
    """A skin around a line; bumps(angle, t, p) scales the radius. With `grain`
    (studs per repeat) it also carries a place in a tiling texture."""
    p = np.asarray(points, float)
    r = np.asarray(radii, float)
    k = len(p)
    d = unit(np.gradient(p, axis=0))
    side = unit(np.cross(d[0], [0.31, 0.2, 0.93]))
    v = []
    for i in range(k):
        side = unit(side - d[i] * (side @ d[i]))
        up = np.cross(d[i], side)
        a = np.arange(sides + 1) / sides * 2 * math.pi  # the last corner closes the seam
        ring = np.cos(a)[:, None] * side + np.sin(a)[:, None] * up
        rr = r[i] * (bumps(a, i / (k - 1), p[i]) if bumps else np.ones(sides + 1))
        v.append(p[i] + ring * rr[:, None])
    v = np.concatenate(v)
    f = []
    for i in range(k - 1):
        for j in range(sides):
            a, b = i * (sides + 1) + j, i * (sides + 1) + j + 1
            f += [[a, b, b + sides + 1], [a, b + sides + 1, a + sides + 1]]
    if cap:
        v = np.concatenate([v, [p[-1] + d[-1] * r[-1] * 0.6]])
        f += [[(k - 1) * (sides + 1) + j, (k - 1) * (sides + 1) + j + 1, len(v) - 1] for j in range(sides)]
    m = Mesh(v, f).smooth()
    first = np.arange(k) * (sides + 1)
    m.n[first] = m.n[first + sides] = unit(m.n[first] + m.n[first + sides])
    if grain:
        around = max(1, round(2 * math.pi * float(np.mean(r)) / grain))
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        u, w = np.meshgrid(np.arange(sides + 1) / sides * around, -far / grain)
        m.t = np.stack([u.ravel(), w.ravel()], 1)
        if cap:
            m.t = np.concatenate([m.t, [[around / 2, -(far[-1] + r[-1]) / grain]]])
    return m


def blades(at, along, up, length, width, normal, base, tip, fold=0.25, bend=0.0):
    """Many small leaves at once: four corners folded along the rib."""
    at, along = np.asarray(at, float), unit(along)
    side = unit(np.cross(along, up))
    lift = np.cross(side, along)
    length, width = np.asarray(length)[:, None], np.asarray(width)[:, None]
    mid = at + along * length * 0.45
    left = mid - side * width / 2 + lift * width * fold
    right = mid + side * width / 2 + lift * width * fold
    end = at + along * length - lift * length * bend
    k = len(at)
    v = np.stack([at, left, end, right], 1).reshape(-1, 3)
    i = np.arange(k)[:, None] * 4
    f = np.concatenate([i + [0, 2, 1], i + [0, 3, 2]])
    c = np.stack([base, mix(base, tip, np.full(k, 0.5)), tip, mix(base, tip, np.full(k, 0.5))], 1).reshape(-1, 3)
    n = np.repeat(unit(normal), 4, 0)
    return Mesh(v, f, n, c)


def frond(root, turn, lean, length, width, droop, steps=6, wave=0.0, rib=0.06, shape=None, colors=None, notch=0.0, cell=None):
    """One large leaf: a ribbed blade arching out of `root`."""
    t = np.linspace(0, 1, steps + 1)
    a = math.radians(turn)
    out = V(math.sin(a), 0, math.cos(a))
    ang = math.radians(lean) + t * math.radians(droop)
    d = np.sin(ang)[:, None] * out + np.cos(ang)[:, None] * V(0, 1, 0)
    spine = np.asarray(root, float) + np.concatenate([[V(0, 0, 0)], np.cumsum((d[1:] + d[:-1]) / 2, 0)]) * length / steps
    side = np.cross(V(0, 1, 0), out)
    up = np.cross(d, side)
    w = width / 2 * (shape(t) if shape else np.sin(np.pi * np.clip(t * 0.94 + 0.06, 0, 1)) ** 0.75)
    if notch:
        w = w * (1 - notch * (np.arange(steps + 1) % 2))
    ripple = wave * width * np.sin(t * 9 + turn)
    l = spine - side * w[:, None] + up * (w * 0.32 + ripple)[:, None]
    r = spine + side * w[:, None] + up * (w * 0.32 - ripple)[:, None]
    v = np.concatenate([l, spine, r])
    k = steps + 1
    f = []
    for i in range(steps):
        f += [[i, i + k, i + k + 1], [i, i + k + 1, i + 1], [i + k, i + 2 * k, i + 2 * k + 1], [i + k, i + 2 * k + 1, i + k + 1]]
    edge, vein, tip = colors
    e = mix(edge, tip, t**1.6)
    c = np.concatenate([e, mix(vein, tip, t * 0.6), e])
    m = Mesh(v, f, np.concatenate([up * 0.8 - side * 0.35, up, up * 0.8 + side * 0.35]), c)
    m.n = unit(m.n)
    if cell:
        x0, y0, x1, y1 = cell
        m.t = np.stack([np.repeat([x0, (x0 + x1) / 2, x1], k), np.tile(y1 + (y0 - y1) * t, 3)], 1)
    if rib:
        m = m + tube(spine - up * rib * width * 0.3, rib * width * (1.1 - t) + 0.02, 4).paint(lambda p, n: np.tile(vein, (len(p), 1)))
    return m


def blob(c, r, detail=2, bump=0.2, scale=None):
    """A rounded lump with noise, for leaf cores and pebbles."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1)
    v = np.array([q.co[:] for q in bm.verts])
    f = np.array([[q.index for q in t.verts] for t in bm.faces])
    bm.free()
    r = np.broadcast_to(np.asarray(r, float), 3)
    w = v * (1 + bump * fbm(v * r + c, scale or r.max() * 0.7)[:, None])
    return Mesh(w * r + np.asarray(c, float), f).smooth()


def cards(at, along, face, size, cells, normal, bend=0.18):
    """Painted twigs: bent sheets that start at `at` and grow `along`, looking
    toward `face`. `cells` are (x0, y0, x1, y1) places in the leaf sheet."""
    along = unit(along)
    side = unit(np.cross(along, face))
    lift = np.cross(side, along)
    size = np.asarray(size, float)[:, None]
    k = len(at)
    rows = []
    for t, up in ((0.0, 0.0), (0.55, bend), (1.0, 0.0)):
        spine = at + along * size * t + lift * size * up
        rows += [spine - side * size / 2, spine + side * size / 2]
    v = np.stack(rows, 1).reshape(-1, 3)
    i = np.arange(k)[:, None] * 6
    f = np.concatenate([i + [0, 1, 3], i + [0, 3, 2], i + [2, 3, 5], i + [2, 5, 4]])
    c = np.asarray(cells, float)
    flip = rng.random(k) < 0.5
    x0, x1 = np.where(flip, c[:, 2], c[:, 0]), np.where(flip, c[:, 0], c[:, 2])
    y0, y1 = c[:, 1], c[:, 3]
    mid = y1 + (y0 - y1) * 0.55
    uv = np.stack([x0, y1, x1, y1, x0, mid, x1, mid, x0, y0, x1, y0], 1).reshape(-1, 2)
    # the corners lean outward a little, so a sheet shades like a tuft
    n = np.repeat(unit(normal), 6, 0) + unit(v - np.repeat(at, 6, 0) + 1e-6) * 0.35
    return Mesh(v, f, unit(n), None, uv)


def cell(col, row, wide=0.25, tall=0.25, inset=0.004):
    return (col * 0.25 + inset, row * 0.25 + inset, col * 0.25 + wide - inset, row * 0.25 + tall - inset)


# canopy sheet: light, middle, shaded twigs and the dark inside of a crown
TWIGS = {
    "moss": ((0, 0), (1, 0), (2, 0), (3, 2)),
    "deep": ((0, 1), (1, 1), (2, 1), (3, 2)),
    "red": ((0, 2), (1, 2), (2, 2), (3, 3)),
    "gold": ((0, 3), (1, 3), (2, 3), (2, 3)),
    "cream": ((3, 0), (3, 0), (3, 1), (3, 1)),
}


def crown(c, r, twig, palette, thick=2.6, droop=0.25):
    """A mass of leaves: an outer coat of twigs around darker ones."""
    c, r = np.asarray(c, float), np.broadcast_to(np.asarray(r, float), 3)
    p = 1.6
    area = 4 * math.pi * (((r[0] * r[1]) ** p + (r[0] * r[2]) ** p + (r[1] * r[2]) ** p) / 3) ** (1 / p)
    out = []
    for reach, share, inside in ((0.86, 1.0, False), (0.5, 0.3, True)):
        count = max(6, int(area * thick / twig**2 * share))
        k = np.arange(count) + 0.5
        y = 1 - 2 * k / count
        phi = k * 2.399963 + rng.uniform(0, 6)
        s = np.sqrt(1 - y * y)
        d = unit(np.stack([s * np.cos(phi), y, s * np.sin(phi)], 1) + rng.normal(0, 0.16, (count, 3)))
        lump = 1 + 0.24 * fbm(d * r + c, r.max() * 0.7)
        size = twig * rng.uniform(0.75, 1.25, count) * (1.25 if inside else 1)
        along = unit(d * V(1, 0.7, 1) * 0.75 + unit(np.cross(d, rng.normal(0, 1, (count, 3)))) * 0.85 + V(0, -droop, 0))
        at = c + d * r * (lump * reach * rng.uniform(0.85, 1.05, count))[:, None] - along * size[:, None] * 0.45
        tone = d[:, 1] * 0.6 + rng.normal(0, 0.4, count)
        pick = np.full(count, 3) if inside else np.where(tone > 0.2, 0, np.where(tone > -0.35, 1, 2))
        places = np.array([cell(*TWIGS[palette][q]) for q in pick])
        out.append(cards(at, along, d + V(0, 0.4, 0), size, places, d + V(0, 0.45, 0)))
    return join(out)


def clump(c, r, count, leaf, palette, droop=0.35, core=True, detail=2, fold=0.25, spread=0.55):
    """A mass of leaves around a dark core. Leaves borrow the clump's normals,
    so the whole mass catches light like one soft shape."""
    c, r = np.asarray(c, float), np.broadcast_to(np.asarray(r, float), 3)
    dark, body, light, accent = [rgb(q) for q in palette]
    k = np.arange(count) + 0.5
    y = 1 - 2 * k / count
    phi = k * 2.399963 + rng.uniform(0, 6)
    s = np.sqrt(1 - y * y)
    d = np.stack([s * np.cos(phi), y, s * np.sin(phi)], 1) + rng.normal(0, 0.13, (count, 3))
    d = unit(d)
    lump = 1 + 0.2 * fbm(d * r + c, r.max() * 0.7)
    at = c + d * r * (lump * rng.uniform(0.8, 1.03, count))[:, None]
    along = unit(d * spread + np.cross(d, rng.normal(0, 1, (count, 3))) * 0.8 + V(0, -droop, 0))
    size = leaf * rng.uniform(0.7, 1.25, count)
    h = np.clip(d[:, 1] * 0.5 + 0.5 + rng.normal(0, 0.13, count), 0, 1)
    tone = np.where((h < 0.5)[:, None], mix(dark, body, h * 2), mix(body, light, h * 2 - 1))
    tone = np.where((rng.random(count) < 0.06)[:, None], accent, tone)
    m = blades(at, along, d + V(0, 0.35, 0), size, size * rng.uniform(0.42, 0.58, count), d + V(0, 0.3, 0),
               np.clip(tone * 0.72, 0, 1), np.clip(tone * 1.12, 0, 1), fold, 0.12)
    if core:
        inner = blob(c, r * 0.8, detail, 0.2, r.max() * 0.7)
        inner.paint(lambda p, n: mix(dark * 0.85, body * 0.8, n[:, 1] * 0.5 + 0.4))
        m = m + inner
    return m
