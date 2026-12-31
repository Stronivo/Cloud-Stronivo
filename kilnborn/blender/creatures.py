"""Creatures. Piece names match src/shared/Models.luau, which holds the hinges
the game animates them around; specs without a piece here were merged into a
neighbour. Everything is in creature space: origin at the centre, forward -Z."""
import math

import kit
from kit import *
from plants import Piece

CREATURES = {}

CREAM, INK, RUST, OCHRE = rgb((240, 226, 196)), rgb((40, 34, 40)), rgb((170, 74, 44)), rgb((214, 150, 62))
CELADON, CLAY, BRICK, SOOT = rgb((143, 186, 164)), rgb((184, 116, 84)), rgb((150, 74, 54)), rgb((62, 57, 60))
EMBER, GOLD, ROSE, TEAL = rgb((255, 138, 52)), rgb((240, 190, 82)), rgb((234, 160, 160)), rgb((46, 134, 138))
GLASS, STRAW, BONE, PLUM = rgb((184, 232, 222)), rgb((214, 180, 112)), rgb((236, 224, 202)), rgb((112, 60, 88))
RAW, WOOD, IRON = rgb((168, 156, 146)), rgb((122, 84, 58)), rgb((70, 66, 72))


def creature(name, **args):
    def keep(fn):
        CREATURES[name] = (fn, args)
        return fn

    return keep


def plain(color):
    return lambda p, n: np.tile(color, (len(p), 1))


def hide(base, belly=None, back=None, spots=None, scale=1.0, amount=0.5):
    """Skin: lighter below, darker above, mottled, with optional spots."""
    belly = np.minimum(base * 1.25 + 0.05, 1) if belly is None else belly
    back = base * 0.66 if back is None else back

    def fn(p, n):
        c = mix(np.tile(base, (len(p), 1)), belly, step(0.1, -0.7, n[:, 1]) * 0.85)
        c = mix(c, back, step(0.2, 0.95, n[:, 1] + 0.4 * fbm(p, 1.4 * scale)) * 0.8)
        c = c * (1 + 0.12 * noise(p, 0.35 * scale)[:, None])
        if spots is not None:
            c = mix(c, spots, step(0.22, 0.34, noise(p, 0.8 * scale, 4)) * step(-0.3, 0.4, n[:, 1]) * amount)
        return c

    return fn


def glaze(m, color, level, scale=1.0, soft=0.12):
    """Glaze poured from above: a glossy colour that ends in drips."""
    edge = level + 0.7 * scale * noise(m.v * V(1, 0.15, 1), 0.7 * scale)
    m.c = mix(m.c, color * (0.9 + 0.25 * np.clip(m.n[:, 1:2], 0, 1)), step(-soft, soft, (m.v[:, 1] - edge) / scale))
    return m


def eye(c, r, look, iris=GOLD):
    """A wet dark eye with a ring of colour and a glint."""
    look = unit(np.asarray(look, float))
    m = blob(c, r, 2, 0)
    d = m.n @ look
    m.c = mix(np.tile(INK, (len(d), 1)), iris, step(0.55, 0.72, d) * (1 - step(0.86, 0.93, d)))
    m.c = np.where((m.n @ unit(look + V(0, 0.75, 0)) > 0.95)[:, None], 1.0, m.c)
    return m


def both(m):
    return m.mirror() + m


def sides(name, m, **kw):
    """`m` is modelled on the right (+X); returns the L and R pieces."""
    return {name + "L": Piece(m.mirror(), **kw), name + "R": Piece(m, **kw)}


def cones(at, along, long, wide, color, tip=None, k=5):
    """Many small spikes."""
    at, along = np.asarray(at, float), unit(along)
    a = np.arange(k) / k * 2 * math.pi
    v, f, c = [], [], []
    for i, (p, d) in enumerate(zip(at, along)):
        s = unit(np.cross(d, [0.3, 0.9, 0.2]))
        u = np.cross(d, s)
        w = wide[i] if np.ndim(wide) else wide
        h = long[i] if np.ndim(long) else long
        ring = p + (np.cos(a)[:, None] * s + np.sin(a)[:, None] * u) * w
        b = i * (k + 1)
        v += [ring, [p + d * h]]
        f += [[b + j, b + (j + 1) % k, b + k] for j in range(k)]
        c += [np.tile(color, (k, 1)), [color if tip is None else tip]]
    m = Mesh(np.concatenate(v), f, None, np.concatenate(c))
    return m.smooth()


def fur(c, r, count, length, base, tip, sweep=(0, -0.2, 0.7), hollow=None):
    """Tufts laid over an ellipsoid, swept backwards."""
    c, r = np.asarray(c, float), np.asarray(r, float)
    k = np.arange(count) + 0.5
    y = 1 - 2 * k / count
    a = k * 2.399963
    d = np.stack([np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)], 1)
    if hollow is not None:
        d = d[hollow(d)]
    count = len(d)
    n = unit(d / r)
    along = unit(n * 0.45 + np.asarray(sweep) + kit.rng.normal(0, 0.12, (count, 3)))
    size = length * kit.rng.uniform(0.75, 1.3, count)
    tone = 1 + kit.rng.normal(0, 0.07, (count, 1))
    return blades(c + d * r * 0.95, along, n, size, size * 0.52, n + V(0, 0.2, 0), base * tone, np.clip(tip * tone, 0, 1), 0.2, 0.1)


def feathers(roots, along, up, long, wide, base, tip, rib=None):
    """Large flight feathers: a rounded vane with a rib, one per root."""
    parts = []
    for i, (p, d, u) in enumerate(zip(np.asarray(roots, float), unit(along), unit(up))):
        s = unit(np.cross(d, u))
        q = np.cross(s, d)
        h, w = long[i] if np.ndim(long) else long, wide[i] if np.ndim(wide) else wide
        t = np.linspace(0, 1, 6)
        half = w / 2 * np.array([0.35, 0.85, 1, 1, 0.8, 0.12])
        mid = p + d * (t * h)[:, None] - q * (0.12 * h * t**2)[:, None]
        v = np.concatenate([mid - s * half[:, None], mid + q * (0.12 * w), mid + s * half[:, None]])
        f = [e for j in range(5) for a in (0, 6) for e in ([a + j, a + j + 6, a + j + 7], [a + j, a + j + 7, a + j + 1])]
        c = mix(base, tip, t**1.3)
        r = mix(base * 0.7 if rib is None else rib, tip, t * 0.5)
        parts.append(Mesh(v, f, np.tile(q, (18, 1)), np.concatenate([c, r, c])))
    return join(parts)


def sheet(front, back, nu, nv, paint, lift=None, veins=(), vein=None, thick=0.09):
    """A membrane between two curves; paint(u, w, p) colours it."""
    a, b = curve(front, nu), curve(back, nu)
    w = np.linspace(0, 1, nv)
    grid = a[:, None] * (1 - w)[None, :, None] + b[:, None] * w[None, :, None]
    u = np.linspace(0, 1, nu)
    if lift:
        grid[..., 1] += lift(u[:, None], w[None])
    f = []
    for i in range(nu - 1):
        for j in range(nv - 1):
            q = i * nv + j
            f += [[q, q + 1, q + nv + 1], [q, q + nv + 1, q + nv]]
    v = grid.reshape(-1, 3)
    uu, ww = np.repeat(u, nv), np.tile(w, nu)
    m = Mesh(v, f, None, np.clip(paint(uu, ww, v), 0, 1)).smooth()
    if m.n[:, 1].mean() < 0:
        m.f, m.n = m.f[:, ::-1], -m.n
    ribs = []
    for at, reach in veins:
        k = int(reach * (nu - 1)) + 1
        line = np.array([[np.interp(at, w, grid[i, :, x]) for x in range(3)] for i in range(k)])
        ribs.append(tube(line, np.linspace(thick, thick * 0.35, k), 4).paint(plain(vein)))
    return join([m] + ribs)


def limb(points, radii, foot=None, tris=240, res=30, color=None):
    parts = [path(points, radii)] + ([foot] if foot is not None else [])
    m = carved(blend(max(radii) * 0.5, *parts) if len(parts) > 1 else parts[0], tris, res)
    return m.paint(color) if color else m


