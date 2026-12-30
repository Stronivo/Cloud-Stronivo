"""Paints the textures and writes them where the game finds them.

  python blender/textures.py [names...] [--look FOLDER]

Foliage sheets hold whole twigs with an outline; the others tile and lie over
a mesh's own colours, so they only carry dirt, wear and relief.
Output: src/textures/<name>.luau (format: see src/client/Controllers/Surfaces.luau).
Needs numpy, Pillow and zstandard (or Python 3.14).
"""
import base64
import math
import os
import re
import struct
import sys

import numpy as np

try:
    from compression import zstd

    squeeze = lambda raw: zstd.compress(raw, level=19)
except ImportError:
    import zstandard

    squeeze = lambda raw: zstandard.ZstdCompressor(level=19).compress(raw)

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "src", "textures")
rng = np.random.default_rng(5)
rgb = lambda *c: np.array(c, float) / 255


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


arch = lambda q: np.maximum(np.sin(np.pi * q), 0)


def mix(a, b, t):
    t = np.asarray(t, float)[..., None]
    return a * (1 - t) + b * t


# Foliage ---------------------------------------------------------------------
class Cell:
    """A picture painted leaf over leaf, at twice the final size."""

    def __init__(self, w, h):
        self.w, self.h = w * 2, h * 2
        self.c = np.zeros((self.h, self.w, 3))
        self.a = np.zeros((self.h, self.w))
        self.n = np.zeros((self.h, self.w, 2))

    def leaf(self, x, y, angle, long, wide, tone, shape="oval", bend=0.0, vein=0.5, veins=9, cup=0.55, rib=None):
        """Base at x, y (0..1, y up), growing toward `angle` degrees from up."""
        size = min(self.w, self.h)
        x, y, long, wide = x * self.w, (1 - y) * self.h, long * size, wide * size
        a = math.radians(angle)
        ux, uy = math.sin(a), -math.cos(a)
        pad = wide * 0.6 + abs(bend) * long + 0.07 * size
        x0, x1 = max(0, int(min(x, x + ux * long) - pad)), min(self.w, int(max(x, x + ux * long) + pad))
        y0, y1 = max(0, int(min(y, y + uy * long) - pad)), min(self.h, int(max(y, y + uy * long) + pad))
        if x1 <= x0 or y1 <= y0:
            return
        gx, gy = np.meshgrid(np.arange(x0, x1, dtype="f4") + 0.5 - x, np.arange(y0, y1, dtype="f4") + 0.5 - y)
        s = (gx * ux + gy * uy) / long
        t = gx * -uy + gy * ux  # to the right of the growing direction
        t = t - bend * long * s * s
        q = np.clip(s, 0, 1)
        if shape == "oval":
            w = arch(q**0.8) ** 0.8 * (1 - 0.25 * q)
        elif shape == "blade":
            w = np.clip(q * 9, 0.5, 1) * (1 - q**1.8)
        elif shape == "torn":
            w = arch(q**0.75) ** 0.6 * (0.8 + 0.22 * np.sin(q * 34 + x) * step(0.1, 0.4, q))
        elif shape == "stick":
            w = np.full_like(q, 1.0)
        elif shape == "round":
            w = np.sqrt(np.clip(1 - (2 * q - 1) ** 2, 0, 1))
        else:  # heart
            w = arch(q**0.55) ** 0.75
        half = np.maximum(w * wide / 2, 0)
        gap = np.abs(t) - half
        gap = np.where((s < 0) | (s > 1), np.maximum(gap, np.maximum(-s, s - 1) * long), gap)
        # what lies below falls into shade near this leaf
        view = slice(y0, y1), slice(x0, x1)
        fall = np.exp(-np.maximum(gap, 0) / (min(0.05, 0.16 * long / size) * size))
        self.c[view] *= (1 - (0.07 if shape == "blade" else 0.0 if shape == "stick" else min(0.34, 1.6 * long / size)) * fall)[..., None]
        cover = np.clip(0.5 - gap, 0, 1)
        k = np.clip(t / np.maximum(half, 1), -1, 1)
        side = np.abs(k)
        ribs = np.abs(((q * veins - side * 1.5) % 1) - 0.5) * 2
        line = step(0.72, 1.0, ribs) * (1 - side * 0.5)
        middle = np.exp(-((t / max(1.3, wide * 0.022)) ** 2))
        grain = noise2(gx, gy, 0.05 * size, x) * 0.5 + (noise2(gx, gy, 0.016 * size, y) * 0.5 if long > 0.15 * size else 0)
        light = 0.9 + 0.12 * k * (1 if rng.random() < 0.5 else -1) + 0.16 * grain - 0.1 * line * vein
        light = light * (0.78 + 0.3 * step(0, 0.55, q))
        c = tone * light[..., None]
        c = mix(c, tone * 0.45 + (rib if rib is not None else rgb(188, 196, 118)) * 0.5, np.clip(middle * 0.75 + line * 0.2, 0, 1) * vein)
        c = mix(c, c * np.array([1.22, 1.08, 0.72]), step(0.72, 1.0, side) * 0.6)
        spots = step(0.42, 0.6, noise2(gx, gy, 0.035 * size, x + y)) if long > 0.15 * size else 0 * side
        c = mix(c, c * np.array([0.72, 0.56, 0.42]), spots * 0.55)
        self.c[view] = mix(self.c[view], np.clip(c, 0, 1), cover)
        # a folded blade with raised ribs
        across = k * cup + 0.35 * np.sign(k) * np.exp(-side * 7) - 0.0
        along = 0.35 * (q - 0.5) + 0.28 * np.cos((q * veins - side * 1.5) * 2 * np.pi) * vein * (1 - side)
        nx = across * -uy + along * ux
        ny = across * ux + along * uy
        n = np.stack([nx, -ny], -1)
        self.n[view] = mix(self.n[view], n, cover)
        self.a[view] = np.maximum(self.a[view], cover)

    def stem(self, points, wide, tone):
        p = np.array(points, float)
        for i in range(len(p) - 1):
            d = p[i + 1] - p[i]
            aspect = np.array([self.w, self.h]) / min(self.w, self.h)
            d = d * aspect
            self.leaf(p[i][0], p[i][1], math.degrees(math.atan2(d[0], d[1])), np.hypot(*d) * 1.06, wide, tone, "round" if len(p) == 2 else "stick", 0, 0, 1, 0.8)

    def done(self):
        """Half size; the colour bleeds past the outline so no dark rim shows."""
        half = lambda q: (q[0::2, 0::2] + q[1::2, 0::2] + q[0::2, 1::2] + q[1::2, 1::2]) / 4
        a = half(self.a)
        c = half(self.c * self.a[..., None]) / np.maximum(a, 1e-3)[..., None]
        n = half(self.n * self.a[..., None]) / np.maximum(a, 1e-3)[..., None]
        known = (a > 0.3).astype(float)
        c, n = c * known[..., None], n * known[..., None]
        for r in (1, 2, 4, 8, 16):
            total, cs, ns = known.copy(), c.copy(), n.copy()
            for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r), (r, r), (-r, -r), (r, -r), (-r, r)):
                m = np.roll(known, (dy, dx), (0, 1))
                total += m
                cs += np.roll(c, (dy, dx), (0, 1)) * m[..., None]
                ns += np.roll(n, (dy, dx), (0, 1)) * m[..., None]
            new = (known == 0) & (total > 0)
            c[new], n[new] = cs[new] / total[new][:, None], ns[new] / total[new][:, None]
            known[new] = 1
        if known.any():
            c[known == 0] = c[known > 0].mean(0)
        return c, a, n


