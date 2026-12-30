"""Houses, stalls, kilns and rafts: timber, wicker, thatch, brick and cloth.

Footprints, floor heights and lamps match the plain shapes in
src/shared/Models.luau. The front of a building looks to -Z.
"""
import math

import numpy as np

import kit
from kit import Mesh, blob, curve, fbm, join, mix, noise, rgb, rot, shade, step, tube, unit
from plants import Piece

BUILDINGS = {}
WOOD, WOOD2 = rgb((112, 78, 54)), rgb((74, 52, 40))
STRAW, STRAW2 = rgb((186, 150, 92)), rgb((120, 92, 58))
REED = rgb((176, 136, 86))
ROPE = rgb((170, 138, 92))
RUST, TEAL, OCHRE, BONE = rgb((150, 66, 42)), rgb((48, 112, 118)), rgb((190, 130, 58)), rgb((206, 192, 166))
BRICK, SOOT, STONE = rgb((150, 84, 62)), rgb((62, 54, 54)), rgb((128, 120, 114))
FIRE = (255, 150, 66)
V = lambda *a: np.array(a, float)
# skin, studs a repeat, solid, material
KINDS = {
    "wood": ("wood", 3.0, True, "Wood"), "trim": ("wood", 3.0, False, "Wood"), "deck": ("wood", 3.0, True, "WoodPlanks"), "hull": ("wood", 3.0, True, "Wood"), "wicker": ("weave", 3.0, True, "Fabric"),
    "thatch": ("fur", 2.4, False, "Fabric"), "rope": ("", 1, False, "Fabric"), "cloth": ("cloth", 3.0, False, "Fabric"),
    "brick": ("brick", 6.0, True, "Brick"), "stone": ("rock", 6.0, True, "Slate"), "pots": ("glaze", 1.6, False, "Marble"),
    "gold": ("gold", 1.2, False, "Metal"), "dark": ("", 1, False, "Slate"), "glow": ("", 1, False, "Neon"),
}


def building(fn):
    def made(variant=0):
        kit.seed(sum(map(ord, fn.__name__)))
        out = Site()
        fn(out)
        return out.pieces()

    BUILDINGS[fn.__name__] = (made, {})
    return fn


class Site:
    def __init__(self):
        self.parts, self.lamps = {}, []

    def add(self, kind, *meshes):
        self.parts.setdefault(kind, []).extend(meshes)

    def lantern(self, at, size=1.0, reach=22, drop=0.0):
        """A paper bulb in a wicker cage under a little hat, on `drop` of rope."""
        at = V(*at)
        self.add("trim", lathe([(0.02, 0.62), (0.34, 0.5), (0.3, 0.56), (0.05, 0.74)], 12).move(at, s=size).paint(timber))
        for q in np.linspace(0, 2 * math.pi, 7)[:-1]:
            ring = [(math.cos(q) * r, y, math.sin(q) * r) for r, y in ((0.22, 0.52), (0.46, 0.2), (0.46, -0.25), (0.16, -0.62))]
            self.add("trim", tube(at + np.array(ring) * size, [0.035 * size] * 4, 5).paint(timber))
        if drop:
            self.add("rope", rope([at + V(0, 0.7, 0) * size, at + V(0, 0.7 * size + drop, 0)], 0.05))
        self.lamps.append((ball(at, V(0.37, 0.5, 0.37) * size, (255, 142, 58)), (tuple(at), FIRE, reach)))

    def pieces(self):
        meshes = {kind: join(parts) for kind, parts in self.parts.items()}
        lit = [m for kind, m in meshes.items() if kind != "glow"]
        shade(lit, 5.0, 0.6, 9)
        out = {}
        for kind, m in meshes.items():
            skin, grain, solid, material = KINDS[kind]
            out[kind.capitalize()] = Piece(m, material, solid=solid, glow=kind == "glow", skin=skin, grain=grain, shine=0.04 if kind == "pots" else 0)
        for i, (m, light) in enumerate(self.lamps):
            out[f"Lamp{i + 1}"] = Piece(m, "Neon", glow=True, light=light)
        return out


# Parts -----------------------------------------------------------------------
def tone(a, b, scale=1.3, depth=1.0):
    return lambda p, n: mix(a, b, (fbm(p, scale) + 0.35) * depth)


timber = lambda p, n: mix(WOOD, WOOD2, 0.5 + fbm(p * V(1, 0.35, 1), 0.9)) * (0.92 + 0.1 * noise(p, 0.3)[:, None])
plain = lambda c: lambda p, n: np.tile(c if isinstance(c, np.ndarray) else rgb(c), (len(p), 1)) * (0.93 + 0.1 * noise(p, 0.4)[:, None])


def ball(at, size, color):
    return blob(at, np.asarray(size, float), 2, 0).paint(lambda p, n: np.tile(rgb(color), (len(p), 1)))


def lathe(profile, sides=28, grain=0.0, bump=None):
    """A round body from (radius, height) going up the outside."""
    r, y = np.array(profile, float).T
    a = np.arange(sides + 1) / sides * 2 * math.pi
    k = len(r)
    rr = np.repeat(r[:, None], sides + 1, 1)
    yy = np.repeat(y[:, None], sides + 1, 1)
    if bump:
        rr, yy = bump(a[None], rr, yy)
    v = np.stack([rr * np.cos(a), yy, rr * np.sin(a)], 2).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(k - 1), np.arange(sides), indexing="ij")
    q = (i * (sides + 1) + j).ravel()
    up = q + sides + 1
    m = Mesh(v, np.concatenate([np.stack([q, up, q + 1], 1), np.stack([q + 1, up, up + 1], 1)])).smooth()
    first = np.arange(k) * (sides + 1)
    m.n[first] = m.n[first + sides] = unit(m.n[first] + m.n[first + sides])
    if grain:
        far = np.concatenate([[0], np.cumsum(np.hypot(np.diff(r), np.diff(y)))])
        around = max(1, round(2 * math.pi * r.max() / grain))
        u, w = np.meshgrid(a / (2 * math.pi) * around, -far / grain)
        m.t = np.stack([u.ravel(), w.ravel()], 1)
    return m


def beam(a, b, r=0.3, sides=8, bend=0.02, grain=3.0):
    """A trimmed trunk, thicker at the foot, closed at both ends."""
    a, b = V(*a), V(*b)
    mid = (a + b) / 2 + kit.rng.normal(0, bend, 3) * np.linalg.norm(b - a)
    wave = kit.rng.uniform(0, 6)
    knots = lambda q, t, p: 1 + 0.05 * np.sin(q * 3 + wave) + 0.04 * np.sin(q * 5 + p[1] * 2 + wave)
    way = curve([a, mid, b], 7)
    half = lambda w, rr: tube(w, rr, sides, knots, True, grain)
    return (half(way[3:], np.linspace(r, r * 0.9, 4)) + half(way[3::-1], np.linspace(r, r * 1.06, 4))).paint(timber)


def plank(a, b, wide, thick, up=(0, 1, 0), color=None, grain=3.0):
    """A sawn board from a to b, hard edged, grain along it."""
    a, b = V(*a), V(*b)
    on = b - a
    long = np.linalg.norm(on)
    on = on / long
    side = unit(np.cross(on, V(*up)))
    top = np.cross(side, on)
    v, n, t, f = [], [], [], []
    shift = kit.rng.uniform(0, 1, 2)
    for axis, h, (p, hp), (q, hq) in ((top, thick / 2, (side, wide / 2), (on, long / 2)), (side, wide / 2, (top, thick / 2), (on, long / 2)), (on, long / 2, (side, wide / 2), (top, thick / 2))):
        for s in (-1, 1):
            base = len(v)
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                v.append((a + b) / 2 + axis * h * s + p * hp * x + q * hq * y)
                n.append(axis * s)
                t.append(shift + V(x * hp, y * hq) / grain)
            tri = np.cross(np.subtract(v[base + 1], v[base]), np.subtract(v[base + 2], v[base]))
            order = (0, 1, 2, 3) if tri @ (axis * s) > 0 else (0, 3, 2, 1)
            f += [[base + order[0], base + order[1], base + order[2]], [base + order[0], base + order[2], base + order[3]]]
    shade_ = kit.rng.uniform(0.78, 1.08)
    base = mix(WOOD, WOOD2, kit.rng.uniform(0, 0.7)) if color is None else color
    return Mesh(v, f, n, np.tile(base * shade_, (len(v), 1)), t)


