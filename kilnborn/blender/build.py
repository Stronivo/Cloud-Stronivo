"""Builds the meshes and writes them where the game finds them.

  blender -b --factory-startup -P blender/build.py -- [names...] [--look FILE.jpg] [--view TURN:TILT]

Without names everything is built. --look also renders them all in one picture.
Output: src/meshes/<model>.luau, packed strings (format: see
src/server/Systems/Meshes.luau).
"""
import base64
import copy
import math
import os
import re
import struct
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
import numpy as np
import zstandard

from kit import Mesh, to_blender
import plants

MODELS = dict(plants.PROPS)
try:
    import creatures

    MODELS.update(creatures.CREATURES)
except ModuleNotFoundError as missing:
    if missing.name != "creatures":
        raise

import arms
import buildings
import figure
import lite

MODELS.update(buildings.BUILDINGS)

MODELS["figure"] = (figure.figure, {})
MODELS["arms"] = (arms.arms, {})
LOOKS = {"figure-" + m: (figure.assembled, {"mask": m, "crest": c}) for m, c in (("round", "none"), ("tall", "reeds"), ("split", "handles"), ("brow", "fin"))}
LOOKS |= {"head-" + m: (figure.assembled, {"mask": m, "crest": c, "only": "Head"}) for m, c in (("round", "none"), ("tall", "reeds"), ("split", "spout"), ("brow", "fin"))}

LOOKS |= {"arm-" + n: (arms.arms, {"only": n}) for n in arms.ARMS}

args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []


def option(flag, default):
    if flag not in args:
        return default
    i = args.index(flag)
    value = args[i + 1]
    del args[i : i + 2]
    return value


only_lite = "--lite" in args  # leaves the full models as they are
args = [a for a in args if a != "--lite"]
look = option("--look", None)
turn, tilt = (math.radians(float(a)) for a in option("--view", "-38:18").split(":"))
names = args or list(MODELS)


def text(s):
    b = s.encode()
    return struct.pack("<B", len(b)) + b


def place(m, grain):
    """Gives every corner a spot in the texture. Shapes without one get it
    projected along the main axis their face looks to, `grain` studs a repeat."""
    v, f, n, c, t = m.v, m.f, m.n, m.c, m.t.copy()
    bare = np.isnan(t[:, 0])
    todo = bare[f].any(1)
    if not todo.any():
        return v, f, n, c, t
    axis = np.abs(n[f].mean(1)).argmax(1)
    key = np.where(todo[:, None], f * 4 + axis[:, None] + 1, f * 4)
    keys, f = np.unique(key, return_inverse=True)
    old, side = keys // 4, keys % 4
    f = f.reshape(-1, 3)
    p, t = v[old] / grain, t[old]
    for s, (a, b) in enumerate(((2, 1), (0, 2), (0, 1)), 1):
        q = side == s
        t[q] = np.stack([p[q, a], -p[q, b]], 1)
    return v[old], f, n[old], c[old], t


# creatures: coat by piece, the rest of a body as the first entry says
COATS = {
    "vellwing": ("fur", 1.6, {"Saddle": ("skin", 1.2)}),
    "kilnram": ("fur", 2.4, {"Shell": ("rock", 5), "Chimney": ("rock", 3), "HornL": ("bark", 2), "HornR": ("bark", 2)}),
    "brinewick": ("skin", 3.5, {}),
    "snailhouse": ("skin", 5, {"Shell": ("bark", 5), "Door": ("bark", 4)}),
    "clinkercrab": ("rock", 3, {}),
    "slagmatron": ("rock", 9, {}),
    "flintgoose": ("fur", 1.8, {}),
    "burrhog": ("fur", 1.6, {}),
    "stringless": ("fur", 5, {}),
    "ribboneel": ("skin", 2.5, {}),
    "unfired": ("rock", 3, {}),
    "warden": ("rock", 12, {"Door": ("", 1)}),
}
COATS["goldwing"] = COATS["vellwing"]


