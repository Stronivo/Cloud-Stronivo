"""Trees, undergrowth and stone. Each builder returns {piece: Piece}."""
import math

import kit
from kit import *

PROPS = {}


class Piece:
    def __init__(self, mesh, material="Plaster", solid=False, glow=False, light=None, shine=0, clear=0, rides=""):
        self.mesh, self.material, self.solid, self.glow = mesh, material, solid, glow
        self.light, self.shine, self.clear = light, shine, clear  # light = (position, colour, range)
        self.rides = rides  # moves along with this other piece


def prop(name, variants=1, **args):
    def keep(fn):
        for i in range(variants):
            PROPS[name + ("" if variants == 1 else f"_{i + 1}")] = (fn, dict(args, variant=i))
        return fn

    return keep


MOSS = ((30, 62, 40), (66, 118, 52), (150, 178, 74), (196, 188, 92))
DEEP = ((22, 58, 48), (44, 104, 66), (108, 158, 82), (170, 190, 104))
RED = ((92, 30, 34), (196, 66, 44), (240, 138, 74), (252, 206, 120))
GOLD = ((140, 74, 32), (228, 152, 54), (250, 210, 116), (255, 238, 188))
BARK, BARK2 = rgb((104, 76, 58)), rgb((58, 42, 38))
PALE, PALE2 = rgb((222, 204, 176)), rgb((142, 114, 98))
LICHEN = rgb((92, 128, 62))


def bark(light, dark, moss=0.0, scale=1.0):
    def fn(p, n):
        grain = noise(p * V(3.2, 0.5, 3.2) / scale, 1.0)
        c = mix(dark, light, grain * 0.7 + 0.55)
        green = step(0.05, 0.5, fbm(p, 5 * scale) + n[:, 1] * 0.9 - 0.25) * moss
        return mix(c, LICHEN * (0.8 + 0.3 * grain[:, None]), green)

    return fn


def ridges(count, depth, flare=0.0, twist=1.2, foot=0.16):
    """Ribs along the trunk that open into roots at the ground."""

    def fn(a, t, p):
        t = t**1.6  # see trunk
        w = np.cos(a * count + t * twist) * 0.5 + 0.5
        root = max(0.0, 1 - t / foot) ** 2
        return 1 + depth * (w - 0.5) + 0.05 * noise(np.stack([np.cos(a) * 2, a * 0 + p[1] * 0.4, np.sin(a) * 2], 1)) + flare * root * (0.35 + w**2)

    return fn


def trunk(points, radii, rings=14, sides=12, **shape):
    at = np.linspace(0, 1, rings) ** 1.6  # more rings near the roots
    fine = curve(points, 101)
    line = np.stack([np.interp(at, np.linspace(0, 1, 101), fine[:, i]) for i in range(3)], 1)
    r = np.interp(at, np.linspace(0, 1, len(radii)), radii)
    return tube(line, r, sides, ridges(**shape)), curve(points, rings)


def branch(a, b, ra, rb, sag=0.12, sides=6):
    a, b = np.asarray(a, float), np.asarray(b, float)
    mid = (a + b) / 2 - V(0, np.linalg.norm(b - a) * sag, 0) + kit.rng.normal(0, 0.05, 3) * np.linalg.norm(b - a)
    return tube(curve([a, mid, b], 6), np.linspace(ra, rb, 6), sides)


def vines(anchors, colors, leaf=0.7, gap=0.9):
    parts, at, along = [], [], []
    for top, long in anchors:
        k = max(4, int(long / 2.6))
        t = np.linspace(0, 1, k)
        sway = kit.rng.uniform(0, 6)
        line = np.asarray(top, float) + np.stack([np.sin(t * 5 + sway) * 0.5, -t * long, np.cos(t * 4 + sway) * 0.5], 1)
        parts.append(tube(line, np.linspace(0.16, 0.07, k), 3))
        for s in np.arange(gap, long, gap):
            p = np.array([np.interp(s / long, t, line[:, i]) for i in range(3)])
            a = kit.rng.uniform(0, 6.28)
            at.append(p), along.append([math.cos(a), -0.9, math.sin(a)])
    stems = join(parts).paint(lambda p, n: np.tile(rgb(colors[0]), (len(p), 1)))
    at, along = np.array(at), np.array(along)
    size = leaf * kit.rng.uniform(0.7, 1.4, len(at))
    tone = mix(rgb(colors[1]), rgb(colors[2]), kit.rng.random(len(at)))
    return stems + blades(at, along, np.tile(V(0, 1, 0.1), (len(at), 1)), size * 1.6, size, along * V(1, 0, 1) + V(0, 0.8, 0), tone * 0.7, tone)