_table = np.random.default_rng(9).random((64, 64)) * 2 - 1


def noise2(x, y, scale, shift=0.0):
    x, y = x / scale + 400 + shift, y / scale + 400 + shift * 1.7
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    f, g = x - i, y - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    t = lambda a, b: _table[a % 64, b % 64]
    return (t(i, j) * (1 - f) + t(i + 1, j) * f) * (1 - g) + (t(i, j + 1) * (1 - f) + t(i + 1, j + 1) * f) * g


def twig(dark, body, light, accent, shape, count=26, long=0.34, wide=0.17, shine=1.0):
    count, long, wide = int(count * 2.1), long * 0.74, wide * 0.76
    """A branch tip: leaves from the back to the front, brightest on top."""
    cell = Cell(256, 256)
    wood = rgb(74, 58, 42)
    cell.stem([(0.5, 0.0), (0.5 + rng.uniform(-0.04, 0.04), 0.35), (0.5 + rng.uniform(-0.05, 0.05), 0.72)], 0.022, wood)
    for k in range(count):
        depth = k / (count - 1)
        t = rng.uniform(0.0, 0.9)
        side = 1 if k % 2 else -1
        x, y = 0.5 + side * 0.02 + rng.normal(0, 0.03), 0.06 + t * 0.62
        angle = side * rng.uniform(28, 118) * (1 - 0.45 * t) + rng.normal(0, 14)
        room = 1.0 - 0.18 * abs(t - 0.35)
        tone = mix(mix(dark, body, np.array(step(0, 0.55, depth))), light, np.array(step(0.5, 1, depth) * rng.uniform(0.2, 0.95)))
        if rng.random() < 0.08:
            tone = accent
        tone = tone * rng.uniform(0.85, 1.12) * shine
        # start some leaves away from the stem so the twig fills its square
        away = rng.uniform(0, 0.27)
        x += math.sin(math.radians(angle)) * away
        y += math.cos(math.radians(angle)) * away
        scale = min(1, (0.985 - y) / max(1e-3, math.cos(math.radians(angle))) / long if math.cos(math.radians(angle)) > 0 else 1)
        edge = (0.985 - x if angle > 0 else x - 0.015) / max(1e-3, abs(math.sin(math.radians(angle)))) / long
        scale = max(0.35, min(scale, edge, 1)) * rng.uniform(0.8, 1) * room
        cell.leaf(x, y, angle, long * scale, wide * scale, tone, shape, rng.uniform(-0.12, 0.12), 0.55, 8)
    return cell.done()