# Moths -----------------------------------------------------------------------
@creature("vellwing", body=CREAM, wing=STRAW, mark=RUST, deep=PLUM)
@creature("goldwing", body=BONE, wing=GOLD, mark=EMBER, deep=BRICK)
def moth(body, wing, mark, deep):
    kit.seed(300)
    core = blob((0, 0, -0.5), (1.85, 1.8, 2.3), 2, 0.08).paint(hide(body * 0.8, body * 0.7, wing * 0.8))
    coat = fur((0, 0, -0.5), (1.95, 1.9, 2.4), 230, 1.25, body * 0.78, body * 1.06, hollow=lambda d: ~((d[:, 1] > 0.62) & (abs(d[:, 0]) < 0.6)))
    ruff = fur((0, 0.25, -2.35), (1.6, 1.55, 0.7), 90, 1.25, mark * 0.9, body, (0, 0, 0.25))
    legs = []
    for x, z, s in ((0.95, -1.9, 1), (1.15, -0.6, 1.1), (1.05, 0.9, 1.15)):
        line = [(x, -1.1, z), (x + 1.1 * s, -1.6, z - 0.2), (x + 0.9 * s, -2.9, z + 0.1), (x + 1.3 * s, -3.3, z - 0.35)]
        legs.append(tube(curve(line, 8), np.linspace(0.24, 0.1, 8), 5).paint(lambda p, n: mix(deep, INK, step(-1.4, -2.6, p[:, 1]))))
    thorax = join([core, coat, ruff, both(join(legs))])

    ring = lambda p: 0.13 * np.sin((p[..., 2]) * 5.2)
    tail = carved(rough(blend(0.8, ell((0, -0.4, 3.2), (1.6, 1.5, 2.4)), ell((0, -0.75, 5.4), (1.05, 0.95, 2.1))), ring, 0.2), 900, 46)
    tail.paint(lambda p, n: mix(mix(wing, mark, step(-0.1, 0.5, np.sin(p[:, 2] * 5.2 + 2.9))), body, step(0.0, -0.8, n[:, 1]) * 0.7))
    tuft = fur((0, -0.85, 7.0), (0.7, 0.65, 0.5), 34, 1.1, mark, body, (0, 0, 1.2))

    skull = carved(blend(0.4, ell((0, 0.5, -3.6), (1.05, 1.0, 1.05)), ell((0, 0.05, -4.35), (0.55, 0.45, 0.55))), 420, 34).paint(hide(body, body, wing))
    cheeks = fur((0, 0.5, -3.3), (1.15, 1.1, 0.75), 80, 0.8, wing, body, (0, 0.1, 0.35))
    gaze = both(eye((0.86, 0.72, -4.05), 0.52, (0.75, 0.15, -0.8), mark))
    curl = tube(curve([(0, -0.1, -4.8), (0, -0.5, -5.2), (0, -1.0, -5.0), (0, -1.0, -4.7), (0, -0.8, -4.75)], 10), np.linspace(0.13, 0.05, 10), 5).paint(plain(deep))

    line = curve([(0.45, 1.25, -4.2), (0.95, 2.4, -4.8), (1.8, 3.3, -5.7), (2.9, 3.6, -6.8)], 12)
    stem = tube(line, np.linspace(0.11, 0.04, 12), 5).paint(plain(deep))
    t = np.linspace(0.12, 1, 24)
    at = np.stack([np.interp(t, np.linspace(0, 1, 12), line[:, i]) for i in range(3)], 1)
    d = unit(np.gradient(at, axis=0))
    barb = np.sin(np.pi * (t * 0.85 + 0.1)) * 1.05 + 0.1
    out = unit(np.cross(d, V(0.5, -0.6, -0.4)))
    comb = [blades(at, d * 0.5 + out * s, np.cross(d, out) * s, barb, barb * 0.2 + 0.04, np.cross(d, out), np.tile(mark, (24, 1)), np.tile(body, (24, 1)), 0.1, 0.12) for s in (-1, 1)]
    antenna = join([stem] + comb)

    def pattern(eye_u, eye_w, r):
        def fn(u, w, p):
            c = mix(np.tile(wing, (len(u), 1)), body, step(0.5, 0.05, u) * 0.55)
            c = c * (0.93 + 0.1 * np.sin(w * 46)[:, None])
            band = np.abs(u - 0.62 - 0.05 * np.sin(w * 13))
            c = mix(c, mark, (1 - step(0.03, 0.06, band)) * 0.85)
            c = mix(c, deep, step(0.80, 0.86, u + 0.03 * np.sin(w * 25)))
            c = mix(c, body, (1 - step(0.012, 0.03, np.abs(u - 0.93 - 0.02 * np.sin(w * 25)))) * 0.9)
            d = np.hypot((u - eye_u) * 1.6, w - eye_w) / r
            c = mix(c, deep, 1 - step(0.95, 1.1, d))
            c = mix(c, GOLD, 1 - step(0.7, 0.85, d))
            c = mix(c, INK, 1 - step(0.42, 0.55, d))
            return mix(c, rgb((150, 226, 214)), 1 - step(0.14, 0.24, d))

        return fn

    ripple = lambda u, w: 0.5 * np.sin(u * 2.6) * (1 - w * 0.6) - 0.22 * np.cos(w * 18) * u
    fore = sheet([(1.5, 0.9, -2.2), (6, 1.3, -5.2), (11.5, 1.3, -6.4), (15.6, 1, -4.9)], [(1.5, 0.8, 0.6), (6, 0.8, 1.6), (10.6, 0.8, 2.2), (14.4, 0.7, 0.4)],
                 26, 17, pattern(0.5, 0.5, 0.25), ripple, [(0, 1), (0.25, 0.95), (0.5, 0.9), (0.75, 0.86)], deep, 0.16)
    hind = sheet([(1.4, 0.6, 0.9), (5, 0.7, 1.6), (9.2, 0.6, 2.4), (10.9, 0.5, 4.6)], [(1.2, 0.5, 4.2), (3.4, 0.4, 7.6), (5.4, 0.3, 9.6), (7.2, 0.2, 9.2)],
                 20, 15, pattern(0.56, 0.45, 0.23), ripple, [(0, 1), (0.33, 0.9), (0.66, 0.88), (1, 0.8)], deep, 0.13)

    seat = carved(blend(0.3, box((0, 1.95, 0.1), (1.15, 0.16, 1.5), 0.15), ell((0, 2.15, 1.5), (1.05, 0.5, 0.35)), ell((0, 2.2, -1.25), (0.5, 0.5, 0.3))), 420, 34)
    seat.paint(lambda p, n: mix(np.tile(RUST, (len(p), 1)), GOLD, step(0.92, 1.0, np.abs(p[:, 0])) * 0.9))
    straps = [tube(curve([(-2.0, 0.2, z), (-1.3, 1.65, z), (0, 2.05, z), (1.3, 1.65, z), (2.0, 0.2, z)], 11), np.full(11, 0.12), 4).paint(plain(WOOD)) for z in (-0.7, 0.9)]
    shade([core, tail, skull], 2.5, 0.35, 14)
    return {
        "Thorax": Piece(thorax), "Abdomen": Piece(tail + tuft), "Head": Piece(join([skull, cheeks, gaze, curl])),
        "Saddle": Piece(join([seat] + straps)), **sides("Antenna", antenna), **sides("ForeWing", fore), **sides("HindWing", hind),
    }


# Kilnram ---------------------------------------------------------------------
def tile(at, down, up, long, wide, color):
    """A curved roof tile lying along `down`."""
    s = unit(np.cross(up, down))
    q = np.cross(down, s)
    a = np.linspace(-1, 1, 5)
    arch = np.cos(a * 1.25) * wide * 0.36
    row = s * (a * wide / 2)[:, None] + q * arch[:, None]
    top, low = at + row, at + down * long + row * 1.08 + q * wide * 0.12
    rim = low - q * wide * 0.16
    v = np.concatenate([top, low, low, rim])
    f = [e for i in range(4) for b in (0, 10) for e in ([b + i, b + i + 5, b + i + 6], [b + i, b + i + 6, b + i + 1])]
    n = unit(np.concatenate([q + s * (a * 0.8)[:, None]] * 2 + [np.tile(down, (10, 1))]))
    c = np.concatenate([np.tile(color * 0.68, (5, 1)), np.tile(color, (5, 1)), np.tile(color * 0.6, (10, 1))])
    return Mesh(v, f, n, c)


def roof(c, r, rows, wide, color, front, back):
    """Rows of tiles running down both flanks of a rounded back."""
    out = []
    for s in (-1, 1):
        for j in range(rows):
            a0 = 0.12 + j * 1.18 / rows
            long = 1.55 * r[0] / rows
            for z in np.arange(front, back, wide * 0.93):
                k = math.sqrt(max(0.05, 1 - (z / r[2]) ** 2))
                p = V(s * math.sin(a0) * r[0] * k, math.cos(a0) * r[1] * k, z + (j % 2) * wide * 0.45)
                n = unit(p / (np.asarray(r) ** 2))
                d = unit(V(s, 0, 0) - n * n[0] * s - n * 0.0)
                tone = color * kit.rng.uniform(0.82, 1.16)
                out.append(tile(np.asarray(c) + p + n * (0.12 + 0.05 * (rows - j)), d, n, long, wide, tone))
    return out


@creature("kilnram")
def kilnram():
    kit.seed(310)
    body = carved(blend(1.0, ell((0, 0, -1.4), (2.0, 1.95, 2.2)), ell((0, -0.1, 1.7), (2.15, 1.9, 2.2)), ell((0, 0.7, -3.0), (1.15, 1.35, 1.2)),
                        both_sdf((1.35, -0.7, -2.0), (0.8, 1.2, 1.0)), both_sdf((1.4, -0.6, 2.2), (0.85, 1.25, 1.15))), 1100, 50)
    body.paint(hide(CLAY, CREAM, CLAY * 0.8, None, 1.6))
    wool = fur((0, -0.1, 0.1), (2.2, 1.95, 3.9), 210, 0.95, CLAY * 0.8, CREAM, (0, -0.65, 0.25), lambda d: (d[:, 1] < 0.12) & (d[:, 1] > -0.8))
    bib = fur((0, 0.1, -3.3), (1.2, 1.4, 0.8), 70, 1.15, CREAM * 0.8, CREAM * 1.05, (0, -0.9, 0), lambda d: d[:, 2] < 0.4)
    scut = blob((0, 0.7, 4.0), (0.55, 0.6, 0.5), 2, 0.3).paint(plain(CREAM))
    tiles = roof((0, 0.1, 0.4), (2.55, 2.55, 4.3), 5, 1.05, BRICK, -3.2, 3.3)
    ridge = [blob((0, 2.72 * math.sqrt(1 - (z / 4.6) ** 2) + 0.2, 0.4 + z), (0.42, 0.34, 0.6), 1, 0.05).paint(plain(BRICK * 1.15)) for z in np.arange(-3.2, 3.3, 0.95)]
    under = blob((0, 0.15, 0.4), (2.35, 2.35, 3.9), 2, 0).paint(plain(SOOT))
    under.f = under.f[(under.v[under.f][:, :, 1] > 0.3).all(1)]
    shell = join(tiles + ridge + [under])

    skull = carved(blend(0.5, ell((0, 1.1, -4.3), (1.05, 1.15, 1.2)), ell((0, 0.35, -5.55), (0.68, 0.7, 0.95)), cone((0, 0.9, -3.4), (0, 1, -4.2), 1.0, 0.95)), 700, 42)
    skull.paint(lambda p, n: mix(hide(CLAY, CREAM)(p, n), SOOT, step(-5.6, -6.3, p[:, 2]) * 0.85))
    ears = both(frond((0.75, 1.35, -3.8), 115, 82, 1.5, 0.75, 30, 5, 0, 0, None, (CLAY * 0.8, ROSE, CLAY)))
    fringe = fur((0, 1.75, -4.3), (0.85, 0.55, 0.8), 50, 0.8, CREAM * 0.8, CREAM, (0, 0.05, -0.7), lambda d: d[:, 1] > 0)
    head = join([skull, ears, fringe, both(eye((0.86, 1.25, -4.95), 0.27, (0.9, 0.1, -0.6))), both(blob((0.3, 0.55, -6.35), (0.14, 0.1, 0.1), 1, 0).paint(plain(INK)))])

    t = np.linspace(0, 1, 26)
    a = 1.9 - t * 7.2
    rr = 1.45 * (1 - 0.62 * t)
    coil = np.stack([0.75 + 1.35 * t**0.8, 1.35 + np.sin(a) * rr, -3.75 - np.cos(a) * rr], 1)
    horn = tube(coil, 0.52 * (1 - 0.8 * t) + 0.04, 9, lambda b, u, p: 1 + 0.13 * np.sin(u * 60 + 0 * b))
    horn.paint(lambda p, n: BONE * (0.78 + 0.25 * noise(p, 0.25)[:, None]))
    parts = {}
    for name, z in (("FrontLeg", -2.2), ("BackLeg", 2.4)):
        k = -0.25 if z < 0 else 0.35
        leg = limb([(1.3, -0.9, z), (1.35, -2.0, z + k), (1.3, -3.4, z)], [0.72, 0.46, 0.42], None, 260, 30, hide(CLAY, CLAY, CLAY * 0.7))
        hoof = tube([(1.3, -3.35, z), (1.3, -3.7, z - 0.03), (1.3, -4.18, z - 0.08)], [0.44, 0.52, 0.6], 8).paint(plain(SOOT * 0.8))
        parts |= sides(name, leg + hoof + fur((1.3, -3.2, z), (0.45, 0.25, 0.45), 26, 0.55, CREAM * 0.8, CREAM, (0, -1, 0)))
    stack = tube([(0, 2.4, 1.8), (0, 3.6, 1.8), (0, 3.65, 1.8), (0, 4.0, 1.8), (0, 4.0, 1.8), (0, 3.4, 1.8)], [0.72, 0.62, 0.8, 0.8, 0.55, 0.5], 10, cap=False)
    stack.paint(lambda p, n: mix(np.tile(BRICK * 0.75, (len(p), 1)), CREAM, step(3.6, 3.62, p[:, 1]) * 0.25))
    fire = blob((0, 3.5, 1.8), (0.5, 0.2, 0.5), 1, 0).paint(plain(EMBER))
    shade([body, skull], 2.5, 0.45, 14, [under])
    return {"Body": Piece(join([body, wool, bib, scut])), "Shell": Piece(shell), "Head": Piece(head), "Chimney": Piece(stack + fire, light=((0, 4.4, 1.8), (255, 150, 70), 9)),
            **sides("Horn", horn), **parts}