@prop("mossoak", 3)
def mossoak(variant):
    kit.seed(20 + variant)
    lean = [(1.6, -0.8), (-1.8, 1.0), (0.6, 2.0)][variant]
    body, line = trunk([(0, -1.5, 0), (lean[0] * 0.3, 5, lean[1] * 0.2), (lean[0], 11, lean[1]), (lean[0] * 0.6, 17, lean[1] * 1.5)],
                       [1.9, 1.35, 1.1, 0.7], 13, 14, count=5, depth=0.26, flare=1.0)
    spots = [((0, 23.5, 0), 7.2, 4.6)]
    for i in range(5 + variant % 2):
        a = i * 2 * math.pi / (5 + variant % 2) + variant
        d, y = kit.rng.uniform(6.2, 8.8), kit.rng.uniform(15.5, 20.5)
        spots.append(((math.cos(a) * d + lean[0], y, math.sin(a) * d + lean[1]), kit.rng.uniform(4.6, 6.2), kit.rng.uniform(2.9, 3.8)))
    wood, leaves = [body], []
    for c, r, h in spots:
        leaves.append(clump(c, (r, h, r), int(r * r * 9.5), 1.85, MOSS, detail=1))
        wood.append(branch(line[8 if c[1] < 22 else 11], np.array(c) - V(0, h * 0.35, 0), 0.62, 0.22))
    wood = join(wood).paint(bark(BARK, BARK2, 0.75))
    leaves = join(leaves)
    shade([leaves], 5, 0.36, 10, [wood])
    shade([wood], 5, 0.6, 14, [leaves])
    return {"Trunk": Piece(wood, solid=True), "Leaves": Piece(leaves)}


@prop("greatmoss", 2)
def greatmoss(variant):
    kit.seed(50 + variant)
    s = 1 if variant == 0 else -1
    body, line = trunk([(0, -4, 0), (2 * s, 16, 1), (-2 * s, 36, -2), (1 * s, 56, 1), (0, 70, 0)], [6.2, 4.7, 4.1, 3.4, 2.0], 24, 25,
                       count=5, depth=0.34, flare=1.5, twist=3.0 * s, foot=0.2)
    wood, leaves = [body], []
    for i in range(3):  # strangler stems wound around the trunk
        t = np.linspace(0, 1, 18)
        a = i * 2.1 + t * 4.4 * s
        core = np.stack([np.interp(t, np.linspace(0, 0.86, 24), line[:, k]) for k in range(3)], 1)
        r = 6.9 - 2.9 * t + 6 * np.maximum(0, 0.14 - t) * 5
        wood.append(tube(core + np.stack([np.cos(a) * r, t * 0, np.sin(a) * r], 1) * 0.93, 1.15 - 0.7 * t, 6))
    spots = [((0, 82, 0), 21, 9)]
    for i in range(8):
        a = i * 2.399 + variant
        ring = i % 2
        d, y = (24, 63) if ring else (17, 73)
        spots.append(((math.cos(a) * d, y + kit.rng.uniform(-3, 3), math.sin(a) * d), kit.rng.uniform(12, 15.5), kit.rng.uniform(5, 6.6)))
    hang = []
    for c, r, h in spots:
        leaves.append(clump(c, (r, h, r), int(r * r * 3.4), 3.7, DEEP, droop=0.5))
        wood.append(branch(line[17 if c[1] < 68 else 20], np.array(c) - V(0, h * 0.4, 0), 1.9, 0.6, 0.1, 7))
        for _ in range(3):
            a, d = kit.rng.uniform(0, 6.28), r * kit.rng.uniform(0.4, 0.85)
            hang.append(((c[0] + math.cos(a) * d, c[1] - h * 0.5, c[2] + math.sin(a) * d), kit.rng.uniform(14, 38)))
    shelves = []
    for i in range(7):  # bracket fungi
        a, y = i * 1.9 * s, 10 + i * 5.2
        core = np.array([np.interp(y, line[:, 1], line[:, k]) for k in (0, 2)])
        out = V(math.cos(a), 0, math.sin(a))
        w = 3.6 - i * 0.25
        m = blob(V(core[0], y, core[1]) + out * 4.6, (w, 0.55, w), 2, 0.1)
        shelves.append(m.paint(lambda p, n, o=out, q=core: mix(rgb((206, 112, 62)), rgb((250, 220, 164)), step(4, 7.5, (p[:, [0, 2]] - q) @ o[[0, 2]]))))
    wood = join(wood).paint(bark(BARK, BARK2, 0.95, 2.4))
    leaves, vine, shelf = join(leaves), vines(hang, ((56, 66, 40), (38, 92, 66), (126, 168, 84)), 1.1, 1.5), join(shelves)
    shade([leaves], 14, 0.38, 8, [wood])
    shade([wood], 9, 0.65, 14, [leaves, shelf])
    return {"Trunk": Piece(wood, solid=True), "Leaves": Piece(leaves), "Vines": Piece(vine), "Shelves": Piece(shelf)}