LEAVES = {
    "moss": (rgb(26, 44, 18), rgb(58, 88, 30), rgb(112, 138, 50), rgb(140, 138, 60), "oval", 0.34, 0.18, 26),
    "deep": (rgb(16, 38, 26), rgb(36, 76, 40), rgb(82, 122, 56), rgb(118, 132, 62), "heart", 0.3, 0.17, 30),
    "red": (rgb(62, 18, 16), rgb(136, 38, 24), rgb(196, 88, 40), rgb(222, 160, 78), "torn", 0.33, 0.2, 26),
    "gold": (rgb(92, 50, 16), rgb(176, 112, 32), rgb(222, 172, 72), rgb(238, 210, 140), "torn", 0.33, 0.2, 26),
    "cream": (rgb(112, 92, 68), rgb(188, 170, 134), rgb(232, 218, 186), rgb(214, 150, 92), "torn", 0.33, 0.21, 26),
}


def paint(job):
    global rng
    seed, fn, args = job
    rng = np.random.default_rng(seed)
    return globals()[fn](*args)


def sheet(jobs):
    """Paints every (x, y, function, arguments) on its own core."""
    from concurrent.futures import ProcessPoolExecutor

    c, a, n = np.zeros((1024, 1024, 3)), np.zeros((1024, 1024)), np.zeros((1024, 1024, 2))
    with ProcessPoolExecutor(max(1, (os.cpu_count() or 4) - 2)) as pool:
        done = pool.map(paint, [(i + 5, fn, args) for i, (_, _, fn, args) in enumerate(jobs)])
        for (x, y, _, _), cell in zip(jobs, done):
            h, w = cell[1].shape
            c[y : y + h, x : x + w], a[y : y + h, x : x + w], n[y : y + h, x : x + w] = cell
    return c, a, n


def canopy():
    """4 x 4 twigs: rows of a palette, columns light, mid, mid, dark."""
    jobs = []

    def put(row, col, args):
        jobs.append((col * 256, row * 256, "twig", args))

    for row, name in enumerate(("moss", "deep", "red", "gold")):
        dark, body, light, accent, shape, long, wide, count = LEAVES[name]
        for col, shine in enumerate((1.12, 0.95, 0.8)):
            put(row, col, (dark, body, light, accent, shape, count, long, wide, shine))
    dark, body, light, accent, shape, long, wide, count = LEAVES["cream"]
    put(0, 3, (dark, body, light, accent, shape, count, long, wide, 1.0))
    put(1, 3, (dark, body, light, accent, shape, count, long, wide, 0.8))
    d = LEAVES["moss"]
    put(2, 3, (d[0] * 0.7, d[1] * 0.55, d[1] * 0.7, d[1], "oval", 30, 0.34, 0.19, 0.8))
    d = LEAVES["red"]
    put(3, 3, (d[0] * 0.7, d[1] * 0.5, d[1] * 0.65, d[1], "torn", 30, 0.34, 0.2, 0.8))
    return sheet(jobs)