def both_sdf(c, r):
    return blend(0.05, ell(c, r), ell((-c[0], c[1], c[2]), r))


# Brinewick -------------------------------------------------------------------
@creature("brinewick")
def brinewick():
    kit.seed(320)
    skin = hide(ROSE, CREAM, rgb((206, 112, 128)), PLUM, 1.1, 0.75)
    body = carved(blend(0.9, ell((0, 0, -1.2), (1.65, 1.3, 2.8)), ell((0, -0.05, 1.8), (1.35, 1.15, 2.7)), ell((0, 0.1, 3.8), (0.75, 0.9, 1.4))), 900, 48).paint(skin)
    t = np.linspace(-3.2, 4.2, 15)
    top = np.stack([t * 0, 1.25 - 0.02 * t**2 + 0.1, t], 1)
    crest = sheet([tuple(q) for q in top[::3]], [tuple(q + V(0, 0.95 * math.sin(math.pi * (0.12 + i / 4 * 0.8)), 0.45)) for i, q in enumerate(top[::3])], 24, 4,
                  lambda u, w, p: mix(PLUM, rgb((244, 150, 120)), w * 0.9 + 0.12 * np.sin(u * 70)))
    head = carved(carve(0.15, blend(0.7, ell((0, 0.35, -4.7), (1.95, 1.15, 1.75)), ell((0, 0.05, -5.8), (1.45, 0.75, 0.95)), both_sdf((1.15, 1.05, -5.0), (0.62, 0.6, 0.62))),
                        box((0, -0.12, -6.4), (1.9, 0.045, 1.5), 0.02)), 1000, 48)
    head.paint(skin)
    eyes = both(eye((1.28, 1.2, -5.25), 0.47, (0.75, 0.25, -0.7), rgb((250, 200, 90))))
    nose = both(blob((0.4, 0.45, -6.62), 0.08, 1, 0).paint(plain(INK)))

    fronds = []
    for i, (up, back) in enumerate(((0.95, 0.15), (0.45, 0.5), (-0.1, 0.75))):
        line = curve([(1.45, 0.75 - i * 0.35, -3.9), (2.4, 1.0 - i * 0.35 + up * 0.6, -3.7 + back * 0.6), (3.5, 1.0 - i * 0.4 + up * 1.4, -3.4 + back * 1.5)], 8)
        fronds.append(tube(line, np.linspace(0.2, 0.06, 8), 5).paint(plain(PLUM)))
        k = 13
        s = np.linspace(0.15, 1, k)
        at = np.stack([np.interp(s, np.linspace(0, 1, 8), line[:, j]) for j in range(3)], 1)
        d = unit(np.gradient(at, axis=0))
        for side in (-1, 1):
            o = unit(np.cross(d, V(0, 0, 1))) * side
            fronds.append(blades(at, o + d * 0.45, np.tile(V(0, 0, -1), (k, 1)), 0.85 - 0.45 * s, 0.24 - 0.1 * s, np.tile(V(0, 0.3, -1), (k, 1)), np.tile(PLUM * 1.3, (k, 1)), np.tile(rgb((255, 150, 130)), (k, 1)), 0.1, 0.15))
    tail = carved(path([(0, 0.1, 3.2), (0, 0.15, 5.4), (0, 0.25, 7.6), (0, 0.4, 9.9)], [0.95, 0.62, 0.36, 0.2]), 460, 44).paint(skin)
    fin = sheet([(0, 0.6, 3.6), (0, 1.9, 5.6), (0, 2.3, 7.6), (0, 1.0, 9.9)], [(0, -0.5, 3.6), (0, -1.1, 5.6), (0, -1.3, 7.6), (0, 0.0, 9.9)], 18, 9,
                lambda u, w, p: mix(np.tile(PLUM, (len(u), 1)), rgb((246, 156, 126)), np.abs(w - 0.5) * 1.9 + 0.12 * np.sin(u * 60)))
    cage = [tube(curve([(0, 0.4, 9.7), (math.cos(b) * 0.75, 0.4 + math.sin(b) * 0.75, 10.4), (math.cos(b) * 0.7, 0.4 + math.sin(b) * 0.7, 11.1), (0, 0.4, 11.75)], 8), np.full(8, 0.07), 4).paint(plain(PLUM * 0.7)) for b in np.arange(4) * math.pi / 2 + 0.78]
    flame = carved(blend(0.3, ell((0, 0.4, 10.6), (0.46, 0.46, 0.55)), ell((0, 0.45, 11.15), (0.22, 0.22, 0.5))), 160, 22)
    flame.paint(lambda p, n: mix(rgb((255, 110, 40)), rgb((255, 206, 110)), (p[:, 2] - 10.1) / 1.4))

    def paddle(x, z, s, turn):
        arm = limb([(x, -0.5, z), (x + 0.9 * s, -0.75, z + 0.1), (x + 1.5 * s, -0.95, z - 0.2)], [0.46 * s, 0.32 * s, 0.26 * s], None, 150, 24, skin)
        web = sheet([(x + 1.35 * s, -0.95, z - 0.5), (x + 2.0 * s, -1.0, z - 1.0), (x + 2.8 * s, -1.08, z - 1.1 + turn)], [(x + 1.3 * s, -0.95, z + 0.15), (x + 1.9 * s, -1.0, z + 0.7), (x + 2.6 * s, -1.08, z + 0.9 + turn)],
                    6, 9, lambda u, w, p: mix(np.tile(ROSE, (len(u), 1)), PLUM, u * 0.8), lambda u, w: 0.08 * np.cos(w * 25) * u, [(0, 1), (0.33, 1), (0.66, 1), (1, 1)], ROSE, 0.1)
        return arm + web

    shade([body, head], 2.5, 0.4, 14)
    return {"Body": Piece(body + crest, "SmoothPlastic"), "Head": Piece(join([head, eyes, nose]), "SmoothPlastic"), "Tail": Piece(join([tail, fin] + cage)),
            "Wick": Piece(flame, glow=True, light=((0, 0.4, 10.8), (255, 150, 70), 16)), **sides("Frill", join(fronds)),
            **sides("Paddle", paddle(1.2, -1.4, 1, 0.2)), **sides("HindPaddle", paddle(1.0, 2.6, 0.9, 0.5))}


