"""Paints the island map: the real height field seen from the south at a slant.

  lune run tools/chart chart.json
  blender -b --factory-startup -P blender/chart.py -- chart.json [WIDTH]
  python blender/textures.py chart

Writes blender/map.jpg. A place at x, z and height h lands at
  u = (x + SPAN) / (2 SPAN),  v = (z cos T - h sin T - TOP) / (BOTTOM - TOP)
and src/client/Controllers/Chart.luau uses the same numbers for its markers.
"""
import json
import math
import os
import sys

import bpy
import numpy as np

SPAN, TOP, BOTTOM, TILT = 1000, -985, 815, math.radians(36)
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1 :]
data = json.load(open(args[0]))
WIDE = int(args[1]) if len(args) > 1 else 2000
rng = np.random.default_rng(8)
scene = bpy.context.scene
for thing in list(bpy.data.objects):
    bpy.data.objects.remove(thing)

n, step = data["n"], data["step"]
H = np.array(data["heights"], "f4").reshape(n, n)
K = np.array(data["kinds"]).reshape(n, n)
names = data["names"]
xs = -1020 + np.arange(n) * step
X, Z = np.meshgrid(xs, xs)
lin = lambda *c: (np.array(c, float) / 255) ** 2.2


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cloud(shape, cells, seed):
    """Soft noise from 0 to 1."""
    r = np.random.default_rng(seed)
    out, total = np.zeros(shape), 0
    for o in range(4):
        k = cells * 2**o
        g = r.random((k + 3, k + 3))
        a = np.linspace(0, k, shape[0])[:, None]
        b = np.linspace(0, k, shape[1])[None, :]
        i, j = a.astype(int), b.astype(int)
        fa, fb = a - i, b - j
        fa, fb = fa * fa * (3 - 2 * fa), fb * fb * (3 - 2 * fb)
        v = (g[i, j] * (1 - fa) + g[i + 1, j] * fa) * (1 - fb) + (g[i, j + 1] * (1 - fa) + g[i + 1, j + 1] * fa) * fb
        out += v / 2**o
        total += 1 / 2**o
    return out / total


def material(name, color=None, glow=0.0, rough=0.9, attribute=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = rough
    if attribute:
        a = m.node_tree.nodes.new("ShaderNodeAttribute")
        a.attribute_name = "paint"
        m.node_tree.links.new(a.outputs["Color"], shader.inputs["Base Color"])
        if glow:
            m.node_tree.links.new(a.outputs["Color"], shader.inputs["Emission Color"])
            m.node_tree.links.new(a.outputs["Alpha"], shader.inputs["Emission Strength"])
    else:
        shader.inputs["Base Color"].default_value = (*color, 1)
        if glow:
            shader.inputs["Emission Color"].default_value = (*color, 1)
            shader.inputs["Emission Strength"].default_value = glow
    return m


def add(name, verts, faces, mat, paint=None, flat=False):
    """Game coordinates in, Blender's (x, -z, y) out."""
    v = np.asarray(verts, float)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1).tolist(), [], [list(f) for f in faces])
    if paint is not None:
        p = np.asarray(paint, float)
        if p.shape[1] == 3:
            p = np.concatenate([p, np.zeros((len(p), 1))], 1)
        layer = mesh.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", p.astype("f4").ravel())
    mesh.materials.append(mat)
    mesh.polygons.foreach_set("use_smooth", [not flat] * len(mesh.polygons))
    made = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(made)
    return made