def floor(radius, y, thick=0.4, wide=1.3, back=1.0):
    """A round deck of boards with uneven ends."""
    out = []
    for x in np.arange(-radius + wide / 2, radius, wide):
        half = math.sqrt(max(0.5, radius**2 - x * x)) * kit.rng.uniform(0.97, 1.02)
        lift = kit.rng.uniform(-0.03, 0.03)
        out.append(plank((x, y - thick / 2 + lift, -half), (x, y - thick / 2 + lift, half * back), wide * 0.95, thick))
    return join(out)


def rope(points, r=0.07, k=None, color=ROPE):
    way = curve(points, k or max(6, len(points) * 5)) if len(points) > 2 else np.linspace(V(*points[0]), V(*points[1]), 5)
    return tube(way, np.full(len(way), r), 6, lambda q, t, p: 1 + 0.22 * np.sin(q * 2 + t * len(way) * 2.6)).paint(plain(color))


def lashing(at, axis, r, turns=4, wide=0.12):
    """Rope wound round a joint."""
    axis = unit(V(*axis))
    side = unit(np.cross(axis, V(0.3, 0.2, 0.93)))
    other = np.cross(axis, side)
    q = np.linspace(0, 2 * math.pi, 12)
    return join([tube(V(*at) + axis * (i - turns / 2) * wide + np.cos(q)[:, None] * side * r + np.sin(q)[:, None] * other * r, np.full(12, wide * 0.55), 4, None, False).paint(plain(ROPE)) for i in range(turns)])


def thatch(profile, layers=5, sides=44, color=STRAW, dark=STRAW2):
    """Overlapping skirts of straw down a (radius, height) line from the ridge out."""
    line = np.array(profile, float)
    at = lambda t: np.array([np.interp(t, np.linspace(0, 1, len(line)), line[:, k]) for k in (0, 1)])
    out = []
    for i in range(layers):
        top, low = at(max(0, (i - 0.35) / layers)), at(min(1, (i + 1.12) / layers))
        mid = (top + low) / 2 + V(0.25, 0.22)
        phase = kit.rng.uniform(0, 9)

        def rag(a, r, y, phase=phase):
            edge = np.array([1.0, 0.8, 0.35, 0])[:, None]
            cut = 0.32 * np.sin(a * 7 + phase) * np.sin(a * 3 + phase) + 0.22 * np.sin(a * 23 + phase) + 0.12 * np.sin(a * 41)
            return r + edge * cut * 0.25, y - edge * cut * 0.6

        m = lathe([low - V(0.25, 0.25), low, mid, top], sides, 2.4, rag)
        m.paint(lambda p, n, low=low, top=top: mix(dark, color, 0.25 + 0.75 * step(low[1] - 0.3, low[1] + 1.2, p[:, 1]) + 0.5 * noise(p * V(3, 0.4, 3), 0.8)))
        out.append(m)
        # loose straws over the edge
        count = int(9 * low[0]) + 14
        q = kit.rng.uniform(0, 2 * math.pi, count)
        slope = unit(low - top)
        long = kit.rng.uniform(0.5, 1.25, count)
        root = np.stack([np.cos(q) * (low[0] - 0.35), low[1] + 0.35 + kit.rng.uniform(-0.1, 0.12, count), np.sin(q) * (low[0] - 0.35)], 1)
        away = np.stack([np.cos(q) * slope[0], np.full(count, slope[1] - 0.25), np.sin(q) * slope[0]], 1)
        away += kit.rng.normal(0, 0.12, away.shape)
        side = np.stack([-np.sin(q), 0 * q, np.cos(q)], 1) * 0.11
        v = np.stack([root - side, root + side, root + away * long[:, None]], 1).reshape(-1, 3)
        n = np.repeat(unit(np.stack([np.cos(q), 0 * q + 0.8, np.sin(q)], 1)), 3, 0)
        shades = np.repeat(kit.rng.uniform(0.7, 1.15, count), 3)[:, None]
        t = np.tile([[0, 0], [0.08, 0], [0.04, 0.4]], (count, 1)) + np.repeat(kit.rng.uniform(0, 1, count), 3)[:, None]
        out.append(Mesh(v, np.arange(count * 3).reshape(-1, 3), n, np.clip(color * shades, 0, 1), t))
    return join(out)


def cloth(corners, sag=0.6, rows=14, cols=18, color=RUST, stripe=None, folds=0.12, hem=0.25):
    """A sheet hung by its corners (near-left, near-right, far-right, far-left)."""
    a, b, c, d = (V(*q) for q in corners)
    u, w = np.meshgrid(np.linspace(0, 1, rows), np.linspace(0, 1, cols), indexing="ij")
    u, w = u.ravel()[:, None], w.ravel()[:, None]
    p = (a * (1 - w) + b * w) * (1 - u) + (d * (1 - w) + c * w) * u
    p[:, 1] -= (sag * 4 * (u * (1 - u) * 0.6 + w * (1 - w) * 0.6)[:, 0]) * (0.8 + 0.2 * np.sin(w[:, 0] * 9))
    p[:, 1] += folds * (np.sin(w * 26 + u * 3) * (0.4 + u) * 0.5)[:, 0]
    p[:, 1] -= hem * ((np.abs(np.sin(w * 15)) * 0.7 + 0.3 * np.sin(w * 41)) * step(0.1, 0, u))[:, 0]
    i, j = np.meshgrid(np.arange(rows - 1), np.arange(cols - 1), indexing="ij")
    q = (i * cols + j).ravel()
    m = Mesh(p, np.concatenate([np.stack([q, q + 1, q + cols + 1], 1), np.stack([q, q + cols + 1, q + cols], 1)])).smooth()
    if m.n[:, 1].mean() < 0:
        m.f, m.n = m.f[:, ::-1], -m.n
    across, down = np.linalg.norm(b - a), np.linalg.norm(d - a)
    m.t = np.concatenate([w * across, u * down], 1) / 3.0
    base = np.tile(color, (len(p), 1))
    if stripe is not None:
        base = mix(base, np.tile(stripe, (len(p), 1)), step(-0.15, 0.15, np.sin(w[:, 0] * 2 * math.pi * 4)))
    m.c = np.clip(base * (0.86 + 0.2 * noise(p, 0.9)[:, None]), 0, 1)
    return m


GLAZES = [rgb(c) for c in ((60, 98, 132), (128, 156, 138), (196, 176, 140), (138, 62, 44), (182, 122, 60))]


def pot(at, tall=1.4, kind=0, color=None):
    shapes = (
        [(0.25, 0), (0.36, 0.06), (0.52, 0.35), (0.5, 0.6), (0.3, 0.82), (0.24, 0.9), (0.33, 1.0), (0.27, 0.98), (0.2, 0.86)],
        [(0.28, 0), (0.34, 0.05), (0.42, 0.4), (0.46, 0.75), (0.5, 0.96), (0.46, 1.0), (0.4, 0.92), (0.36, 0.5)],
        [(0.2, 0), (0.26, 0.05), (0.34, 0.3), (0.28, 0.55), (0.13, 0.75), (0.12, 0.92), (0.2, 1.0), (0.14, 0.98), (0.09, 0.85)],
    )
    c = GLAZES[kit.rng.integers(5)] if color is None else color
    clay = rgb((150, 96, 70))
    y0 = at[1]
    m = lathe(shapes[kind % 3], 16, 0.4).move(at, s=tall)
    return m.paint(lambda p, n: mix(np.tile(clay, (len(p), 1)), c, step(0.22, 0.27, (p[:, 1] - y0) / tall + 0.05 * np.sin(np.arctan2(p[:, 2] - at[2], p[:, 0] - at[0]) * 4))) * (0.92 + 0.1 * noise(p, 0.3)[:, None]))