# Snailhouse ------------------------------------------------------------------
@creature("snailhouse")
def snailhouse():
    kit.seed(330)
    skin = hide(CELADON, CREAM, rgb((84, 142, 124)), rgb((62, 112, 108)), 1.2, 0.6)
    skirt = lambda p: 0.16 * np.sin(p[..., 2] * 2.6 + np.sign(p[..., 0])) * (p[..., 1] < -1.6) + 0.07 * noise(p, 0.5)
    foot = carved(rough(blend(0.9, ell((0, -2.35, 0.2), (2.6, 0.7, 6.6)), ell((0, -1.5, -0.4), (1.9, 1.5, 5.0)), ell((0, -1.0, -4.4), (1.4, 1.5, 1.7))), skirt, 0.3), 1100, 54).paint(skin)
    neck = carved(blend(0.7, cone((0, -1.4, -4.8), (0, 1.1, -6.3), 1.35, 1.05), ell((0, 1.6, -6.7), (1.15, 1.05, 1.35)), ell((0, 1.0, -7.6), (0.75, 0.55, 0.6))), 700, 44).paint(skin)
    stalks = []
    for s in (-1, 1):
        stalks.append(tube(curve([(s * 0.5, 2.2, -6.9), (s * 0.7, 3.1, -7.1), (s * 0.95, 3.9, -7.2)], 7), np.linspace(0.28, 0.17, 7), 7).paint(skin))
        stalks.append(eye((s * 0.97, 4.1, -7.25), 0.42, (s * 0.35, 0.1, -1), EMBER))
        stalks.append(tube(curve([(s * 0.45, 0.8, -7.9), (s * 0.75, 0.4, -8.6), (s * 0.8, 0.0, -8.9)], 5), np.linspace(0.14, 0.06, 5), 5).paint(skin))

    # the shell: a wound tube, plastered, timbered and tiled like a house
    mid, wide, big, pipe = V(0, 3.35, 1.5), 2.0, 2.95, 1.3
    fall = math.log(0.4) / (2 * math.pi)  # each turn is 0.4 of the last
    start = -1.35

    def ring(a):
        g = math.exp(fall * (a - start) * 0.92)
        return mid + V(0, math.sin(a), -math.cos(a)) * big * g, pipe * g, V(0, math.sin(a), -math.cos(a))

    turns = np.linspace(start, start + 15.5, 66)
    line = [ring(a) for a in turns]
    whorl = tube(np.array([q[0] for q in line])[::-1], np.array([q[1] for q in line])[::-1], 16)
    whorl.v[:, 0] *= wide
    whorl.smooth()
    whorl.paint(lambda p, n: mix(OCHRE, CREAM, noise(p, 1.3) * 0.7 + 0.6) * (0.93 + 0.1 * noise(p, 0.3)[:, None]))

    def hoop(a, thick):
        c, r, out = ring(a)
        b = np.linspace(0, 2 * math.pi, 19)
        return tube([c + out * math.cos(q) * r * 1.02 + V(math.sin(q) * r * wide * 1.02, 0, 0) for q in b], np.full(19, thick), 4, cap=False)

    beams = join([hoop(a, 0.17 * math.exp(fall * (a - start))) for a in np.arange(0.62, 9, 0.62)]).paint(lambda p, n: WOOD * (0.75 + 0.3 * noise(p, 0.4)[:, None]))
    tiles = []
    for i, a in enumerate(np.arange(0.75, 3.7, 0.24)):
        c, r, out = ring(a)
        along = V(0, math.cos(a), math.sin(a))  # the way the whorl winds
        for b in np.arange(-1.12, 1.2, 0.28) + (i % 2) * 0.14 - 0.07:
            q = c + out * math.cos(b) * r * 1.07 + V(math.sin(b) * r * wide * 1.07, 0, 0)
            n = unit(out * math.cos(b) + V(math.sin(b) / wide, 0, 0))
            tiles.append(tile(q + n * 0.1, unit(along + n * 0.1), n, 1.25, 0.95 * r / pipe, BRICK * kit.rng.uniform(0.85, 1.25)))
    pot = tube([(0.9, 6.2, 1.9), (0.9, 8.7, 1.9), (0.9, 8.75, 1.9), (0.9, 9.1, 1.9), (0.9, 9.1, 1.9), (0.9, 8.5, 1.9)], [0.55, 0.45, 0.62, 0.62, 0.4, 0.36], 9, cap=False).paint(plain(BRICK * 0.8))
    frame = tube(curve([(-1.15, 1.3, -2.45), (-1.2, 2.9, -2.65), (-0.75, 4.0, -2.6), (0, 4.4, -2.5), (0.75, 4.0, -2.6), (1.2, 2.9, -2.65), (1.15, 1.3, -2.45)], 19), np.full(19, 0.22), 6)
    frame.paint(lambda p, n: mix(WOOD * 0.7, WOOD, noise(p, 0.3) + 0.5))
    door = carved(blend(0.05, box((0, 2.1, -2.6), (1.0, 0.95, 0.16), 0.08), ell((0, 3.05, -2.6), (1.0, 1.15, 0.17))), 260, 34)
    door.paint(lambda p, n: mix(np.tile(RUST, (len(p), 1)), RUST * 0.5, 1 - step(0.02, 0.09, np.abs((p[:, 0] + 0.2) % 0.5 - 0.25))))
    knob = blob((0.65, 2.5, -2.85), 0.15, 1, 0).paint(plain(GOLD))
    lamp = blob((0, 5.0, -3.15), (0.36, 0.46, 0.36), 2, 0).paint(plain(rgb((255, 176, 84))))
    hook = tube(curve([(0, 5.9, -1.4), (0, 6.2, -2.6), (0, 5.5, -3.15)], 6), np.full(6, 0.09), 4).paint(plain(IRON))
    panes, sills = [], []
    for a in (0.3, 1.55):
        c, r, _ = ring(a)
        for side in (-1, 1):
            q = c + V(side * r * wide * 0.96, 0, 0)
            panes.append(blob(q, (0.18, 0.5, 0.42), 2, 0).paint(plain(rgb((255, 186, 96)))))
            sills.append(tube([q + V(side * 0.12, math.cos(k) * 0.58, math.sin(k) * 0.5) for k in np.linspace(0, 2 * math.pi, 13)], np.full(13, 0.1), 4, cap=False).paint(plain(WOOD * 0.8)))
    shade([foot, neck, whorl], 4, 0.5, 14)
    return {"Foot": Piece(foot, "SmoothPlastic"), "Neck": Piece(join([neck] + stalks), "SmoothPlastic"), "Shell": Piece(join([whorl, beams, pot, hook] + tiles + sills)), "Door": Piece(join([door, frame, knob])),
            "Lamp": Piece(join([lamp] + panes), glow=True, light=((0, 4.7, -3.4), (255, 160, 80), 13))}


# Crabs -----------------------------------------------------------------------
@creature("clinkercrab", shell=SOOT, s=1.0)
@creature("slagmatron", shell=PLUM, s=3.6)
def crab(shell, s):
    kit.seed(340 + int(s))
    big = s > 2
    crust = lambda p: 0.2 * fbm(p, 1.1, 2) + 0.07 * noise(p, 0.35)
    cara = carved(rough(blend(0.5, ell((0, 0.55, 0.1), (2.8, 1.15, 2.1)), ell((0, 1.05, 0.5), (1.9, 1.0, 1.5)), both_sdf((1.7, 0.8, -0.6), (0.9, 0.75, 1.0))), crust, 0.3), 1300, 56)
    crack = np.abs(fbm(cara.v, 1.15, 7))
    hot = (1 - step(0.015, 0.075, crack)) * step(0.2, 0.7, cara.v[:, 1])
    cara.v -= cara.n * (hot * 0.13)[:, None]
    cara.paint(lambda p, n: mix(shell * 0.55, np.minimum(shell * 1.5, 1), fbm(p, 0.9) + 0.5 + n[:, 1] * 0.25))
    shade([cara], 1.5, 0.45, 14)
    cara.c = mix(cara.c, rgb((255, 128, 44)), hot * 0.95)
    d = unit(np.array([[math.cos(a) * w, h, math.sin(a) * w * 0.8 + 0.15] for h, w, k in ((0.9, 0.35, 5), (0.55, 0.75, 9), (0.2, 1, 11)) for a in np.arange(k) / k * 2 * math.pi + h]))
    at = V(0, 0.75, 0.3) + d * V(2.45, 1.3, 1.85)
    spikes = cones(at, d + V(0, 0.35, 0.2), kit.rng.uniform(0.4, 0.85, len(d)) * (1.35 if big else 1), 0.24, shell * 0.6, np.minimum(shell * 2.1, 1))
    belly = blob((0, -0.2, 0), (2.5, 0.75, 1.9), 2, 0.05).paint(lambda p, n: mix(rgb((255, 96, 34)), rgb((255, 176, 80)), noise(p, 0.7) + 0.5))
    jaw = both(tube(curve([(0.75, 0.15, -1.9), (0.55, -0.3, -2.4), (0.2, -0.45, -2.35)], 5), np.linspace(0.24, 0.1, 5), 5).paint(plain(shell * 0.8)))

    stalk = tube([(0.75, 0.9, -1.75), (0.82, 1.45, -2.1), (0.85, 1.75, -2.2)], [0.2, 0.15, 0.17], 6).paint(plain(shell))
    gaze = stalk + eye((0.87, 1.95, -2.25), 0.34, (0.2, 0.1, -1), EMBER)
    pincer = carved(rough(blend(0.25, cone((2.2, 0.05, -1.3), (3.1, 0.1, -2.0), 0.4, 0.5), ell((3.25, 0.1, -2.75), (0.85, 0.65, 0.95)), cone((3.65, 0.15, -3.2), (3.15, 0.2, -4.7), 0.45, 0.08)), lambda p: 0.06 * noise(p, 0.4), 0.1), 480, 40)
    thumb = carved(cone((2.75, 0.05, -3.2), (2.85, 0.1, -4.45), 0.34, 0.06), 120, 24)
    claw = (pincer + thumb).paint(lambda p, n: mix(mix(shell * 0.7, np.minimum(shell * 1.5, 1), noise(p, 0.6) + 0.5), rgb((255, 140, 56)), step(-3.9, -4.7, p[:, 2]) * 0.8))
    claw = claw + cones([(3.9, 0.5, -2.4), (3.6, 0.72, -2.8), (3.95, 0.35, -3.1)], [(0.8, 0.8, 0), (0.2, 1, 0), (1, 0.5, -0.2)], 0.4, 0.17, shell * 0.6, np.minimum(shell * 2, 1))
    out = {"Carapace": Piece(join([cara, spikes, jaw]), "Basalt" if big else "Plaster"), "Glow": Piece(belly, glow=True, light=((0, 0.1, 0), (255, 130, 54), 10)), **sides("Eye", gaze), **sides("Claw", claw)}
    for i in range(1, 4):
        z = (i - 2) * 1.35
        f = (i - 2) * 0.55
        leg = join([
            tube([(2.0, 0.0, z), (3.1, 0.55, z + f * 0.6)], [0.3, 0.33], 6), tube([(3.0, 0.6, z + f * 0.55), (4.1, -0.2, z + f * 1.3)], [0.3, 0.2], 6),
            tube([(4.05, -0.1, z + f * 1.25), (4.5, -1.85, z + f * 1.6)], [0.22, 0.05], 6)])
        leg.paint(lambda p, n: mix(np.minimum(shell * 1.35, 1), shell * 0.5, step(3.0, 4.6, p[:, 0])))
        out |= sides(f"Leg{i}", leg + cones([(3.1, 0.8, z + f * 0.6)], [(0.2, 1, 0)], 0.35, 0.15, shell, np.minimum(shell * 2, 1)))
    if s != 1:
        for q in out.values():
            q.mesh = q.mesh.move(s=s)
            if q.light:
                q.light = (tuple(np.array(q.light[0]) * s), q.light[1], q.light[2] * s)
    return out


