"""Fumble: ENTWURF - fünf Plätze und Körper für den TOPF (2026-12-17, docs/plan_apparate_und_topf.md).
Kamera und Maße wie im Spiel (Blender X = Welt Z, Y = Welt X, Z = Welt Y); das Bild ist durchsichtig und wird
von topf_sheet.py in echte Spielbilder gesetzt.
Aufruf: blender -b -P tools/blender_topf_variants.py -- <ausgabe-ordner> [becken,turm,schieber,rinne,glasboden]
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Matrix, Vector

ARGV = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGV[0]
ONLY = ARGV[1].split(",") if len(ARGV) > 1 else []
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VIEWS = {"grube": ((0, -4.829, 25.114), 15.0), "uebersicht": ((0, -26.623, 47.331), 20.0)}
MATS, MESHES = {}, {}


def lin(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)


def mat(name, col, metal=0.0, rough=0.5, glow=0.0, alpha=1.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    c = (*lin(col), 1)
    p.inputs["Base Color"].default_value = c
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    p.inputs["Emission"].default_value = c
    p.inputs["Emission Strength"].default_value = glow
    if alpha < 1:
        p.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
        m.shadow_method = "NONE"
        m.show_transparent_back = False
    MATS[name] = m
    return m


def holdout():
    if "Aus" not in MATS:
        m = bpy.data.materials.new("Aus")
        m.use_nodes = True
        t = m.node_tree
        t.nodes.clear()
        o, h = t.nodes.new("ShaderNodeOutputMaterial"), t.nodes.new("ShaderNodeHoldout")
        t.links.new(h.outputs[0], o.inputs[0])
        m.shadow_method = "NONE"
        MATS["Aus"] = m
    return MATS["Aus"]


def steel(): return mat("Stahl", "#8d95a6", 0.75, 0.38)
def dark(): return mat("Dunkel", "#14171f", 0.3, 0.55)
def brass(): return mat("Messing", "#d9a441", 0.8, 0.32, 0.08)
def wall(): return mat("Schacht", "#1b2130", 0.2, 0.7)
def glass(): return mat("Glas", "#9fd8ff", 0.0, 0.05, 0.12, 0.13)
def lamp(h, e=2.5): return mat("Licht" + h + str(e), h, 0, 0.5, e)


def add(name, mesh, loc=(0, 0, 0), rot=(0, 0, 0)):
    o = bpy.data.objects.new(name, mesh)
    o.location, o.rotation_euler = loc, rot
    bpy.context.collection.objects.link(o)
    return o


def mesh_from(name, parts):
    """parts: (bmesh-Funktion, Material) zu EINEM Netz."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    for i, (fn, m) in enumerate(parts):
        before = set(bm.faces)
        fn(bm)
        for f in bm.faces:
            if f not in before:
                f.material_index = i
        me.materials.append(m)
    bm.to_mesh(me)
    bm.free()
    return me


def cyl(r, h, z=0.0, n=40, x=0.0, y=0.0, r2=None, axis=None):
    def go(bm):
        m = Matrix.Translation((x, y, z))
        if axis == "X":
            m = m @ Matrix.Rotation(math.pi / 2, 4, "Y")
        bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h, matrix=m)
    return go


def cube(w, d, h, x=0.0, y=0.0, z=0.0, turn=0.0):
    def go(bm):
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Rotation(turn, 4, "Z") @ Matrix.Translation((x, y, z)) @ Matrix.Diagonal((w, d, h, 1)))
    return go


def box(name, w, d, h, x, y, z, m, bevel=0.0, solid=False):
    o = add(name, mesh_from(name, [(cube(w, d, h), m)]), (x, y, z))
    if bevel:
        b = o.modifiers.new("Fase", "BEVEL")
        b.width, b.segments = bevel, 3
    if solid:
        passive(o, "BOX")
    return o