def paper(variant, main, second, size=1.0, tall=22, counts=10.0, leaf=1.65, wide=9):
    """Trees that grow sheets instead of leaves: layered, folded, papery."""
    body, line = trunk([(0, -1.2 * size, 0), (1.1 * size, tall * 0.3, 0.6), (-0.9 * size, tall * 0.65, -0.4), (0.3, tall * 1.08, 0)],
                       [1.55 * size, 1.1 * size, 0.95 * size, 0.5 * size], 14 if size < 2 else 22, 12 if size < 2 else 20,
                       count=4 if size < 2 else 6, depth=0.22, flare=1.25, twist=2)
    wood, leaves = [body], []
    tiers = [(0.80, 0.9, 5, main), (0.98, 0.62, 4, second), (1.14, 0.42, 3, main), (1.3, 0.16, 1, second)]
    for k, (y, d, count, tone) in enumerate(tiers):
        for i in range(count):
            a = i * 2 * math.pi / count + k * 0.7 + variant
            r = wide * (0.52 - 0.05 * k) * kit.rng.uniform(0.9, 1.1)
            c = V(math.cos(a) * d * wide * 0.78, y * tall + kit.rng.uniform(-0.7, 0.7) * size, math.sin(a) * d * wide * 0.78)
            leaves.append(clump(c, (r, r * 0.36, r), int((r / size) ** 2 * counts), leaf, tone, droop=0.05, fold=0.42, spread=0.9, detail=1 if size < 2 else 2))
            wood.append(branch(line[int(len(line) * (0.62 + 0.09 * k))], c - V(0, r * 0.12, 0), 0.45 * size, 0.14 * size, 0.06))
    wood = join(wood).paint(bark(PALE, PALE2, 0.15, size))
    rings = lambda p, n: wood.c * (1 - 0.22 * step(0.55, 0.85, np.sin(p[:, 1] * 2.4 / size + 2 * noise(p, 3 * size)))[:, None])
    wood.c = rings(wood.v, wood.n)
    leaves = join(leaves)
    shade([leaves], 4 * size, 0.34, 10, [wood])
    shade([wood], 4 * size, 0.6, 14, [leaves])
    return {"Trunk": Piece(wood, solid=True), "Leaves": Piece(leaves)}


@prop("papertree", 2)
def papertree(variant):
    kit.seed(80 + variant)
    return paper(variant, RED, GOLD)


@prop("papertree2", 2)
def papertree2(variant):
    kit.seed(90 + variant)
    return paper(variant, GOLD, ((176, 150, 116), (238, 224, 194), (255, 248, 230), (240, 170, 90)), tall=20)


@prop("elderpaper")
def elderpaper(variant):
    kit.seed(99)
    return paper(0, RED, GOLD, 5.6, 68, 24.0, 4.4, 40)


