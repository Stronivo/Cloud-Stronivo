"""Weapons, in the space of the limb that carries them: blades point ahead (-Z)
from the right hand, bows hang across the back. Pieces are <weapon>.<kind>."""
import math

import numpy as np

import kit
from buildings import KINDS, SOOT, V, beam, lashing, plain, timber
from kit import Mesh, blob, curve, mix, noise, rgb, shade, step, tube, unit
from plants import Piece

BONE, IRON, GLASS, GOLD = rgb((214, 196, 160)), rgb((66, 62, 66)), rgb((150, 206, 200)), rgb((226, 172, 82))
HIDE, CORD = rgb((92, 58, 40)), rgb((178, 146, 98))
SKIN = {"wood": ("wood", 0.9), "bone": ("rock", 1.3), "iron": ("rock", 0.8), "glass": ("glaze", 0.8), "gold": ("gold", 0.5), "hide": ("skin", 0.6), "cord": ("", 1), "hot": ("", 1)}


def blade(line, width, thick, flat=(1, 0, 0)):
    """A ground edge along a line: lens-shaped, thickest at the spine."""
    p = curve(line, 18)
    t = np.linspace(0, 1, 18)
    on = unit(np.gradient(p, axis=0))
    flat = np.tile(V(*flat), (18, 1))
    up = unit(np.cross(on, flat))
    w = np.interp(t, *zip(*width))[:, None]
    h = thick * np.interp(t, [0, 0.7, 1], [1, 0.8, 0.15])[:, None]
    sides = [p + up * w * 0.42, p + up * w * 0.12 + flat * h, p - up * w * 0.58, p + up * w * 0.12 - flat * h]
    v, f = np.concatenate(sides + [p[-1:]]), []
    for a in range(4):
        b = (a + 1) % 4
        for i in range(17):
            f += [[a * 18 + i, b * 18 + i, b * 18 + i + 1], [a * 18 + i, b * 18 + i + 1, a * 18 + i + 1]]
    m = Mesh(v, f)
    m = m.flat()
    middle = p.mean(0)
    if ((m.v - np.repeat(m.v.reshape(-1, 3, 3).mean(1), 3, 0) * 0 - middle) * m.n).sum() < 0:
        m = Mesh(m.v, m.f[:, ::-1], -m.n, m.c, m.t)
    return m


def wrap(a, b, r, turns, thick=0.03):
    """Cord wound along a grip."""
    a, b = V(*a), V(*b)
    q = np.linspace(0, turns * 2 * math.pi, turns * 9)
    t = np.linspace(0, 1, len(q))[:, None]
    on = unit(b - a)
    side = unit(np.cross(on, V(0.2, 0.9, 0.1)))
    return tube(a + (b - a) * t + (np.cos(q)[:, None] * side + np.sin(q)[:, None] * np.cross(on, side)) * r, np.full(len(q), thick), 5).paint(plain(CORD))


X = -0.14


def rib_knife(put):
    put("wood", tube([(X, 0.02, 0.42), (X, 0, 0), (X, 0.02, -0.4)], [0.12, 0.095, 0.11], 9, None, True, 0.9).paint(timber))
    put("cord", wrap((X, 0.02, 0.3), (X, 0.02, -0.36), 0.115, 9))
    put("bone", blade([(X, 0.02, -0.3), (X, -0.05, -0.9), (X, 0.02, -1.6), (X, 0.3, -2.25)], [(0, 0.24), (0.3, 0.4), (0.7, 0.34), (1, 0.03)], 0.055).paint(lambda p, n: mix(BONE, rgb((150, 112, 78)), step(-1.0, -0.3, p[:, 2]) + 0.5 * noise(p * V(1, 1, 0.3), 0.3))))
    put("gold", tube([(X, 0.02, -0.34), (X, 0.02, -0.44)], [0.15, 0.13], 10).paint(plain(GOLD)))
    for i in range(3):
        put("cord", tube([(X, -0.05, 0.42), (X + 0.05 * i - 0.05, -0.35, 0.5 + 0.04 * i), (X + 0.08 * i - 0.08, -0.7 - 0.1 * i, 0.46)], [0.02, 0.018, 0.012], 4).paint(plain(HIDE)))