def text(body, x, y, z, size, m, rot=(0, 0, 0), align="CENTER"):
    cu = bpy.data.curves.new("Schrift", "FONT")
    cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude = body, size, align, "CENTER", 0.01
    cu.font = FONT
    cu.materials.append(m)
    o = bpy.data.objects.new("Schrift", cu)
    o.location, o.rotation_euler = (x, y, z), rot
    bpy.context.collection.objects.link(o)
    return o


# --- Ware, in Spielgröße ------------------------------------------------------------
CHIPS = {"1": ("#8f97ab", "#f4f0ff"), "5": ("#a3402f", "#ffd9c9"), "25": ("#1f8a4f", "#b9ffd6"), "100": ("#1d2030", "#ffd45c")}


def chip(kind):
    body, spot = CHIPS[kind]
    a, b = mat("Chip" + kind, body, 0.0, 0.45, 0.22), mat("Punkt" + kind, spot, 0.0, 0.45, 0.45)
    spots = [(cube(0.2, 0.34, 0.285, 0.81, 0, 0, math.tau * k / 6), b) for k in range(6)]
    return mesh_from("Chip" + kind, [(cyl(0.9, 0.28), a)] + spots + [(cyl(0.56, 0.3), b), (cyl(0.5, 0.31), a)]), (0.9, 0.28)


def energy():
    v, d = mat("Energie", "#9d5cff", 0, 0.3, 1.7), mat("Kappe", "#4a5064", 0.6, 0.4)
    return mesh_from("Energie", [(cyl(0.34, 1.0, axis="X"), v), (cyl(0.39, 0.26, 0, x=0.55, axis="X"), d), (cyl(0.39, 0.26, 0, x=-0.55, axis="X"), d)])


def coin():
    c, r = mat("Muenze", "#ff9a3c", 0.55, 0.35, 0.3), mat("MuenzeTief", "#5a2c0c", 0.5, 0.5)
    teeth = [(cube(0.3, 0.3, 0.3, 1.0, 0, 0, math.tau * k / 10), c) for k in range(10)]
    return mesh_from("Muenze", [(cyl(1.0, 0.3), c)] + teeth + [(cyl(0.74, 0.32), r), (cyl(0.34, 0.36, n=6), c)])


def stick(tint):
    parts = [(cube(4.4, 1.7, 0.22), mat("Riegel", "#262b3a", 0.1, 0.5, 0.05)), (cube(0.4, 1.4, 0.24, 1.9), brass()),
             (cube(3.2, 0.1, 0.235, -0.3, 0.7), lamp(tint, 1.4)), (cube(3.2, 0.1, 0.235, -0.3, -0.7), lamp(tint, 1.4))]
    parts += [(cube(0.36, 0.36, 0.25, -0.6 + 0.42 * a, -0.2 + 0.42 * b), lamp(tint, 1.4)) for a, b in ((0, 0), (1, 0), (1, 1), (2, 0))]
    return mesh_from("Riegel" + tint, parts)


def module():
    parts = [(cube(2.1, 1.3, 0.3), mat("Modul", "#2f3650", 0.2, 0.4, 0.06)), (cube(1.3, 0.8, 0.34, 0.1), lamp("#4fd8e8", 1.0))]
    parts += [(cube(0.12, 0.12, 0.2, -0.9 + 0.3 * k, s * 0.7), brass()) for k in range(7) for s in (-1, 1)]
    return mesh_from("Modul", parts)


def ware():
    if not MESHES:
        for k in CHIPS:
            MESHES[k] = chip(k)[0]
        MESHES.update(energie=energy(), muenze=coin(), riegel=stick("#ffcf40"), riegel2=stick("#ff5db1"), modul=module())
    return MESHES


# --- Physik: die Ware fällt wirklich ------------------------------------------------
def passive(o, shape="MESH"):
    bpy.context.view_layer.objects.active = o
    bpy.ops.rigidbody.object_add(type="PASSIVE")
    o.rigid_body.collision_shape = shape
    o.rigid_body.friction, o.rigid_body.restitution = 0.5, 0.1
    if shape == "MESH":
        o.rigid_body.collision_margin = 0.01