def fern():
    cell = Cell(256, 512)
    green, tip = rgb(44, 84, 28), rgb(116, 148, 54)
    for i in range(27):
        t = i / 26
        y = 0.05 + t * 0.9
        reach = 0.47 * math.sin(math.pi * (0.1 + 0.88 * t)) ** 0.75 + 0.02
        for s in (-1, 1):
            angle = s * (82 - 34 * t)
            tone = mix(green, tip, np.array(t * 0.7)) * rng.uniform(0.82, 1.14)
            cell.leaf(0.5, y, angle, reach, 0.028, rgb(94, 108, 46), "blade", 0, 0, 1)
            k = max(3, int(reach * 34))
            for j in range(k):  # small lobes along each pinna
                u = (j + 0.6) / k
                a = math.radians(angle)
                px, py = 0.5 + math.sin(a) * reach * u, y + math.cos(a) * reach * u * 0.5
                for r in (-1, 1):
                    cell.leaf(px, py, angle + r * 58, 0.085 * (1 - u * 0.75) * (0.5 + reach * 1.4), 0.038 * (1 - u * 0.5), tone * rng.uniform(0.9, 1.1), "oval", 0, 0.35, 5)
    cell.leaf(0.5, 0.0, 0, 1.92, 0.022, rgb(104, 96, 50), "blade", 0, 0, 1)
    return cell.done()


def broadleaf():
    cell = Cell(256, 512)
    cell.leaf(0.5, 0.0, 0, 1.98, 0.95, rgb(40, 84, 40), "oval", 0, 1.0, 17, 0.5, rgb(196, 112, 104))
    return cell.done()


def meadow(flowers):
    cell = Cell(512, 512)
    for i in range(120 if not flowers else 74):
        front = i / 100
        x = rng.normal(0.5, 0.17)
        x = min(0.9, max(0.1, x))
        lean = (x - 0.5) * 70 + rng.normal(0, 12)
        long = rng.uniform(0.35, 0.92) * (1 - abs(x - 0.5) * 0.8) * (1 - 0.3 * front)
        tone = mix(rgb(44, 68, 22), rgb(142, 150, 62), np.array(rng.random() ** 1.4)) * (0.65 + 0.4 * min(1, front))
        cell.leaf(x, -0.01, lean, long, rng.uniform(0.012, 0.026), tone, "blade", rng.normal(0, 0.18), 0.4, 1, 0.8)
    if flowers:
        for i in range(17):
            x, lean = rng.uniform(0.3, 0.7), rng.normal(0, 13)
            long = rng.uniform(0.45, 0.85)
            cell.leaf(x, 0, lean, long, 0.011, rgb(92, 112, 46), "blade", 0, 0, 1)
            a = math.radians(lean)
            hx, hy = x + math.sin(a) * long, math.cos(a) * long
            if not (0.08 < hx < 0.92 and hy < 0.92):
                continue
            hue = [rgb(212, 126, 150), rgb(236, 226, 214), rgb(228, 168, 62), rgb(128, 104, 190)][i % 4]
            r = rng.uniform(0.045, 0.07)
            turn = rng.uniform(0, 72)
            for ring in range(2):
                for j in range(6):
                    cell.leaf(hx, hy, turn + j * 60 + ring * 30, r * (1 - 0.3 * ring), r * 0.6, hue * (0.85 + 0.2 * ring) * rng.uniform(0.92, 1.06), "oval", 0, 0.4, 3, 0.6, hue * 0.6)
            cell.leaf(hx, hy - r * 0.2, 0, r * 0.4, r * 0.4, rgb(206, 158, 52), "round", 0, 0, 1)
    return cell.done()


def bush():
    return twig(rgb(34, 40, 18), rgb(84, 92, 34), rgb(148, 144, 62), rgb(186, 116, 48), "oval", 28, 0.3, 0.2)


def ivy():
    cell = Cell(256, 256)
    for i in range(3):
        x = 0.25 + i * 0.25
        cell.leaf(x, 1.0, 180, 1.0, 0.014, rgb(70, 66, 38), "stick", 0, 0, 1)
        for j in range(13):
            s = 1 if j % 2 else -1
            tone = mix(rgb(30, 66, 36), rgb(100, 138, 62), np.array(rng.random())) * rng.uniform(0.85, 1.1)
            cell.leaf(x, 0.97 - j * 0.073, s * rng.uniform(95, 140), rng.uniform(0.1, 0.17), rng.uniform(0.08, 0.12), tone, "heart", 0, 0.6, 6)
    return cell.done()


def under():
    """fern | broadleaf | grass over flowers | bush, bush over ivy, ivy"""
    return sheet([(0, 0, "fern", ()), (256, 0, "broadleaf", ()), (512, 0, "meadow", (False,)), (0, 512, "meadow", (True,)),
                  (512, 512, "bush", ()), (768, 512, "bush", ()), (512, 768, "ivy", ()), (768, 768, "ivy", ())])


# Relief that repeats ---------------------------------------------------------
N = 512
gy, gx = np.meshgrid(np.arange(N) / N, np.arange(N) / N, indexing="ij")