# Birds -----------------------------------------------------------------------
def birdleg(x, top, foot, z, r, color, toe, web=False):
    knee = top + (foot - top) * 0.45
    parts = [tube([(x, top, z), (x, knee, z + 0.28 * toe), (x, foot + 0.05, z)], [r * 1.5, r * 0.9, r * 0.8], 6)]
    tips = [(x + math.sin(a) * toe, foot, z - math.cos(a) * toe) for a in (-0.55, 0, 0.55)]
    parts += [tube([(x, foot + 0.05, z), ((x + q[0]) / 2, foot + 0.1, (z + q[2]) / 2), q], [r * 0.8, r * 0.7, r * 0.25], 4) for q in tips]
    parts.append(tube([(x, foot + 0.05, z), (x, foot, z + toe * 0.5)], [r * 0.7, r * 0.2], 4))
    if web:
        parts.append(Mesh([(x, foot + 0.06, z)] + [tuple(np.array(q) * V(1, 1, 0.98) + V(0, 0.03, 0)) for q in tips], [[0, 1, 2], [0, 2, 3]]).smooth())
    return join(parts).paint(plain(color))


@creature("flintgoose")
def flintgoose():
    kit.seed(350)
    slate = rgb((84, 80, 92))
    body = carved(blend(0.6, ell((0, 0, 0.1), (1.1, 1.05, 1.75)), ell((0, 0.35, -1.05), (0.75, 0.85, 0.75)), cone((0, 0.2, 1.2), (0, 0.65, 2.6), 0.65, 0.15)), 520, 40).paint(hide(slate, CREAM * 0.75, INK, None, 0.7))
    coat = fur((0, 0, 0.2), (1.14, 1.08, 1.85), 150, 0.72, slate * 0.7, slate * 1.25, (0, -0.05, 0.9))
    tail = feathers([(x * 0.18, 0.5, 2.0) for x in range(-2, 3)], [(x * 0.22, 0.42, 1) for x in range(-2, 3)], [(0, 1, -0.3)] * 5, [1.25, 1.5, 1.7, 1.5, 1.25], 0.5, INK, rgb((214, 104, 52)))
    line = curve([(0, 0.55, -1.35), (0, 1.5, -2.15), (0, 2.6, -1.75), (0, 3.45, -2.0)], 12)
    neck = tube(line, np.linspace(0.52, 0.3, 12), 9).paint(lambda p, n: mix(rgb((255, 92, 30)), rgb((255, 190, 92)), step(0.6, 3.4, p[:, 1]) + 0.18 * np.sin(p[:, 1] * 9)))
    scales = []
    for i in range(9):
        q, d = line[i + 1], unit(line[i + 2] - line[i + 1] if i < 10 else V(0, 1, 0))
        for a in np.arange(6) / 6 * 2 * math.pi + i * 0.5:
            o = unit(np.cross(d, V(math.cos(a), 0.01, math.sin(a))))
            if o[2] > -0.5:  # the throat stays bare and glowing
                scales.append((q + o * (0.46 - i * 0.016), -d * 0.9 + o * 0.35, o))
    at, al, up = map(np.array, zip(*scales))
    k = len(at)
    plates = blades(at, al, up, np.full(k, 0.6), np.full(k, 0.46), up, np.tile(INK, (k, 1)), np.tile(slate * 1.1, (k, 1)), 0.15, 0.05)
    skull = carved(blend(0.25, ell((0, 3.65, -2.15), (0.5, 0.5, 0.62)), ell((0, 3.55, -2.6), (0.34, 0.32, 0.4))), 260, 30).paint(hide(slate, slate, INK, None, 0.5))
    beak = join([carved(blend(0.1, cone((0, 3.6, -2.7), (0, 3.38, -3.75), 0.3, 0.1), ell((0, 3.42, -3.6), (0.24, 0.1, 0.3))), 150, 26), carved(cone((0, 3.4, -2.6), (0, 3.18, -3.5), 0.2, 0.08), 80, 20)])
    beak.paint(lambda p, n: mix(OCHRE, INK, step(-3.4, -3.9, p[:, 2])))
    crest = feathers([(0, 4.05, -2.1 + i * 0.16) for i in range(4)], [(0, 1, 0.7 + i * 0.4) for i in range(4)], [(1, 0, 0.01)] * 4, [0.8, 0.95, 0.9, 0.7], 0.3, INK, EMBER)
    roots, along, long = [], [], []
    for i in range(7):
        roots.append((1.0 + 0.05 * i, 0.75 - i * 0.12, -0.7 + i * 0.2)), along.append((0.12, -0.28 + i * 0.03, 1)), long.append(2.5 - i * 0.12)
    wing = feathers(roots, along, [(1, 0.35, 0)] * 7, long, 0.72, INK, slate * 1.1)
    wing = wing + fur((1.02, 0.55, -0.35), (0.3, 0.5, 0.9), 40, 0.6, slate * 0.8, rgb((200, 98, 52)), (0.2, -0.15, 0.9), lambda d: d[:, 0] > -0.1)
    shade([body], 1.5, 0.35, 12)
    return {"Body": Piece(join([body, coat, tail])), "Neck": Piece(neck, glow=True, light=((0, 2.2, -2.2), (255, 130, 54), 7)),
            "Head": Piece(join([skull, plates, beak, crest, both(eye((0.4, 3.75, -2.4), 0.16, (0.9, 0.1, -0.5), EMBER))])),
            **sides("Wing", wing), **sides("Leg", birdleg(0.55, -0.75, -2.58, 0.4, 0.13, OCHRE, 0.75, True))}


@creature("glassheron")
def glassheron():
    kit.seed(360)
    body = carved(blend(0.7, ell((0, 0, 0), (1.05, 1.1, 2.0)), ell((0, 0.4, -1.3), (0.65, 0.75, 0.9)), cone((0, 0, 1.4), (0, 0.1, 3.0), 0.6, 0.12)), 700, 44)
    body.paint(lambda p, n: mix(mix(GLASS, TEAL, step(-1.5, 2.8, p[:, 2])), np.ones(3), step(0.55, 0.95, n[:, 1]) * 0.6))
    heart = blob((0, 0, -0.2), (0.5, 0.55, 0.9), 2, 0.1).paint(plain(rgb((255, 190, 110))))
    tail = feathers([(x * 0.16, 0.05, 2.2) for x in range(-2, 3)], [(x * 0.16, -0.12, 1) for x in range(-2, 3)], [(0, 1, 0)] * 5, [1.7, 2.1, 2.4, 2.1, 1.7], 0.45, TEAL, GLASS)
    line = curve([(0, 0.6, -1.6), (0, 1.2, -2.7), (0, 2.4, -2.2), (0, 3.5, -1.7), (0, 4.4, -2.3)], 16)
    neck = tube(line, np.interp(np.linspace(0, 1, 16), [0, 0.25, 1], [0.5, 0.33, 0.22]), 9)
    head = carved(blend(0.2, ell((0, 4.45, -2.45), (0.4, 0.42, 0.62)), cone((0, 4.4, -2.8), (0, 4.3, -3.2), 0.25, 0.18)), 240, 28)
    neck = (neck + head).paint(lambda p, n: mix(mix(GLASS, np.ones(3), n[:, 1]), TEAL, 1 - step(0.06, 0.2, np.abs(np.sin(p[:, 1] * 4.5)))))
    plume = feathers([(0, 4.7, -2.3)] * 3, [(0.12, 0.35, 1), (-0.12, 0.2, 1), (0, 0.05, 1)], [(0, 1, -0.3)] * 3, [2.0, 1.7, 1.4], 0.2, TEAL, rgb((255, 170, 90)))
    beak = join([carved(cone((0, 4.42, -2.9), (0, 4.2, -5.6), 0.2, 0.03), 120, 30), carved(cone((0, 4.25, -2.9), (0, 4.1, -5.2), 0.14, 0.03), 80, 26)]).paint(lambda p, n: mix(TEAL * 0.7, rgb((255, 178, 96)), step(-3.2, -5.4, p[:, 2])))
    roots, along, long, up = [], [], [], []
    for i in range(8):
        roots.append((1.0 + i * 0.03, 0.75 - i * 0.12, -1.2 + i * 0.22)), along.append((0.1, -0.22 + 0.035 * i, 1)), long.append(3.7 - i * 0.22), up.append((1, 0.45, 0))
    wing = feathers(roots, along, up, long, 0.75, TEAL * 0.75, GLASS, rgb((255, 214, 150)))
    wing = wing + feathers([(1.12 + i * 0.02, 0.85 - i * 0.16, -1.3 + i * 0.12) for i in range(5)], [(0.12, -0.15, 1)] * 5, up[:5], 1.7, 0.6, GLASS, np.ones(3), TEAL)
    return {"Body": Piece(join([body, tail]), "Glass", shine=0.12, clear=0.18), "Neck": Piece(join([neck, plume, beak, both(eye((0.33, 4.55, -2.75), 0.12, (0.9, 0.1, -0.4), EMBER))]), "Glass", shine=0.1),
            "Heart": Piece(heart, glow=True, light=((0, 0, 0), (255, 200, 130), 7)), **sides("Wing", wing, material="Glass", shine=0.1),
            **sides("Leg", birdleg(0.5, -0.8, -5.35, 0.2, 0.11, rgb((44, 78, 84)), 1.0))}