def fork_spear(put):
    put("wood", beam((X, 0, 2.2), (X, 0, -4.2), 0.095, 9, 0.004, 0.9))
    put("cord", wrap((X, 0, 0.6), (X, 0, -0.8), 0.115, 15), wrap((X, 0, -3.5), (X, 0, -4.25), 0.15, 8, 0.04))
    for s in (-1, 1):
        put("iron", blade([(X + s * 0.05, 0, -3.9), (X + s * 0.42, 0, -4.4), (X + s * 0.4, 0, -5.1), (X + s * 0.26, 0, -5.9)], [(0, 0.14), (0.5, 0.24), (1, 0.02)], 0.06, (0, 1, 0)).paint(lambda p, n: mix(IRON, IRON * 2.1, step(-4.8, -5.9, p[:, 2]))))
        put("cord", tube([(X + s * 0.1, -0.1, -3.7), (X + s * 0.16, -0.6, -3.6), (X + s * 0.1, -1.0, -3.7)], [0.02, 0.03, 0.05], 5).paint(plain((150, 58, 40))))


def slag_maul(put):
    put("wood", beam((X, 0, 0.9), (X, 0, -3.5), 0.12, 9, 0.004, 0.9))
    put("hide", tube([(X, 0, 0.5), (X, 0, -0.6)], [0.15, 0.14], 9, None, True, 0.6).paint(plain(HIDE)))
    head = blob((X, 0, -3.4), (0.62, 0.95, 0.62), 3, 0.22)
    put("iron", head.paint(lambda p, n: mix(SOOT, SOOT * 1.8, 0.5 + noise(p, 0.35))))
    for q in range(4):
        a = q * 1.6
        way = [V(X, 0, -3.4) + V(math.cos(a + t * 0.7) * 0.6, 0.85 - t * 1.7, math.sin(a + t * 0.7) * 0.6) * (1.03 if 0 < t < 1 else 0.9) for t in np.linspace(0, 1, 9)]
        put("hot", tube(np.array(way) + kit.rng.normal(0, 0.03, (9, 3)), [0.045] * 9, 5).paint(plain((255, 116, 36))))
    put("cord", lashing((X, 0, -2.85), (0, 0, 1), 0.17, 5, 0.09))


def glass_sickle(put):
    put("wood", tube([(X, 0, 0.55), (X, 0, 0), (X, 0, -0.5)], [0.11, 0.09, 0.11], 9, None, True, 0.9).paint(timber))
    put("cord", wrap((X, 0, 0.4), (X, 0, -0.4), 0.105, 10))
    put("gold", tube([(X, 0, -0.4), (X, 0, -0.56)], [0.15, 0.13], 10).paint(plain(GOLD)))
    put("glass", blade([(X, 0, -0.45), (X, 0.45, -1.2), (X, 0.4, -2.1), (X, -0.25, -2.8), (X, -0.9, -2.85)], [(0, 0.24), (0.45, 0.46), (1, 0.03)], 0.05).paint(lambda p, n: mix(GLASS, GLASS * 0.6, 0.5 + noise(p, 0.4))))


def wardens_poker(put):
    put("iron", tube([(X, 0, 1.2), (X, 0, 0), (X, 0, -4.4)], [0.1, 0.1, 0.085], 8, lambda a, t, p: 1 + 0.12 * np.sign(np.sin(a * 4)), True, 0.8).paint(plain(IRON)))
    put("hide", tube([(X, 0, 0.7), (X, 0, -0.7)], [0.15, 0.14], 9, None, True, 0.6).paint(plain(HIDE)))
    put("gold", blob((X, 0, 1.25), (0.17, 0.17, 0.17), 2, 0).paint(plain(GOLD)))
    put("iron", blade([(X, 0, -4.1), (X, 0.5, -4.35), (X, 0.95, -4.15), (X, 1.1, -3.7)], [(0, 0.2), (0.5, 0.24), (1, 0.02)], 0.08).paint(plain(IRON)))
    put("hot", tube([(X, 0, -4.35), (X, 0, -4.9), (X, 0, -5.5)], [0.11, 0.12, 0.01], 8).paint(lambda p, n: mix(rgb((255, 90, 26)), rgb((255, 170, 70)), step(-4.6, -5.4, p[:, 2]))))


