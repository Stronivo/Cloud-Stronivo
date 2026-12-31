"""Light versions of the models, for phones and for anything far away.

Solid shapes lose edges until only the outline is left; leaves, reeds and tufts
are thinned out and the ones that stay grow a little, so a crown keeps its size.
Colours and normals come from the nearest corner of the full model. The box
around every piece stays exactly the same: the game swaps one for the other."""
import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

from kit import Mesh, unit

THIN = {"canopy", "under"}  # cut-out leaves: whole cards only
KEEP = 110  # pieces this small are left alone
WHOLE = {"Deck"}  # planks come apart when they lose edges


def weld(m):
    """One corner per place, however many normals meet there."""
    size = max(np.ptp(m.v, axis=0).max(), 1e-3)
    _, first, back = np.unique(np.round(m.v / size * 20000).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    return m.v[first], back.reshape(-1)[m.f]


def islands(m):
    """Which connected part every triangle belongs to."""
    v, f = weld(m)
    boss = np.arange(len(v))
    while True:
        low = boss[f].min(1)
        new = boss.copy()
        for k in range(3):
            np.minimum.at(new, f[:, k], low)
        new = new[new]
        if (new == boss).all():
            break
        boss = new
    return np.unique(boss[f[:, 0]], return_inverse=True)[1].reshape(-1)


def thin(m, share):
    """Keeps every n-th leaf and lets it grow."""
    part = islands(m)
    count = part.max() + 1
    want = max(1, round(count * share))
    if count < 4 or want >= count:
        return m
    order = np.random.default_rng(3).permutation(count)
    keep = np.zeros(count, bool)
    keep[order[:want]] = True
    grow = min(1.75, (count / want) ** 0.42)
    v = m.v.copy()
    for i in np.flatnonzero(keep):
        mine = np.unique(m.f[part == i])
        mid = m.v[mine].mean(0)
        v[mine] = mid + (m.v[mine] - mid) * grow
    f = m.f[keep[part]]
    used, back = np.unique(f, return_inverse=True)
    return Mesh(v[used], back.reshape(-1, 3), m.n[used], m.c[used], m.t[used])


def fewer(m, target):
    """Collapses edges, small loose parts first."""
    part = islands(m)
    v, f = weld(m)
    if part.max() > 0:
        # crumbs smaller than a twentieth of the whole are not seen from afar
        whole = np.linalg.norm(np.ptp(m.v, axis=0))
        area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1)
        weight = np.bincount(part, area)
        span = np.array([np.linalg.norm(np.ptp(v[np.unique(f[part == i])], axis=0)) for i in range(part.max() + 1)])
        crumbs = (span < whole * 0.05) & (weight < weight.sum() * 0.01)
        if not crumbs.all():
            f = f[~crumbs[part]]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    me = bpy.data.meshes.new("lite")
    me.from_pydata(v.tolist(), [], f.tolist())
    me.update()
    if len(f) > target:
        ob = bpy.data.objects.new("lite", me)
        bpy.context.scene.collection.objects.link(ob)
        mod = ob.modifiers.new("d", "DECIMATE")
        mod.ratio = target / len(f)
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        bm = bmesh.new()
        bm.from_mesh(ev.to_mesh())
        bmesh.ops.triangulate(bm, faces=bm.faces)
        v = np.array([q.co[:] for q in bm.verts])
        f = np.array([[q.index for q in t.verts] for t in bm.faces])
        bm.free()
        bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    if len(f) == 0:
        return m
    # every corner takes after the nearest old one that faces the same way
    tree = KDTree(len(m.v))
    for i, p in enumerate(m.v):
        tree.insert(Vector(p), i)
    tree.balance()
    face = unit(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]))
    pick = np.zeros((len(f), 3), int)
    near = {}
    for i in range(len(f)):
        for k in range(3):
            j = f[i, k]
            if j not in near:
                near[j] = np.array([q[1] for q in tree.find_n(Vector(v[j]), 7)])
            old = near[j]
            pick[i, k] = old[np.argmax(m.n[old] @ face[i] - 0.08 * np.arange(len(old)))]
    pair, back = np.unique(np.stack([f.reshape(-1), pick.reshape(-1)], 1), axis=0, return_inverse=True)
    return Mesh(v[pair[:, 0]], back.reshape(-1, 3), m.n[pair[:, 1]], m.c[pair[:, 1]])


def fit(m, like):
    """Back into the box of the full piece."""
    used = np.unique(like.f)
    lo, hi = like.v[used].min(0), like.v[used].max(0)
    mine = np.unique(m.f)
    a, b = m.v[mine].min(0), m.v[mine].max(0)
    scale = np.where(b - a > 1e-6, (hi - lo) / np.maximum(b - a, 1e-6), 1)
    m.v = lo + (m.v - a) * scale
    return m


def share_of(model, piece):
    base = model.split("_")[0]
    kind = piece.split(".")[1] if model == "figure" else piece
    if model == "figure":
        return {"glaze": 0.17, "slip": 0.09, "hair": 0.05, "bead": 0.07, "hide": 0.09, "cloth": 0.14, "seam": 0.12, "eye": 0.12}.get(kind, 0.15)
    if base == "arms":
        return 0.2
    if base in ("reedclump",):
        return 0.4
    if kind == "Thatch":
        return 0.24
    if kind == "Pots":
        return 0.26
    if kind in ("Rope", "Trim", "Wicker"):
        return 0.12
    if base in ("raft", "openraft", "kilnhouse", "kilnarch", "baskethouse", "hullhouse", "watchkiln", "stall", "bell", "workbench", "firepit", "windkite"):
        return 0.2
    if base in ("fallrock", "slagrock", "saltfan"):
        return 0.2
    if base in ("mossoak", "papertree", "papertree2", "greatmoss", "elderpaper", "lampcap"):
        return 0.3
    return 0.32


def lighten(model, name, piece):
    m = piece.mesh
    base = model.split("_")[0]
    if name in WHOLE or len(m.f) <= KEEP and base not in ("fern", "meadow"):
        return m
    share = share_of(model, name)
    if piece.skin in THIN:
        out = thin(m, 0.5 if base in ("fern", "broadleaf", "lanternbush") else 0.36)
    elif base == "reedclump":
        out = thin(m, share)
    else:
        out = fewer(m, max(24, round(len(m.f) * share)))
    if len(out.f) >= len(m.f):
        return m
    return fit(out, m)