@prop("fern", 2)
def fern(variant):
    kit.seed(110 + variant)
    parts = []
    for i in range(9):
        green = rgb((66, 118, 54)) * kit.rng.uniform(0.8, 1.15)
        length = kit.rng.uniform(4.2, 6)
        turn, lean = i * 40 + kit.rng.uniform(-9, 9), kit.rng.uniform(16, 34)
        stem = frond((0, -0.2, 0), turn, lean, length, 0.12, 62, 7, colors=(green * 0.6, green * 0.6, green * 0.8), rib=0)
        spine = stem.v[8:16]
        d = unit(np.gradient(spine, axis=0))
        a = math.radians(turn)
        side = V(math.cos(a), 0, -math.sin(a))
        at, along, size = [], [], []
        for t in np.linspace(0.12, 0.97, 15):
            p = np.array([np.interp(t, np.linspace(0, 1, 8), spine[:, k]) for k in range(3)])
            q = d[min(7, int(t * 7.99))]
            for s in (-1, 1):
                at.append(p), along.append(side * s + q * 0.55), size.append(1.55 * math.sin(math.pi * (t * 0.86 + 0.12)) ** 0.8 + 0.12)
        size = np.array(size)
        up = np.tile(np.cross(side, unit(spine[-1] - spine[0])) * -1, (len(at), 1))
        up = np.where((up @ V(0, 1, 0) < 0)[:, None], -up, up)
        tone = mix(green * 0.72, np.minimum(green * 1.45, 1), np.tile(np.linspace(0, 1, 15).repeat(2), 1))
        parts += [stem, blades(at, along, up, size, size * 0.34 + 0.05, up + V(0, 0.5, 0), tone * 0.85, tone * 1.1, 0.12, 0.1)]
    return {"Leaves": Piece(join(parts))}


@prop("broadleaf", 2)
def broadleaf(variant):
    kit.seed(120 + variant)
    parts = []
    for i in range(8):
        tone = kit.rng.uniform(0.85, 1.15)
        colors = (rgb((30, 88, 66)) * tone, rgb((206, 96, 118)), rgb((120, 172, 92)) * tone)
        parts.append(frond((0, -0.4, 0), i * 137.5, 12 + i * 5.5, 15 - i * 0.7, 4.6 - i * 0.2, 46 + i * 3, 10, 0.05, 0.03,
                           lambda t: np.sin(np.pi * np.clip(t * 0.9 + 0.1, 0, 1)) ** 0.62 * np.clip(t * 7, 0.09, 1), colors, 0.13))
    for i in range(2):  # young leaves still rolled up
        a = i * 3 + 1
        line = curve([(0, 0, 0), (math.cos(a) * 0.6, 5, math.sin(a) * 0.6), (math.cos(a) * 1.8, 9.5, math.sin(a) * 1.8)], 7)
        parts.append(tube(line, [0.25, 0.42, 0.5, 0.45, 0.33, 0.2, 0.05], 6).paint(lambda p, n: mix(rgb((90, 140, 80)), rgb((226, 120, 134)), p[:, 1] / 9.5)))
    m = join(parts)
    shade([m], 4, 0.55, 14)
    return {"Leaves": Piece(m)}


@prop("spirebloom")
def spirebloom(variant):
    kit.seed(130)
    line = curve([(0, -0.4, 0), (0.3, 3, 0.1), (-0.2, 7, -0.1), (0.1, 11, 0)], 9)
    parts = [tube(line, np.linspace(0.3, 0.12, 9), 6).paint(lambda p, n: mix(rgb((40, 92, 64)), rgb((150, 70, 110)), p[:, 1] / 11))]
    for i in range(5):
        parts.append(frond((0, 0, 0), i * 72, 34, 4.2, 1.5, 60, 5, 0.02, 0.05, None, (rgb((38, 100, 72)), rgb((150, 84, 120)), rgb((120, 170, 96)))))
    for k, (y, count, size, lean) in enumerate([(5, 9, 2.5, 62), (6.6, 9, 2.2, 50), (8.1, 8, 1.9, 40), (9.5, 6, 1.5, 26)]):
        for i in range(count):
            inner = mix(rgb((222, 78, 130)), rgb((134, 78, 176)), np.full(1, k / 3))[0]
            parts.append(frond((0, y, 0), i * 360 / count + k * 21, lean, size, 0.95, 34, 4, 0.0, 0, None, (inner, inner * 0.55, np.minimum(inner * 1.45 + 0.12, 1))))
    petals = join(parts)
    shade([petals], 1.6, 0.5, 14)
    pearls = join([blob((math.cos(a) * 0.35, 10.6 + 0.35 * i, math.sin(a) * 0.35), 0.26 - 0.03 * i, 1, 0) for i, a in enumerate(np.arange(5) * 2.4)])
    return {"Flower": Piece(petals), "Pearls": Piece(pearls.paint(lambda p, n: np.tile(rgb((120, 236, 222)), (len(p), 1))), glow=True, light=((0, 11, 0), (90, 226, 214), 10))}