def drop(load, spot, frames=170, seed=4):
    """load: {Ware: Zahl}; spot(i) liefert den Abwurfpunkt. Danach liegt alles fest."""
    rnd = random.Random(seed)
    names = [k for k, n in load.items() for _ in range(n)]
    rnd.shuffle(names)
    big = [n for n in names if n.startswith("riegel")]
    names = [n for n in names if not n.startswith("riegel")]
    for k, b in enumerate(big):
        names.insert(int(len(names) * (0.45 + 0.5 * k / max(1, len(big)))), b)
    objs = []
    for i, n in enumerate(names):
        x, y, z = spot(i, rnd, n)
        o = add("Ware", ware()[n], (x, y, z), (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(0, 6.28)))
        bpy.context.view_layer.objects.active = o
        bpy.ops.rigidbody.object_add(type="ACTIVE")
        rb = o.rigid_body
        rb.collision_shape = "CYLINDER" if n in CHIPS else "CONVEX_HULL"
        rb.friction, rb.restitution, rb.linear_damping, rb.angular_damping = 0.55, 0.05, 0.12, 0.35
        rb.use_margin, rb.collision_margin = True, 0.005
        objs.append(o)
    sc = bpy.context.scene
    sc.rigidbody_world.substeps_per_frame = 12
    sc.rigidbody_world.point_cache.frame_end = frames
    sc.frame_end = frames
    for f in range(1, frames + 1):
        sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    still = [(o, o.evaluated_get(dg).matrix_world.copy()) for o in objs]
    bpy.ops.object.select_all(action="DESELECT")
    for o in [x for x in bpy.data.objects if x.rigid_body]:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.rigidbody.objects_remove()
    for o, m in still:
        o.matrix_world = m
    sc.frame_set(1)
    return objs


def rrect(w, d, r, n=8):
    pts = []
    for cx, cy, a in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
        pts += [(cx + r * math.cos(math.radians(a + 90 * k / n)), cy + r * math.sin(math.radians(a + 90 * k / n))) for k in range(n + 1)]
    return pts