def pack(pieces):
    out = [struct.pack("<B", len(pieces))]
    for name, piece in pieces.items():
        m = piece.mesh
        if piece.skin:
            m = Mesh(*place(m, piece.grain))
        assert len(m.f) <= 20000 and len(m.v) < 65536, (name, len(m.f), len(m.v))
        assert np.isfinite(m.v).all() and np.isfinite(m.n).all(), name
        area = np.linalg.norm(np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]]), axis=1)
        f = m.f[area > 1e-7]
        lo, hi = m.v[np.unique(f)].min(0), m.v[np.unique(f)].max(0)
        span = np.maximum(hi - lo, 0.02)
        flags = piece.solid | piece.glow << 1 | (piece.light is not None) << 2 | bool(piece.skin) << 3
        out += [text(name), text(piece.material), text(piece.rides), text(piece.skin), struct.pack("<BBB", flags, round(piece.shine * 100), round(piece.clear * 100))]
        if piece.light:
            at, color, reach = piece.light
            out.append(struct.pack("<3f3Bf", *at, *color, reach))
        # colours go through a small palette: 5 bits a channel is plenty here
        q = np.round(np.clip(m.c, 0, 1) * 31).astype(int)
        palette, tone = np.unique(q, axis=0, return_inverse=True)
        n = m.n / np.maximum(np.linalg.norm(m.n, axis=1, keepdims=True), 1e-9)
        nq, bend = np.unique(np.round(n * 31).astype(np.int8), axis=0, return_inverse=True)
        out.append(struct.pack("<6f4H", *lo, *(lo + span), len(m.v), len(f), len(palette), len(nq)))
        out.append(np.clip(np.round((m.v - lo) / span * 65535), 0, 65535).astype("<u2").T.tobytes())
        out.append(np.round(palette / 31 * 255).astype("u1").tobytes())
        out.append(nq.tobytes())
        out.append(tone.reshape(-1).astype("<u2").tobytes())
        out.append(bend.reshape(-1).astype("<u2").tobytes())
        out.append(f.astype("<u2").T.tobytes())
        if piece.skin:
            low, size = m.t.min(0), np.maximum(np.ptp(m.t, axis=0), 1e-3)
            out.append(struct.pack("<4f", *low, *size))
            out.append(np.round((m.t - low) / size * 65535).astype("<u2").T.tobytes())
    return b"".join(out)


