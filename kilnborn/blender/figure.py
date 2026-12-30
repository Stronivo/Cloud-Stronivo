"""The ceramic people: one body, cut along the joints of a tall R15 rig.

Modelled in the space of the rig's root (forward -Z), then every piece is moved
to its limb. Pieces are named <limb>.<kind>[.<option>]; src/shared/Figure.luau
picks them by option and gives glaze, seam and cloth their colours, so those
are modelled in white and only carry shade."""
import math

import kit
from kit import *
from plants import Piece

# where the limbs sit on a rig with BodyTypeScale 1 (see Figure.description)
LIMBS = {
    "Head": (0, 2.235, 0), "UpperTorso": (0, 0.594, 0), "LowerTorso": (0, -0.768, 0),
    "RightUpperArm": (1.278, 0.810, 0), "RightLowerArm": (1.278, -0.018, 0), "RightHand": (1.278, -0.869, 0),
    "RightUpperLeg": (0.413, -1.699, 0), "RightLowerLeg": (0.413, -2.921, 0), "RightFoot": (0.413, -3.912, 0),
}
SKINS = {"glaze": ("clay", 1.3), "seam": ("gold", 0.8), "cloth": ("cloth", 1.1), "hair": ("fur", 0.5), "hide": ("skin", 0.7), "bead": ("glaze", 0.6), "eye": ("", 1), "slip": ("glaze", 0.8), "ember": ("", 1)}


def rest(sdf, p, lift=0.0, turns=9):
    """Pulls points onto a surface."""
    p = np.array(p, float)
    e = 1e-3
    for _ in range(turns):
        d = sdf(p)
        g = np.stack([sdf(p + e * np.eye(3)[i]) - d for i in range(3)], 1) / e
        p = p - unit(g) * np.clip(d - lift, -0.3, 0.3)[:, None] * 0.8
    return p, unit(g)


def crack(sdf, points, wide=0.026, jag=0.05, forks=2):
    """A break mended with gold: a jagged raised line with a few forks."""
    path_ = curve(points, 26)
    wide, jag = wide * 0.5, jag * 0.6
    path_ = path_ + kit.rng.normal(0, 1, path_.shape) * jag * np.sin(np.linspace(0, math.pi, 26))[:, None]
    p, n = rest(sdf, path_, wide * 0.15)
    parts = [tube(p, wide * (0.55 + 0.45 * np.sin(np.linspace(0.12, math.pi - 0.12, 26))) * kit.rng.uniform(0.75, 1.25, 26), 6)]
    for _ in range(forks):
        i = kit.rng.integers(6, 20)
        away = unit(np.cross(n[i], p[i + 1] - p[i - 1])) * kit.rng.choice([-1, 1]) + unit(p[i + 1] - p[i - 1]) * 0.7
        q = p[i] + np.linspace(0, 1, 9)[:, None] * away * kit.rng.uniform(0.14, 0.3) + kit.rng.normal(0, jag * 0.35, (9, 3))
        q[0] = p[i]
        q, _ = rest(sdf, q, wide * 0.1)
        parts.append(tube(q, np.linspace(wide * 0.75, wide * 0.2, 9), 5))
    return join(parts)


def stroke(sdf, points, wide, k=14):
    """One pull of a brush in white slip: full in the middle, thin at the ends."""
    p, _ = rest(sdf, curve(points, k), -wide * 0.2)
    return tube(p, wide * np.sin(np.linspace(0.18, math.pi - 0.12, k)) ** 0.7, 6)


def vine(sdf, points, leaves=7, wide=0.02, long=0.11):
    """A painted stem with leaves to both sides and a berry at the tip."""
    p, n = rest(sdf, curve(points, 30), 0)
    parts = [stroke(sdf, p[::3], wide * 0.55, 30)]
    for i in range(leaves):
        j = 3 + int(i * 24 / leaves)
        on = unit(p[j + 1] - p[j - 1])
        away = unit(np.cross(n[j], on)) * (-1) ** i
        size = long * (1 - 0.45 * i / leaves)
        parts.append(stroke(sdf, [p[j], p[j] + (away * 0.55 + on * 0.35) * size, p[j] + (away * 0.8 + on) * size], wide * 1.25, 8))
    tip, _ = rest(sdf, [p[-1] + unit(p[-1] - p[-3]) * wide * 2.4], -wide * 0.2)
    parts.append(blob(tip[0], wide * 1.3, 1, 0))
    return join(parts)


def loop(centre, rx, rz, thick, k=30, tilt=None, wave=None, sides=8):
    """A ring; wave(angle) lifts it."""
    a = np.linspace(0, 2 * math.pi, k + 1)
    p = np.stack([np.cos(a) * rx, a * 0 if wave is None else wave(a), np.sin(a) * rz], 1)
    if tilt is not None:
        p = p @ tilt.T
    return tube(p + np.asarray(centre, float), np.full(k + 1, thick), sides, None, False)


def drape(rows, cols, at):
    """A sheet of cloth from at(u down, a across) -> points."""
    u, a = np.meshgrid(np.linspace(0, 1, rows), np.linspace(0, 1, cols), indexing="ij")
    v = at(u.ravel(), a.ravel())
    f = []
    for i in range(rows - 1):
        for j in range(cols - 1):
            q = i * cols + j
            f += [[q, q + cols, q + cols + 1], [q, q + cols + 1, q + 1]]
    m = Mesh(v, f).smooth()
    m.t = np.stack([a.ravel() * 3, u.ravel() * 2], 1)
    return m


def strip(x, top, bottom, z, wide, phase, out=0.0):
    """A hanging panel with folds."""

    def at(u, a):
        w = wide * (1 + 0.22 * u)
        s = a - 0.5
        fold = 0.055 * np.sin(s * 17 + phase + u * 1.5) * (0.35 + u) + 0.03 * np.sin(s * 31 + phase * 2) * u
        hem = 0.09 * np.sin(s * 9 + phase) + 0.05 * np.sin(s * 23 + phase)
        y = top + (bottom - top) * u + hem * u**3
        return np.stack([x + s * w, y, z + np.sign(z) * (fold + out * u + 0.05 * (1 - (2 * s) ** 2))], 1)

    return drape(18, 26, at)