@prop("lampcap", 2)
def lampcap(variant):
    """Light trees: a tall stalk, a rippled hood and glowing strings."""
    kit.seed(140 + variant)
    s = 1 - 2 * variant
    stalk, line = trunk([(0, -2, 0), (2.4 * s, 12, 0.8), (-1.2 * s, 26, -0.8), (0.4, 39, 0)], [2.3, 1.45, 1.2, 1.5], 16, 14, count=7, depth=0.2, flare=1.5, twist=2.5 * s)
    stalk.paint(lambda p, n: mix(rgb((70, 40, 74)), rgb((178, 138, 178)), noise(p * V(2.6, 0.35, 2.6)) * 0.6 + 0.35 + p[:, 1] / 110))
    rings, sides = 11, 44
    a = np.arange(sides) / sides * 2 * math.pi

    def hood(radius, top, drop, lift, tone):
        t = np.linspace(0.02, 1, rings)
        v = []
        for u in t:
            wave = (np.sin(a * 7 + variant) * 0.055 + np.sin(a * 3 + 1.3) * 0.07) * u**3
            r = radius * u * (1 + wave)
            v.append(np.stack([np.cos(a) * r, top - drop * u**2.6 + wave * radius * 0.55 + lift * u, np.sin(a) * r], 1))
        v = np.concatenate(v)
        f = []
        for i in range(rings - 1):
            for j in range(sides):
                p, q = i * sides + j, i * sides + (j + 1) % sides
                f += [[p, q + sides, q], [p, p + sides, q + sides]]
        m = Mesh(v, f).smooth()
        d = np.linalg.norm(m.v[:, [0, 2]], axis=1) / radius
        spots = step(0.28, 0.42, fbm(m.v, 4.5, variant))
        m.c = mix(mix(rgb((84, 46, 132)), rgb((178, 108, 196)), d**2), rgb((244, 190, 222)), np.maximum(spots * 0.7, step(0.9, 1.0, d)))
        return m

    top = hood(20, 44, 9.5, 0, 0)
    small = hood(9, 0, 4.5, 0, 0).move((7.5 * s, 25.5, 3.5))
    gills, rim = [], 19
    for i in range(30):
        b = i / 30 * 2 * math.pi
        o = V(math.cos(b), 0, math.sin(b))
        t = np.linspace(0.1, 0.93, 6)
        up = np.stack([o[0] * t * rim, 43.6 - 9.5 * t**2.6 - 0.1, o[2] * t * rim], 1)
        low = up - np.stack([t * 0, 1.9 * np.sin(np.pi * (t * 0.85 + 0.08)), t * 0], 1)
        v = np.concatenate([up, low])
        f = [q for j in range(5) for q in ([j, j + 1, j + 7], [j, j + 7, j + 6])]
        c = mix(rgb((74, 206, 206)), rgb((190, 250, 236)), np.tile(t, 2))
        gills.append(Mesh(v, f, np.tile(V(-o[2], -0.4, o[0]), (12, 1)), c))
    neck = branch(line[9], (7.5 * s, 25, 3.5), 0.75, 0.6, 0.2, 8).paint(lambda p, n: np.tile(rgb((132, 92, 140)), (len(p), 1)))
    strings, beads = [], []
    for i in range(22):
        b, d = i * 2.399, 17.8 * math.sqrt((i + 3) / 26)
        x, z, y = math.cos(b) * d, math.sin(b) * d, 43 - 9.5 * (d / 20) ** 2.6
        long = kit.rng.uniform(6, 17)
        strings.append(tube([(x, y, z), (x + 0.2, y - long / 2, z), (x, y - long, z)], [0.13, 0.1, 0.07], 4))
        for t in (0.45, 0.72, 1.0):
            beads.append(blob((x, y - long * t, z), 0.2 + 0.32 * t, 1, 0))
    glow = join(gills + [m.paint(lambda p, n: np.tile(rgb((128, 240, 226)), (len(p), 1))) for m in strings + beads])
    caps = join([top, small])
    shade([stalk], 9, 0.45, 12, [caps])
    return {"Trunk": Piece(join([stalk, neck]), solid=True), "Cap": Piece(caps), "Glow": Piece(glow, glow=True, light=((0, 33, 0), (90, 226, 214), 50))}


