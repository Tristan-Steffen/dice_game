"""Fumble: die ZEHN EXPANSIONS als Spielmodelle (2026-12-17, docs/plan_apparate_und_topf_bau.md).
Geometrie aus den gebilligten Entwürfen (tools/blender_override_bodies.py), dazu Hot-Swap, Runtime, Rekursion, Entlader.

Aufruf (kopflos):
  blender -b -P tools/blender_expansion_export.py -- assets/models/expansions            # Export
  blender -b -P tools/blender_expansion_export.py -- <bild-ordner> vorschau              # Entwurfs-Bilder

expansion_<id>.glb: EIN Netz "Korpus" (Sockel, fünf Betten, Anschluß, Maschine), schon in Spiel-Lage
(Godot +X = Bild-oben = hinten, +Z = Bild-rechts), Ursprung Sockelmitte auf dem Tisch.
Vertexfarbe = Grundfarbe (linear), UV.x = Werkstoff-Code (expansion_body.gdshader), UV.y = Segment-Nummer / 32.
"""
import bmesh, bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_override_bodies as ob

w, av, sv, cs, led = ob.w, ob.av, ob.sv, ob.cs, ob.led
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else "assets/models/expansions"
PREVIEW = "vorschau" in ARGS
BASE = w.BASE

# Werkstoff-Codes, gespiegelt in expansion_body.gdshader.
CODE_LAMP, CODE_SELF, CODE_SEGMENT = 0.9, 0.95, 0.98

GELB = ("EloxalGelb", (0.8, 0.46, 0.012), 0.55, 0.36)
PLATINE_ROT = ("PlatineRot", (0.3, 0.014, 0.012), 0.05, 0.38)
FLACHBAND = ("Flachband", (0.3, 0.31, 0.33), 0.0, 0.55)
NICKEL = ("Nickel", (0.55, 0.56, 0.58), 0.95, 0.3)


# --- Wenig Polygone: die Entwurfs-Helfer gedrosselt ---------------------------------------------

_cyl, _torus, _rbox, _prism, _wire = ob.av.dm.cyl, av.torus, led.rounded_box, w.prism, w.wire