def wraps(a, b, ra, rb, turns, wide=0.075):
    """Cloth bands wound around a limb."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    along = unit(b - a)
    side = unit(np.cross(along, V(0, 0, 1)))
    front = np.cross(side, along)
    parts = []
    for i in range(turns):
        t = (i + 0.5) / turns
        c, r = a + (b - a) * t, ra + (rb - ra) * t + 0.012
        q = np.linspace(0, 2 * math.pi, 23)
        lean = kit.rng.uniform(-0.28, 0.28)
        p = c + np.cos(q)[:, None] * side * r + np.sin(q)[:, None] * front * r + (np.sin(q + kit.rng.uniform(0, 6)) * lean * r)[:, None] * along
        m = tube(p, np.full(23, 0.032), 8, None, False)
        d = (m.v - np.repeat(p, 9, 0)) @ along
        m.v += d[:, None] * along * (wide / 0.032 * 0.8 - 1)
        parts.append(m.smooth())
    return join(parts)


def braid(points, thick, k=26):
    """Three strands read as a chain of crossing bulges; bound at the tip."""
    line = curve(points, k)
    t = np.linspace(0, 1, k)
    r = thick * (1 - 0.45 * t)
    m = tube(line, r, 7, lambda a, u, p: 1 + 0.3 * np.sin(a * 2 + u * k * 1.55) + 0.12 * np.sin(a * 5 + u * 60), grain=0.35)
    tip = line[-1]
    down = unit(line[-1] - line[-2])
    tuft = tube([tip, tip + down * thick * 1.6, tip + down * thick * 4], [thick * 0.6, thick * 0.75, thick * 0.12], 6, grain=0.35)
    return m + tuft, line


HAIR, HAIR2 = rgb((30, 22, 20)), rgb((74, 52, 40))
LEATHER, LEATHER2 = rgb((92, 60, 42)), rgb((52, 34, 26))
BEADS = [rgb(c) for c in ((196, 84, 52), (232, 214, 180), (92, 128, 112), (214, 158, 74), (70, 46, 40))]


def beads(points, size, every=1.7):
    """A string of small fired beads."""
    p = np.asarray(points, float)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    n = max(3, int(far[-1] / (size * every)))
    out = []
    for i, d in enumerate(np.linspace(0, far[-1], n)):
        at = np.array([np.interp(d, far, p[:, k]) for k in range(3)])
        big = 1.5 if i % 7 == 3 else kit.rng.uniform(0.8, 1.05)
        tone = BEADS[(i * 3 + i // 7) % 5]
        out.append(blob(at, size * big * V(1, 0.85, 1), 1, 0).paint(lambda q, m, tone=tone: np.tile(tone, (len(q), 1))))
    return join(out)


def fringe(m_at, count, long, tone=None):
    """Loose threads along the hem of a sheet; m_at(u, a) gives its points."""
    a = np.sort(kit.rng.uniform(0.02, 0.98, count))
    root = m_at(np.ones(count), a)
    parts = []
    for i, p in enumerate(root):
        q = p + V(kit.rng.normal(0, 0.02), -long * kit.rng.uniform(0.5, 1.1), kit.rng.normal(0, 0.015))
        parts.append(tube([p + V(0, 0.03, 0), (p + q) / 2 + kit.rng.normal(0, 0.008, 3), q], [0.011, 0.009, 0.004], 3))
    return join(parts)


# where each piece of the tail hangs, hip to tip; the same list is Figure.Tail
TAIL = [(0, -0.86, 0.22), (0, -1.0, 0.56), (0, -1.28, 0.86), (0, -1.66, 1.06), (0, -2.08, 1.2), (0, -2.5, 1.34), (0, -2.88, 1.56), (0, -3.14, 1.9), (0, -3.18, 2.3), (0, -2.98, 2.64)]
LIMBS |= {f"Tail{i + 1}": p for i, p in enumerate(TAIL[:-1])}


def figure(mask="", crest="", only=""):
    """Everything, or just what one look needs."""
    kit.seed(900)
    white = lambda m: m.paint(lambda p, n: np.ones((len(p), 3)))
    out = {}

    def put(limb, kind, mesh, option=""):
        if mask and option and option not in (mask, crest) or only and limb != only:
            return
        out.setdefault((limb, kind, option), []).append(mesh)

    # torso --------------------------------------------------------------
    pairs = lambda fn: [fn(q) for q in (-1, 1)]
    trunk = blend(0.13, ell((0, 0.98, 0.04), (0.56, 0.62, 0.34)), ell((0, 0.12, 0.02), (0.375, 0.62, 0.25)), cone((-0.7, 1.33, 0.03), (0.7, 1.33, 0.03), 0.17, 0.17), *pairs(lambda q: cone((q * 0.3, 1.47, 0.05), (q * 0.86, 1.31, 0.02), 0.13, 0.15)),
                  *pairs(lambda q: ell((q * 0.25, 1.1, -0.2), (0.29, 0.19, 0.15), rot(0, q * -12, q * 14))),
                  *pairs(lambda q: ell((q * 0.44, 0.84, 0.12), (0.17, 0.44, 0.2), rot(0, 0, q * -11))),
                  *pairs(lambda q: cone((q * 0.1, 1.68, 0.09), (q * 0.6, 1.4, 0.08), 0.12, 0.1)),
                  *pairs(lambda q: ell((q * 0.09, 0.6, -0.2), (0.095, 0.12, 0.09))), *pairs(lambda q: ell((q * 0.09, 0.37, -0.2), (0.095, 0.12, 0.085))),
                  *pairs(lambda q: ell((q * 0.085, 0.1, -0.19), (0.09, 0.16, 0.085))), *pairs(lambda q: ell((q * 0.29, 0.3, -0.06), (0.11, 0.34, 0.17))),
                  cone((0, 1.45, 0.05), (0, 1.72, 0.03), 0.17, 0.15))
    grooves = lambda p: 0.03 * np.exp(-((p[..., 0] / 0.028) ** 2)) * (p[..., 2] < 0) * step(-0.2, 0.1, p[..., 1]) * step(1.35, 1.1, p[..., 1]) + 0.05 * np.exp(-((p[..., 0] / 0.06) ** 2)) * (p[..., 2] > 0) * step(1.6, 1.3, p[..., 1])
    chest = carve(0.02, rough(trunk, lambda p: -grooves(p), 0.0), ell((0, -0.03, -0.27), (0.02, 0.028, 0.04)))
    put("UpperTorso", "glaze", carved(chest, 3600, 84))
    for path_ in ([(0.36, 1.32, -0.4), (0.2, 1.0, -0.5), (0.26, 0.72, -0.45), (0.1, 0.42, -0.4)], [(-0.46, 0.8, -0.35), (-0.3, 0.5, -0.36), (-0.36, 0.1, -0.28)],
                  [(0.2, 1.2, 0.4), (0.05, 0.8, 0.42), (0.2, 0.4, 0.3), (0.02, 0.0, 0.3)]):
        put("UpperTorso", "seam", crack(trunk, path_, 0.03))
    hips = blend(0.16, ell((0, -0.72, 0.02), (0.47, 0.34, 0.33)), ell((0.24, -0.92, 0.03), (0.27, 0.27, 0.3)), ell((-0.24, -0.92, 0.03), (0.27, 0.27, 0.3)), cone((0, -0.3, 0), (0, -0.6, 0), 0.3, 0.34))
    put("LowerTorso", "glaze", carved(hips, 700, 40))

    milk = lambda p, n: np.tile(rgb((232, 228, 214)), (len(p), 1))
    for way in ([(-0.12, 1.5, -0.2), (-0.32, 1.3, -0.3), (-0.55, 1.2, -0.2), (-0.66, 1.36, -0.12)], [(0.1, 0.72, -0.3), (0.28, 0.55, -0.24), (0.36, 0.28, -0.14), (0.28, 0.02, -0.2)],
                [(-0.1, 0.35, 0.3), (-0.32, 0.62, 0.26), (-0.4, 0.95, 0.3), (-0.2, 1.2, 0.36)]):
        put("UpperTorso", "slip", vine(trunk, way, 8).paint(milk))

    # a short cape over one shoulder, held by a hide strap
    def cowl(u, a):
        t = -0.62 + a * 2.95  # from the front, around the left side, to the back
        t = t + math.pi * 0.62
        long = 0.6 + 0.22 * np.sin(np.clip(a, 0, 1) * math.pi) ** 0.7 + 0.55 * step(0.62, 0.05, a) + 0.04 * np.sin(t * 7) + 0.02 * np.sin(t * 17)
        s_ = u * long
        fold = (0.03 * np.sin(t * 11 + 4 * u) + 0.018 * np.sin(t * 23 + 2)) * step(0.05, 0.7, u)
        rx = 0.21 + 0.76 * (1 - np.exp(-s_ * 2.7)) + fold
        rz = 0.2 + 0.34 * (1 - np.exp(-s_ * 2.7)) + fold
        y = 1.66 - 0.1 * s_ - 0.75 * s_**1.75 - 0.04 * np.abs(np.cos(t)) * u
        return np.stack([np.cos(t) * rx, y, np.sin(t) * rz + 0.03], 1)

    put("UpperTorso", "cloth", drape(18, 70, cowl))
    put("UpperTorso", "cloth", fringe(cowl, 120, 0.11))
    band, up = rest(trunk, curve([(-0.52, 1.44, 0.0), (-0.4, 1.38, -0.24), (0.0, 0.86, -0.33), (0.36, 0.42, -0.2), (0.44, 0.28, 0.06), (0.2, 0.7, 0.33), (-0.25, 1.25, 0.32), (-0.52, 1.44, 0.0)], 60), 0.022)
    ahead = unit(np.gradient(band, axis=0))
    wide = unit(np.cross(ahead, up)) * 0.068
    v = np.concatenate([band - wide, band - wide * 0.8 + up * 0.026, band + wide * 0.8 + up * 0.026, band + wide])
    f = [q for c in range(3) for i in range(59) for q in ([c * 60 + i, c * 60 + i + 1, (c + 1) * 60 + i + 1], [c * 60 + i, (c + 1) * 60 + i + 1, (c + 1) * 60 + i])]
    hide = lambda p, n: mix(LEATHER2, LEATHER, noise(p, 0.12) * 0.7 + 0.5)
    put("UpperTorso", "hide", Mesh(v, f).smooth().paint(hide))
    for i in range(3, 27, 2):  # lacing
        for q in (-1, 1):
            put("UpperTorso", "hide", tube([band[i] - q * wide[i] * 0.7 + up[i] * 0.034, band[i + 1] + up[i + 1] * 0.045, band[i + 2] + q * wide[i] * 0.7 + up[i + 2] * 0.034], [0.01] * 3, 5).paint(lambda p, n: np.tile(rgb((196, 164, 112)), (len(p), 1))))
    for drop, size in ((0.0, 0.022), (0.16, 0.026), (0.34, 0.02)):
        t = np.linspace(-2.7, -0.44, 40)
        string = np.stack([np.cos(t) * (0.2 + drop * 0.55), 1.66 - 0.2 * drop - (np.sin(-t)) ** 3 * (0.1 + drop), np.sin(t) * 0.22 - 0.05], 1)
        string, _ = rest(trunk, string, size * 0.7)
        put("UpperTorso", "bead", beads(string, size))
    pendant, _ = rest(trunk, [(0, 1.02, -0.4)], 0.03)
    put("UpperTorso", "seam", blob(pendant[0], (0.06, 0.085, 0.022), 2, 0.1))
    clasp, _ = rest(trunk, [(-0.3, 1.42, -0.3)], 0.06)
    put("UpperTorso", "seam", blob(clasp[0], (0.085, 0.085, 0.04), 2, 0.1))

    # belt, woven loincloth with a torn hem, side strips and strings of beads
    for y, r_, thick in ((-0.6, 0.475, 0.036), (-0.665, 0.5, 0.044), (-0.735, 0.52, 0.034)):
        put("LowerTorso", "hide", loop((0, y, 0.01), r_, r_ * 0.75, thick, 44, wave=lambda q, y=y: 0.014 * np.sin(q * 3 + y * 9), sides=8).paint(hide))
    for x, z, wide_, low, phase in ((0.0, -0.36, 0.42, -2.05, 2.2), (0.27, 0.36, 0.26, -1.95, 0.6), (-0.27, 0.36, 0.26, -1.8, 1.9)):
        def panel(u, a, x=x, z=z, wide_=wide_, low=low, phase=phase):
            q = a - 0.5
            fold = 0.03 * np.sin(q * 19 + phase + u) * (0.3 + u) + 0.012 * np.sin(q * 47 + phase)
            edge = 0.045 * np.sin(q * 13 + phase) + 0.03 * np.sin(q * 41 + phase * 3)
            return np.stack([x + q * wide_ * (1 + 0.1 * u) + 0.012 * np.sin(u * 23 + np.sign(q)) * np.abs(q) * 2, -0.68 + (low + 0.68) * u + edge * u**4, z + np.sign(z) * (0.05 * u + fold)], 1)

        put("LowerTorso", "cloth", drape(22, 28, panel))
        put("LowerTorso", "cloth", fringe(panel, 85, 0.17))
    for x, z, low, w in ((-0.26, -0.37, -1.6, 0.1), (0.27, -0.37, -1.45, 0.12), (0.4, -0.2, -1.25, 0.1), (-0.4, 0.2, -1.3, 0.12), (0.35, 0.28, -1.5, 0.12)):
        put("LowerTorso", "hide", strip(x, -0.66, low, z, w, x * 9, 0.05).paint(hide))
    for x, low in ((0.31, -1.7), (0.35, -1.4), (-0.33, -1.35)):
        put("LowerTorso", "bead", beads([(x, -0.7, -0.35), (x + 0.015, (low - 0.7) / 2, -0.4), (x, low, -0.39)], 0.02))
    put("LowerTorso", "bead", beads(np.stack([np.linspace(-0.34, 0.34, 30), -0.72 - 0.16 * np.sin(np.linspace(0, math.pi, 30)), -0.33 - 0.1 * np.sin(np.linspace(0, math.pi, 30))], 1), 0.024))

    # arm ----------------------------------------------------------------
    upper = blend(0.12, ell((0.9, 1.19, 0.0), (0.185, 0.29, 0.195)), cone((0.93, 1.2, 0), (1.0, 0.4, 0.02), 0.17, 0.125), ell((0.98, 0.84, -0.05), (0.145, 0.26, 0.15)), ell((1.0, 0.82, 0.07), (0.13, 0.28, 0.13)))
    put("RightUpperArm", "glaze", carved(upper, 620, 44))
    lower = blend(0.08, cone((1.0, 0.28, 0.02), (1.06, -0.62, -0.03), 0.125, 0.085), ell((1.015, 0.05, 0.01), (0.145, 0.32, 0.145)))
    put("RightLowerArm", "glaze", carved(lower, 460, 40))
    put("RightUpperArm", "slip", vine(upper, [(1.12, 0.84, 0.05), (1.14, 1.0, -0.02), (1.1, 1.2, -0.06), (0.98, 1.38, -0.08)], 6, 0.018, 0.1).paint(milk))
    put("RightUpperArm", "seam", crack(upper, [(1.12, 1.25, -0.1), (1.1, 1.0, -0.15), (1.12, 0.7, -0.1)], 0.022, 0.03, 1))
    put("RightUpperArm", "hide", wraps((0.96, 0.78, 0.0), (0.968, 0.66, 0.0), 0.168, 0.162, 2, 0.05).paint(hide))
    a = np.linspace(0, 2 * math.pi, 30)
    put("RightUpperArm", "bead", beads(np.stack([0.962 + np.cos(a) * 0.185, a * 0 + 0.72, np.sin(a) * 0.19], 1), 0.018))
    put("RightLowerArm", "glaze", blob((1.0, 0.345, 0.02), 0.128, 2, 0))
    put("RightLowerArm", "hide", wraps((1.03, -0.05, 0.0), (1.055, -0.56, -0.025), 0.14, 0.1, 5).paint(hide))
    wrist = V(1.075, -0.7, -0.035)
    palm = [cone(wrist, wrist + V(0.005, -0.12, 0), 0.075, 0.08), box(wrist + V(0.005, -0.2, -0.01), (0.052, 0.115, 0.115), 0.045)]
    for i in range(4):  # relaxed, half closed
        base = wrist + V(0.0, -0.29 + 0.018 * abs(i - 1.4), -0.093 + i * 0.058)
        long = (0.13, 0.15, 0.14, 0.11)[i]
        mid = base + V(-0.012, -long, -0.01)
        palm += [cone(base, mid, 0.034, 0.03), cone(mid, mid + V(-0.06, -long * 0.72, -0.008), 0.03, 0.022)]
    thumb = wrist + V(-0.02, -0.16, -0.1)
    palm += [cone(thumb, thumb + V(-0.03, -0.1, -0.07), 0.038, 0.034), cone(thumb + V(-0.03, -0.1, -0.07), thumb + V(-0.05, -0.2, -0.06), 0.033, 0.024)]
    put("RightHand", "glaze", carved(blend(0.022, *palm), 900, 62))

    # leg ----------------------------------------------------------------
    thigh = blend(0.12, cone((0.33, -1.02, 0.02), (0.4, -2.12, -0.01), 0.265, 0.15), ell((0.42, -1.5, -0.08), (0.2, 0.5, 0.2)), ell((0.28, -1.75, -0.09), (0.12, 0.28, 0.13)), ell((0.36, -1.5, 0.12), (0.19, 0.5, 0.17)))
    put("RightUpperLeg", "glaze", carved(thigh, 620, 44))
    put("RightUpperLeg", "slip", vine(thigh, [(0.52, -2.0, -0.12), (0.6, -1.7, -0.05), (0.62, -1.4, -0.08), (0.52, -1.15, -0.14)], 8, 0.02, 0.13).paint(milk))
    put("RightUpperLeg", "seam", crack(thigh, [(0.55, -1.35, -0.2), (0.5, -1.65, -0.2), (0.56, -1.95, -0.1)], 0.024, 0.04, 1))
    shin = blend(0.1, cone((0.4, -2.34, 0.0), (0.42, -3.62, 0.03), 0.15, 0.092), ell((0.47, -2.68, 0.09), (0.12, 0.4, 0.14)), ell((0.36, -2.72, 0.09), (0.11, 0.42, 0.13)), ell((0.4, -2.28, -0.07), (0.115, 0.13, 0.1)))
    put("RightLowerLeg", "glaze", carved(shin, 640, 46))
    put("RightLowerLeg", "glaze", blob((0.4, -2.2, 0.0), 0.153, 2, 0))
    put("RightLowerLeg", "slip", vine(shin, [(0.55, -3.2, 0.0), (0.58, -2.95, 0.02), (0.58, -2.65, 0.02), (0.5, -2.42, -0.06)], 7, 0.016, 0.1).paint(milk))
    put("RightLowerLeg", "seam", crack(shin, [(0.36, -2.5, -0.18), (0.44, -2.8, -0.15), (0.38, -3.05, -0.12)], 0.02, 0.03, 1))
    put("RightLowerLeg", "hide", wraps((0.42, -3.34, 0.04), (0.42, -3.62, 0.03), 0.122, 0.106, 3, 0.05).paint(hide))
    put("RightLowerLeg", "bead", beads(np.stack([0.42 + np.cos(a) * 0.14, a * 0 - 3.3, 0.04 + np.sin(a) * 0.145], 1), 0.018))
    foot = [ell((0.42, -3.72, 0.03), (0.105, 0.16, 0.115)), ell((0.42, -3.98, 0.1), (0.115, 0.125, 0.14)), cone((0.42, -3.9, 0.02), (0.44, -4.02, -0.34), 0.115, 0.08), box((0.44, -4.05, -0.22), (0.13, 0.05, 0.26), 0.045)]
    for i in range(4):
        foot.append(cone((0.355 + i * 0.058, -4.05, -0.42), (0.35 + i * 0.066, -4.065, -0.56 + i * 0.03 + (i == 0) * 0.0), 0.04 - i * 0.003, 0.035 - i * 0.003))
    put("RightFoot", "glaze", carved(blend(0.05, *foot), 620, 50))

    # head ---------------------------------------------------------------
    faces = {"round": (1.0, 1.0, 1.0, 1.0), "tall": (1.07, 0.88, 0.95, 1.12), "split": (1.02, 0.95, 1.0, 1.05), "brow": (0.98, 1.16, 1.35, 1.0)}
    for name, (long, jaw, brow, cheek) in faces.items():
        if mask and name != mask:
            continue
        Y = lambda y: 2.36 + (y - 2.36) * long
        face = blend(0.05, ell((0, 2.5, 0.07), (0.335, 0.37, 0.41)), ell((0, Y(2.28), -0.06), (0.26, 0.33 * long, 0.31)),
                     *pairs(lambda q: cone((q * 0.2 * jaw, Y(2.12), 0.0), (q * 0.05 * jaw, Y(1.955), -0.28), 0.075, 0.07)), ell((0, Y(1.945), -0.305), (0.08 * jaw, 0.062, 0.065)),
                     *pairs(lambda q: ell((q * 0.185, Y(2.255), -0.235), (0.09 * cheek, 0.05, 0.095))),
                     *pairs(lambda q: cone((q * 0.045, 2.442, -0.365), (q * 0.225, 2.465, -0.26), 0.036 * brow, 0.026 * brow)),
                     cone((0, 2.42, -0.37), (0, Y(2.24), -0.44), 0.026, 0.034), cone((0, 1.62, 0.06), (0, 2.15, 0.06), 0.158, 0.165),
                     *pairs(lambda q: cone((q * 0.07, 1.62, -0.07), (q * 0.2, 2.12, 0.1), 0.045, 0.05)), ell((0, 1.86, -0.09), (0.045, 0.06, 0.045)))
        face = blend(0.016, face, ell((0, Y(2.215), -0.45), (0.042, 0.034, 0.042)), *pairs(lambda q: ell((q * 0.04, Y(2.208), -0.41), (0.028, 0.026, 0.04))))
        face = carve(0.045, face, *pairs(lambda q: ell((q * 0.122, 2.362, -0.425), (0.077, 0.035, 0.075), rot(0, 0, q * 7))))
        lid = lambda q, h, lift, th: [cone((q * x0, 2.362 + h * y0 + lift, z0), (q * x1, 2.362 + h * y1 + lift, z1), th, th) for (x0, y0, z0), (x1, y1, z1) in
                                      zip(((0.058, -0.2, -0.332), (0.09, 0.8, -0.363), (0.13, 1.0, -0.362), (0.17, 0.62, -0.335)), ((0.09, 0.8, -0.363), (0.13, 1.0, -0.362), (0.17, 0.62, -0.335), (0.198, -0.05, -0.293)))]
        face = blend(0.012, face, *[p for q in (-1, 1) for p in lid(q, 0.018, 0.004, 0.0155) + lid(q, -0.02, -0.001, 0.0105)])
        m0 = Y(2.09)
        face = blend(0.018, face, ell((0, m0, -0.318), (0.1, 0.066, 0.068)))
        face = blend(0.01, face, *pairs(lambda q: cone((q * 0.018, m0 + 0.013, -0.385), (q * 0.086, m0 + 0.001, -0.342), 0.0145, 0.005)), *pairs(lambda q: cone((q * 0.012, m0 - 0.017, -0.381), (q * 0.072, m0 - 0.005, -0.343), 0.0175, 0.006)))
        face = carve(0.006, face, ell((0, m0 - 0.001, -0.42), (0.092, 0.0045, 0.05)), *pairs(lambda q: ell((q * 0.02, Y(2.19), -0.45), (0.011, 0.012, 0.03))))
        ear = [ell((q * 0.335, 2.33, 0.05), (0.03, 0.09, 0.058), rot(0, q * 18, 0)) for q in (-1, 1)]
        face = blend(0.025, face, *ear, *pairs(lambda q: ell((q * 0.33, 2.25, 0.03), (0.022, 0.035, 0.028))))
        face = carve(0.02, face, *pairs(lambda q: ell((q * 0.362, 2.335, 0.04), (0.018, 0.058, 0.032))))
        m = carved(face, 6200, 118)

        def tint(p, n, name=name, m0=m0, face=face):
            """Shades of one clay, multiplied by the glaze colour in the game."""
            c = np.ones((len(p), 3)) * (0.95 + 0.06 * noise(p, 0.09)[:, None])
            x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
            front = z < -0.18
            c = mix(c, V(0.78, 0.55, 0.49), (1 - step(0.5, 1.0, np.hypot(x / 0.1, (y - m0 + 0.002) / 0.036))) * (z < -0.33) * 0.75)
            c = mix(c, V(0.6, 0.45, 0.4), (1 - step(0.5, 1.15, np.hypot((x - 0.122) / 0.1, (y - 2.362) / 0.062))) * front * 0.8)
            c = mix(c, V(0.86, 0.62, 0.55), (1 - step(0.2, 1.0, np.hypot((x - 0.19) / 0.12, (y - 2.24) / 0.09))) * front * 0.45)
            hairs = 0.5 + 0.5 * np.sin(p[:, 0] * 160 + p[:, 1] * 90)
            line = 2.468 + 0.03 * np.sin(np.clip((x - 0.03) / 0.2, 0, 1) * math.pi) - (0.02 if name != "brow" else 0.032) * (x < 0.1) * (0.1 - x) * 10
            c = mix(c, V(0.2, 0.14, 0.12), (1 - step(0.011, 0.024, np.abs(y - line))) * step(0.035, 0.055, x) * step(0.24, 0.2, x) * front * (0.65 + 0.35 * hairs))
            scalp = step(2.6, 2.66, y + 0.12 * step(0.0, 0.3, z) + 0.35 * step(0.1, 0.4, z) - 0.05 * (x / 0.3) ** 2)
            c = mix(c, V(0.2, 0.15, 0.13), scalp * 0.9)
            return np.clip(c, 0, 1)

        put("Head", "glaze", m.paint(tint), name)
        dabs = {
            "round": [[(q * 0.15, 2.215, -0.33), (q * 0.21, 2.2, -0.3), (q * 0.27, 2.24, -0.2)] for q in (-1, 1)] + [[(q * 0.16, 2.175, -0.32), (q * 0.21, 2.16, -0.29), (q * 0.25, 2.18, -0.2)] for q in (-1, 1)],
            "tall": [[(0, m0 - 0.055, -0.36), (0, m0 - 0.1, -0.37), (0, m0 - 0.145, -0.33)]] + [[(q * 0.03, 2.53, -0.35), (q * 0.07, 2.57, -0.34), (q * 0.13, 2.58, -0.3)] for q in (-1, 1)],
            "split": [[(-0.06, 2.3, -0.38), (-0.15, 2.27, -0.34), (-0.27, 2.31, -0.2)], [(0, 2.66, -0.3), (0, 2.58, -0.34), (0, 2.5, -0.37)]],
            "brow": [[(q * 0.122, 2.29, -0.33), (q * 0.135, 2.2, -0.32), (q * 0.13, 2.1, -0.28)] for q in (-1, 1)] + [[(q * 0.12, 2.52, -0.33), (q * 0.13, 2.57, -0.32), (q * 0.13, 2.62, -0.28)] for q in (-1, 1)],
        }[name]
        put("Head", "slip", join([stroke(face, d, 0.0135) for d in dabs]).paint(milk), name)
        ways = {"round": [[(0.26, 2.6, -0.2), (0.24, 2.42, -0.27), (0.27, 2.25, -0.2), (0.22, 2.08, -0.2)]], "tall": [[(-0.1, 2.68, -0.3), (-0.17, 2.5, -0.33), (-0.27, 2.36, -0.15)]],
                "split": [[(0.06, 2.72, -0.28), (-0.02, 2.55, -0.34), (0.05, 2.42, -0.38), (-0.06, 2.26, -0.38), (-0.12, 2.12, -0.32), (-0.08, 1.95, -0.33)], [(-0.05, 2.27, -0.38), (-0.2, 2.24, -0.3), (-0.29, 2.3, -0.1)]],
                "brow": [[(-0.24, 2.2, -0.25), (-0.18, 2.1, -0.27), (-0.12, 1.99, -0.3)]]}[name]
        for path_ in ways:
            put("Head", "seam", crack(face, path_, 0.02, 0.022, 1), name)
    for q in (-1, 1):
        look = unit(V(q * 0.1, -0.02, -1))

        def eyeball(p, n, look=look):
            d = unit(n) @ look
            c = np.tile(rgb((186, 168, 152)), (len(p), 1)) * (0.62 + 0.38 * step(0.2, 0.85, d))[:, None] * (0.55 + 0.45 * step(2.4, 2.365, p[:, 1]))[:, None]
            c = mix(c, rgb((60, 24, 16)), step(0.80, 0.825, d))
            c = mix(c, rgb((176, 82, 34)), step(0.85, 0.9, d))
            return mix(c, rgb((14, 9, 9)), step(0.955, 0.968, d))

        put("Head", "eye", blob((q * 0.122, 2.36, -0.303), 0.066, 4, 0).paint(eyeball))

    # hair ---------------------------------------------------------------
    dark = lambda p, n: mix(HAIR, HAIR2, noise(p * V(1, 0.25, 1), 0.05) * 0.8 + 0.35)
    scalp = ell((0, 2.5, 0.07), (0.335, 0.37, 0.41))
    a_line = lambda t: V(math.sin(t) * 0.3, 2.66 - 0.2 * abs(math.sin(t)) ** 3, -0.22 + 0.3 * (1 - math.cos(t)) / 1.0)

    def rows(end, count=13, option="", thick=0.036):
        """Rows plaited tight along the head, from the brow to `end`(t)."""
        out_ = []
        for i in range(count):
            t = (i - (count - 1) / 2) / ((count - 1) / 2) * 1.35
            goal = end(t)
            start = a_line(t)
            way = np.array([start, (start + goal) / 2 + V(0, 0.25, 0.02), goal])
            line, _ = rest(scalp, curve(way, 18), thick * 0.55)
            put("Head", "hair", tube(line, np.full(18, thick), 7, lambda b, u, p: 1 + 0.28 * np.sin(b * 2 + u * 30), grain=0.35).paint(dark), option)
            out_.append((t, line[-1]))
        return out_

    def hang(roots, option, long, out_by=0.34, some=1.0):
        for i, (t, root) in enumerate(roots):
            for k in range(2):
                q = t + k * 0.09
                side = math.sin(q * 0.95)
                drop = long * kit.rng.uniform(0.75, 1.1) * some
                mid = V(side * out_by * 1.12, 2.12 - k * 0.03, 0.27 + 0.16 * math.cos(q))
                tip = V(side * (out_by + 0.17) + kit.rng.normal(0, 0.03), 2.2 - drop, 0.33 + 0.16 * math.cos(q) + kit.rng.normal(0, 0.03))
                m, line = braid([root, mid, (mid + tip) / 2 + V(side * 0.05, 0, 0.05), tip], 0.036)
                put("Head", "hair", m.paint(dark), option)
                if (i + k) % 3 == 0:
                    w = kit.rng.integers(12, 22)
                    put("Head", "bead", beads(line[w : w + 3], 0.045, 1.0), option)
                if (i + k) % 4 == 1:
                    put("Head", "seam", tube(line[20:23], [0.036] * 3, 8), option)

    nape = lambda t: V(math.sin(t) * 0.24, 2.36, 0.36 + 0.06 * math.cos(t))
    hang(rows(nape, option="none"), "none", 1.35)
    knot = V(0, 2.93, 0.26)
    rows(lambda t: knot + V(math.sin(t) * 0.05, -0.05, 0.02), option="spout")
    for i in range(5):
        q = np.linspace(0, 2 * math.pi, 26) + i
        put("Head", "hair", tube(np.stack([np.cos(q) * (0.13 - i * 0.017), 2.9 + i * 0.055 + 0.012 * np.sin(q * 3), 0.27 + np.sin(q) * (0.13 - i * 0.017)], 1), np.full(26, 0.045), 8, lambda b, u, p: 1 + 0.25 * np.sin(b * 2 + u * 40), False, 0.35).paint(dark), "spout")
    put("Head", "seam", loop((0, 2.875, 0.265), 0.15, 0.15, 0.026, 30), "spout")
    put("Head", "bead", tube([(-0.26, 3.02, 0.2), (0.26, 2.96, 0.33)], [0.016, 0.01], 6).paint(lambda p, n: np.tile(BEADS[1], (len(p), 1))), "spout")
    hang([(t, V(math.sin(t) * 0.2, 2.4, 0.4)) for t in np.linspace(-0.9, 0.9, 7)], "spout", 0.95)
    coil = lambda q: V(q * 0.31, 2.62, 0.24)
    rows(lambda t: coil(1 if t > 0 else -1), 12, "handles")
    for q in (-1, 1):
        for i in range(4):
            z = np.linspace(0, 2 * math.pi, 24)
            r_ = 0.15 - i * 0.035
            put("Head", "hair", tube(coil(q) + np.stack([q * (0.03 + i * 0.025) + z * 0, np.cos(z) * r_, np.sin(z) * r_], 1), np.full(24, 0.042), 8, lambda b, u, p: 1 + 0.25 * np.sin(b * 2 + u * 36), False, 0.35).paint(dark), "handles")
        put("Head", "seam", blob(coil(q) + V(q * 0.13, 0, 0), (0.03, 0.05, 0.05), 2, 0), "handles")
    hang([(t, V(math.sin(t) * 0.22, 2.42, 0.38)) for t in np.linspace(-1.1, 1.1, 8)], "handles", 1.05)
    hang(rows(nape, option="reeds"), "reeds", 1.1)
    circlet = lambda k: np.stack([np.cos(k) * 0.35, 2.6 + 0.05 * np.sin(k), 0.07 + np.sin(k) * 0.42], 1)
    put("Head", "hide", tube(circlet(np.linspace(0, 2 * math.pi, 45)), np.full(45, 0.028), 8, lambda b, u, p: 1 + 0.25 * np.sin(b * 2 + u * 80), False).paint(hide), "reeds")
    put("Head", "bead", beads(circlet(np.linspace(-2.6, -0.54, 24)) + V(0, -0.045, 0), 0.02), "reeds")
    for i in range(15):
        t = (i - 7) / 7
        root = circlet(np.array([math.pi / 2 + t * 1.9]))[0]
        tip = root + V(-t * 0.0 + math.cos(math.pi / 2 + t * 1.9) * 0.4, 0.5 - 0.25 * abs(t) + 0.08 * (i % 2), 0.2 * math.sin(math.pi / 2 + t * 1.9))
        put("Head", "cloth" if i % 3 else "seam", frond(root, math.degrees(math.atan2(tip[0] - root[0], tip[2] - root[2])), 30 + 25 * abs(t), np.linalg.norm(tip - root), 0.07, 14, 6, 0, 0.01, None, (V(1, 1, 1),) * 3), "reeds")
    ridge_ = lambda t: V(0, 2.5 + math.cos(t) * 0.38, 0.07 + math.sin(t) * 0.42)
    rows(lambda t: V(math.sin(t) * 0.05, 2.5, 0.5), 9, "fin", 0.03)
    for i in range(26):  # a crest of short plaits standing along the crown
        t = -0.85 + i / 25 * 2.7
        root = ridge_(t) + V(0.035 * (-1) ** i, 0, 0)
        away = unit(root - V(0, 2.5, 0.07)) + V(0.06 * (-1) ** i, 0, 0.45)
        m, _ = braid([root, root + away * 0.17, root + away * (0.3 + 0.07 * math.sin(i * 1.7)) + V(0, 0.03, 0)], 0.034, 12)
        put("Head", "hair", m.paint(dark), "fin")
        if i % 4 == 2:
            put("Head", "seam", blob(root + away * 0.2, 0.045, 1, 0), "fin")
    hang([(t, V(math.sin(t) * 0.1, 2.35, 0.45)) for t in np.linspace(-0.5, 0.5, 5)], "fin", 1.2, 0.12)
    for q in (-1, 1):  # earrings
        put("Head", "seam", loop((q * 0.35, 2.19, 0.03), 0.034, 0.034, 0.008, 18, rot(90, 0, 0), sides=6))
        put("Head", "bead", beads([(q * 0.35, 2.15, 0.03), (q * 0.352, 2.03, 0.03)], 0.016))

    # tail: fired beads strung on a cord, gold hoops, a bud with an ember in it
    line = curve(TAIL, 91)
    for i in range(9):
        part = line[i * 10 : i * 10 + 11]
        thick = lambda t: 0.135 * (1 - 0.58 * t)
        at = (i + np.linspace(0, 1, 11)) / 9
        for k in range(2):  # two beads to a piece, each round-shouldered
            fine = np.linspace(k / 2 - 0.02, k / 2 + 0.52, 9)
            way = np.stack([np.interp(fine, np.linspace(0, 1, 11), part[:, q]) for q in range(3)], 1)
            swell = 0.74 + 0.3 * np.sin(np.linspace(0.16, math.pi - 0.16, 9)) ** 0.6
            put(f"Tail{i + 1}", "glaze", tube(way, thick((i + fine) / 9) * swell, 14))
        ahead = unit(part[1] - part[0])
        side = unit(np.cross(ahead, V(1, 0, 0)))
        ring = np.linspace(0, 2 * math.pi, 23)
        size = thick(i / 9) * 0.92
        put(f"Tail{i + 1}", "seam", tube(part[0] + np.cos(ring)[:, None] * V(1, 0, 0) * size + np.sin(ring)[:, None] * side * size, np.full(23, 0.02), 6, None, False))
        for q in np.linspace(0, 2 * math.pi, 6)[:-1]:  # dabs of slip around the first bead
            mid, on = part[3], unit(part[4] - part[2])
            out_ = math.cos(q) * V(1, 0, 0) + math.sin(q) * unit(np.cross(on, V(1, 0, 0)))
            size_ = thick((i + 0.27) / 9) * 1.02
            put(f"Tail{i + 1}", "slip", tube([mid + out_ * size_ - on * 0.05, mid + out_ * size_ * 1.02, mid + out_ * size_ + on * 0.05], [0.003, 0.016, 0.003], 6).paint(milk))
    tip, ahead = line[-1], unit(line[-1] - line[-4])
    side = unit(np.cross(ahead, V(1, 0, 0)))
    put("Tail9", "ember", tube([tip - ahead * 0.05, tip + ahead * 0.12, tip + ahead * 0.32], [0.04, 0.085, 0.01], 10))
    for q in np.linspace(0, 2 * math.pi, 6)[:-1]:
        out_ = math.cos(q) * V(1, 0, 0) + math.sin(q) * side
        put("Tail9", "glaze", tube([tip - ahead * 0.04 + out_ * 0.03, tip + ahead * 0.1 + out_ * 0.13, tip + ahead * 0.28 + out_ * 0.14, tip + ahead * 0.42 + out_ * 0.2], [0.03, 0.052, 0.045, 0.006], 8))
    put("Tail9", "seam", loop((0, 0, 0), 0.075, 0.075, 0.022, 20).move(tip - ahead * 0.02))

    # shade the whole body at once, then hand every piece to its limb
    bodies = {key: join(parts) for key, parts in out.items()}
    for (limb, kind, option), m in bodies.items():
        if kind in ("seam", "cloth") or kind == "glaze" and not option:
            white(m)
    common = [m for (limb, kind, option), m in bodies.items() if not option or option in ("round", "spout")]
    shade([m for (_, kind, _), m in bodies.items() if kind in ("glaze", "cloth", "hair", "hide")], 0.4, 0.55, 9, [m for m in common if all(m is not q for (_, k, _), q in bodies.items() if k in ("glaze", "cloth", "hair", "hide"))])
    pieces = {}
    for (limb, kind, option), m in bodies.items():
        skin, grain = SKINS[kind]
        keep = dict(skin=skin, grain=grain, glow=kind == "ember")
        name = "." + kind + ("." + option if option else "")
        m = m.move(-V(*LIMBS[limb]))
        pieces[limb + name] = Piece(m, "SmoothPlastic", **keep)
        if limb.startswith("Right"):
            pieces[limb.replace("Right", "Left") + name] = Piece(m.mirror(), "SmoothPlastic", **keep)
    return pieces


def assembled(mask="round", crest="spout", only=""):
    """The parts back in one place, for pictures."""
    tones = {"glaze": (58, 112, 150), "seam": (246, 196, 86), "cloth": (170, 74, 44)}
    back = {}
    for name, piece in figure(mask, crest, only).items():
        limb, kind, option = (name.split(".") + [""])[:3]
        if only and limb != only:
            continue
        if option and option not in (mask, crest):
            continue
        x, y, z = LIMBS[limb.replace("Left", "Right")]
        m = piece.mesh.move((-x if limb.startswith("Left") else x, y, z))
        if kind in tones:
            m.c = m.c * rgb(tones[kind])
        back[name] = Piece(m, shine=0.1 if kind in ("eye", "seam") else 0, glow=piece.glow)
    return back