@prop("lampbud", 2)
def lampbud(variant):
    kit.seed(150 + variant)
    stems, caps, glow = [], [], []
    for i in range(6):
        a, d = i * 2.399 + variant, 0.5 + i * 0.42
        h, r = 4.2 - i * 0.5, 1.5 - i * 0.14
        top = V(math.cos(a) * d * 1.3, h, math.sin(a) * d * 1.3)
        stems.append(tube(curve([(math.cos(a) * d * 0.7, -0.4, math.sin(a) * d * 0.7), top * V(0.8, 0.55, 0.8), top], 6), np.linspace(0.24, 0.13, 6) * (1.2 - i * 0.1), 6))
        t = np.linspace(0.04, 1, 5)
        b = np.arange(12) / 12 * 2 * math.pi
        v = np.concatenate([np.stack([np.cos(b) * r * u, h + r * 0.75 * (1 - u**2.2) - 0.1 * np.cos(b * 4) * u**3 + b * 0, np.sin(b) * r * u], 1) + V(top[0], 0, top[2]) for u in t])
        f = [q for k in range(4) for j in range(12) for q in ([k * 12 + j, (k + 1) * 12 + (j + 1) % 12, k * 12 + (j + 1) % 12], [k * 12 + j, (k + 1) * 12 + j, (k + 1) * 12 + (j + 1) % 12])]
        m = Mesh(v, f).smooth()
        m.c = mix(rgb((208, 110, 206)), rgb((96, 58, 150)), np.repeat(t, 12))
        caps.append(m)
        glow.append(blob(top - V(0, 0.08, 0), (r * 0.82, 0.2, r * 0.82), 1, 0).paint(lambda p, n: np.tile(rgb((120, 238, 224)), (len(p), 1))))
    stems = join(stems).paint(lambda p, n: mix(rgb((86, 56, 96)), rgb((190, 170, 200)), p[:, 1] / 4))
    return {"Caps": Piece(join([stems] + caps)), "Glow": Piece(join(glow), glow=True, light=((0, 3, 0), (90, 226, 214), 14))}


@prop("lanternbush", 2)
def lanternbush(variant):
    kit.seed(160 + variant)
    leaves = join([clump((math.cos(a) * 1.3, 1.3 + 0.5 * (i % 2), math.sin(a) * 1.3), (1.6, 1.25, 1.6), 46, 1.15, ((52, 62, 34), (112, 122, 56), (186, 176, 86), (226, 150, 70)), detail=1) for i, a in enumerate(np.arange(4) * 1.57 + variant)])
    fruit, husk = [], []
    for i in range(7):
        a = i * 2.399 + variant
        c = V(math.cos(a) * 1.9, 1.7 + 0.35 * (i % 4), math.sin(a) * 1.9)
        fruit.append(blob(c, (0.36, 0.5, 0.36), 1, 0).paint(lambda p, n, y=c[1]: mix(rgb((255, 104, 40)), rgb((255, 196, 92)), p[:, 1] - y + 0.5)))
        for k in range(4):
            husk.append(frond(c + V(0, 0.6, 0), k * 90 + i * 20, 118, 0.8, 0.42, 34, 3, 0, 0, None, (rgb((150, 66, 44)), rgb((90, 44, 36)), rgb((214, 128, 66)))))
    shade([leaves], 2, 0.5, 12)
    return {"Leaves": Piece(join([leaves] + husk)), "Fruit": Piece(join(fruit), glow=True, light=((0, 2.4, 0), (255, 138, 52), 9))}