def tile(fx, fy, seed, x=None, y=None):
    """Value noise with fx by fy cells, repeating at the edges."""
    table = np.random.default_rng(seed).random((fy, fx)) * 2 - 1
    u, v = (gx if x is None else x) * fx, (gy if y is None else y) * fy
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    f, g = u - i, v - j
    f, g = f * f * f * (f * (f * 6 - 15) + 10), g * g * g * (g * (g * 6 - 15) + 10)
    t = lambda a, b: table[b % fy, a % fx]
    return (t(i, j) * (1 - f) + t(i + 1, j) * f) * (1 - g) + (t(i, j + 1) * (1 - f) + t(i + 1, j + 1) * f) * g


def cloud(fx, fy, seed, octaves=5, x=None, y=None, fall=0.52):
    out, size = 0, 1.0
    for k in range(octaves):
        out = out + tile(fx << k, fy << k, seed + k, x, y) * size
        size *= fall
    return out


def cells(count, seed, sx=1.0, sy=1.0, x=None, y=None):
    """Distance to the nearest and second nearest of scattered points."""
    p = np.random.default_rng(seed).random((count, 2))
    u, v = (gx if x is None else x) % 1, (gy if y is None else y) % 1
    near, second = np.full((N, N), 9.0), np.full((N, N), 9.0)
    which = np.zeros((N, N))
    for k, (a, b) in enumerate(p):
        dx, dy = np.abs(u - a), np.abs(v - b)
        dx, dy = np.minimum(dx, 1 - dx) * sx, np.minimum(dy, 1 - dy) * sy
        d = np.hypot(dx, dy)
        closer = d < near
        second = np.where(closer, near, np.minimum(second, d))
        which = np.where(closer, k, which)
        near = np.where(closer, d, near)
    return near, second, which