def lean_cyl(parent, name, r, depth, loc, material, verts=96):
    return _cyl(parent, name, r, depth, loc, material, max(10, min(32, verts // 2)))


def lean_torus(r, name, loc, major, minor, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=28,
                                     minor_segments=6, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    o.parent = r
    return o


def lean_rbox(parent, name, size, loc, material, corner, edge, segs=10):
    return _rbox(parent, name, size, loc, material, corner, edge, min(segs, 3))


def lean_prism(*a, **k):
    o = _prism(*a, **k)
    for m in o.modifiers:
        if m.type == "BEVEL":
            m.segments = 2
    return o


def lean_wire(*a, **k):
    o = _wire(*a, **k)
    o.data.bevel_resolution = 1
    return o


ob.av.dm.cyl = lean_cyl
av.torus = lean_torus
led.rounded_box = lean_rbox
w.prism = lean_prism
w.wire = lean_wire


# --- Die drei neuen Maschinen, in der Sprache der Entwürfe -------------------------------------

def hot_swap(r, x, y, z, tint):
    """Wechselrahmen: zwei Schächte, der rechte Schlitten halb gezogen."""
    dim, alu, black = ob.m_dim(), ob.m_alu(), ob.m_black()
    ob.b(r, "Blech", [(0, 0.12, 0.03, 1.5, 1.24, 0.06), (0, 0.12, 0.69, 1.5, 1.24, 0.05),
                      (-0.73, 0.12, 0.36, 0.05, 1.24, 0.62), (0.73, 0.12, 0.36, 0.05, 1.24, 0.62),
                      (0, 0.12, 0.36, 0.04, 1.24, 0.62), (0, 0.72, 0.36, 1.5, 0.05, 0.62)], dim)
    ob.b(r, "Luftschlitze", [(-0.36 + k * 0.12, 0.3, 0.718, 0.05, 0.6, 0.01) for k in range(7)], black)
    # Links steckt der Schlitten ganz.
    ob.box(r, "Front", (0.66, 0.06, 0.58), (-0.365, -0.5, 0.36), ob.paint(*GELB), 0.02)
    ob.b(r, "Griff", [(-0.365, -0.55, 0.52, 0.46, 0.05, 0.07)], alu)
    ob.b(r, "Leuchte", [(-0.52, -0.535, 0.2, 0.1, 0.02, 0.05)], sv.glow(tint, 4.0))
    # Rechts: gezogen, die Platte liegt frei.
    pull = 0.46
    ob.b(r, "Schiene", [(0.365, -0.5 - pull * 0.5 + 0.55, 0.09, 0.62, 1.1, 0.04)], ob.paint(*GELB))
    ob.box(r, "Platte", (0.56, 0.92, 0.36), (0.365, 0.02 - pull, 0.3), black, 0.03)
    ob.box(r, "Etikett", (0.46, 0.5, 0.01), (0.365, -0.08 - pull, 0.485), alu, 0.02)
    ob.box(r, "Front2", (0.66, 0.06, 0.58), (0.365, -0.5 - pull, 0.36), ob.paint(*GELB), 0.02)
    ob.b(r, "Griff2", [(0.365, -0.55 - pull, 0.52, 0.46, 0.05, 0.07)], alu)


def sweep(r, name, pts, y0, y1, thick, m):
    """Flaches Band längs (u, z)-Punkten, quer von y0 bis y1."""
    norms = []
    for i in range(len(pts)):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        du, dz = b[0] - a[0], b[1] - a[1]
        l = math.hypot(du, dz)
        norms.append((-dz / l, du / l))
    verts, faces = [], []
    for (u, z), (nu, nz) in zip(pts, norms):
        for s in (-0.5, 0.5):
            for y in (y0, y1):
                verts.append((u + nu * thick * s, y, z + nz * thick * s))
    for i in range(len(pts) - 1):
        a, b = i * 4, i * 4 + 4
        faces += [(a + 2, a + 3, b + 3, b + 2), (a + 1, a, b, b + 1), (a, a + 2, b + 2, b), (a + 3, a + 1, b + 1, b + 3)]
    n = len(pts) * 4 - 4
    faces += [(0, 1, 3, 2), (n + 2, n + 3, n + 1, n)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.parent = r
    return o


def runtime(r, x, y, z, tint):
    """Taktgeber: rote Platine, Quarz im Blechgehäuse, Flachband nach rechts."""
    alu, black = ob.m_alu(), ob.m_black()
    ob.box(r, "Platine", (1.4, 1.3, 0.1), (-0.12, 0, 0.05), ob.paint(*PLATINE_ROT), 0.04)
    led.rounded_box(r, "Quarz", (0.92, 0.38, 0.6), (-0.2, 0.18, 0.4), ob.paint(*NICKEL), 0.18, 0.05, 3)
    ob.b(r, "Quarzfuss", [(-0.2, 0.18, 0.11, 0.98, 0.44, 0.03)], ob.m_dim())
    ob.box(r, "Treiber", (0.42, 0.42, 0.09), (-0.42, -0.36, 0.145), black, 0.02)
    ob.b(r, "Beinchen", [(-0.42 + s * 0.23, -0.36 + (k - 1.5) * 0.09, 0.11, 0.06, 0.03, 0.02)
                         for s in (-1, 1) for k in range(4)], ob.m_pins())
    ob.b(r, "Kondensatoren", [(0.12 + k * 0.14, -0.42, 0.14, 0.08, 0.14, 0.08) for k in range(3)], ob.paint(*ob.CREAM))
    ob.b(r, "Stecker", [(0.5, 0.02, 0.17, 0.16, 0.84, 0.14)], black)
    # Das Band: über den Rand hinaus und hinab auf die Sockel-Ecke.
    pts = [(0.56, 0.3), (0.8, 0.33), (0.98, 0.26), (1.1, 0.08), (1.16, -0.16), (1.18, -0.34)]
    ob.b(r, "Bandstecker", [(1.19, 0.02, -0.38, 0.16, 0.74, 0.1)], black)
    sweep(r, "Band", pts, -0.32, 0.36, 0.022, ob.paint(*FLACHBAND))
    sweep(r, "Ader1", [(u, z + 0.004) for u, z in pts], 0.3, 0.36, 0.024, ob.paint("Ader1", (0.5, 0.02, 0.02), 0.0, 0.5))
    ob.lamp(r, -0.66, -0.52, 0.1, tint)


def recursion(r, x, y, z, tint):
    """Kühler mit verschachtelten Heatpipes: jede Schleife steckt in der nächsten."""
    ob.box(r, "Rahmen", (1.7, 1.0, 0.06), (0, 0, 0.03), ob.m_black(), 0.05)
    ob.box(r, "Kuehlplatte", (1.56, 0.86, 0.18), (0, 0, 0.12), ob.paint(*NICKEL), 0.05)
    copper = ob.paint(*ob.COPPER)
    for k, (rad, dy) in enumerate(((0.7, -0.27), (0.52, -0.09), (0.34, 0.09), (0.17, 0.27))):
        seg = 14
        pts = [(rad * math.cos(math.pi * i / seg), dy, 0.2 + rad * 1.35 * math.sin(math.pi * i / seg)) for i in range(seg + 1)]
        sweep_tube(r, "Rohr", pts, 0.065, copper)
        for p in (pts[0], pts[-1]):
            av.cyl(r, "Rohrfuss", p[0], p[1], 0.19, 0.09, 0.05, ob.paint(*NICKEL), 12)
    ob.lamp(r, 0.66, -0.36, 0.21, tint)


def sweep_tube(r, name, pts, rad, m, sides=8):
    """Rohr längs Punkten ohne Fugen an den Knicken."""
    from mathutils import Vector
    pts = [Vector(p) for p in pts]
    verts, faces = [], []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(Vector((0, 1, 0)))
        if a.length < 1e-4:
            a = t.cross(Vector((1, 0, 0)))
        a.normalize()
        b = t.cross(a)
        for k in range(sides):
            ang = math.tau * k / sides
            verts.append(p + (a * math.cos(ang) + b * math.sin(ang)) * rad)
    for i in range(len(pts) - 1):
        for k in range(sides):
            j = (k + 1) % sides
            faces.append((i * sides + k, i * sides + j, (i + 1) * sides + j, (i + 1) * sides + k))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    for poly in me.polygons:
        poly.use_smooth = True
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.parent = r
    return o


def entlader(r, x, y, z, tint):
    """Kondensatorbank: drei Elkos auf blauer Platine, ein Blitz als Entladestrecke."""
    black, alu = ob.m_black(), ob.m_alu()
    ob.box(r, "Platine", (1.6, 1.3, 0.1), (0, 0, 0.05), ob.paint(*ob.BOARD_BLUE), 0.04)
    elko = ob.paint("ElkoViolett", (0.2, 0.06, 0.42), 0.3, 0.38)
    for k, (cx, cy) in enumerate(((-0.42, 0.22), (0.0, 0.22), (0.42, 0.22))):
        av.cyl(r, "Elko", cx, cy, 0.1, 0.17, 0.62, elko, 28)
        av.cyl(r, "Elkodeckel", cx, cy, 0.72, 0.15, 0.02, alu, 28)
        ob.b(r, "Kerbe", [(cx, cy, 0.735, 0.2, 0.025, 0.006), (cx, cy, 0.735, 0.025, 0.2, 0.006)], black)
    ob.b(r, "Schiene", [(0, -0.22, 0.13, 1.3, 0.1, 0.06)], ob.m_pins())
    bolt = [(-0.36, -0.5), (0.02, -0.34), (-0.08, -0.4), (0.34, -0.22)]
    for (u0, v0), (u1, v1) in zip(bolt, bolt[1:]):
        av.tube(r, "Blitz", (u0, v0, 0.14), (u1, v1, 0.14), 0.03, sv.glow(tint, 3.5))
    ob.lamp(r, 0.66, -0.52, 0.1, tint)


ob.FN.update({"hot_swap": hot_swap, "runtime": runtime, "recursion": recursion, "entlader": entlader})
IDS = ["rollback", "backup", "bootloader", "overflow", "prognose", "shader", "hot_swap", "runtime", "recursion", "entlader"]
NAMES = {"hot_swap": "HOT-SWAP", "recursion": "REKURSION"}


def plug(r):
    """Der Anschluß hinten: dort, wo die sechste Kachel säße."""
    cs.boxes(r, "Anschluss", [(0, w.CORE + 0.1, BASE + 0.16, 0.66, 0.26, 0.3)], ob.m_dim())
    cs.boxes(r, "Anschlusskante", [(0, w.CORE + 0.1, BASE + 0.315, 0.6, 0.2, 0.012)], ob.m_alu())
    cs.boxes(r, "Kontakte", [(k * 0.12, w.CORE + 0.235, BASE + 0.16, 0.06, 0.012, 0.16) for k in range(-2, 3)], ob.m_pins())


def build(r, key):
    ob.override(r, 0, 0, key, [])
    plug(r)


# --- Export: alles zu EINEM Netz, Werkstoff in Vertexfarbe und UV ---------------------------------

def code_of(m):
    p = m.node_tree.nodes["Principled BSDF"]
    base = tuple(p.inputs["Base Color"].default_value)[:3]
    emit = p.inputs["Emission Strength"].default_value
    metal = p.inputs["Metallic"].default_value
    rough = p.inputs["Roughness"].default_value
    if m.name.startswith("G_"):
        hexcol = m.name.split("_")[1]
        if hexcol == ob.SIGNAL:
            return base, CODE_LAMP
        if hexcol == ob.RED:
            return base, CODE_SEGMENT
        if emit <= 0.0:
            return base, 0.05 + 0.4 * 0.4
        return base, CODE_SELF
    if m.name == "SegmentAus":
        return led.lin(ob.RED), CODE_SEGMENT
    if metal > 0.5:
        return base, 0.55 + 0.3 * rough
    return base, 0.05 + 0.4 * rough


def to_mesh(o):
    """Kurven und Modifikatoren ausbacken, Welt-Lage einschreiben."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=False, depsgraph=dg)
    me.transform(o.matrix_world)
    return me


def bake_object(root, name):
    segment_ids = {}
    seg_names = sorted([o.name for o in root.children_recursive if o.name.startswith("Segment")],
                       key=lambda s: (0 if "." not in s else int(s.split(".")[1])))
    for i, s in enumerate(seg_names):
        segment_ids[s] = i + 1
    bm = bmesh.new()
    col = bm.loops.layers.float_color.new("Col")
    uv = bm.loops.layers.uv.new("UVMap")
    for o in root.children_recursive:
        if o.type not in ("MESH", "CURVE", "FONT"):
            continue
        if o.type == "FONT":
            o.data.resolution_u = 2
        elif o.type == "MESH" and len(o.data.polygons) > 700 and not o.modifiers:
            dec = o.modifiers.new("Weniger", "DECIMATE")
            dec.ratio = 500.0 / len(o.data.polygons)
        me = to_mesh(o)
        if len(me.polygons) == 0:
            bpy.data.meshes.remove(me)
            continue
        mats = [m for m in me.materials]
        if o.type == "FONT" or o.type == "CURVE":
            mats = [m for m in o.data.materials] or mats
        if len(me.polygons) > 1500:
            print("viel:", o.name, len(me.polygons))
        seg = segment_ids.get(o.name, 0)
        tmp = bmesh.new()
        tmp.from_mesh(me)
        if o.name.split(".")[0] in ("Rohr", "Band", "Ader1"):
            bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
        tmp_layer_mats = []
        for mi, m in enumerate(mats):
            tmp_layer_mats.append(code_of(m) if m is not None else ((0.1, 0.1, 0.1), 0.3))
        offset = len(bm.verts)
        vmap = {}
        for v in tmp.verts:
            vmap[v.index] = bm.verts.new(v.co)
        bm.verts.index_update()
        for f in tmp.faces:
            try:
                nf = bm.faces.new([vmap[v.index] for v in f.verts])
            except ValueError:
                continue
            nf.smooth = f.smooth
            c, code = tmp_layer_mats[min(f.material_index, len(tmp_layer_mats) - 1)] if tmp_layer_mats else ((0.1, 0.1, 0.1), 0.3)
            for lp in nf.loops:
                lp[col] = (*c, 1.0)
                lp[uv].uv = (code, 1.0 - seg / 32.0)  # glTF kehrt v um
        tmp.free()
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(35)
    me.color_attributes.active_color = me.color_attributes["Col"]
    me.color_attributes.render_color_index = me.color_attributes.active_color_index
    me.materials.append(led.mat("Expansion", (0.5, 0.5, 0.5)))
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def export(key):
    av.clear()
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    r = cs.root("Apparate")
    build(r, key)
    # Spiel-Lage: Entwurf +y (hinten) -> Godot +X, Entwurf +x -> Godot +Z; Tisch auf 0.
    r.rotation_euler = (0, 0, math.radians(-90))
    r.location = (0, 0, -BASE)
    bpy.context.view_layer.update()
    body = bake_object(r, "Korpus")
    for o in list(r.children_recursive) + [r]:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "expansion_%s.glb" % key)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_apply=True, export_format="GLB",
                              export_colors=True, export_normals=True, export_texcoords=True, export_materials="PLACEHOLDER")
    print("BUILT", key, len(body.data.polygons), "Flächen")


def preview():
    out = OUT
    os.makedirs(out, exist_ok=True)
    cam, aim, scene = sv.setup()
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    matt = led.mat("Matt", (0.010, 0.011, 0.016), 0.0, 1.0)
    for key in ("hot_swap", "runtime", "recursion"):
        av.clear()
        r = cs.root("Apparate")
        ob.b(r, "Feld", [(0, 0, BASE * 0.5, 14, 14, BASE)], matt)
        ob.socket(r, 0, 0, key)
        scene.render.resolution_x, scene.render.resolution_y = 760, 700
        sv.shoot(cam, aim, scene, (0, 0.0, 1.05), (-1.7, -6.0, 6.6), 78, os.path.join(out, key + ".png"))
        sv.shoot(cam, aim, scene, (0, 0.0, 0.9), (-6.6, 0.4, 5.6), 70, os.path.join(out, key + "_seite.png"))


if __name__ == "__main__":
    if PREVIEW:
        preview()
    else:
        only = [a for a in ARGS[1:] if a in IDS] or IDS
        for key in only:
            export(key)
    print("ok")