def loft(name, rings, m, cap=False):
    """Schlauch aus gleich langen Punktringen (x, y, z)."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])
    for a, b in zip(vs, vs[1:]):
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if cap:
        bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    return add(name, me)


def at(pts, cx, cy, z):
    return [(cx + x, cy + y, z) for x, y in pts]


def table(hole=None, cx=0.0, cy=0.0):
    """Unsichtbare Tischfläche, die alles unter ihr verdeckt - bis auf das Loch."""
    if hole is None:
        box("Tisch", 200, 200, 0.02, 0, 0, -0.011, holdout())
        return
    n = len(hole)
    far = []
    for x, y in hole:
        a = math.atan2(y, x)
        far.append((150 * math.cos(a), 150 * math.sin(a)))
    loft("Tisch", [at(hole, cx, cy, -0.002), at(far, cx, cy, -0.002)], holdout())


# --- Die fünf Töpfe -----------------------------------------------------------------
def becken():
    cx, cy, w, d, deep = 0.0, -25.2, 24.0, 14.6, 3.4
    rim = rrect(w, d, 3.0)
    table(rim, cx, cy)
    inner = rrect(w - 4.4, d - 4.4, 1.8)
    o = loft("Wanne", [at(rim, cx, cy, 0.0), at(rrect(w - 0.8, d - 0.8, 2.7), cx, cy, -1.0), at(inner, cx, cy, -deep)], wall(), True)
    passive(o)
    loft("Kragen", [at(rim, cx, cy, 0.02), at(rim, cx, cy, 0.42), at(rrect(w + 1.5, d + 1.5, 3.7), cx, cy, 0.42), at(rrect(w + 1.5, d + 1.5, 3.7), cx, cy, 0)], steel())
    loft("Lichtrand", [at(rrect(w - 0.04, d - 0.04, 3.0), cx, cy, -0.12), at(rrect(w - 0.1, d - 0.1, 3.0), cx, cy, -0.34)], lamp("#ffd319", 2.0))
    drop({"1": 34, "5": 44, "25": 34, "100": 12, "energie": 22, "muenze": 7, "riegel": 3, "riegel2": 2, "modul": 4},
         lambda i, r, n: (cx + r.uniform(-7.2, 7.2) * (1 - i / 340), cy + r.uniform(-3.0, 3.0), 0.5 + i * 0.16), 210)
    box("Schild", 12.5, 1.9, 0.3, cx, cy - d / 2 - 1.95, 0.15, dark(), 0.08)
    text("TOPF", cx - 5.6, cy - d / 2 - 1.95, 0.32, 1.25, lamp("#ffd319", 2.2), align="LEFT")
    text("REIHE ×2,4", cx + 5.7, cy - d / 2 - 1.95, 0.32, 1.25, lamp("#e8eef8", 1.6), align="RIGHT")
    return (cx, cy - 1.0, -0.5), (cx - 5.0, cy - 17.0, 19.0), 42


def turm():
    cx, cy, r, h = 23.8, 13.2, 2.8, 8.4
    table()
    n = 48
    ring = [(r * math.cos(math.tau * k / n), r * math.sin(math.tau * k / n)) for k in range(n)]
    out = [(x * 1.28, y * 1.28) for x, y in ring]
    loft("Sockel", [at(out, cx, cy, 0.0), at(out, cx, cy, 0.8), at(ring, cx, cy, 1.0)], steel(), True)
    box("Boden", 9, 9, 1.0, cx, cy, 0.5, MATS.get("Dunkel") or dark(), solid=True).hide_render = True
    guard = loft("Zwinge", [at([(x * 0.97, y * 0.97) for x, y in ring], cx, cy, z) for z in (0.6, 70.0)], dark())
    guard.hide_render = True
    passive(guard)
    drop({"1": 18, "5": 26, "25": 22, "100": 8, "energie": 13, "muenze": 4, "riegel": 1, "modul": 2},
         lambda i, q, n: (cx + q.uniform(-1.0, 1.0), cy + q.uniform(-1.0, 1.0), 2.0 + i * 0.75), 300)
    loft("Glas", [at(ring, cx, cy, 1.0), at(ring, cx, cy, h)], glass())
    for z, m in ((1.15, brass()), (h, brass())):
        loft("Reif", [at([(x * s, y * s) for x, y in ring], cx, cy, z + o) for s, o in ((1.0, -0.14), (1.07, -0.14), (1.07, 0.14), (1.0, 0.14))], m)
    loft("Marke", [at([(x * 1.012, y * 1.012) for x, y in ring], cx, cy, z) for z in (5.9, 6.0)], lamp("#ffd319", 2.0))
    box("Schild", 7.4, 1.5, 0.3, cx, cy - 4.6, 0.15, dark(), 0.08)
    text("×2,4", cx - 3.4, cy - 4.6, 0.32, 1.3, lamp("#ffd319", 2.2), align="LEFT")
    text("+3 unten", cx + 3.4, cy - 4.6, 0.32, 1.1, lamp("#e8eef8", 1.5), align="RIGHT")
    return (cx, cy, 3.4), (cx - 5.0, cy - 13.5, 12.5), 46


def schieber():
    cx, cy, w, d = -25.6, 14.0, 13.0, 7.0
    hole = rrect(w, d, 0.5)
    table(hole, cx, cy)
    loft("Schacht", [at(hole, cx, cy, 0.0), at(hole, cx, cy, -4.0)], wall(), True)
    loft("Kragen", [at(hole, cx, cy, 0.02), at(hole, cx, cy, 0.5), at(rrect(w + 1.1, d + 1.1, 0.9), cx, cy, 0.5), at(rrect(w + 1.1, d + 1.1, 0.9), cx, cy, 0)], steel())
    back, front = cy + d / 2, cy - d / 2
    shelf = box("Platte", w, 4.9, 0.3, cx, front + 1.5 + 2.45, -0.95, mat("Blech", "#5c6478", 0.6, 0.35, 0.05), solid=True)
    push = box("Schieber", w - 0.1, 2.4, 1.0, cx, back - 1.2, -0.28, mat("Schieber", "#3a4256", 0.6, 0.35, 0.06), 0.06, solid=True)
    box("Kante", w, 0.14, 0.16, cx, front + 1.5, -0.8, lamp("#ff4d5e", 2.6))
    box("Schieberkante", w - 0.1, 0.1, 0.12, cx, back - 2.43, 0.16, lamp("#ffd319", 2.2))
    for k, (s, n) in enumerate(((-1, 1), (1, 1))):
        box("Seite", 0.3, d, 9, cx + s * (w / 2 + 0.15), cy, 1.0, dark(), solid=True).hide_render = True
    stop = box("Halt", w, 0.2, 9, cx, front + 1.3, 1.0, dark(), solid=True)
    hold = box("Wand", w, 0.3, 14, cx, back + 0.15, 3.0, dark(), solid=True)
    stop.hide_render = hold.hide_render = True
    drop({"1": 11, "5": 14, "25": 10, "100": 5, "energie": 7, "muenze": 3, "riegel": 1, "modul": 1},
         lambda i, r, n: (cx + r.uniform(-5.2, 5.2), front + 2.3 + r.uniform(0, 1.4), 0.8 + i * 0.1), 200)
    box("Schild", 9.0, 1.5, 0.3, cx + 1.9, front - 1.5, 0.15, dark(), 0.08)
    text("TOPF", cx - 2.2, front - 1.5, 0.32, 1.1, lamp("#ffd319", 2.2), align="LEFT")
    text("×2,4", cx + 6.0, front - 1.5, 0.32, 1.1, lamp("#e8eef8", 1.6), align="RIGHT")
    return (cx, cy - 0.3, -0.2), (cx + 4.0, cy - 12.0, 12.0), 44


def rinne():
    cx, cy, w, d = 0.0, 16.7, 36.0, 3.3
    hole = rrect(w, d, 0.6)
    table(hole, cx, cy)
    steps = 10
    prof = [(-d / 2 * math.cos(math.pi * k / steps), -1.9 * math.sin(math.pi * k / steps)) for k in range(steps + 1)]
    bm = bmesh.new()
    rows = [[bm.verts.new((x, cy + y, z)) for y, z in prof] for x in (cx - w / 2, cx + w / 2)]
    for k in range(steps):
        bm.faces.new((rows[0][k], rows[1][k], rows[1][k + 1], rows[0][k + 1]))
    me = bpy.data.meshes.new("Rinne")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(wall())
    passive(add("Rinne", me))
    for s in (-1, 1):
        box("Ende", 0.4, d, 6, cx + s * (w / 2 + 0.2), cy, 0, dark(), solid=True).hide_render = True
        g = box("Leit", w, 0.3, 12, cx, cy + s * (d / 2 + 0.15), 6.0, dark(), solid=True)
        g.hide_render = True
    loft("Kragen", [at(hole, cx, cy, 0.02), at(hole, cx, cy, 0.4), at(rrect(w + 0.9, d + 0.9, 0.9), cx, cy, 0.4), at(rrect(w + 0.9, d + 0.9, 0.9), cx, cy, 0)], steel())
    drop({"1": 24, "5": 34, "25": 30, "100": 12, "energie": 18, "muenze": 6, "riegel": 2, "riegel2": 2, "modul": 4},
         lambda i, r, n: (cx - w / 2 + 1.5 + (w - 11.5) * r.random() ** 1.25, cy + r.uniform(-0.6, 0.6), 0.8 + i * 0.1), 200)
    box("Tunnel", 4.6, d + 1.1, 1.7, cx - w / 2 + 1.5, cy, 0.85, dark(), 0.2)
    box("Tunnelrand", 0.14, d + 1.16, 1.5, cx - w / 2 + 3.8, cy, 0.85, lamp("#ffd319", 2.0))
    text("+3", cx - w / 2 + 1.5, cy, 1.73, 2.0, lamp("#e8eef8", 1.6))
    box("Schild", 5.2, d + 0.9, 0.5, cx + w / 2 + 3.2, cy, 0.25, dark(), 0.1)
    text("×2,4", cx + w / 2 + 3.2, cy, 0.53, 2.2, lamp("#ffd319", 2.2))
    return (cx - 5.0, cy, 0), (cx - 2.0, cy - 14.5, 14.0), 34


def glasboden():
    w, d = 26.4, 13.2
    hole = rrect(w, d, 0.4)
    table(hole)
    loft("Kammer", [at(hole, 0, 0, 0.0), at(hole, 0, 0, -6.0)], wall(), True)
    box("Boden", w, d, 0.4, 0, 0, -5.4, dark(), solid=True)
    for s in (-1, 1):
        box("W", 0.4, d + 1, 30, s * (w / 2 + 0.2), 0, 8, dark(), solid=True).hide_render = True
        box("W", w + 1, 0.4, 30, 0, s * (d / 2 + 0.2), 8, dark(), solid=True).hide_render = True
    drop({"1": 46, "5": 66, "25": 52, "100": 20, "energie": 32, "muenze": 11, "riegel": 4, "riegel2": 3, "modul": 7},
         lambda i, r, n: (r.uniform(-11.0, 11.0), r.uniform(-4.6, 4.6), -3.6 + i * 0.07), 190)
    return (0, 0, -1), (-5.0, -15.0, 17.0), 40


BUILD = dict(becken=becken, turm=turm, schieber=schieber, rinne=rinne, glasboden=glasboden)


def lights():
    for loc, e, size in (((-18, 14, 34), 7000, 14), ((24, -18, 30), 4200, 12), ((0, -40, 26), 3600, 14)):
        l = bpy.data.lights.new("L", "AREA")
        l.energy, l.size = e, size
        o = bpy.data.objects.new("L", l)
        o.location = loc
        o.rotation_euler = (Vector((0, -2, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        bpy.context.collection.objects.link(o)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.42, 0.6, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.42
    bpy.context.scene.world = w


def run(name):
    global FONT
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    MESHES.clear()
    FONT = bpy.data.fonts.load(FONT_PATH)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 32
    sc.eevee.use_gtao, sc.eevee.gtao_distance, sc.eevee.gtao_factor = True, 2.0, 1.4
    sc.eevee.use_bloom, sc.eevee.bloom_intensity, sc.eevee.bloom_threshold = True, 0.03, 1.2
    bpy.ops.rigidbody.world_add()
    sc.gravity = (0, 0, -30)
    lights()
    target, eye, lens = BUILD[name]()
    if name == "glasboden":   # der Grubenboden liegt versenkt
        for o in bpy.data.objects:
            if o.type in ("MESH", "FONT"):
                o.location.z -= 0.85
    cam = bpy.data.objects.new("K", bpy.data.cameras.new("K"))
    bpy.context.collection.objects.link(cam)
    sc.camera = cam
    cam.data.sensor_fit = "VERTICAL"
    cam.data.clip_end = 400
    sc.render.resolution_x, sc.render.resolution_y = 1500, 844
    for view, (pos, pitch) in VIEWS.items():
        cam.location, cam.rotation_euler = pos, (math.radians(pitch), 0, 0)
        cam.data.angle = math.radians(75)
        sc.render.filepath = os.path.join(OUT, "roh_%s_%s.png" % (name, view))
        bpy.ops.render.render(write_still=True)
    cam.data.lens, cam.data.sensor_height = lens, 24
    cam.location = eye
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(OUT, "roh_%s_nah.png" % name)
    bpy.ops.render.render(write_still=True)


FONT_PATH = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-Bold.ttf")
if __name__ == "__main__":
    for key in BUILD:
        if not ONLY or key in ONLY:
            run(key)
    print("ok")