@prop("reedclump", 2)
def reedclump(variant):
    kit.seed(170 + variant)
    parts = []
    for i in range(16):
        a, lean, tall = kit.rng.uniform(0, 360), kit.rng.uniform(3, 17), kit.rng.uniform(3.4, 5.8)
        root = V(*(kit.rng.normal(0, 0.42, 2)), 0)[[0, 2, 1]] + V(0, -0.3, 0)
        tone = mix(rgb((206, 176, 104)), rgb((132, 156, 96)), kit.rng.random(1))[0]
        parts.append(frond(root, a, lean, tall, 0.3, 24, 4, 0, 0, lambda t: 1.05 - t, (tone * 0.75, tone * 0.6, np.minimum(tone * 1.2, 1))))
        if i % 3 == 0:
            r = math.radians(a)
            o = V(math.sin(r), 0, math.cos(r)) * math.sin(math.radians(lean + 5))
            top = root + o * tall * 1.12 + V(0, tall * 1.12, 0)
            parts.append(tube([root, (root + top) / 2 - o * 0.2, top], [0.09, 0.08, 0.06], 4).paint(lambda p, n: np.tile(rgb((150, 140, 84)), (len(p), 1))))
            parts.append(blob(top + V(0, 0.4, 0), (0.24, 0.85, 0.24), 2, 0.3, 0.3).paint(lambda p, n: mix(rgb((112, 48, 34)), rgb((206, 116, 70)), n[:, 1] * 0.5 + 0.5)))
    return {"Reeds": Piece(join(parts))}


# Stone -----------------------------------------------------------------------
def boulder(c, r, tris, sharp=0.5, shift=0.0, layers=0.0):
    """Rock split along flat planes, then worn by noise."""
    c, r = np.asarray(c, float), np.asarray(r, float)
    planes = unit(kit.rng.normal(0, 1, (11, 3)) * V(1, 0.8, 1))
    cut = kit.rng.uniform(0.62, 0.95, 11)
    size = r.max()

    def d(p):
        q = (p - c) / r
        e = np.linalg.norm(q, axis=-1) - 1
        e = np.maximum(e, (q @ planes.T - cut).max(-1) * 1.0)
        n = fbm(p, size * 0.45, shift) * 0.13 + noise(p, size * 0.12, shift) * 0.035
        if layers:
            n = n + layers * np.abs(np.sin(p[..., 1] * 2.2 / size * 3 + 2 * noise(p, size * 0.8)))
        return (e - n * sharp) * r.min()

    d.box = (c - r * 1.15, c + r * 1.15)
    return carved(d, tris, 44)


def stone(light, dark, moss=None):
    def fn(p, n):
        c = mix(dark, light, fbm(p, 2.6) * 0.8 + 0.5 + noise(p, 0.5) * 0.12)
        c = c * (0.86 + 0.2 * np.clip(n[:, 1:2], 0, 1))
        if moss is not None:
            c = mix(c, moss * (0.85 + 0.3 * noise(p, 0.7)[:, None]), step(0.35, 0.75, n[:, 1] + 0.5 * fbm(p, 3)))
        return c

    return fn


@prop("fallrock", 2)
def fallrock(variant):
    kit.seed(180 + variant)
    m = join([boulder((0, 1.2, 0), (4.6, 3.9, 5), 900, layers=0.05), boulder((2.8, 0.5, 4.4), (2.8, 2.3, 3), 420, shift=4), boulder((-3.4, 0.1, 3), (1.7, 1.4, 1.9), 200, shift=9)])
    m.paint(stone(rgb((150, 146, 138)), rgb((78, 78, 82)), rgb((86, 124, 58))))
    shade([m], 3, 0.6, 18)
    return {"Rock": Piece(m, "Slate", solid=True)}


@prop("slagrock", 2)
def slagrock(variant):
    kit.seed(190 + variant)
    m = join([boulder((0, 1.8, 0), (4.8, 4, 4.4), 1000, 0.9), boulder((4, 0.8, 3), (2.8, 2.3, 3.2), 420, 0.9, 4)])
    crack = lambda p: np.abs(fbm(p, 2.6, 5 + variant))
    hot = 1 - step(0.02, 0.09, crack(m.v))
    m.v -= m.n * hot[:, None] * 0.35
    m.paint(stone(rgb((92, 84, 86)), rgb((34, 31, 34))))
    shade([m], 3, 0.6, 18)
    m.c = np.clip(mix(m.c, rgb((255, 112, 34)), hot * 0.9), 0, 1)
    face = m.f[(hot[m.f] > 0.45).all(1)]
    ids, back = np.unique(face, return_inverse=True)
    lava = Mesh(m.v[ids] + m.n[ids] * 0.05, back.reshape(-1, 3), m.n[ids], np.tile(rgb((255, 116, 36)), (len(ids), 1)))
    out = {"Rock": Piece(m, solid=True)}
    if len(lava.f) > 4:
        out["Vein"] = Piece(lava, glow=True)
    return out