# Burrhog ---------------------------------------------------------------------
@creature("burrhog")
def burrhog():
    kit.seed(370)
    ball = blob((0, 0.2, 0.1), (1.7, 1.55, 2.05), 3, 0.07).paint(hide(WOOD * 0.8, CLAY, WOOD * 0.55, None, 0.8))
    k = np.arange(170) + 0.5
    y = 1 - 2 * k / 170
    a = k * 2.399963
    d = np.stack([np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)], 1)
    d = d[(d[:, 1] > -0.45) & ~((d[:, 2] < -0.62) & (d[:, 1] < 0.55))]
    n = len(d)
    quills = cones(V(0, 0.2, 0.1) + d * V(1.6, 1.45, 1.95), d + V(0, 0.15, 0.45), kit.rng.uniform(0.6, 1.15, n), 0.13, rgb((70, 48, 38)), rgb((236, 196, 120)), 4)
    moss = fur((0, 0.35, 0.2), (1.6, 1.5, 1.9), 60, 0.5, rgb((66, 104, 52)), rgb((150, 178, 84)), (0, 0.1, 0.5), lambda d: d[:, 1] > 0.35)
    face = carved(blend(0.4, ell((0, 0, -1.7), (1.05, 1.0, 0.9)), cone((0, -0.15, -2.1), (0, -0.3, -3.0), 0.72, 0.55)), 420, 34).paint(hide(CLAY, ROSE, CLAY * 0.75, None, 0.6))
    disc = blob((0, -0.3, -3.1), (0.56, 0.46, 0.16), 2, 0).paint(lambda p, n: mix(ROSE, INK, 1 - step(0.1, 0.16, np.hypot(np.abs(p[:, 0]) - 0.2, p[:, 1] + 0.3))))
    ears = both(frond((0.6, 0.75, -1.7), 150, 30, 0.95, 0.65, 25, 4, 0, 0, None, (WOOD, ROSE, WOOD * 0.7)))
    tusk = both(tube(curve([(0.5, -0.5, -2.6), (0.85, -0.35, -3.05), (0.92, 0.2, -3.2)], 6), np.linspace(0.17, 0.03, 6), 6).paint(plain(BONE)))
    head = join([face, disc, ears, tusk, both(eye((0.62, 0.35, -2.35), 0.17, (0.6, 0.2, -0.8), EMBER))])
    parts = {}
    for name, z in (("FrontLeg", -1.0), ("BackLeg", 1.1)):
        leg = limb([(0.9, -0.8, z), (0.95, -1.6, z), (0.9, -2.1, z - 0.05)], [0.46, 0.33, 0.28], None, 130, 22, hide(WOOD, WOOD, WOOD * 0.7, None, 0.5))
        parts |= sides(name, leg + tube([(0.9, -2.0, z - 0.05), (0.9, -2.4, z - 0.1)], [0.3, 0.38], 7).paint(plain(INK)))
    curl = tube(curve([(0, 0.2, 2.0), (0.25, 0.5, 2.5), (-0.1, 0.8, 2.6), (0, 0.6, 2.9)], 8), np.linspace(0.14, 0.05, 8), 5).paint(plain(CLAY))
    shade([ball, face], 1.2, 0.4, 12)
    return {"Burr": Piece(join([ball, quills, moss, curl])), "Snout": Piece(head), **parts}


# Stringless ------------------------------------------------------------------
@creature("stringless")
def stringless():
    kit.seed(380)

    def cloth(u, w, p):
        c = np.where(((p[:, 0] > 0) ^ (p[:, 2] > -0.8))[:, None], PLUM, rgb((156, 78, 88)))
        c = c * (0.92 + 0.12 * noise(p, 0.35)[:, None])
        rim = step(0.86, 0.9, np.abs(w * 2 - 1))
        c = mix(c, GOLD, rim)
        r = np.hypot(p[:, 0], (p[:, 2] + 3) * 0.9)
        return mix(c, CREAM, (1 - step(0.1, 0.22, np.abs(r - 1.35))) * 0.9)

    lift = lambda u, w: 0.7 * np.abs(w * 2 - 1) ** 1.5 * np.sin(np.pi * u) + 0.12 * np.sin(u * 14) * np.abs(w * 2 - 1)
    sail = sheet([(-0.05, 0, -5.2), (-2.8, 0, -3), (-5.2, 0, -0.6), (-2.6, 0, 2.6), (-0.05, 0, 5.2)], [(0.05, 0, -5.2), (2.8, 0, -3), (5.2, 0, -0.6), (2.6, 0, 2.6), (0.05, 0, 5.2)], 31, 19, cloth, lift)
    patch = blob((2.1, 0.32, 1.2), (0.8, 0.06, 0.7), 2, 0.1).paint(plain(CELADON))
    spine = tube(curve([(0, 0.25, -5.4), (0, 0.35, 0), (0, 0.15, 5.3)], 8), np.full(8, 0.17), 6)
    spar = tube(curve([(-5.2, 0.75, -0.6), (0, 0.4, -0.9), (5.2, 0.75, -0.6)], 9), np.full(9, 0.14), 6)
    frame = (spine + spar).paint(lambda p, n: BONE * (0.82 + 0.25 * noise(p * V(3, 3, 0.6), 0.6)[:, None]))
    knots = [tube([(math.cos(a) * 0.3, 0.35 + math.sin(a) * 0.3, z) for a in np.linspace(0, 6.6, 12)], np.full(12, 0.08), 4).paint(plain(RUST)) for z in (-1.05, -0.9, -0.75)]
    teeth = cones([(x * 0.42, -0.1 + 0.1 * abs(x), -4.75 + abs(x) * 0.42) for x in range(-5, 6)], [(x * 0.05, -1, -0.5) for x in range(-5, 6)], 0.75, 0.17, BONE, np.ones(3))
    lid = blob((0, 0.42, -3), (0.95, 0.34, 0.95), 2, 0).paint(plain(PLUM * 0.55))
    ball = blob((0, 0.62, -3), (0.68, 0.4, 0.68), 3, 0)
    r = np.hypot(ball.v[:, 0] * 2.2, ball.v[:, 2] + 3)
    ball.c = mix(INK * 0.3, mix(rgb((255, 206, 90)), rgb((255, 130, 40)), r / 0.7), step(0.26, 0.34, r))
    tassel = both(fur((5.15, 0.7, -0.6), (0.12, 0.12, 0.12), 14, 0.9, RUST, GOLD, (0.4, -0.7, 0.8)))
    out = {"Sail": Piece(join([sail, patch, frame, lid, teeth, tassel] + knots)), "Eye": Piece(ball, glow=True, light=((0, 1, -3), (255, 180, 80), 8))}
    for i in range(1, 5):
        z, w = 5 + i * 2.2, 0.75 - i * 0.09
        a, b = (GOLD, RUST) if i % 2 == 0 else (RUST, CREAM)
        y = -0.1 * i
        band = sheet([(-w * 0.35, y + 0.15, z - 1.25), (-w * 0.6, y - 0.1, z - 0.4), (-w * 0.3, y + 0.12, z + 0.5), (-w * 0.35, y, z + 1.25)], [(w * 0.35, y + 0.15, z - 1.25), (w * 0.4, y - 0.1, z - 0.4), (w * 0.55, y + 0.12, z + 0.5), (w * 0.35, y, z + 1.25)], 9, 3, lambda u, q, p: mix(np.tile(a, (len(u), 1)), b, step(0.2, 0.5, np.sin(u * 16))))
        bow = both(frond((0.05, y + 0.1, z), 90, 72, w * 1.7, w * 1.15, 20, 4, 0, 0, None, (b, a, b * 0.9)))
        out[f"Ribbon{i}"] = Piece(join([band, bow, blob((0, y + 0.1, z), 0.17, 1, 0).paint(plain(a * 0.8))]))
    return out


# Ribboneel -------------------------------------------------------------------
@creature("ribboneel")
def ribboneel():
    kit.seed(390)
    skin = lambda p, n: mix(mix(np.tile(TEAL, (len(p), 1)), INK, step(0.1, 0.5, np.sin(p[:, 2] * 2.86 + 0.6 * noise(p, 0.8)))), rgb((250, 206, 140)), step(-0.35, -0.8, n[:, 1]))
    skull = carved(carve(0.08, blend(0.45, ell((0, 0.1, -3.6), (0.95, 1.0, 1.6)), ell((0, 0.0, -5.0), (0.62, 0.55, 0.95))), box((0, -0.18, -5.6), (1, 0.07, 1.2), 0.03)), 700, 46).paint(skin)
    z = np.arange(6) * 0.24
    teeth = join([cones(np.stack([s * (0.28 + z * 0.17), z * 0 + y, -5.75 + z], 1), np.tile(V(0, t, -0.1), (6, 1)), 0.26, 0.06, BONE, np.ones(3), 4) for s in (-1, 1) for y, t in ((-0.1, -1), (-0.26, 1))])
    fins = both(sheet([(0.7, 0.2, -3.3), (1.5, 0.7, -3.0), (2.3, 1.0, -2.2)], [(0.75, -0.3, -2.9), (1.4, -0.5, -2.2), (2.0, -0.5, -1.4)], 8, 7, lambda u, w, p: mix(RUST, GOLD, u + 0.2 * np.sin(w * 22)), lambda u, w: 0.1 * np.sin(w * 20) * u))
    rod = tube(curve([(0, 1.0, -3.9), (0, 1.9, -4.2), (0, 2.15, -4.8), (0, 1.95, -5.0)], 8), np.linspace(0.11, 0.05, 8), 5).paint(plain(INK))
    comb = lambda z0, z1, y0, y1, h: sheet([(0, y0, z0), (0, (y0 + y1) / 2, (z0 + z1) / 2), (0, y1, z1)], [(0, y0 + h, z0 + 0.3), (0, (y0 + y1) / 2 + h * 1.15, (z0 + z1) / 2 + 0.3), (0, y1 + h * 0.85, z1 + 0.3)], 10, 4, lambda u, w, p: mix(np.tile(RUST, (len(u), 1)), GOLD, w + 0.25 * np.sin(p[:, 2] * 9)))
    head = join([skull, teeth, fins, rod, comb(-3.9, -2.3, 0.95, 1.0, 0.7), both(eye((0.66, 0.5, -4.6), 0.25, (0.8, 0.2, -0.6), GOLD))])
    out = {"Head": Piece(head), "Lure": Piece(blob((0, 1.8, -5.05), (0.3, 0.38, 0.3), 2, 0).paint(plain(rgb((255, 170, 80)))), glow=True, light=((0, 1.8, -5), (255, 150, 70), 9))}
    for i in range(5):
        c = -1.8 + i * 2.2
        r0, r1 = 0.95 - i * 0.14, 0.95 - (i + 1) * 0.14
        seg = tube(np.array([(0, 0, c - 1.75), (0, 0, c - 1.3), (0, 0, c), (0, 0, c + 1.3), (0, 0, c + 1.75)]), [r0 * 0.75, r0, (r0 + r1) / 2, r1, r1 * 0.7], 11)
        seg.v[:, 0] *= 0.86
        parts = [seg.smooth().paint(skin), comb(c - 1.3, c + 1.0, r0 * 0.95, r1 * 0.95, 0.72 - i * 0.05), comb(c - 1.3, c + 1.0, -r0 * 0.95, -r1 * 0.95, -(0.45 - i * 0.03))]
        if i == 4:
            parts.append(sheet([(0, 0.2, c + 1.4), (0, 1.1, c + 2.4), (0, 1.5, c + 3.6)], [(0, -0.2, c + 1.4), (0, -0.9, c + 2.4), (0, -1.2, c + 3.6)], 8, 7, lambda u, w, p: mix(RUST, GOLD, u + 0.2 * np.sin(w * 25))))
        out[f"Coil{i}"] = Piece(join(parts))
    return out