# Ground ----------------------------------------------------------------------
TONES = {
    "Grass": lin(104, 142, 66),
    "LeafyGrass": lin(82, 124, 58),
    "Ground": lin(134, 112, 72),
    "Rock": lin(128, 116, 106),
    "Sandstone": lin(188, 158, 118),
    "Limestone": lin(200, 190, 168),
    "Basalt": lin(74, 62, 62),
    "Slate": lin(104, 86, 82),
    "Sand": lin(224, 202, 154),
    "Salt": lin(236, 230, 218),
    "CrackedLava": lin(255, 84, 8),
}
tone = np.array([TONES[k] for k in names])[K]
blur = tone.copy()
for _ in range(2):
    blur = (blur + np.roll(blur, 1, 0) + np.roll(blur, -1, 0) + np.roll(blur, 1, 1) + np.roll(blur, -1, 1)) / 5
lava = K == names.index("CrackedLava")
blur[lava] = tone[lava]
grain = cloud((n, n), 40, 3)[..., None]
patch = cloud((n, n), 9, 4)[..., None]
ground = blur * (0.72 + 0.4 * grain + 0.25 * patch)
deep = smooth(-1, -46, H)[..., None]
shelf = lin(112, 206, 196) * (1 - deep) + lin(24, 92, 122) * deep
sea = smooth(0.6, -1.2, H)[..., None]
foam = (smooth(-5, -2.4, H) * smooth(0.6, -1.2, H))[..., None] * 0.75
paint = ground * (1 - sea) + shelf * sea
paint = paint * (1 - foam) + lin(244, 250, 244) * foam
rim = smooth(1015, 930, np.maximum(abs(X), abs(Z)))[..., None]
paint = paint * rim + lin(24, 92, 122) * (1 - rim)
crater = np.hypot(X - 420, Z + 620)
pool = smooth(74, 58, crater)
hot = np.maximum(lava * 1.0, pool)
paint = paint * (1 - pool[..., None]) + lin(255, 96, 12) * pool[..., None]
glow = hot * (0.7 + 1.5 * grain[..., 0])
G = np.maximum(H, np.where(H < 0, H * 0.04, H))  # the sea lies nearly flat over its painted bed
ids = np.arange(n * n).reshape(n, n)
quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
far = 4000
add("Sea", [[-far, -2.4, -far], [-far, -2.4, far], [far, -2.4, far], [far, -2.4, -far]], [[0, 1, 2, 3]],
    material("Sea", lin(24, 92, 122)))
add("Ground", np.stack([X, G, Z], -1).reshape(-1, 3), quads, material("Ground", glow=1, attribute=True),
    np.concatenate([paint, glow[..., None]], -1).reshape(-1, 4))

# Trees -----------------------------------------------------------------------
region = np.array(data["regions"]).reshape(51, 51)


def at(field, x, z):
    return field[int(round((z + 1020) / step)), int(round((x + 1020) / step))]


houses = data["houses"]
towns = np.array([[h[1], h[2]] for h in houses])
LEAVES = {
    "paperwood": [lin(62, 110, 44), lin(82, 132, 52), lin(48, 92, 50), lin(74, 122, 60), lin(166, 80, 44), lin(196, 132, 52)],
    "stacks": [lin(86, 128, 62), lin(106, 140, 66), lin(150, 140, 62)],
    "slagmarch": [lin(110, 84, 56), lin(130, 70, 44)],
    "saltmirror": [lin(86, 142, 92), lin(118, 160, 92), lin(222, 150, 150)],
}
AMOUNT = {"paperwood": 0.62, "stacks": 0.3, "slagmarch": 0.035, "saltmirror": 0.26, "greatkiln": 0}
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
ball = bpy.context.object
unit = np.array([v.co for v in ball.data.vertices])
tris = np.array([p.vertices for p in ball.data.polygons])
bpy.data.objects.remove(ball)
tv, tf, tc = [], [], []


def crown(x, y, z, size, color):
    """Three to five leafy lumps."""
    for _ in range(rng.integers(3, 6)):
        r = size * rng.uniform(0.45, 0.72)
        c = np.array([x, y, z]) + np.array([rng.uniform(-1, 1), rng.uniform(0.5, 1.5), rng.uniform(-1, 1)]) * size * 0.55
        lump = unit * (1 + rng.normal(0, 0.1, (len(unit), 1))) * r * np.array([1, 0.82, 1])
        tf.append(tris + sum_verts[0])
        tv.append(c + lump)
        shade = rng.uniform(0.78, 1.25)
        tc.append(color * shade * (0.75 + 0.4 * (unit[:, 1:2] + 1) / 2))
        sum_verts[0] += len(unit)