def relief(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2
    n = np.stack([-dx * strength, dy * strength, np.ones_like(h)], -1)
    return (n / np.linalg.norm(n, axis=-1, keepdims=True))[..., :2]


def overlay(h, dark, light, low, high):
    """Dirt where the relief is deep, wear where it stands out."""
    h = (h - h.mean()) / h.std()
    down, up = step(0.1, 1.9, -h) * low, step(0.4, 2.2, h) * high
    c = np.where((down > up)[..., None], dark, light)
    return c, np.maximum(down, up), h


def bark():
    wx = gx + 0.03 * cloud(3, 4, 11) + 0.012 * cloud(9, 9, 12)
    wy = gy + 0.02 * cloud(4, 3, 13)
    near, second, which = cells(64, 14, 1.0, 0.24, wx, wy)
    plate = step(0.0, 0.03, second - near)
    fibre = cloud(26, 3, 15, 4, wx, wy)
    h = plate * 0.6 + 0.13 * fibre + 0.1 * cloud(5, 5, 16) + 0.05 * (np.sin(which * 7.7) * plate)
    c, a, _ = overlay(h, rgb(18, 12, 10), rgb(214, 196, 170), 0.8, 0.3)
    return c, a, relief(h, 0.024), 0.92 - 0.12 * plate


def rock():
    wx, wy = gx + 0.05 * cloud(3, 3, 21), gy + 0.05 * cloud(3, 3, 22)
    near, second, which = cells(26, 23, 1, 1.5, wx, wy)
    crack = step(0.0, 0.018, second - near)
    ridge = 1 - np.abs(cloud(4, 6, 24, 6))
    h = 0.22 * crack + 0.45 * ridge + 0.12 * cloud(20, 24, 25, 3) + 0.12 * np.sin(which * 3.3)
    c, a, _ = overlay(h + 0.15 * cloud(60, 60, 26, 2), rgb(20, 20, 24), rgb(226, 220, 206), 0.62, 0.34)
    return c, a, relief(h, 0.026), 0.86 + 0.08 * tile(12, 12, 27)


def skin():
    wx, wy = gx + 0.012 * cloud(5, 5, 31), gy + 0.012 * cloud(5, 5, 32)
    near, second, which = cells(420, 33, 1, 1, wx, wy)
    bump = step(0.0, 0.016, second - near)
    fold = 1 - np.abs(cloud(3, 5, 34, 4))
    h = 0.4 * bump + 0.35 * fold + 0.06 * cloud(40, 40, 35, 3)
    c, a, _ = overlay(h, rgb(30, 18, 18), rgb(250, 236, 214), 0.5, 0.2)
    return c, a, relief(h, 0.011), 0.62 - 0.14 * bump + 0.08 * tile(6, 6, 36)


def fur():
    wave = 0.035 * cloud(3, 2, 41, 3)
    h = cloud(70, 4, 42, 3, gx + wave, gy) * 0.6 + cloud(26, 3, 43, 3, gx + wave * 1.4, gy) * 0.5
    c, a, _ = overlay(h, rgb(26, 16, 14), rgb(255, 246, 226), 0.6, 0.34)
    return c, a, relief(h, 0.0075), 0.86 + 0.06 * tile(9, 9, 44)


def glaze():
    """Fired glaze: a net of fine cracks, pools of deeper colour, iron spots."""
    near, second, _ = cells(150, 51, 1, 1, gx + 0.02 * cloud(4, 4, 52), gy + 0.02 * cloud(4, 4, 53))
    line = 1 - step(0.0, 0.0035, second - near)
    dots, _, which = cells(260, 54)
    size = 0.002 + 0.005 * (np.sin(which * 12.9) * 0.5 + 0.5) ** 4
    spot = 1 - step(size * 0.6, size, dots)
    pool = step(0.2, 1.3, cloud(3, 3, 55, 4)) * 0.22
    a = np.maximum(np.maximum(line * 0.5, spot * 0.7), pool)
    h = -line * 0.3 + 0.8 * tile(7, 7, 56) + 0.3 * tile(17, 17, 57)
    return np.broadcast_to(rgb(44, 32, 30), (N, N, 3)), a, relief(h, 0.0016), 0.17 + 0.2 * line + 0.08 * tile(5, 5, 58)


def clay():
    """Living clay: pores and fine creases like skin, faint crackle, soft sheen."""
    near, second, _ = cells(700, 111, 1, 1, gx + 0.01 * cloud(6, 6, 112), gy + 0.01 * cloud(6, 6, 113))
    crease = 1 - step(0.0, 0.007, second - near)
    big, far, _ = cells(26, 114, 1, 1, gx + 0.03 * cloud(5, 5, 115), gy + 0.03 * cloud(5, 5, 116))
    crackle = (1 - step(0.0, 0.0028, far - big)) * step(0.0, 0.6, tile(5, 5, 117))
    dots, _, which = cells(300, 118)
    freckle = 1 - step(0.002, 0.0055, dots)
    mottle = np.abs(cloud(5, 5, 119, 4))
    a = np.maximum.reduce([crease * 0.1, crackle * 0.3, freckle * 0.22 * (np.sin(which * 9.1) > 0), step(0.1, 1.0, mottle) * 0.14])
    h = -0.35 * crease - 0.5 * crackle + 0.25 * cloud(90, 90, 120, 2)
    return np.broadcast_to(rgb(26, 26, 46), (N, N, 3)), a, relief(h, 0.0011), 0.46 + 0.1 * crease + 0.07 * tile(6, 6, 121)


def gold():
    """Gold laid by hand: soft dents, tarnish in the low places. Metal."""
    near, _, _ = cells(170, 61)
    h = np.minimum(near, 0.07) * 6 + 0.12 * cloud(9, 9, 62, 3)
    c, a, _ = overlay(h, rgb(92, 48, 20), rgb(255, 240, 196), 0.45, 0.3)
    return c, a, relief(h, 0.018), 0.27 + 0.1 * tile(11, 11, 63), np.ones((N, N))


def cloth():
    """Coarse linen."""
    wx, wy = gx + 0.004 * cloud(6, 6, 71, 3), gy + 0.004 * cloud(6, 6, 72, 3)
    u, v = wx * 72, wy * 72
    over = np.sin(np.pi * u) * np.sin(np.pi * v) > 0
    warp, weft = np.abs(np.sin(np.pi * u)), np.abs(np.sin(np.pi * v))
    h = np.where(over, 0.55 + 0.45 * warp, 0.55 * weft) + 0.35 * cloud(60, 5, 73, 2) + 0.35 * cloud(5, 60, 74, 2)
    c, a, _ = overlay(h + 0.5 * cloud(4, 4, 75, 3), rgb(24, 18, 20), rgb(255, 244, 224), 0.6, 0.24)
    return c, a, relief(h, 0.0035), 0.93 + 0.03 * tile(9, 9, 76)


def weave():
    """Basketwork: flat splints over and under."""
    wx, wy = gx + 0.003 * cloud(5, 5, 81, 3), gy + 0.003 * cloud(5, 5, 82, 3)
    u, v = wx * 10, wy * 20
    i, j = np.floor(u), np.floor(v)
    over = (i + j) % 2 == 0
    s, t = (u % 1) * 2 - 1, (v % 1) * 2 - 1
    flat = np.where(over, (1 - t**8) * (0.55 + 0.45 * np.cos(s * np.pi / 2)), (1 - s**8) * (0.45 - 0.3 * np.abs(t)))
    fibre = np.where(over, cloud(6, 90, 83, 3), cloud(90, 6, 84, 3))
    tone = np.sin(i * 12.99 + j * 78.2) * np.where(over, 1, 0.6)
    h = flat + 0.07 * fibre
    c, a, _ = overlay(h + 0.12 * tone, rgb(34, 20, 12), rgb(255, 232, 178), 0.9, 0.34)
    return c, a, relief(h, 0.012), 0.74 + 0.08 * fibre


def wood():
    """Sawn timber, grain along v."""
    wave = 0.05 * cloud(2, 2, 91, 3) + 0.01 * cloud(10, 4, 92, 2)
    rings = np.abs(((gx + wave) * 9) % 1 - 0.5) * 2
    fibre = cloud(80, 3, 93, 3, gx + wave * 0.5, gy)
    split = 1 - step(0.0, 0.09, np.abs(cloud(16, 2, 94, 3, gx + wave, gy)) + 0.35 * step(-0.2, 0.5, tile(4, 3, 95)))
    h = 0.35 * rings + 0.3 * fibre - 0.9 * split
    c, a, _ = overlay(h, rgb(26, 15, 10), rgb(240, 212, 168), 0.72, 0.3)
    return c, a, relief(h, 0.006), 0.8 + 0.08 * fibre


def brick():
    """Hand-made bricks in lime, chipped and sooty. 4 long by 10 high."""
    wx, wy = gx + 0.004 * cloud(9, 9, 101, 3), gy + 0.004 * cloud(9, 9, 102, 3)
    v = wy * 10
    j = np.floor(v)
    u = wx * 4 + 0.5 * (j % 2)
    i = np.floor(u) % 4
    edge = np.minimum(np.minimum(u % 1, 1 - u % 1) * 2.5, np.minimum(v % 1, 1 - v % 1))
    body = step(0.05, 0.16, edge + 0.035 * cloud(24, 24, 103, 3))
    tone = np.sin(i * 41.3 + j * 17.7) * 0.5 + 0.5 * np.sin(i * 9.1 - j * 5.3)
    grit = cloud(30, 30, 104, 4)
    h = body * (0.8 + 0.12 * tone) + 0.1 * grit
    dirt = np.clip(0.42 * step(0.1, 1.2, -tone) + 0.35 * step(0.3, 1.4, cloud(3, 3, 105, 4)), 0, 0.75) * body
    c = mix(np.broadcast_to(rgb(196, 176, 152), (N, N, 3)) * (0.8 + 0.12 * grit[..., None]), np.broadcast_to(rgb(28, 18, 18), (N, N, 3)), body)
    lit = step(0.5, 1.0, tone) * body * 0.22
    c = mix(c, np.broadcast_to(rgb(255, 214, 170), (N, N, 3)), lit > dirt)
    a = np.maximum(np.maximum(dirt, lit), (1 - body) * 0.72)
    return c, a, relief(h, 0.012), 0.9 + 0.05 * grit


def foam():
    """Falling water: torn white strands over thin green water."""
    sway = 0.012 * cloud(3, 3, 131, 3)
    strand = 0.6 * cloud(22, 2, 132, 3, gx + sway, gy) + 0.4 * cloud(60, 3, 133, 3, gx + sway, gy)
    torn = cloud(9, 7, 134, 4, gx + sway, gy)
    white = step(-0.75, 0.6, strand + 0.55 * torn)
    lace = step(0.55, 1.0, cloud(40, 14, 135, 3, gx + sway, gy) + 0.4 * strand)
    a = np.clip(0.34 + 0.66 * white + 0.35 * lace, 0, 1) * step(-1.7, -0.5, strand + torn)
    c = mix(np.broadcast_to(rgb(116, 164, 164), (N, N, 3)), np.broadcast_to(rgb(248, 252, 250), (N, N, 3)), np.clip(white + lace * 0.5, 0, 1))
    return c, a


SHEETS = {"canopy": canopy, "under": under}
def vista():
    """The view behind the loading screen: a picture taken in the game."""
    from PIL import Image

    art = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "vista.jpg")).convert("RGB")
    c = np.asarray(art.resize((1280, 640), Image.LANCZOS)) / 255
    return c, None