# Husks -----------------------------------------------------------------------
@creature("unfired")
def unfired():
    """People-shaped clay nobody finished: thumb marks, cracks, an ember inside."""
    kit.seed(400)
    pinch = lambda p: 0.1 * fbm(p, 0.8) + 0.05 * noise(p, 0.28) - 0.05 * np.maximum(0, np.sin(p[..., 1] * 7 + 2 * noise(p, 0.9)))

    def clay(p, n):
        c = mix(RAW * 0.62, np.minimum(RAW * 1.22, 1), fbm(p, 0.8) + 0.55 + n[:, 1] * 0.2)
        return mix(c, INK, (1 - step(0.012, 0.05, np.abs(fbm(p, 1.05, 9)))) * 0.75)

    hole = ell((0, 0.75, -1.1), (0.62, 0.85, 0.75))
    torso = carved(rough(carve(0.2, blend(0.5, ell((0, 1.05, 0), (1.3, 1.05, 0.9)), ell((0, -0.05, 0.05), (1.0, 1.0, 0.8)), both_sdf((1.15, 1.55, 0), (0.55, 0.5, 0.55))), hole), pinch, 0.2), 1100, 50).paint(clay)
    glow = blob((0, 0.72, -0.38), (0.72, 0.92, 0.36), 2, 0.1).paint(lambda p, n: mix(rgb((255, 96, 34)), rgb((255, 190, 90)), 1 - np.hypot(p[:, 0], p[:, 1] - 0.7)))
    sockets = [ell((s * 0.32, 2.85, -0.75), (0.2, 0.24, 0.3)) for s in (-1, 1)]
    head = carved(rough(carve(0.12, blend(0.3, ell((0, 2.75, -0.1), (0.75, 0.9, 0.72)), cone((0, 1.8, 0), (0, 2.3, 0), 0.45, 0.5), ell((0.25, 3.45, 0.15), (0.35, 0.3, 0.35))), *sockets, ell((0.05, 2.35, -0.8), (0.3, 0.09, 0.25))), pinch, 0.2), 800, 46).paint(clay)
    embers = join([blob((s * 0.32, 2.85, -0.52), 0.1, 1, 0).paint(plain(rgb((255, 150, 60)))) for s in (-1, 1)])
    hand = [cone((1.85, -1.15, -0.1), (1.7 + 0.25 * i, -1.85 - 0.1 * (i == 1), -0.2), 0.22, 0.12) for i in range(3)] + [cone((1.7, -1.0, -0.2), (1.35, -1.45, -0.45), 0.18, 0.1)]
    arm = carved(rough(blend(0.3, cone((1.5, 1.55, 0), (1.85, 0.3, 0.1), 0.42, 0.36), cone((1.85, 0.3, 0.1), (1.85, -1.0, -0.1), 0.38, 0.5), *hand), pinch, 0.1), 620, 46).paint(clay)
    leg = carved(rough(blend(0.3, cone((0.65, -0.7, 0), (0.72, -1.9, 0.05), 0.55, 0.42), cone((0.72, -1.9, 0.05), (0.7, -2.6, 0), 0.42, 0.5), ell((0.7, -2.75, -0.2), (0.52, 0.27, 0.72))), pinch, 0.1), 420, 38).paint(clay)
    shade([torso, head, arm, leg], 1.2, 0.5, 14)
    return {"Torso": Piece(torso), "Head": Piece(head), "Hollow": Piece(glow, glow=True, light=((0, 0.7, -1), (255, 130, 54), 8)), "Eyes": Piece(embers, glow=True, rides="Head"), **sides("Arm", arm), **sides("Leg", leg)}


def masonry(rings, high, wide, deep, tone, gap=None):
    """Courses of bricks laid around ellipses: rings = [(centre, rx, rz)]."""
    parts = []
    for j, (c, rx, rz) in enumerate(rings):
        around = math.pi * (3 * (rx + rz) - math.sqrt((3 * rx + rz) * (rx + 3 * rz)))
        k = max(6, round(around / wide))
        for i in range(k):
            a = (i + (j % 2) * 0.5) / k * 2 * math.pi
            o = V(math.cos(a) * rx, 0, math.sin(a) * rz)
            if gap and gap(np.asarray(c) + o):
                continue
            n = unit(V(math.cos(a) / rx, 0, math.sin(a) / rz))
            s = np.cross(V(0, 1, 0), n)
            w, h, d = around / k * 0.47, high * 0.45, deep / 2 * kit.rng.uniform(0.85, 1.25)
            corner = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float) * V(w, h, d)
            corner = corner @ rot(*(kit.rng.normal(0, 2.2, 3))).T
            v = np.asarray(c) + o + corner[:, :1] * s + corner[:, 1:2] * V(0, 1, 0) + corner[:, 2:] * n
            f = [[1, 5, 7], [1, 7, 3], [0, 1, 3], [0, 3, 2], [4, 7, 5], [4, 6, 7], [2, 3, 7], [2, 7, 6], [0, 5, 1], [0, 4, 5]]
            shade_ = tone * kit.rng.uniform(0.72, 1.25) * (1 + kit.rng.normal(0, 0.04, 3))
            m = Mesh(v, f, None, np.tile(shade_, (8, 1)))
            m.c[[1, 5]] *= 0.8
            parts.append(m.flat())
    return parts


@creature("warden")
def warden():
    """The keeper of the kiln: courses of old brick around a fire."""
    kit.seed(410)
    s = 6
    char = SOOT * 0.7
    tone = BRICK * 1.1
    rows = 13
    rings = []
    for j in range(rows):
        t = j / (rows - 1)
        w = np.interp(t, [0, 0.25, 0.6, 0.85, 1], [0.95, 0.98, 1.32, 1.42, 1.0]) * s
        rings.append(((0, (-0.85 + t * 2.95) * s, 0), w, w * 0.7))
    mouth = lambda p: p[2] < 0 and np.hypot(p[0], p[1] - 0.7 * s) < 0.72 * s
    wall = masonry(rings, 2.95 * s / (rows - 1), 2.5, 1.3, tone, mouth)
    core = carved(carve(1.0, blend(3, ell((0, 1.15 * s, 0), (1.28 * s, 1.1 * s, 0.88 * s)), ell((0, -0.1 * s, 0), (0.9 * s, 0.95 * s, 0.66 * s))), ell((0, 0.7 * s, -1.0 * s), (0.62 * s, 0.62 * s, 0.6 * s))), 600, 40).paint(plain(char))
    bands = [tube([(math.cos(a) * w, y, math.sin(a) * w * 0.71) for a in np.linspace(0, 2 * math.pi, 33)], np.full(33, 0.42), 4, cap=False).paint(plain(IRON)) for y, w in ((-0.3 * s, 1.08 * s), (1.62 * s, 1.52 * s))]
    ringd = tube([(math.cos(a) * 0.8 * s, 0.7 * s + math.sin(a) * 0.8 * s, -0.93 * s) for a in np.linspace(0, 2 * math.pi, 29)], np.full(29, 0.62), 6, cap=False).paint(plain(IRON))
    bars = [tube([(x * s, (0.7 - h) * s, -1.0 * s), (x * s, (0.7 + h) * s, -1.0 * s)], [0.32, 0.32], 6).paint(plain(IRON * 0.8)) for x, h in ((-0.4, 0.64), (0, 0.76), (0.4, 0.64))]
    rivets = [blob((math.cos(a) * 0.8 * s, 0.7 * s + math.sin(a) * 0.8 * s, -1.04 * s), 0.36, 1, 0).paint(plain(OCHRE * 0.8)) for a in np.arange(8) / 8 * 2 * math.pi]
    fire = blob((0, 0.62 * s, -0.55 * s), (0.7 * s, 0.7 * s, 0.32 * s), 3, 0.15).paint(lambda p, n: mix(rgb((255, 84, 28)), rgb((255, 200, 96)), 1 - np.hypot(p[:, 0], p[:, 1] - 0.5 * s) / (0.7 * s) + 0.3 * noise(p, 1.5)))

    skull = masonry([((0, (1.98 + j * 0.24) * s, -0.1 * s), w * s, w * 0.92 * s) for j, w in enumerate((0.52, 0.66, 0.74, 0.76, 0.7, 0.58))], 0.24 * s, 1.9, 1.1, tone,
                    lambda p: p[2] < -0.35 * s and abs(p[1] - 2.7 * s) < 0.14 * s and 0.08 * s < abs(p[0]) < 0.56 * s)
    inner = blob((0, 2.6 * s, -0.1 * s), (0.62 * s, 0.75 * s, 0.56 * s), 2, 0).paint(plain(char))
    brow = join([carved(box((x * 0.34 * s, 2.93 * s, -0.8 * s), (0.36 * s, 0.09 * s, 0.14 * s), 0.3, rot(0, 0, x * 14)), 90, 22) for x in (-1, 1)]).paint(plain(IRON))
    eyes = join([blob((x * 0.31 * s, 2.7 * s, -0.62 * s), (0.17 * s, 0.09 * s, 0.1 * s), 2, 0).paint(plain(rgb((255, 176, 70)))) for x in (-1, 1)])
    pot = masonry([((0, (3.42 + j * 0.2) * s, 0), w * s, w * s) for j, w in enumerate((0.42, 0.4, 0.4, 0.5))], 0.2 * s, 1.5, 1.0, BRICK * 0.85)
    flame = join([carved(blend(0.8, ell((x, 4.05 * s, z), (r, r, r)), cone((x, 4.1 * s, z), (x * 0.4, (4.1 + h) * s, z * 0.4), r * 0.75, 0.12)), 110, 24) for x, z, r, h in ((0, 0, 1.6, 0.85), (1.2, 0.5, 1.0, 0.45), (-1.0, -0.7, 1.0, 0.55))])
    flame.paint(lambda p, n: mix(rgb((255, 190, 90)), rgb((255, 84, 28)), step(4.0 * s, 4.8 * s, p[:, 1])))

    def bone(points, radii, courses, w):
        line = curve(points, courses)
        rr = np.interp(np.linspace(0, 1, courses), np.linspace(0, 1, len(radii)), radii)
        high = np.linalg.norm(np.array(points[0]) - points[-1]) / (courses - 1)
        return masonry([(tuple(q), r, r) for q, r in zip(line, rr)], high, w, 1.0, tone) + [tube(line, rr * 0.88, 9).paint(plain(char))]

    arm = bone([(1.62 * s, 1.75 * s, 0), (1.85 * s, 0.5 * s, 0), (1.85 * s, -0.75 * s, -0.1 * s)], [0.5 * s, 0.36 * s, 0.5 * s], 11, 1.9)
    pad = carved(ell((1.6 * s, 1.85 * s, 0), (0.62 * s, 0.5 * s, 0.62 * s)), 260, 26).paint(lambda p, n: mix(IRON * 0.8, IRON * 1.3, noise(p, 1.4) + 0.5))
    fist = carved(blend(0.8, box((1.85 * s, -1.2 * s, -0.12 * s), (0.42 * s, 0.36 * s, 0.42 * s), 1.0), *[box(((1.58 + i * 0.18) * s, -1.42 * s, -0.42 * s), (0.08 * s, 0.24 * s, 0.17 * s), 0.35) for i in range(4)], box((1.4 * s, -1.2 * s, -0.4 * s), (0.1 * s, 0.22 * s, 0.14 * s), 0.35)), 620, 44).paint(lambda p, n: mix(char, RAW * 0.6, fbm(p, 2) + 0.4))
    cuff = tube([(1.85 * s + math.cos(a) * 0.55 * s, -0.8 * s, -0.1 * s + math.sin(a) * 0.55 * s) for a in np.linspace(0, 2 * math.pi, 21)], np.full(21, 0.45), 4, cap=False).paint(plain(IRON))
    leg = bone([(0.68 * s, -0.75 * s, 0), (0.74 * s, -1.6 * s, 0), (0.72 * s, -2.5 * s, 0)], [0.52 * s, 0.44 * s, 0.56 * s], 9, 1.9)
    foot = carved(box((0.72 * s, -2.8 * s, -0.15 * s), (0.56 * s, 0.2 * s, 0.76 * s), 0.8), 260, 30).paint(lambda p, n: mix(IRON * 0.7, IRON * 1.2, noise(p, 1.5) + 0.5))
    return {"Torso": Piece(join(wall + [core] + bands)), "Door": Piece(join([ringd] + bars + rivets), "Metal"), "Hollow": Piece(fire, glow=True, light=((0, 4, -8), (255, 120, 48), 44)),
            "Head": Piece(join(skull + [inner, brow])), "Eyes": Piece(eyes, glow=True, rides="Head"), "Crown": Piece(join(pot)), "Flame": Piece(flame, glow=True, rides="Head", light=((0, 27, 0), (255, 130, 54), 34)),
            **sides("Arm", join(arm + [pad, fist, cuff])), **sides("Leg", join(leg + [foot]))}