def bow(limbs, tip):
    def made(put):
        tilt = kit.rot(0, 0, 35)
        P = lambda x, y, z: V(-0.02, 0.0, 0.6) + tilt @ V(x, y, z)
        line = [P(0.34, 2.05, 0.05), P(0.1, 1.72, 0), P(-0.2, 0.95, 0), P(-0.05, 0, 0), P(-0.2, -0.95, 0), P(0.1, -1.72, 0), P(0.34, -2.05, 0.05)]
        way = curve(line, 40)
        t = np.linspace(-1, 1, 40)
        put("wood" if limbs is None else "bone", tube(way, 0.1 - 0.065 * np.abs(t) ** 1.4, 8, None, True, 0.9).paint(timber if limbs is None else plain(limbs)))
        put("hide", tube(way[16:24], np.full(8, 0.125), 9, None, True, 0.6).paint(plain(HIDE)))
        for i in (7, 12, 27, 32):
            put("cord", lashing(way[i], way[i + 1] - way[i], 0.095, 4, 0.045))
        put("cord", tube([way[1], way[-2]], [0.012, 0.012], 4).paint(plain((226, 214, 190))))
        for e in (0, -1):
            put("gold" if tip is None else "glass", blob(way[e], (0.075,) * 3, 1, 0).paint(plain(GOLD if tip is None else tip)))
        # the quiver
        tube_at = [P(0.62, -1.2, 0.02), P(0.62, 0.75, 0.02)]
        put("hide", tube(np.linspace(*tube_at, 6), [0.15, 0.17, 0.18, 0.18, 0.19, 0.2], 11, None, False, 0.6).paint(plain(HIDE)))
        put("gold", tube([P(0.62, 0.7, 0.02), P(0.62, 0.78, 0.02)], [0.215, 0.215], 11, None, False).paint(plain(GOLD)))
        for i in range(6):
            a = i * 1.1
            foot = P(0.62 + 0.09 * math.cos(a), 0.2, 0.02 + 0.09 * math.sin(a))
            top = P(0.62 + 0.13 * math.cos(a), 1.25 + 0.1 * (i % 3), 0.02 + 0.13 * math.sin(a))
            put("wood", tube([foot, top], [0.02, 0.02], 5).paint(plain((150, 116, 76))))
            on = unit(top - foot)
            for q in range(3):
                out = unit(np.cross(on, V(math.cos(q * 2.1), 0.3, math.sin(q * 2.1)))) * 0.07
                put("cord", Mesh([top - on * 0.32, top - on * 0.24 + out, top - on * 0.04 + out, top], [[0, 1, 2], [0, 2, 3]]).smooth().paint(plain((186, 70, 44) if i % 2 else (222, 206, 174))))

    return made


ARMS = {
    "rib_knife": rib_knife, "fork_spear": fork_spear, "slag_maul": slag_maul, "glass_sickle": glass_sickle, "wardens_poker": wardens_poker,
    "reed_bow": bow(None, None), "rib_bow": bow(BONE, rgb((52, 134, 136))), "string_bow": bow(rgb((104, 58, 82)), None),
}


def arms(only=""):
    pieces = {}
    for name, fn in ARMS.items():
        if only and name != only:
            continue
        kit.seed(sum(map(ord, name)))
        parts = {}
        fn(lambda kind, *meshes, parts=parts: parts.setdefault(kind, []).extend(meshes))
        parts = {kind: kit.join(m) for kind, m in parts.items()}
        shade([m for kind, m in parts.items() if kind != "hot"], 0.35, 0.5, 9)
        for kind, m in parts.items():
            skin, grain = SKIN[kind]
            pieces[f"{name}.{kind}"] = Piece(m, "Neon" if kind == "hot" else "SmoothPlastic", glow=kind == "hot", skin=skin, grain=grain)
    return pieces