sum_verts = [0]
woods = cloud((n, n), 14, 12)
for gx in np.arange(-985, 985, 15.0):
    for gz in np.arange(-985, 985, 15.0):
        x, z = gx + rng.uniform(-7, 7), gz + rng.uniform(-7, 7)
        h, kind = at(H, x, z), names[at(K, x, z)]
        if h < 5 or kind in ("CrackedLava", "Sand", "Salt", "Rock") or np.hypot(x - 420, z + 620) < 330:
            continue
        where = region[int(round((z + 1000) / 40)), int(round((x + 1000) / 40))]
        if rng.random() > AMOUNT[where] * (0.35 + 1.5 * at(woods, x, z)):
            continue
        if np.hypot(towns[:, 0] - x, towns[:, 1] - z).min() < 22:
            continue
        i, j = int(round((z + 1020) / step)), int(round((x + 1020) / step))
        if abs(H[min(i + 2, n - 1), j] - h) + abs(H[i, min(j + 2, n - 1)] - h) > 11:
            continue
        shades = LEAVES[where]
        grove = where == "paperwood" and np.hypot(x - data["grove"]["x"], z - data["grove"]["z"]) < data["grove"]["r"]
        color = lin(118, 92, 188) if grove and rng.random() < 0.6 else shades[rng.integers(len(shades))]
        crown(x, h, z, rng.uniform(8, 14), color)

# Islands in the air ----------------------------------------------------------
stone, falls = [], []
for cells in data["isles"]:
    known = {(round(c[0]), round(c[1])): c for c in cells}
    v, f, c, ring = [], [], [], {}
    for key, (x, z, top, bottom) in known.items():
        ring[key] = len(v)
        v += [[x, top, z], [x, min(bottom, top - 2), z]]
        c += [lin(108, 146, 70) * rng.uniform(0.8, 1.15), lin(150, 128, 108) * rng.uniform(0.6, 1.0)]
    for (x, z), a in ring.items():
        b, d, e = ring.get((x + 4, z)), ring.get((x, z + 4)), ring.get((x + 4, z + 4))
        if b is not None and d is not None and e is not None:
            f += [[a, d, e, b], [a + 1, b + 1, e + 1, d + 1]]
        if d is None and b is not None and (x + 4, z + 4) not in ring:  # the side that faces us
            f.append([a, a + 1, b + 1, b])
    stone.append((v, f, c))
    mid = np.mean([[q[0], q[2], q[1]] for q in cells], 0)
    wide = (max(q[0] for q in cells) - min(q[0] for q in cells)) / 2
    for _ in range(int(wide / 5)):
        q = cells[rng.integers(len(cells))]
        crown(q[0], q[2], q[1], rng.uniform(7, 11), LEAVES["stacks"][rng.integers(3)])
    lip = max(cells, key=lambda q: q[1] + abs(q[0] - mid[0]) * -0.4)
    falls.append((lip[0], lip[2], lip[1] + 1, max(at(H, lip[0], min(lip[1], 1015)), 0)))
rockmat = material("Isle", attribute=True)
for v, f, c in stone:
    add("Isle", v, f, rockmat, c, flat=True)
water = material("Falls", lin(232, 246, 250), glow=0.35)
for x, high, z, low in falls:
    low = max(low, high - 70)
    add("Fall", [[x - 3.5, high, z], [x + 3.5, high, z], [x + 0.4, low, z + 5], [x - 0.4, low, z + 5]], [[0, 1, 2, 3]], water)