def surface(glow, shine):
    key = f"look{glow}{shine > 0}"
    mat = bpy.data.materials.get(key)
    if not mat:
        mat = bpy.data.materials.new(key)
        mat.use_nodes = True
        nodes, bsdf = mat.node_tree.nodes, mat.node_tree.nodes["Principled BSDF"]
        tone = nodes.new("ShaderNodeVertexColor")
        tone.layer_name = "tone"
        mat.node_tree.links.new(tone.outputs[0], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.3 if shine else 0.8
        if glow:
            mat.node_tree.links.new(tone.outputs[0], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.2
    return mat


def picture(built, path, columns=4):
    columns = min(columns, len(built))
    """All built models side by side, each scaled to the same height, seen from the front three-quarter."""
    s = bpy.context.scene
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    for i, pieces in enumerate(built.values()):
        every = np.concatenate([p.mesh.v for p in pieces.values()])
        lo, hi = every.min(0), every.max(0)
        mid, size = (lo + hi) / 2, np.linalg.norm(hi - lo)
        hub = bpy.data.objects.new("hub", None)
        s.collection.objects.link(hub)
        k = 9.4 / size
        # Roblox forward (-Z) is +Y here; turn it to look at the camera
        frame = bpy.data.objects.new("frame", None)
        s.collection.objects.link(frame)
        frame.location, frame.rotation_euler = ((i % columns) * 10, 0, -(i // columns) * 10), (tilt, 0, 0)
        hub.parent = frame
        hub.rotation_euler = (0, 0, math.pi + turn)
        hub.scale = (k, k, k)
        c, d = math.cos(math.pi + turn), math.sin(math.pi + turn)
        x, y = mid[0] * k, -mid[2] * k
        hub.location = (y * d - x * c, -(x * d + y * c), -mid[1] * k)
        for part, piece in pieces.items():
            me = to_blender(piece.mesh, part)
            ob = bpy.data.objects.new(part, me)
            ob.parent = hub
            s.collection.objects.link(ob)
            layer = me.color_attributes.new("tone", "FLOAT_COLOR", "POINT")
            rgba = np.concatenate([np.clip(piece.mesh.c, 0, 1) ** 2.2, np.ones((len(piece.mesh.v), 1))], 1)
            layer.data.foreach_set("color", rgba.astype("f4").ravel())
            me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
            me.normals_split_custom_set_from_vertices([(a, -c, b) for a, b, c in piece.mesh.n])
            me.materials.append(surface(piece.glow, piece.shine))
    rows = math.ceil(len(built) / columns)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler, sun.data.use_shadow = 3.0, (0.7, 0.25, 0.3), False
    s.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 10 * max(columns, rows)
    cam.location = ((columns - 1) * 5, -100, -(rows - 1) * 5)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    s.collection.objects.link(cam)
    s.camera = cam
    s.world = s.world or bpy.data.worlds.new("w")
    s.world.use_nodes = True
    s.world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.52, 0.6, 1)
    s.render.engine = "BLENDER_EEVEE_NEXT"
    s.eevee.taa_render_samples = 4
    s.render.resolution_x, s.render.resolution_y = (440 if len(built) > 1 else 900) * columns, (440 if len(built) > 1 else 900) * rows
    s.view_settings.view_transform = "Standard"
    s.render.image_settings.file_format = "JPEG"
    s.render.filepath = os.path.abspath(path)
    bpy.ops.render.render(write_still=True)


def write(folder, name, pieces):
    out = os.path.join(HERE, "..", "src", folder)
    os.makedirs(out, exist_ok=True)
    body = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(pack(pieces))).decode()
    for stale in os.listdir(out):
        if re.fullmatch(re.escape(name) + r"(\.\d+)?\.luau", stale):
            os.remove(os.path.join(out, stale))
    # a script holds at most 200,000 characters, so long models continue in name.2, name.3 ...
    for i in range(0, len(body), 180000):
        file_name = name + (f".{i // 180000 + 1}" if i else "") + ".luau"
        with open(os.path.join(out, file_name), "w", newline="\n") as file:
            file.write("-- Built by blender/build.py. Do not edit.\nreturn " + '"' + body[i : i + 180000] + '"\n')
    return len(body) // 1024


built = {}
for name in names:
    began = time.time()
    fn, extra = MODELS.get(name) or LOOKS[name]
    pieces = fn(**extra)
    if name in LOOKS:  # only for pictures
        built[name] = pieces
        continue
    if name in COATS:
        coat, grain, special = COATS[name]
        for key, piece in pieces.items():
            if not piece.glow and not piece.skin:
                piece.skin, piece.grain = special.get(key, (coat, grain))
    size = 0 if only_lite else write("meshes", name, pieces)
    light = {k: copy.copy(p) for k, p in pieces.items()}
    for k, p in light.items():
        p.mesh = lite.lighten(name, k, p)
    small = write("lite", name, light)
    tris = {k: len(p.mesh.f) for k, p in pieces.items()}
    built[name] = pieces
    if only_lite:
        built[name + " lite"] = light
    few = sum(len(p.mesh.f) for p in light.values())
    print(f"MODEL {name} {sum(tris.values())} tris, lite {few}, {size} + {small} KB {time.time() - began:.1f}s", flush=True)
if look:
    picture(built, look)