def basket(at, r=0.9, tall=1.0, fill=None):
    out = [lathe([(r * 0.7, 0), (r * 0.95, tall * 0.4), (r, tall), (r * 0.9, tall), (r * 0.8, tall * 0.4), (0.02, tall * 0.3)], 16, 1.2).move(at).paint(tone(REED, STRAW2, 0.5))]
    ring = np.linspace(0, 2 * math.pi, 17)
    out.append(tube(V(*at) + np.stack([np.cos(ring) * r, ring * 0 + tall, np.sin(ring) * r], 1), np.full(17, 0.08), 6, None, False, 1.2).paint(plain(REED)))
    return join(out)


def heap(at, r, count, colors, size=0.24):
    out = []
    for i in range(count):
        q, d = i * 2.4, r * math.sqrt((i + 0.5) / count)
        c = rgb(colors[i % len(colors)])
        out.append(blob(V(*at) + V(math.cos(q) * d, (r - d) * 0.5, math.sin(q) * d), size * kit.rng.uniform(0.85, 1.15), 1, 0.05).paint(plain(c)))
    return join(out)


def boulder(at, size, color=STONE, facets=0.2):
    m = blob(at, np.asarray(size, float), 2, facets)
    return m.paint(lambda p, n: mix(color * 0.7, color, 0.5 + fbm(p, 1.6)) * (0.8 + 0.25 * step(-0.4, 0.8, n[:, 1]))[:, None])


def course(lo, hi, color, bend=0.12):
    """One hewn stone: a box with worn edges."""
    lo, hi = V(*lo), V(*hi)
    c, h = (lo + hi) / 2, (hi - lo) / 2
    k = 5
    g = np.linspace(-1, 1, k)
    parts = []
    for axis in range(3):
        for s in (-1, 1):
            a, b = np.meshgrid(g, g, indexing="ij")
            p = np.zeros((k * k, 3))
            p[:, axis], p[:, (axis + 1) % 3], p[:, (axis + 2) % 3] = s, a.ravel(), b.ravel()
            i, j = np.meshgrid(np.arange(k - 1), np.arange(k - 1), indexing="ij")
            q = (i * k + j).ravel()
            f = np.concatenate([np.stack([q, q + k, q + k + 1], 1), np.stack([q, q + k + 1, q + 1], 1)])
            parts.append((p, f if s > 0 else f[:, ::-1]))
    v = np.concatenate([p for p, _ in parts])
    f = np.concatenate([q + i * k * k for i, (_, q) in enumerate(parts)])
    edge = np.sort(np.abs(v), 1)[:, 1]  # 1 along edges and corners
    worn = 1 - 0.05 * step(0.6, 1.0, edge)
    p = c + v * h * worn[:, None]
    p += (np.stack([noise(p, 1.7, q) for q in range(3)], 1)) * bend
    m = Mesh(p, f)
    t = m.v[m.f]
    face = unit(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]))
    n = np.zeros_like(m.v)
    for q in range(3):
        np.add.at(n, m.f[:, q], face)
    m.n = unit(n)
    shade_ = kit.rng.uniform(0.78, 1.1)
    return m.paint(lambda p, n: color * shade_ * (0.85 + 0.25 * fbm(p, 1.2)[:, None]) * (1 - 0.35 * step(0.75, 1.0, edge))[:, None])