@prop("glassshard", 2)
def glassshard(variant):
    kit.seed(200 + variant)
    parts = []
    for i in range(9):
        a, lean = i * 2.399, 6 + i * 4.6
        tall, w = 12.5 - i * 1.05, 1.5 - i * 0.1
        k = 6
        b = np.arange(k) / k * 2 * math.pi + kit.rng.uniform(0, 1)
        rr = w * kit.rng.uniform(0.75, 1.15, k)
        ring = np.stack([np.cos(b) * rr, b * 0, np.sin(b) * rr], 1)
        tip = V(kit.rng.normal(0, w * 0.3), tall, kit.rng.normal(0, w * 0.3))
        v = np.concatenate([ring * 0.8 + V(0, -1.4, 0), ring + V(0, tall * 0.28, 0), ring * 0.82 + np.stack([b * 0, tall * kit.rng.uniform(0.66, 0.84, k), b * 0], 1), [tip]])
        f = [q for s in range(2) for j in range(k) for q in ([s * k + j, (s + 1) * k + j, (s + 1) * k + (j + 1) % k], [s * k + j, (s + 1) * k + (j + 1) % k, s * k + (j + 1) % k])]
        f += [[2 * k + j, 3 * k, 2 * k + (j + 1) % k] for j in range(k)]
        hue = kit.rng.random()
        m = Mesh(v, f)
        m.c = mix(mix(rgb((36, 104, 116)), rgb((120, 96, 168)), np.full(len(v), hue * 0.6)), rgb((214, 248, 238)), step(0, 1, v[:, 1] / tall) * 0.95)
        m = m.flat()
        m.c = np.clip(m.c * (0.85 + 0.35 * np.repeat(kit.rng.random(len(m.f)), 3)[:, None]), 0, 1)
        parts.append(m.move((math.cos(a) * i * 0.33, 0, math.sin(a) * i * 0.33), rot(0, -math.degrees(a) + 90, 0) @ rot(lean, 0, 0)))
    return {"Shards": Piece(join(parts), "Glass", solid=True, shine=0.12)}


@prop("saltfan", 2)
def saltfan(variant):
    """Sea fans of salt: ribs that fork, with a web between them."""
    kit.seed(210 + variant)
    parts = []
    for i, (turn, size, x, z, tones) in enumerate([(0, 1, 0, 0, ((168, 84, 110), (246, 198, 190))), (62, 0.72, 1.5, 1.7, ((92, 52, 88), (206, 130, 158))), (-48, 0.6, -1.6, 1.2, ((186, 116, 108), (250, 224, 204)))]):
        k, rows = 19, 9
        t = np.linspace(-1, 1, k)
        v, c = [], []
        for u in np.linspace(0, 1, rows):
            ang = t * math.radians(66)
            r = 0.4 + 7 * u * (1 + 0.1 * np.sin(t * 11 + variant) * u)
            ripple = (np.arange(k) % 2 - 0.5) * 0.5 * u + np.sin(t * 5 + u * 3) * 0.5 * u
            v.append(np.stack([np.sin(ang) * r, np.cos(ang) * r - 0.4, ripple], 1))
            tone = np.clip(u * 0.85 + (np.arange(k) % 2) * 0.22 - 0.08 + 0.15 * np.sin(u * 22), 0, 1)
            c.append(mix(rgb(tones[0]), rgb(tones[1]), tone))
        f = [q for a in range(rows - 1) for b in range(k - 1) for q in ([a * k + b, (a + 1) * k + b, (a + 1) * k + b + 1], [a * k + b, (a + 1) * k + b + 1, a * k + b + 1])]
        web = Mesh(np.concatenate(v), f, None, np.concatenate(c)).smooth()
        ribs = join([tube(np.array([row[j] for row in v]), np.linspace(0.2, 0.07, rows), 4) for j in range(1, k, 3)])
        ribs.paint(lambda p, n, q=tones: mix(rgb(q[0]) * 0.8, rgb(q[1]), p[:, 1] / 7))
        parts.append((web + ribs).move((x, 0, z), rot(0, turn, 0), size))
    m = join(parts)
    shade([m], 2, 0.45, 14)
    return {"Fan": Piece(m)}