def chart():
    """The island map: blender/chart.py's render, its sea running out into bare paper."""
    from PIL import Image

    art = Image.open(os.path.join(HERE, "map.jpg")).convert("RGB")
    c = np.asarray(art.resize((2000, 1800), Image.LANCZOS)) / 255
    h, w = c.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)).astype(float)
    ragged = sum(np.asarray(Image.fromarray(rng.random((k * 9 // 10 + 1, k + 1)).astype("f4")).resize((w, h), Image.BICUBIC)) / 2**i
                 for i, k in enumerate((14, 34, 90, 260))) / 1.875
    wash = step(6, 78, edge + (ragged - 0.5) * 120)
    line = np.exp(-(((wash - 0.42) / 0.16) ** 2)) * 0.22  # pigment gathers where a wash dries
    paper = rgb(244, 236, 218)
    return mix(paper * np.ones(3), c * (1 - line[..., None]), wash), None


PLAIN = {"foam": foam, "vista": vista, "chart": chart}
TILES = {fn.__name__: fn for fn in (bark, rock, skin, fur, clay, glaze, gold, cloth, weave, wood, brick)}


# Packing ---------------------------------------------------------------------
def plane(kind, p, bits):
    """One channel, a byte a pixel, each stored as the change from its left neighbour."""
    q = np.clip(np.round(np.clip(p, 0, 1) * 255 / (1 << (8 - bits))), 0, (1 << bits) - 1).astype(np.uint8)
    d = q.copy()
    d[:, 1:] -= q[:, :-1]
    d[1:, 0] -= q[:-1, 0]
    return struct.pack("<cBHH", kind.encode(), bits, p.shape[1], p.shape[0]) + d.tobytes()


def build(name, look):
    if name in PLAIN:
        c, a = (q if q is None else q[::2, ::2] for q in PLAIN[name]())
        n, rough = np.zeros((*c.shape[:2], 2)), None
    elif name in SHEETS:
        c, a, n = SHEETS[name]()
        n = np.clip(n, -0.9, 0.9)
        n = (n[0::2, 0::2] + n[1::2, 0::2] + n[0::2, 1::2] + n[1::2, 1::2]) / 4
        rough = np.ones((4, 4))  # bent normals would mirror the sky
    else:
        c, a, n, rough, *metal = TILES[name]()
        rough = np.clip(rough, 0, 1)[::2, ::2]
    planes = [plane("r", c[..., 0], 6), plane("g", c[..., 1], 6), plane("b", c[..., 2], 6)]
    if a is not None:
        planes.append(plane("a", a, 5))
    if name not in PLAIN:
        planes += [plane("x", n[..., 0] / 2 + 0.5, 7), plane("y", n[..., 1] / 2 + 0.5, 7), plane("s", rough, 5)]
    if name in TILES and metal:
        planes.append(plane("m", metal[0][::8, ::8], 5))
    body = base64.b64encode(squeeze(struct.pack("<B", len(planes)) + b"".join(planes))).decode()
    os.makedirs(OUT, exist_ok=True)
    for stale in os.listdir(OUT):
        if re.fullmatch(re.escape(name) + r"(\.\d+)?\.luau", stale):
            os.remove(os.path.join(OUT, stale))
    for i in range(0, len(body), 180000):
        file = name + (f".{i // 180000 + 1}" if i else "") + ".luau"
        with open(os.path.join(OUT, file), "w", newline="\n") as out:
            out.write('-- Painted by blender/textures.py. Do not edit.\nreturn "' + body[i : i + 180000] + '"\n')
    print(f"TEXTURE {name} {len(body) // 1024} KB", flush=True)
    if look and a is not None:
        from PIL import Image

        ground = np.array([0.42, 0.5, 0.4]) if name in SHEETS else np.array([0.45, 0.36, 0.28])
        flat = c * a[..., None] + ground * (1 - a[..., None])
        k = c.shape[0] // n.shape[0]
        big = np.repeat(np.repeat(n, k, 0), k, 1)
        lit = np.clip(0.55 + 0.75 * (-0.5 * big[..., 0] + 0.6 * big[..., 1]), 0.1, 1.6)
        both = np.concatenate([flat, np.clip(flat * lit[..., None] * 1.5, 0, 1)], 1)
        Image.fromarray((both * 255).astype(np.uint8)).save(os.path.join(look, name + ".jpg"), quality=88)


if __name__ == "__main__":
    args = sys.argv[1:]
    folder = None
    if "--look" in args:
        i = args.index("--look")
        folder = args[i + 1]
        del args[i : i + 2]
    for each in args or [*SHEETS, *TILES, *PLAIN]:
        rng = np.random.default_rng(sum(map(ord, each)))
        build(each, folder)