def hull(long, wide, deep, sheer=0.18, upside=False):
    """A clinker-built boat lying along Z, open side up."""
    rows, cols = 29, 21
    out = []
    for inner in (0, 1):
        u, a = np.meshgrid(np.linspace(-1, 1, rows), np.linspace(0, math.pi, cols), indexing="ij")
        full = (1 - np.abs(u) ** 2.6) ** 0.62
        lap = 1 + 0.03 * ((a / math.pi * 10) % 1)
        k = 0.93 if inner else lap
        x = np.cos(a) * wide / 2 * full * k
        y = -np.sin(a) ** 0.8 * deep * (0.35 + 0.65 * full) * k + sheer * deep * np.abs(u) ** 2.4 * 2.2
        z = u * long / 2 * (0.985 if inner else 1)
        i, j = np.meshgrid(np.arange(rows - 1), np.arange(cols - 1), indexing="ij")
        q = (i * cols + j).ravel()
        f = np.concatenate([np.stack([q, q + cols, q + cols + 1], 1), np.stack([q, q + cols + 1, q + 1], 1)])
        m = Mesh(np.stack([x, y, z], 2).reshape(-1, 3), f).smooth()
        if (m.n[(rows // 2) * cols + cols // 2][1] < 0) == bool(inner):
            m.f, m.n = m.f[:, ::-1], -m.n
        m.t = np.stack([a.ravel() / math.pi * 3, z.ravel() / 3], 1)
        out.append(m)
    m = join(out)
    return m.move(r=rot(0, 0, 180)) if upside else m


def wall(out, r, low, high, at=(0, 0), belly=0.6, posts=9, color=REED, door=None):
    """A round wicker wall between posts, with rope and cane bands."""
    at = V(at[0], 0, at[1])
    y = np.linspace(low, high, 7)
    swell = lambda t: r + belly * np.sin(t * math.pi)
    out.add("wicker", lathe([(swell(t), low + (high - low) * t) for t in np.linspace(0, 1, 7)], 40, 3.0).move(at).paint(tone(color, STRAW2, 1.8)))
    for q in np.linspace(0, 2 * math.pi, posts + 1)[:-1] + (0 if door is None else door + math.pi / posts):
        way = [at + V(math.cos(q) * (swell(t) + 0.12), low - 0.2 + (high - low + 0.5) * t, math.sin(q) * (swell(t) + 0.12)) for t in np.linspace(0, 1, 6)]
        out.add("trim", tube(way, np.linspace(0.3, 0.22, 6), 7, None, True, 2.5).paint(timber))
    ring = np.linspace(0, 2 * math.pi, 41)
    for t, thick in ((0.03, 0.22), (0.55, 0.1), (0.6, 0.1), (0.97, 0.2)):
        rr = swell(t) + 0.18
        out.add("trim", tube(at + np.stack([np.cos(ring) * rr, ring * 0 + low + (high - low) * t, np.sin(ring) * rr], 1), np.full(41, thick), 6, None, False, 2.5).paint(tone(WOOD, ROPE, 0.8)))
    if door is not None:
        doorway(out, at + V(math.cos(door) * (r + belly * 0.75), low, math.sin(door) * (r + belly * 0.75)), door)


def doorway(out, at, facing, wide=2.1, tall=5.6, color=RUST):
    """A bent-wood hoop with a dark inside and a half-drawn curtain."""
    way = V(math.cos(facing), 0, math.sin(facing))
    side = V(-way[2], 0, way[0])
    q = np.linspace(-0.12, math.pi + 0.12, 21)
    arch = np.stack([np.cos(q) * wide, np.maximum(np.sin(q), 0) ** 0.7 * tall * 0.42 + tall * 0.55], 1)
    arch = np.concatenate([[[wide, 0]], arch[1:-1], [[-wide, 0]]])
    line = at + arch[:, :1] * side + arch[:, 1:] * V(0, 1, 0)
    for lift, r in ((0.32, 0.3), (0.55, 0.16)):
        out.add("trim", tube(line + way * lift, np.full(len(line), r), 8, None, True, 2.5).paint(timber))
    middle = at + V(0, tall * 0.5, 0) + way * 0.3
    v = np.concatenate([[middle], line + way * 0.3])
    f = np.array([[0, i, i + 1] for i in range(1, len(line))])
    m = Mesh(v, f, np.tile(way, (len(v), 1)))
    out.add("dark", m.paint(lambda p, n: np.tile(rgb((26, 18, 18)), (len(p), 1))))
    u, a = np.meshgrid(np.linspace(0, 1, 12), np.linspace(0, 1, 16), indexing="ij")
    u, a = u.ravel(), a.ravel()
    p = at + V(0, tall * 0.9, 0) + way * 0.42 - u[:, None] * V(0, tall * 0.84, 0)
    p = p + side * ((-0.95 + a * (1.15 - 0.55 * step(0.1, 0.8, u))) * wide)[:, None] + way * (0.1 * np.sin(a * 24 + u * 2))[:, None]
    i, j = np.meshgrid(np.arange(11), np.arange(15), indexing="ij")
    q = (i * 16 + j).ravel()
    m = Mesh(p, np.concatenate([np.stack([q, q + 1, q + 17], 1), np.stack([q, q + 17, q + 16], 1)])).smooth()
    m.t = np.stack([a * wide * 2 / 3, u * tall / 3], 1)
    out.add("cloth", m.paint(tone(color, color * 0.6, 1.2)))


def flag_line(out, a, b, count=9, sag=1.2, colors=(RUST, OCHRE, TEAL, BONE)):
    a, b = V(*a), V(*b)
    t = np.linspace(0, 1, 15)
    way = a + (b - a) * t[:, None] - V(0, 1, 0) * (sag * 4 * t * (1 - t))[:, None]
    out.add("rope", tube(way, np.full(15, 0.05), 5).paint(plain(ROPE)))
    on = unit(b - a)
    for i in range(count):
        k = (i + 0.5) / count
        at = np.array([np.interp(k, t, way[:, q]) for q in range(3)])
        c = colors[i % len(colors)]
        w, h = 0.38, kit.rng.uniform(0.8, 1.15)
        out_ = np.cross(on, V(0, 1, 0)) * kit.rng.uniform(-0.2, 0.2)
        p = [at - on * w, at + on * w, at + on * w * 0.8 - V(0, h, 0) + out_, at - V(0, h * 0.75, 0) + out_, at - on * w * 0.8 - V(0, h, 0) + out_]
        out.add("cloth", Mesh(p, [[0, 1, 3], [1, 2, 3], [0, 3, 4]]).smooth().paint(plain(c)))


# Buildings -------------------------------------------------------------------
@building
def baskethouse(out):
    out.add("deck", floor(10, 1.2, 0.5, 1.5))
    ring = np.linspace(0, 2 * math.pi, 37)
    out.add("wood", tube(np.stack([np.cos(ring) * 9.9, ring * 0 + 0.75, np.sin(ring) * 9.9], 1), np.full(37, 0.42), 8, None, False, 3).paint(timber))
    for q in np.linspace(0, 2 * math.pi, 9)[:-1] + 0.2:
        out.add("stone", boulder((math.cos(q) * 9.2, 0.1, math.sin(q) * 9.2), (1.1, 0.8, 1.0)))
    wall(out, 7.0, 1.2, 9.6, (0, 1.4), 0.9, 11, door=-math.pi / 2)
    roof = thatch([(0.5, 17.2), (2.4, 16.2), (5.6, 13.4), (8.4, 10.6), (10.2, 8.4)], 6, 52)
    out.add("thatch", roof.move((0, 0, 1.4)))
    for i in range(7):  # the bound top knot
        q = i / 7 * 2 * math.pi
        out.add("thatch", tube([(math.cos(q) * 0.3, 16.6, 1.4 + math.sin(q) * 0.3), (math.cos(q) * 0.22, 18, 1.4 + math.sin(q) * 0.22), (math.cos(q) * 1.1, 19.6, 1.4 + math.sin(q) * 1.1)], [0.34, 0.24, 0.05], 6, None, True, 1.5).paint(tone(STRAW, STRAW2, 0.6)))
    out.add("rope", lashing((0, 17.7, 1.4), (0, 1, 0), 0.52, 5, 0.16))
    for x in (-3.6, 3.6):  # porch
        out.add("wood", beam((x, 1, -8.6), (x * 0.96, 8.2, -8.2), 0.32))
    out.add("wood", beam((-4.6, 8.2, -8.2), (4.6, 8.3, -8.2), 0.26))
    out.add("rope", lashing((-3.5, 8.2, -8.2), (1, 0, 0), 0.36), lashing((3.5, 8.2, -8.2), (1, 0, 0), 0.36))
    out.add("cloth", cloth([(-4.4, 8.1, -9.4), (4.4, 8.1, -9.4), (4.0, 9.6, -5.4), (-4.0, 9.6, -5.4)], 0.5, color=RUST, stripe=OCHRE))
    out.lantern((3.4, 6.4, -8.4), 1.3, 18, 0.7)
    out.add("wood", plank((-2.4, 0.5, -10.7), (2.4, 0.5, -10.7), 1.5, 0.35))
    for at, tall, kind in (((-5.6, 1.2, -6.6), 2.2, 0), ((-6.9, 1.2, -5.6), 1.4, 1), ((5.8, 1.2, -6.4), 1.8, 2), ((6.8, 1.2, -5.2), 2.4, 0)):
        out.add("pots", pot(at, tall, kind))
    out.add("wicker", basket((-4.6, 1.2, -7.8), 0.8, 0.9))
    out.add("pots", heap((-4.6, 1.9, -7.8), 0.65, 12, [(196, 92, 50), (220, 158, 70)]))


@building
def kilnhouse(out):
    for i, q in enumerate(np.linspace(0, 2 * math.pi, 19)[:-1]):
        out.add("stone", boulder((math.cos(q) * 10.6, 0.6, math.sin(q) * 10.6), (2.3, 1.5, 1.8), SOOT * 1.25))
    out.add("stone", lathe([(11.6, 0), (11.3, 1.6), (10.6, 2.0), (0.1, 2.05)], 40, 6).paint(tone(STONE, SOOT, 3)))
    dome = [(9.6, 1.9), (9.9, 4), (9.5, 7), (8.3, 10), (6.4, 12.6), (4.2, 14.4), (2.6, 15.2)]
    soot = lambda p, n: mix(mix(BRICK, SOOT * 1.3, 0.25 + 0.6 * fbm(p, 4)), SOOT, step(10, 17, p[:, 1]) * 0.7)
    dent = lambda a, r, y: (r + 0.12 * np.sin(a * 5 + y) + 0.1 * np.sin(a * 11 - y * 2), y)
    out.add("brick", lathe(dome, 48, 6, dent).paint(soot))
    out.add("brick", lathe([(2.7, 14.6), (2.4, 18), (2.2, 21), (2.7, 21.3), (2.75, 22.2), (2.1, 22.3), (1.9, 19)], 24, 6).paint(soot))
    ring = np.linspace(0, 2 * math.pi, 45)
    for y, r in ((3.0, 10.05), (8.6, 9.1)):  # iron hoops
        out.add("gold", tube(np.stack([np.cos(ring) * r, ring * 0 + y, np.sin(ring) * r], 1), np.full(45, 0.18), 6, None, False).paint(plain(SOOT * 0.9)))
    for i, q in enumerate(np.linspace(-0.1, math.pi + 0.1, 12)):  # the mouth
        at = V(math.cos(q) * 3.5, 4.6 + math.sin(q) * 3.4, -9.7)
        out.add("brick", course((-0.62, -0.9, -1.3), (0.62, 0.9, 1.4), BRICK * 0.95, 0.05).move(at, rot(0, 0, math.degrees(q) - 90)))
    for x in (-3.5, 3.5):
        out.add("brick", course((x - 0.95, 1.8, -11), (x + 0.95, 4.4, -8.2), BRICK * 0.95, 0.05))
    out.lamps.append((ball((0, 4.7, -9.3), (2.9, 2.8, 0.7), (255, 132, 48)), ((0, 5, -11.5), FIRE, 28)))
    for i in range(9):
        out.add("trim", beam((-2.0 + i * 0.5, 2.5 + 0.35 * (i % 2), -10.4), (-1.9 + i * 0.48, 2.7 + 0.3 * (i % 3), -8.6), 0.26, 7))
    for x in (-5.6, 5.6):  # working porch
        out.add("wood", beam((x, 0, -15.4), (x, 9.4, -15), 0.36))
        out.add("rope", lashing((x, 9, -15), (0, 1, 0), 0.42))
    out.add("wood", beam((-6.6, 9.2, -15), (6.6, 9.3, -15), 0.3))
    out.add("cloth", cloth([(-6.6, 9.4, -15.8), (6.6, 9.4, -15.8), (5.6, 12.4, -7.4), (-5.6, 12.4, -7.4)], 1.0, 16, 24, RUST, BRICK * 0.7, 0.2, 0.5))
    out.lantern((4.6, 7.4, -15), 1.2, 16, 0.9)
    for x, z, n in ((8.6, -11.6, 6), (-9.2, -10.8, 5)):  # firewood and wares
        for i in range(n * 2):
            out.add("trim", beam((x - 1.4, 0.5 + (i // 4) * 0.62, z + (i % 4) * 0.66), (x + 1.4, 0.5 + (i // 4) * 0.62, z + (i % 4) * 0.66), 0.32, 7))
    for i in range(7):
        out.add("pots", pot((-7.2 + i * 0.4 + (i % 2) * 0.9, 0.1, -14.2 + (i % 3) * 1.2), kit.rng.uniform(1.2, 2.2), i))


@building
def watchkiln(out):
    soot = lambda p, n: mix(mix(BRICK, SOOT * 1.4, 0.2 + 0.6 * fbm(p, 5)), SOOT, step(24, 42, p[:, 1]) * 0.75)
    for q in np.linspace(0, 2 * math.pi, 13)[:-1]:
        out.add("stone", boulder((math.cos(q) * 6.4, 0.7, math.sin(q) * 6.4), (2.2, 1.7, 1.9), SOOT * 1.3))
    out.add("brick", lathe([(6.4, 0), (6.1, 3), (5.4, 8), (4.8, 18), (4.3, 30), (4.2, 36), (4.6, 38.2), (5.1, 40.6), (5.2, 42), (4.4, 42.2), (3.8, 40.4), (0.1, 40)], 36, 6).paint(soot))
    out.add("deck", floor(9.5, 35.6, 0.5, 1.4))
    for q in np.linspace(0, 2 * math.pi, 11)[:-1]:
        c, s = math.cos(q), math.sin(q)
        out.add("wood", beam((c * 4.3, 30, s * 4.3), (c * 8.6, 35, s * 8.6), 0.3))
        out.add("wood", beam((c * 9, 35, s * 9), (c * 9, 39, s * 9), 0.2))
    ring = np.linspace(0, 2 * math.pi, 41)
    for y in (37.2, 38.8):
        out.add("wood", tube(np.stack([np.cos(ring) * 9, ring * 0 + y, np.sin(ring) * 9], 1), np.full(41, 0.16), 7, None, False, 3).paint(timber))
    for x in (-0.9, 0.9):  # ladder
        out.add("wood", beam((x, 0, -8.6), (x, 36.4, -6.4), 0.2, bend=0.004))
    for y in np.arange(1.2, 36, 1.3):
        out.add("trim", beam((-1, y, -8.6 + y * 0.0604), (1, y, -8.6 + y * 0.0604), 0.12, 6))
    out.add("trim", *[beam(V(math.cos(q) * 1.6, 41, math.sin(q) * 1.6), V(-math.cos(q) * 0.6, 43.4, -math.sin(q) * 0.6), 0.36, 7) for q in np.linspace(0, 6.28, 8)[:-1]])
    for i, q in enumerate(np.linspace(0, 6.28, 8)[:-1]):
        c, s = math.cos(q), math.sin(q)
        out.add("glow", tube([(c * 1.5, 41, s * 1.5), (c * 1.8, 42.6, s * 1.6), (c * 0.6, 44.4 + i % 3, s * 0.7)], [0.7, 0.8, 0.05], 8).paint(lambda p, n: mix(rgb((255, 150, 52)), rgb((232, 62, 16)), step(41.5, 45, p[:, 1]))))
    out.lamps.append((ball((0, 41.4, 0), (2.8, 1.4, 2.8), (255, 130, 44)), ((0, 44, 0), FIRE, 55)))
    out.add("cloth", *[banner((math.cos(q) * 9.2, 35, math.sin(q) * 9.2), q, 2.4, 8, c) for q, c in ((-2.2, RUST), (-0.9, OCHRE), (1.6, RUST))])


def banner(at, facing, wide, long, color):
    side = V(-math.sin(facing), 0, math.cos(facing))
    way = V(math.cos(facing), 0, math.sin(facing))
    u, a = np.meshgrid(np.linspace(0, 1, 14), np.linspace(-0.5, 0.5, 9), indexing="ij")
    u, a = u.ravel(), a.ravel()
    low = long * (1 - 0.14 * np.abs(a) * 2 + 0.03 * np.sin(a * 37))
    p = V(*at) + side * (a * wide * (1 - 0.12 * u))[:, None] - V(0, 1, 0) * (u * low)[:, None] + way * (0.3 * np.sin(u * 4 + a * 2) * u + 0.1 * np.sin(a * 13))[:, None]
    i, j = np.meshgrid(np.arange(13), np.arange(8), indexing="ij")
    q = (i * 9 + j).ravel()
    m = Mesh(p, np.concatenate([np.stack([q, q + 1, q + 10], 1), np.stack([q, q + 10, q + 9], 1)])).smooth()
    m.t = np.stack([a * wide / 3, u * long / 3], 1)
    pale = np.tile(BONE, (len(p), 1))
    base = mix(np.tile(color, (len(p), 1)), pale, np.maximum((np.abs(u - 0.16) < 0.04), (np.abs(np.hypot(a * wide / long, u - 0.45) - 0.085) < 0.03)))
    m.c = np.clip(base * (0.85 + 0.2 * noise(p, 0.8)[:, None]), 0, 1)
    return m


@building
def kilnarch(out):
    for side in (-1, 1):
        y, i = 0.0, 0
        while y < 27:
            tall = kit.rng.uniform(2.2, 3.2)
            half = 4.9 - y * 0.035
            deep = 5.2 - y * 0.03
            split = kit.rng.uniform(-0.25, 0.25) * half
            x = side * 14
            blocks = [(x - half, x + half)] if i % 3 == 2 else [(x - half, x + split - 0.06), (x + split + 0.06, x + half)]
            for a, b in blocks:
                out.add("stone", course((a, y, -deep), (b, y + tall - 0.08, deep), STONE * V(1.06, 0.94, 0.88), 0.22))
            y += tall
            i += 1
        for q in range(5):
            out.add("stone", boulder((side * 14 + kit.rng.uniform(-6, 6), 0.3, kit.rng.choice([-1, 1]) * kit.rng.uniform(5, 6.5)), kit.rng.uniform(0.9, 2, 3)))
        out.add("cloth", banner((side * 14, 24, -5.6), -math.pi / 2, 3.6, 13, RUST))
        out.add("wood", beam((side * 14 - 2.4, 24.2, -5.7), (side * 14 + 2.4, 24.2, -5.7), 0.22))
        out.lantern((side * 8.6, 18, -4), 2.0, 26, 2.2)
        out.add("wood", beam((side * 10, 21.6, -4), (side * 8, 21.9, -4), 0.2))
    for i, q in enumerate(np.linspace(0.06, math.pi - 0.06, 13)):
        big = i == 6
        r = 12.9
        size = V(1.72, 3.4 if big else 2.7, 5.2 if big else 4.5)
        at = V(math.cos(q) * r * 1.06, 25.4 + math.sin(q) * 10.4, 0)
        out.add("stone", course(-size, size, (BRICK if big else STONE * V(1.06, 0.94, 0.88)), 0.2).move(at, rot(0, 0, math.degrees(q) - 90)))
    # the crack mended with gold, still warm
    way = curve([(-17, 9, -5.6), (-13.5, 17, -5.5), (-14.6, 26, -5.2), (-10, 33.4, -5.0), (-3, 36.8, -5.0), (2, 36.2, -5.5), (8, 34.6, -5.0), (12.4, 28, -5.2)], 60)
    way = way + kit.rng.normal(0, 0.24, way.shape) * V(1, 1, 0.1)
    out.add("gold", tube(way, 0.26 * (0.6 + kit.rng.uniform(0, 0.6, 60)), 6).paint(plain((236, 178, 78))))
    for i in (9, 18, 26, 34, 43, 52):
        out.add("gold", tube([way[i], way[i] + V(kit.rng.uniform(-1.4, 1.4), kit.rng.uniform(-2, -0.8), 0), way[i] + V(kit.rng.uniform(-2.2, 2.2), kit.rng.uniform(-3.4, -2.2), 0)], [0.17, 0.12, 0.03], 5).paint(plain((236, 178, 78))))


@building
def firepit(out):
    for i, q in enumerate(np.linspace(0, 2 * math.pi, 13)[:-1]):
        out.add("stone", boulder((math.cos(q) * 3.1, 0.35, math.sin(q) * 3.1), kit.rng.uniform(0.62, 0.95, 3), SOOT * 1.6))
    out.add("dark", lathe([(3.1, 0.05), (2.4, 0.32), (0.05, 0.42)], 20).paint(tone(SOOT, SOOT * 0.6, 0.8)))
    for i, q in enumerate(np.linspace(0, 2 * math.pi, 7)[:-1]):
        c, s = math.cos(q), math.sin(q)
        out.add("trim", beam((c * 2.3, 0.45, s * 2.3), (-c * 0.35, 2.5, -s * 0.35), 0.26, 7).paint(lambda p, n: mix(SOOT * 0.6, WOOD, step(0.8, 2.6, np.hypot(p[:, 0], p[:, 2]) * 1.2))))
        out.add("glow", tube([(c * 0.8, 0.5, s * 0.8), (c * 0.95 + 0.15 * s, 1.6, s * 0.9), (c * 0.25, 3.0 + 0.5 * (i % 3), s * 0.25)], [0.34, 0.42, 0.03], 7).paint(lambda p, n: mix(rgb((255, 150, 52)), rgb((232, 62, 16)), step(0.8, 3.2, p[:, 1]))))
    out.add("glow", heap((0, 0.5, 0), 1.7, 26, [(255, 120, 40), (255, 74, 24), (255, 158, 60)], 0.2))
    out.lamps.append((ball((0, 0.55, 0), (0.7, 0.3, 0.7), (255, 160, 70)), ((0, 2.6, 0), FIRE, 30)))
    for q in (0.7, 2.5, 4.4):  # seats
        c, s = math.cos(q), math.sin(q)
        out.add("wood", beam((c * 6.4 - s * 1.9, 0.55, s * 6.4 + c * 1.9), (c * 6.4 + s * 1.9, 0.55, s * 6.4 - c * 1.9), 0.62, 9))


@building
def stall(out):
    for x in (-4.4, 4.4):
        out.add("wood", beam((x, 0, 2), (x, 9.8, 2), 0.26), beam((x, 0, -2.4), (x, 8.0, -2.4), 0.24), beam((x, 9.4, 2.6), (x, 7.7, -3.2), 0.16))
        out.add("rope", lashing((x, 9.3, 2), (0, 1, 0), 0.32), lashing((x, 7.8, -2.4), (0, 1, 0), 0.3))
    out.add("wood", beam((-5.2, 9.4, 2), (5.2, 9.4, 2), 0.18), beam((-5.2, 7.8, -2.4), (5.2, 7.8, -2.4), 0.18))
    for i in range(3):
        out.add("wood", plank((-4.6, 3.5, -1.0 + i), (4.6, 3.5, -1.0 + i), 0.95, 0.24))
    for i in range(9):
        out.add("wood", plank((-4 + i, 0.1, -1.25), (-4 + i, 3.35, -1.25), 0.9, 0.16, (0, 0, 1)))
    out.add("cloth", cloth([(-5.6, 7.9, -3.4), (5.6, 7.9, -3.4), (5.3, 9.6, 2.7), (-5.3, 9.6, 2.7)], 0.8, 14, 30, RUST, BONE, 0.14, 0.4))
    for i, (x, z) in enumerate(((-3.8, 0.4), (-2.9, -0.5), (-2.2, 0.6), (-1.2, 0.1), (0.1, 0.7))):
        out.add("pots", pot((x, 3.62, z), kit.rng.uniform(0.9, 1.6), i))
    for x, colors in ((1.3, [(196, 84, 50), (214, 140, 60)]), (3.2, [(120, 132, 72), (172, 160, 84)])):
        out.add("wicker", basket((x, 3.62, -0.2), 0.8, 0.6))
        out.add("pots", heap((x, 4.05, -0.2), 0.66, 16, colors, 0.23))
    for x in (-3, -1.5, 0.4, 2):  # strings of bulbs and herbs
        out.add("rope", rope([(x, 7.7, -2.4), (x + 0.05, 6.2, -2.4)], 0.04))
        out.add("pots", *[blob((x + 0.12 * (-1) ** i, 7.1 - i * 0.24, -2.4), 0.17, 1, 0.1).paint(plain((190, 120, 62) if x < 0 else (150, 60, 44))) for i in range(6)])
    out.lantern((3.7, 6.6, -2.5), 0.9, 14, 0.5)
    out.add("wicker", basket((-5.6, 0, -1.4), 0.95, 1.3), basket((5.7, 0, 0.6), 1.1, 1.0))


@building
def workbench(out):
    out.add("stone", lathe([(2.2, 2.5), (2.4, 2.62), (2.4, 3.0), (2.25, 3.1), (0.05, 3.1)], 32, 5).paint(tone(STONE, SOOT, 1)))
    out.add("stone", lathe([(1.7, 0.35), (1.8, 0.5), (1.7, 0.75), (0.05, 0.78)], 28, 5).paint(tone(STONE, SOOT, 1)))
    out.add("wood", beam((0, 0, 0), (0, 2.6, 0), 0.4))
    for x, z in ((-2.9, -2.2), (2.9, -2.2), (-2.9, 2.2), (2.9, 2.2)):
        out.add("wood", beam((x, 0, z), (x * 0.95, 2.3, z * 0.95), 0.24))
    for z in (-2.1, 2.1):
        out.add("wood", plank((-3.2, 2.2, z), (3.2, 2.2, z), 0.7, 0.3))
    wet = rgb((136, 92, 74))
    out.add("pots", pot((0, 3.1, 0), 2.0, 0, wet), *[blob((2.2, 2.6, 2.1), (0.7, 0.45, 0.5), 2, 0.2).paint(plain(wet))])
    for z in (-3, 3):  # drying rack
        for x in (4.5, 5.7):
            out.add("wood", beam((x, 0, z), (x, 7, z), 0.2))
    for y in (1.4, 3.5, 5.6):
        for x in (4.7, 5.5):
            out.add("wood", plank((x, y, -3.3), (x, y, 3.3), 0.75, 0.16))
        for i in range(5):
            out.add("pots", pot((5.1, y + 0.08, -2.6 + i * 1.3), kit.rng.uniform(0.95, 1.5), i + int(y), wet if y < 3 else None))
    out.add("wicker", basket((-4.6, 0, 0.6), 1.0, 1.1))


@building
def windkite(out):
    out.add("wood", beam((0, 0, 0), (0.3, 30, 0), 0.5, 10, 0.008))
    for q in (0.4, 2.5, 4.6):
        c, s = math.cos(q), math.sin(q)
        out.add("rope", rope([(0.2, 18, 0), (c * 4, 8, s * 4), (c * 7, 0.2, s * 7)], 0.07, 9))
        out.add("trim", beam((c * 7.2, -0.4, s * 7.2), (c * 6.8, 1, s * 6.8), 0.16, 6))
    centre, turn = V(0.3, 27, 3.6), rot(-38, 0, 0)
    P = lambda x, y, z=0.0: centre + turn @ V(x, y, z)
    for a, b in ((P(0, -7.4, 0.2), P(0, 7, 0.2)), (P(-7, 1.6, 0.2), P(7, 1.6, 0.2))):
        out.add("trim", beam(a, b, 0.14, 7, 0.01))
    for sx in (-1, 1):
        u, a = np.meshgrid(np.linspace(0, 1, 12), np.linspace(0, 1, 9), indexing="ij")
        y = -7.2 + 14 * u
        edge = 6.8 * np.where(y < 1.6, (y + 7.2) / 8.8, (6.8 - y) / 5.2) * (1 - 0.0 * u)
        pts = np.array([P(sx * e * t, yy + 0.5 * math.sin(t * 3) * t, -0.7 * math.sin(t * math.pi) * (e / 6.8)) for e, t, yy in zip(np.maximum(edge.ravel(), 0.05), a.ravel(), y.ravel())])
        i, j = np.meshgrid(np.arange(11), np.arange(8), indexing="ij")
        q = (i * 9 + j).ravel()
        m = Mesh(pts, np.concatenate([np.stack([q, q + 1, q + 10], 1), np.stack([q, q + 10, q + 9], 1)])).smooth()
        m.t = np.stack([a.ravel() * 2, u.ravel() * 4], 1)
        rings = np.abs(np.sin(np.hypot(a.ravel() * 3, (u.ravel() - 0.6) * 6) * 2.2))
        m.c = mix(np.tile(RUST, (len(pts), 1)), OCHRE, step(0.62, 0.7, rings)) * (0.88 + 0.16 * noise(pts, 1)[:, None])
        out.add("cloth", m)
    for i, c in enumerate((OCHRE, TEAL, RUST)):  # streamers
        k = 26
        t = np.linspace(0, 1, k)
        way = P(0, -7.2) + np.stack([(i - 1) * 1.6 * t + 0.5 * np.sin(t * 9 + i * 2), -5.5 * t + 0.6 * np.sin(t * 7 + i), 10 * t], 1)
        wide = 0.36 * (1 - 0.5 * t)[:, None] * V(1, 0.25, 0)
        v = np.concatenate([way - wide, way + wide])
        f = [q for n in range(k - 1) for q in ([n, n + 1, n + k + 1], [n, n + k + 1, n + k])]
        out.add("cloth", Mesh(v, f).smooth().paint(plain(c)))


@building
def bell(out):
    for x in (-9, 9):
        for z in (-3.4, 3.4):
            out.add("wood", beam((x * 1.12, 0, z * 1.3), (x, 23, z * 0.12), 0.85, 10, 0.01))
        out.add("wood", beam((x * 1.08, 8, -3.2), (x * 1.08, 8, 3.2), 0.4))
        out.add("rope", lashing((x, 21.6, 0), (0, 1, 0), 1.35, 6, 0.3))
        for z in (-4.4, 4.4):
            out.add("stone", boulder((x * 1.12, 0.3, z), (1.7, 1.1, 1.5)))
    out.add("wood", beam((-12.6, 22.8, 0), (12.6, 22.8, 0), 1.05, 12, 0.004))
    prof = [(5.9, 7.8), (6.1, 8.4), (5.5, 10), (4.9, 13), (4.5, 16), (3.6, 18.4), (1.9, 19.8), (0.6, 20.2)]
    wave = lambda p: 0.14 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 16)
    glaze = lambda p, n: mix(mix(GLAZES[0], BONE, step(0.0, 0.05, 0.12 - np.abs(p[:, 1] - 14.6 - wave(p) * 3))), GLAZES[1], 0.4 * (fbm(p, 2) + 0.4)) * (0.9 + 0.12 * noise(p, 1)[:, None])
    out.add("pots", lathe(prof + [], 44, 1.6).paint(glaze), lathe([(0.5, 19.6), (3.2, 18), (4.2, 15.6), (4.6, 12.6), (5.2, 9.8), (5.7, 8.0)], 36).paint(plain((74, 56, 50))))
    ring = np.linspace(0, 2 * math.pi, 41)
    for y, r, t in ((8.0, 6.05, 0.26), (12.0, 5.12, 0.14), (17.0, 4.24, 0.14)):
        out.add("gold", tube(np.stack([np.cos(ring) * r, ring * 0 + y, np.sin(ring) * r], 1), np.full(41, t), 8, None, False).paint(plain((224, 170, 80))))
    out.add("rope", *[lashing((x, 21.6, 0), (1, 0, 0), 1.2, 5, 0.3) for x in (-0.9, 0.9)], rope([(0, 21.8, 0), (0, 19.8, 0)], 0.35))
    out.add("rope", rope([(0, 18, 0), (0, 8, 0)], 0.16), rope([(0, 6.4, 0), (0.2, 3.4, -0.3), (0, 1.6, -0.2)], 0.12, 8))
    out.add("gold", blob((0, 7.2, 0), (1.05, 1.35, 1.05), 2, 0).paint(plain((214, 158, 74))))
    flag_line(out, (-12, 22, -0.8), (-3, 20.6, -5), 7)
    flag_line(out, (12, 22, -0.8), (3, 20.6, -5), 7)


def stilts(out, spots, top, foot=-20.0, r=0.72):
    for x, z in spots:
        out.add("wood", beam((x * 1.03, foot, z * 1.03), (x, top, z), r, 9, 0.006))
        out.add("rope", lashing((x, top - 1.6, z), (0, 1, 0), r * 1.12, 5, 0.22))


@building
def hullhouse(out):
    for x in np.arange(-8.4, 8.6, 1.4):
        out.add("deck", plank((x, 5.25, -14 + kit.rng.uniform(-0.3, 0.3)), (x, 5.25, 14 + kit.rng.uniform(-0.3, 0.3)), 1.33, 0.45))
    for z in (-12, -4, 4, 12):
        out.add("wood", beam((-9.4, 4.7, z), (9.4, 4.7, z), 0.38))
    stilts(out, [(x, z) for x in (-7.4, 7.4) for z in (-11, 0, 11)], 5, -13, 0.7)
    out.add("hull", hull(26, 15, 10.4, 0.0, True).move((0, 6.2, 1)).paint(lambda p, n: mix(mix(TEAL * 0.9, WOOD, 0.35 + 0.7 * fbm(p, 2)), WOOD2, step(9, 6, p[:, 1]) * 0.6)))
    out.add("wood", tube(curve([(0, 7.4, -12.3), (0, 13.6, -9.4), (0, 16.8, 1), (0, 13.6, 11.4), (0, 7.4, 14.3)], 30), np.full(30, 0.42), 8, None, True, 3).paint(timber))
    for x in (-1, 1):
        out.add("wood", beam((x * 7.3, 5.4, -8), (x * 7.3, 6.6, 10), 0.3))
    doorway(out, V(0, 5.4, -11.2), -math.pi / 2, 1.9, 5.0, TEAL)
    for x in (-3.4, 3.4):
        out.add("wood", beam((x, 5.4, -13.6), (x, 12, -13.4), 0.24))
    out.add("wood", beam((-4.2, 11.8, -13.4), (4.2, 11.8, -13.4), 0.2))
    out.add("cloth", cloth([(-4.4, 11.8, -14.4), (4.4, 11.8, -14.4), (3.2, 13.4, -9.2), (-3.2, 13.4, -9.2)], 0.6, color=BONE, stripe=TEAL))
    out.lantern((2.7, 9.8, -13.4), 1.3, 20, 0.8)
    for i, (x, z) in enumerate(((-6.6, -12), (-5.4, -12.6), (6.8, -11.8), (7.4, -10.4))):
        out.add("pots", pot((x, 5.5, z), kit.rng.uniform(1.4, 2.4), i))
    net(out, (8.7, 10.4, 2), (8.9, 10.2, 11), 4.4)


def net(out, a, b, drop):
    """A fishing net drying on a rail."""
    a, b = V(*a), V(*b)
    out.add("wood", beam(a, b, 0.14, 6), beam(a, a * V(1, 0, 1) + V(0, 5.4, 0), 0.16, 6), beam(b, b * V(1, 0, 1) + V(0, 5.4, 0), 0.16, 6))
    n = 9
    hang = lambda s, t: a + (b - a) * s - V(0, 1, 0) * t * drop * (0.75 + 0.3 * math.sin(s * 5)) + V(0.25 * math.sin(s * 9 + t * 3), 0, 0)
    for i in range(n):
        for sign in (-1, 1):
            way = [hang(min(1, max(0, i / (n - 1) + sign * t * 0.35)), t) for t in np.linspace(0, 1, 6)]
            out.add("rope", tube(way, [0.03] * 6, 3).paint(plain(ROPE)))
    for i in range(6):
        out.add("pots", blob(hang((i + 0.5) / 6, 1.0), 0.2, 1, 0).paint(plain((190, 90, 50))))


def raft_base(out):
    out.add("deck", floor(15, 0.4, 0.5, 1.5))
    ring = np.linspace(0, 2 * math.pi, 49)
    out.add("wood", tube(np.stack([np.cos(ring) * 15, ring * 0 - 0.35, np.sin(ring) * 15], 1), np.full(49, 0.5), 8, None, False, 3).paint(timber))
    for z in (-9, 0, 9):
        half = math.sqrt(15 * 15 - z * z)
        out.add("wood", beam((-half, -0.8, z), (half, -0.8, z), 0.5))
    spots = [(math.cos(math.radians(45 + i * 90)) * 12, math.sin(math.radians(45 + i * 90)) * 12) for i in range(4)]
    stilts(out, spots, 2.4)
    for x, z in spots:
        out.add("rope", lashing((x, 2.0, z), (0, 1, 0), 0.8, 3, 0.2))
    for i in range(12):  # rope bound round the rim
        q = i / 12 * 2 * math.pi
        out.add("rope", lashing((math.cos(q) * 15, -0.35, math.sin(q) * 15), (-math.sin(q), 0, math.cos(q)), 0.56, 4, 0.2))
    out.add("wood", beam((11, 0, 5), (11, 7.2, 5), 0.24), beam((11, 7, 5), (9.4, 7.3, 5), 0.16))
    out.lantern((9.6, 5.2, 5), 1.7, 30, 0.9)


@building
def raft(out):
    raft_base(out)
    wall(out, 6.2, 0.4, 6.8, (-3, -2), 0.7, 9, BONE * 0.86, math.pi / 4)
    out.add("thatch", thatch([(0.4, 13.2), (1.8, 12.0), (4.6, 9.4), (7.2, 7.4), (9.2, 5.8)], 5, 46, mix(STRAW, TEAL, 0.62), mix(STRAW2, TEAL * 0.5, 0.6)).move((-3, 0, -2)))
    ring = np.linspace(0, 2 * math.pi, 31)
    out.add("gold", tube(np.stack([-3 + np.cos(ring) * 0.8, ring * 0 + 13, -2 + np.sin(ring) * 0.8], 1), np.full(31, 0.16), 7, None, False).paint(plain((224, 170, 80))))
    out.add("trim", beam((-3, 12.6, -2), (-3, 15.6, -2), 0.16, 6))
    for i, at in enumerate(((5.4, 0.4, -6.4), (6.6, 0.4, -5.2), (4.6, 0.4, -7.8))):
        out.add("pots", pot(at, kit.rng.uniform(1.4, 2.6), i))
    out.add("wicker", basket((-1.6, 0.4, 9.4), 1.2, 1.2), basket((1.2, 0.4, 10.2), 0.9, 0.9))
    out.add("pots", heap((-1.6, 1.2, 9.4), 1.0, 16, [(120, 150, 160), (150, 172, 176)], 0.3))
    flag_line(out, (-3, 12.8, -2), (10.9, 7, 5), 10, 1.0)


@building
def openraft(out):
    raft_base(out)
    out.add("hull", hull(13, 5, 2.6, 0.2).move((-5, 3.2, -4)).paint(lambda p, n: mix(WOOD, TEAL * 0.8, step(2.2, 2.7, p[:, 1]) * 0.7)))
    for z in (-7.4, -4, -0.6):
        out.add("wood", plank((-7.1, 2.8, z), (-2.9, 2.8, z), 0.8, 0.2))
        out.add("wood", beam((-7.4, 0.5, z), (-2.6, 0.5, z), 0.3))
    out.add("wood", beam((-5, 1, -4), (-5, 15.4, -4), 0.28), beam((-5, 5, -3.8), (-5, 5.6, 4.4), 0.17), beam((-5, 14.6, -4), (-5, 12.2, 3.0), 0.15))
    u, a = np.meshgrid(np.linspace(0, 1, 13), np.linspace(0, 1, 11), indexing="ij")
    u, a = u.ravel(), a.ravel()
    low, high = 5.2 + 0.5 * a, 14.4 - 2.2 * a
    p = np.stack([-5 + 1.3 * np.sin(a * math.pi) * np.sin(u * math.pi) + 0.06 * np.sin(u * 40), low + (high - low) * u, -3.7 + a * (7.9 - 1.2 * u)], 1)
    i, j = np.meshgrid(np.arange(12), np.arange(10), indexing="ij")
    q = (i * 11 + j).ravel()
    m = Mesh(p, np.concatenate([np.stack([q, q + 1, q + 12], 1), np.stack([q, q + 12, q + 11], 1)])).smooth()
    m.t = np.stack([a * 2.4, u * 3], 1)
    m.c = mix(np.tile(BONE, (len(p), 1)), RUST, step(0.16, 0.12, np.abs((u * 3.0) % 1 - 0.5))) * (0.88 + 0.16 * noise(p, 1.1)[:, None])
    out.add("cloth", m)
    out.add("rope", rope([(-5, 15, -4), (-4, 7, -9), (-5, 3.6, -10.2)], 0.05, 8))
    net(out, (3, 5.6, -11), (10, 5.4, -7), 3.4)
    for i, at in enumerate(((3.4, 0.4, 9.4), (4.8, 0.4, 8.8), (4.0, 0.4, 7.6))):
        out.add("pots", pot(at, kit.rng.uniform(1.4, 2.4), i))
    out.add("wicker", basket((6.6, 0.4, 9), 1.2, 1.1))
    out.add("pots", heap((6.6, 1.1, 9), 1.0, 16, [(120, 150, 160), (190, 120, 100)], 0.3))