add("Trees", np.concatenate(tv), np.concatenate(tf), material("Leaves", attribute=True), np.concatenate(tc), flat=True)

# Homes and roads -------------------------------------------------------------
clay, straw, teal = material("Brick", lin(186, 84, 56)), material("Straw", lin(222, 182, 100)), material("Hull", lin(60, 138, 146))
wood, ember = material("Wood", lin(120, 82, 54)), material("Ember", lin(255, 170, 70), glow=9)
crystal = material("Glass", lin(150, 220, 236), glow=0.5, rough=0.2)


def spin(x, y, z, profile, mat, sides=14):
    v, f = [], []
    for r, h in profile:
        for i in range(sides):
            a = i / sides * math.tau
            v.append([x + math.cos(a) * r, y + h, z + math.sin(a) * r])
    for k in range(len(profile) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            f.append([k * sides + i, (k + 1) * sides + i, (k + 1) * sides + j, k * sides + j])
    add("Home", v, f, mat)


GROW = 1.25  # a little larger than life, so that towns read as towns
for prop, x, z, h, scale in houses:
    s = scale * GROW
    if h < -5:
        continue
    if prop == "kilnhouse":
        spin(x, h, z, [(13 * s, 0), (13 * s, 5 * s), (10 * s, 13 * s), (4 * s, 18 * s), (3.4 * s, 25 * s), (0, 25 * s)], clay)
    elif prop == "watchkiln":
        spin(x, h, z, [(7 * s, 0), (4.6 * s, 34 * s), (6.5 * s, 36 * s), (0, 40 * s)], clay)
        spin(x, h, z, [(3 * s, 40 * s), (0, 47 * s)], ember)
    elif prop == "baskethouse":
        spin(x, h, z, [(9 * s, 0), (10 * s, 8 * s), (14 * s, 8 * s), (0, 20 * s)], straw)
    elif prop == "hullhouse":
        spin(x, h, z, [(11 * s, 0), (12 * s, 7 * s), (9 * s, 14 * s), (0, 18 * s)], teal)
    elif prop == "stall":
        spin(x, h, z, [(5 * s, 0), (6 * s, 7 * s), (0, 10 * s)], clay, 6)
    elif prop == "firepit":
        spin(x, h, z, [(3.4 * s, 0.5), (0, 6 * s)], ember, 8)
    elif prop == "glassshard":
        spin(x, h, z, [(3.4 * s, 0), (0, 22 * s)], crystal, 5)
    elif prop == "kilnarch":
        for side in (-7, 7):
            spin(x + side * s, h, z, [(3 * s, 0), (2.6 * s, 20 * s), (0, 24 * s)], clay, 8)
    elif prop == "bell":
        spin(x, h, z, [(8 * s, 6), (6 * s, 18 * s), (0, 24 * s)], material("Bell", lin(212, 160, 60), rough=0.35))
    elif prop == "elderpaper":
        spin(x, h, z, [(7, 0), (4, 40), (0, 60)], wood)
        spin(x, h + 38, z, [(0, 0), (24, 6), (28, 16), (20, 28), (0, 34)], material("Elder", lin(186, 74, 40)))
    elif prop == "windkite":
        spin(x, h, z, [(1.2, 0), (1.2, 26 * s), (7 * s, 28 * s), (0, 40 * s)], clay, 4)
for x, z in data["decks"]:
    spin(x, 0, z, [(15, 0), (15, 5), (0, 5)], wood, 8)
    spin(x, 5, z, [(8, 0), (9, 6), (0, 14)], teal)


def road(a, b, mat, wide=5.0, sag=0.0):
    a, b = np.array(a, float), np.array(b, float)
    side = np.cross(b - a, [0, 1, 0])
    side = side / np.linalg.norm(side) * wide / 2
    v, f = [], []
    for i in range(13):
        t = i / 12
        p = a + (b - a) * t - np.array([0, sag * 4 * t * (1 - t), 0])
        v += [p - side, p + side]
        if i:
            f.append([2 * i - 2, 2 * i - 1, 2 * i + 1, 2 * i])
    add("Bridge", v, f, mat)


for each in data["bridges"]:
    (ax, az), (bx, bz) = each["from"], each["to"]
    road((ax, at(H, ax, az) + 4, az), (bx, at(H, bx, bz) + 4, bz), wood, 9, each["sag"])
for (ax, az), (bx, bz) in zip(data["decks"], data["decks"][1:]):
    road((ax, 6, az), (bx, 6, bz), wood)

# The great plume: soft lumps leaning with the wind
ash = bpy.data.materials.new("Ash")
ash.use_nodes = True
tree = ash.node_tree
soft = tree.nodes["Principled BSDF"]
soft.inputs["Base Color"].default_value = (0.36, 0.27, 0.26, 1)
clear, blend, edge = (tree.nodes.new(k) for k in ("ShaderNodeBsdfTransparent", "ShaderNodeMixShader", "ShaderNodeLayerWeight"))
edge.inputs["Blend"].default_value = 0.35
ramp = tree.nodes.new("ShaderNodeMapRange")
ramp.inputs["From Max"].default_value = 0.8
ramp.inputs["To Min"].default_value, ramp.inputs["To Max"].default_value = 0.5, 1.0
tree.links.new(edge.outputs["Facing"], ramp.inputs["Value"])
tree.links.new(ramp.outputs["Result"], blend.inputs["Fac"])
tree.links.new(soft.outputs["BSDF"], blend.inputs[1])
tree.links.new(clear.outputs["BSDF"], blend.inputs[2])
tree.links.new(blend.outputs["Shader"], tree.nodes["Material Output"].inputs["Surface"])
for i in range(26):
    t = i / 25
    c = np.array([420 + t * 150 + rng.normal(0, 16), 352 + t * 250, -620 + t * 10 + rng.normal(0, 16)])
    r = 26 + 40 * t + rng.uniform(-6, 10)
    lump = unit * (1 + rng.normal(0, 0.05, (len(unit), 1))) * r
    add("Ash", c + lump, tris, ash)

# Light, camera, picture ------------------------------------------------------
sun = bpy.data.lights.new("Sun", "SUN")
sun.energy, sun.angle, sun.color = 4.2, math.radians(3), (1, 0.93, 0.8)
lamp = bpy.data.objects.new("Sun", sun)
lamp.rotation_euler = (math.radians(48), 0, math.radians(-128))
scene.collection.objects.link(lamp)
world = bpy.data.worlds.new("Sky")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.74, 0.86, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
scene.world = world
lens = bpy.data.cameras.new("Map")
lens.type, lens.ortho_scale, lens.clip_end = "ORTHO", 2 * SPAN, 6000
eye = bpy.data.objects.new("Map", lens)
eye.rotation_euler = (TILT, 0, 0)
middle = -(TOP + BOTTOM) / 2  # up the picture, from the origin
up = np.array([0, math.cos(TILT), math.sin(TILT)])
back = np.array([0, -math.sin(TILT), math.cos(TILT)])
eye.location = up * middle + back * 2500
scene.collection.objects.link(eye)
scene.camera = eye
scene.render.engine = "CYCLES"
prefs = bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for device in prefs.devices:
        device.use = True
    scene.cycles.device = "GPU"
except Exception as problem:
    print("no GPU", problem)
scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Punchy"
scene.view_settings.exposure = 0.62
scene.render.resolution_x, scene.render.resolution_y = WIDE, int(WIDE * (BOTTOM - TOP) / (2 * SPAN))
scene.render.filepath = os.path.join(HERE, "map.jpg")
scene.render.image_settings.file_format, scene.render.image_settings.quality = "JPEG", 93
bpy.ops.render.render(write_still=True)
print("MAP", len(tv), "lumps")