@creature("nib")
def nib():
    """A child nobody finished: soft white clay, thumb dents, a pot lid for a hat."""
    kit.seed(520)
    white, shade_, blush = rgb((232, 226, 212)), rgb((186, 176, 162)), rgb((222, 166, 144))
    dents = [(0.42, 0.1, -0.5), (-0.5, -0.25, -0.35), (0.3, -0.45, 0.5), (-0.35, 0.3, 0.5)]
    press = lambda p: -0.05 * sum(np.exp(-(((p - np.array(d)) ** 2).sum(-1)) / 0.03) for d in dents) + 0.025 * noise(p, 0.4)

    def clay(p, n):
        c = mix(np.tile(white, (len(p), 1)), shade_, step(0.1, -0.9, n[:, 1]) * 0.55 + 0.25 * np.clip(fbm(p, 0.7), 0, 1))
        return c * (1 + 0.05 * noise(p, 0.12)[:, None])

    body = carved(rough(blend(0.22, ell((0, -0.28, 0), (0.56, 0.56, 0.5)), ell((0, 0.18, 0), (0.38, 0.4, 0.34))), press, 0.1), 900, 46).paint(clay)
    sockets = [ell((s * 0.25, 0.98, -0.6), (0.1, 0.13, 0.12)) for s in (-1, 1)]
    skull = blend(0.12, ell((0, 0.98, 0.0), (0.66, 0.6, 0.6)), ell((0, 0.78, -0.12), (0.55, 0.42, 0.5)), ell((0, 0.88, -0.6), (0.06, 0.05, 0.06)), *[ell((s * 0.64, 0.92, 0.02), (0.08, 0.13, 0.1)) for s in (-1, 1)])
    mouth = ell((0.0, 0.69, -0.61), (0.075, 0.028, 0.07))
    face = carved(rough(carve(0.03, skull, *sockets, mouth), lambda p: 0.02 * noise(p, 0.35), 0.05), 2600, 84)

    def tint(p, n):
        c = clay(p, n)
        for s in (-1, 1):
            c = mix(c, blush, (1 - step(0.05, 0.2, np.linalg.norm(p - np.array([s * 0.38, 0.8, -0.5]), axis=1))) * 0.6)
        return mix(c, INK * 1.3, (1 - step(0.02, 0.06, np.linalg.norm((p - np.array([0, 0.69, -0.58])) * V(0.6, 1.7, 1), axis=1))) * 0.8)

    face.paint(tint)
    # the lid of some pot, put on a little crooked, with a chip out of the rim
    tilt = rot(-7, 0, 9)
    q = np.linspace(0, 2 * math.pi, 41)
    prof = [(0.02, 0.5), (0.3, 0.47), (0.55, 0.36), (0.7, 0.2), (0.76, 0.1), (0.74, 0.04), (0.66, 0.05), (0.5, 0.2)]
    v = np.concatenate([np.stack([np.cos(q) * r, np.full(41, y), np.sin(q) * r], 1) for r, y in prof])
    v[:, 1] += 0.05 * np.exp(-((np.arctan2(v[:, 2], v[:, 0]) - 0.9) ** 2) / 0.02) * (np.hypot(v[:, 0], v[:, 2]) > 0.6)
    f = [t for i in range(len(prof) - 1) for k in range(40) for t in ([i * 41 + k, (i + 1) * 41 + k + 1, (i + 1) * 41 + k], [i * 41 + k, i * 41 + k + 1, (i + 1) * 41 + k + 1])]
    lid = Mesh(v, f).smooth()
    knob = carved(blend(0.05, ell((0, 0.66, 0), (0.13, 0.11, 0.13)), cone((0, 0.46, 0), (0, 0.6, 0), 0.08, 0.07)), 220, 24)
    hat = join([lid, knob])
    band = np.abs
    hat.paint(lambda p, n: mix(mix(np.tile(CLAY, (len(p), 1)), RUST, 0.4 * np.clip(fbm(p, 0.5) + 0.4, 0, 1)), CREAM, (1 - step(0.012, 0.03, band(np.hypot(p[:, 0], p[:, 2]) - 0.6))) * 0.9))
    hat.v = hat.v @ tilt.T + np.array([0.03, 1.22, 0.04])
    hat.n = hat.n @ tilt.T
    eyes = join([eye((s * 0.25, 0.98, -0.52), 0.115, (s * 0.1, 0.05, -1), rgb((86, 52, 34))) for s in (-1, 1)])
    arm = carved(blend(0.07, cone((0.42, 0.24, 0), (0.62, -0.18, -0.06), 0.13, 0.11), ell((0.65, -0.3, -0.09), (0.13, 0.14, 0.13)), cone((0.6, -0.28, -0.12), (0.52, -0.34, -0.22), 0.05, 0.045)), 320, 34).paint(clay)
    leg = carved(blend(0.07, cone((0.23, -0.6, 0), (0.25, -0.98, 0), 0.19, 0.16), ell((0.25, -1.08, -0.07), (0.18, 0.1, 0.25))), 300, 34).paint(clay)

    # somebody else's shawl, wound twice and dragging
    def wrap(p, n):
        fold = np.sin(p[:, 1] * 26 + 2 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 2)) * 0.5 + 0.5
        return mix(np.tile(RUST * 0.72, (len(p), 1)), RUST * 1.15, fold)

    turns = [tube([(math.cos(a) * (0.5 + 0.05 * k), 0.36 - 0.14 * k + 0.05 * math.sin(a * 2 + k), math.sin(a) * (0.46 + 0.05 * k)) for a in np.linspace(0, 2 * math.pi, 31)], np.full(31, 0.125), 8, lambda b, u, p: 1 + 0.18 * np.sin(b * 3 + u * 20), cap=False) for k in range(2)]
    tail = tube(curve([(0.3, 0.2, 0.42), (0.36, -0.2, 0.62), (0.3, -0.7, 0.74), (0.34, -1.08, 0.98)], 14), np.linspace(0.13, 0.17, 14), 7, lambda b, u, p: 1 + 0.35 * np.abs(np.cos(b)))
    shawl = join(turns + [tail]).paint(wrap)
    shade([body, face, hat, arm, leg, shawl], 0.35, 0.5, 16)
    return {"Torso": Piece(body), "Head": Piece(face), "Hat": Piece(hat, rides="Head"), "Eyes": Piece(eyes, rides="Head"), "Shawl": Piece(shawl), **sides("Arm", arm), **sides("Leg", leg)}
