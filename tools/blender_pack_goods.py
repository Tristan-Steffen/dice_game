"""MOCK-UP der Paket-Hüllen, Runde 3 (Plan docs/plan_paket_magazin.md): drei Entwürfe nach echter
Casino-Ware. A versiegelte Schachtel, B Acryl-Kassette, C je Sorte eine eigene Ware.
A und B: vorn die fünf Sorten, hinten eine in vier Seltenheiten. C (gewählt): jede Sorte in jeder Seltenheit.
  blender -b -P tools/blender_pack_goods.py -- <ziel.png> <A|B|C> [samples] [prozent]
Die SPIELMODELLE von C (je Material ein Netz, sein Name ist der Schlüssel in PackGoodsBody):
  blender -b -P tools/blender_pack_goods.py -- assets/models/hardware EXPORT
"""
import bpy, bmesh, math, os, sys
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT, CONCEPT = ARGS[0], ARGS[1]
SAMPLES = int(ARGS[2]) if len(ARGS) > 2 else 40
PERCENT = int(ARGS[3]) if len(ARGS) > 3 else 100
L, W, H = 5.4, 3.6, 1.1
KINDS = ["zahlen", "material", "sonder", "seelen", "module"]
TINT = {"zahlen": (0.05, 0.9, 0.22), "material": (1.0, 0.1, 0.42), "sonder": (1.0, 0.22, 0.02),
        "seelen": (0.4, 0.14, 1.0), "module": (0.02, 0.62, 0.95)}
LACQUER = {"zahlen": (0.005, 0.13, 0.05), "material": (0.24, 0.012, 0.075), "sonder": (0.3, 0.05, 0.006),
           "seelen": (0.085, 0.025, 0.27), "module": (0.005, 0.11, 0.17)}
# Stahl, blau, violett eloxiert, Gold.
METAL = [(0.62, 0.64, 0.68), (0.03, 0.2, 0.85), (0.36, 0.04, 0.75), (1.0, 0.55, 0.12)]

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
at = Vector((0, 0, 0))
_mats = {}


# --- Materialien ---------------------------------------------------------------------------
def principled(name, color, metal=0.0, rough=0.4, coat=0.0, emit=0.0, trans=0.0, ior=1.45):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    for key, value in {"Base Color": (*color, 1), "Metallic": metal, "Roughness": rough, "Clearcoat": coat,
                       "Clearcoat Roughness": 0.06, "Emission": (*color, 1), "Emission Strength": emit,
                       "Transmission": trans, "IOR": ior}.items():
        b.inputs[key].default_value = value
    _mats[name] = m
    return m


def bump(m, scale, strength, stretch=(1, 1, 1)):
    t = m.node_tree
    if t.nodes.get("Bump"):
        return m
    co, mp = t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeMapping")
    n, bu = t.nodes.new("ShaderNodeTexNoise"), t.nodes.new("ShaderNodeBump")
    mp.inputs["Scale"].default_value = stretch
    n.inputs["Scale"].default_value = scale
    bu.inputs["Strength"].default_value = strength
    bu.inputs["Distance"].default_value = 0.05
    t.links.new(co.outputs["Object"], mp.inputs[0])
    t.links.new(mp.outputs[0], n.inputs["Vector"])
    t.links.new(n.outputs["Fac"], bu.inputs["Height"])
    t.links.new(bu.outputs[0], t.nodes["Principled BSDF"].inputs["Normal"])
    return m


def rarity_metal(r):
    return bump(principled("Metall%d" % r, METAL[r], 1.0, 0.33), 9, 0.12, (1, 26, 1))


def guilloche(name, ground, foil):
    """Sicherheitsdruck wie auf Kartenrücken: feine Folien-Rosette auf mattem Lack."""
    if name in _mats:
        return _mats[name]
    m = principled(name, ground, 0.0, 0.42, 0.35)
    t = m.node_tree
    N, K = t.nodes.new, t.links.new

    def op(kind, a, b=None):
        n = N("ShaderNodeMath")
        n.operation = kind
        for i, v in enumerate((a, b)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                K(v, n.inputs[i])
        return n.outputs[0]
    sep = N("ShaderNodeSeparateXYZ")
    K(N("ShaderNodeTexCoord").outputs["Object"], sep.inputs[0])
    x, y = sep.outputs[0], sep.outputs[1]
    r = op("SQRT", op("ADD", op("MULTIPLY", x, x), op("MULTIPLY", y, y)))
    a = op("ARCTAN2", y, x)
    wave = op("ADD", op("MULTIPLY", r, 34.0), op("MULTIPLY", op("SINE", op("MULTIPLY", a, 24.0)), 1.5))
    wave2 = op("SUBTRACT", op("MULTIPLY", r, 34.0), op("MULTIPLY", op("SINE", op("MULTIPLY", a, 24.0)), 1.5))
    line = op("MAXIMUM", op("GREATER_THAN", op("SINE", wave), 0.93), op("GREATER_THAN", op("SINE", wave2), 0.93))
    line = op("MULTIPLY", line, op("GREATER_THAN", r, 1.28))
    mix = N("ShaderNodeMixRGB")
    K(line, mix.inputs[0])
    mix.inputs[1].default_value = (*ground, 1)
    mix.inputs[2].default_value = (*[g * 0.55 + f * 0.3 for g, f in zip(ground, foil)], 1)
    b = t.nodes["Principled BSDF"]
    K(mix.outputs[0], b.inputs["Base Color"])
    K(op("MULTIPLY", line, 0.9), b.inputs["Metallic"])
    return m


def film(name, tint=(1, 1, 1), wrinkle=0.25, base=0.03, dark=1.0):
    """Dünne Klarsicht (Cellophan, Acryl): durchsichtig, spiegelt nach Fresnel; rauscht nicht."""
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    N, K = t.nodes.new, t.links.new
    out, mix = N("ShaderNodeOutputMaterial"), N("ShaderNodeMixShader")
    clear, gloss = N("ShaderNodeBsdfTransparent"), N("ShaderNodeBsdfGlossy")
    fres, bu, no = N("ShaderNodeFresnel"), N("ShaderNodeBump"), N("ShaderNodeTexNoise")
    clear.inputs[0].default_value = (*[c * dark for c in tint], 1)
    gloss.inputs["Roughness"].default_value = base
    fres.inputs[0].default_value = 1.5
    no.inputs["Scale"].default_value = 1.6
    no.inputs["Distortion"].default_value = 2.5
    bu.inputs["Strength"].default_value = wrinkle
    bu.inputs["Distance"].default_value = 0.12
    K(no.outputs["Fac"], bu.inputs["Height"])
    K(bu.outputs[0], gloss.inputs["Normal"])
    K(bu.outputs[0], fres.inputs["Normal"])
    K(fres.outputs[0], mix.inputs[0])
    K(clear.outputs[0], mix.inputs[1])
    K(gloss.outputs[0], mix.inputs[2])
    K(mix.outputs[0], out.inputs[0])
    _mats[name] = m
    return m


# --- Körper --------------------------------------------------------------------------------
def finish(ob, mat, bevel=0.0, seg=3):
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    if bevel:
        mod = ob.modifiers.new("Fase", "BEVEL")
        mod.width, mod.segments, mod.limit_method = bevel, seg, "ANGLE"
    for p in ob.data.polygons:
        p.use_smooth = True
    ob.data.use_auto_smooth = True
    ob.data.auto_smooth_angle = math.radians(35)
    return ob


def mesh(bm, name="Teil"):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return bpy.data.objects.new(name, me)


def box(size, loc, mat, bevel=0.03, seg=3):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    ob = mesh(bm)
    ob.location = at + Vector(loc)
    return finish(ob, mat, bevel, seg)


def cyl(radius, depth, loc, mat, bevel=0.03, axis="z", sides=40, top=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius, radius2=radius if top is None else top, depth=depth)
    ob = mesh(bm)
    ob.location = at + Vector(loc)
    if axis == "x":
        ob.rotation_euler = (0, math.pi / 2, 0)
    return finish(ob, mat, bevel)


def ball(radius, loc, mat):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=radius)
    ob = mesh(bm)
    ob.location = at + Vector(loc)
    return finish(ob, mat)


def torus(radius, thick, loc, mat):
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=thick, major_segments=40, minor_segments=8, location=at + Vector(loc))
    ob = bpy.context.object
    ob.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return ob


def plate(points, height, loc, mat, bevel=0.015):
    bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((x, y, 0)) for x, y in points])
    up = bmesh.ops.extrude_face_region(bm, geom=[face])
    bmesh.ops.translate(bm, vec=(0, 0, height), verts=[v for v in up["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = mesh(bm)
    ob.location = at + Vector(loc)
    return finish(ob, mat, bevel, 2)


def gem(radius, loc, mat, tilt=(0, 0, 0)):
    bm = bmesh.new()
    ring = lambda n, r, z, o=0.0: [bm.verts.new((r * math.cos(math.tau * (i + o) / n), r * math.sin(math.tau * (i + o) / n), z)) for i in range(n)]
    ring(8, radius * 0.55, radius * 0.36)
    ring(8, radius * 0.82, radius * 0.2, 0.5)
    ring(16, radius, 0)
    ring(8, radius * 0.5, -radius * 0.42, 0.5)
    bm.verts.new((0, 0, -radius * 0.78))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    ob = mesh(bm)
    ob.location = at + Vector(loc)
    ob.rotation_euler = tilt
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    return ob


def star(r, inner=0.36, n=4):
    return [((r if i % 2 == 0 else r * inner) * math.cos(math.pi * i / n + math.pi / 2),
             (r if i % 2 == 0 else r * inner) * math.sin(math.pi * i / n + math.pi / 2)) for i in range(n * 2)]


def emblem(kind, r, z, mat):
    """Folienprägung der Sorte: Augen, Stein, Stern, Kern im Ring, Chip."""
    if kind == "zahlen":
        for x, y in [(0, 0), (-1, -1), (1, -1), (-1, 1), (1, 1)]:
            cyl(r * 0.24, 0.04, (x * r * 0.68, y * r * 0.68, z), mat, 0.01)
    elif kind == "material":
        for pts in ([(-.62, .78), (.62, .78), (1.05, .28), (-1.05, .28)], [(-1.05, .2), (-.42, .2), (-.04, -.95)],
                    [(-.34, .2), (.34, .2), (0, -.88)], [(.42, .2), (1.05, .2), (.04, -.95)]):
            plate([(x * r, y * r) for x, y in pts], 0.04, (0, 0, z - 0.02), mat)
    elif kind == "sonder":
        plate(star(r * 1.12), 0.04, (0, 0, z - 0.02), mat)
    elif kind == "seelen":
        torus(r * 0.88, 0.055, (0, 0, z), mat)
        cyl(r * 0.44, 0.04, (0, 0, z), mat, 0.01)
    else:
        box((r * 1.25, r * 1.25, 0.04), (0, 0, z), mat, 0.012)
        for k in (-1, 0, 1):
            for s in (-1, 1):
                box((r * 0.16, r * 0.24, 0.04), (k * r * 0.4, s * r * 0.84, z), mat, 0.01)
                box((r * 0.24, r * 0.16, 0.04), (s * r * 0.84, k * r * 0.4, z), mat, 0.01)


def band(rarity, x, width, size, z0=0.0, bevel=0.05):
    """Die BANDEROLE: Metallfolie rings um die Ware, mittig das geprägte Siegel."""
    foil = rarity_metal(rarity)
    box((width, size[1] + 0.05, size[2] + 0.05), (x, 0, z0 + size[2] * 0.5), foil, bevel)
    top = z0 + size[2] + 0.025
    lit = foil if rarity < 3 or CONCEPT not in ("C", "EXPORT") else principled("SiegelLicht", (1.0, 0.62, 0.2), emit=6.0)
    dark = principled("SiegelGrund", (0.01, 0.01, 0.014), 0.2, 0.35, 0.5)
    cyl(width * 0.36, 0.05, (x, 0, top + 0.01), dark, 0.015)
    torus(width * 0.36, 0.035, (x, 0, top + 0.03), foil)
    plate(star(width * 0.24, 0.45, 5), 0.03, (x, 0, top + 0.03), lit, 0.008)


# --- A: die versiegelte Schachtel ----------------------------------------------------------
def carton(kind, rarity):
    foil = [(0.75, 0.77, 0.8), (0.75, 0.77, 0.8), (0.75, 0.77, 0.8), (1.0, 0.66, 0.24)][rarity]
    card = guilloche("Karton_%s_%d" % (kind, rarity == 3), LACQUER[kind], foil)
    box((L - 0.1, W - 0.1, H - 0.06), (0, 0, H * 0.5), card, 0.07, 4)
    ink = principled("Praegung%d" % (rarity == 3), foil, 1.0, 0.16)
    top = H - 0.03
    for sx, sy, px, py in ((L - 0.5, 0.035, 0, W * 0.5 - 0.27), (L - 0.5, 0.035, 0, -W * 0.5 + 0.27),
                           (0.035, W - 0.5, L * 0.5 - 0.27, 0), (0.035, W - 0.5, -L * 0.5 + 0.27, 0)):
        box((sx, sy, 0.02), (px, py, top), ink, 0.005)
    emblem(kind, 1.0, top + 0.01, principled("Folie_" + kind, [c * 0.8 + 0.2 for c in TINT[kind]], 0.6, 0.25, 0.0, 0.85))
    band(rarity, -L * 0.5 + 0.86, 0.92, (L, W - 0.1, H - 0.06), 0.03)
    # Cellophan mit Falz an den Stirnen und Aufreiß-Streifen.
    box((L, W, H + 0.04), (0, 0, H * 0.5 + 0.02), film("Cellophan", wrinkle=0.16), 0.09, 3)
    box((0.07, W + 0.02, H + 0.06), (L * 0.5 - 0.62, 0, H * 0.5 + 0.02), ink, 0.02)


# --- B: die Acryl-Kassette -----------------------------------------------------------------
def cassette(kind, rarity):
    metal = rarity_metal(rarity)
    velvet = principled("Samt", (0.006, 0.006, 0.009), 0.0, 0.95)
    velvet.node_tree.nodes["Principled BSDF"].inputs["Sheen"].default_value = 0.6
    box((L, W, 0.42), (0, 0, 0.21), metal, 0.07, 4)
    box((L - 0.35, W - 0.35, 0.1), (0, 0, 0.42), velvet, 0.03)
    seam = principled("Naht_" + kind, TINT[kind], emit=1.3)
    for s in (-1, 1):
        box((L - 0.42, 0.035, 0.04), (0, s * (W * 0.5 - 0.2), 0.47), seam, 0.0)
        box((0.035, W - 0.42, 0.04), (s * (L * 0.5 - 0.2), 0, 0.47), seam, 0.0)
    content(kind, 0.47)
    # Haube: Klarkörper und Rauchscheibe, dazu polierte Kanten.
    box((L - 0.1, W - 0.1, 0.92), (0, 0, 0.42 + 0.46), film("Acryl", (0.93, 0.95, 1.0), 0.0, 0.02, 0.93), 0.1, 4)
    for s in (-1, 1):
        box((L, 0.24, 0.16), (0, s * (W * 0.5 - 0.12), 1.32), metal, 0.05)
        box((0.24, W, 0.16), (s * (L * 0.5 - 0.12), 0, 1.32), metal, 0.05)
        for e in (-1, 1):
            box((0.2, 0.2, 0.9), (s * (L * 0.5 - 0.12), e * (W * 0.5 - 0.12), 0.85), metal, 0.05)
    edge = principled("Kante", (0.75, 0.85, 0.95), 0.0, 0.1, 1.0, 0.12)
    for s in (-1, 1):
        cyl(0.02, L - 0.3, (0, s * (W * 0.5 - 0.09), 1.3), edge, 0.0, "x", 10)
    box((0.9, 0.16, 0.5), (0, -W * 0.5 - 0.01, 0.46), metal, 0.04)
    cyl(0.1, 0.1, (0, -W * 0.5 - 0.06, 0.5), principled("Dorn", (0.02, 0.02, 0.025), 0.8, 0.3), 0.02)
    for s in (-1, 1):
        box((0.7, 0.14, 0.34), (s * 1.4, W * 0.5, 0.46), metal, 0.05)


def content(kind, z):
    steel = principled("Stahl", (0.5, 0.52, 0.56), 1.0, 0.25)
    if kind == "zahlen":
        box((1.9, 1.9, 0.3), (0, 0, z + 0.15), principled("Obsidian", (0.012, 0.014, 0.016), 0.0, 0.15, 1.0), 0.12, 4)
        for x, y in [(0, 0), (-1, -1), (1, -1), (-1, 1), (1, 1)]:
            cyl(0.19, 0.04, (x * 0.56, y * 0.56, z + 0.3), principled("Augen", TINT[kind], emit=3.0), 0.01)
    elif kind == "material":
        for x, y, r, c, n in ((-0.62, 0.1, 0.72, (1.0, 0.03, 0.12), "Rubin"), (0.72, 0.34, 0.6, (0.75, 0.9, 1.0), "Quarz"),
                              (0.5, -0.62, 0.5, (1.0, 0.42, 0.03), "Bernstein")):
            gem(r, (x, y, z + r * 0.62), principled("Stein" + n, c, 0.0, 0.0, 0.0, 0.12, 0.85, 1.9), (0.25 * x, 0.2, x))
    elif kind == "sonder":
        gold = principled("Orange", (0.9, 0.16, 0.01), 1.0, 0.22)
        cyl(1.05, 0.26, (0, 0, z + 0.13), gold, 0.05)
        for k in range(36):
            a = math.tau * k / 36
            box((0.08, 0.05, 0.26), (1.06 * math.cos(a), 1.06 * math.sin(a), z + 0.13), gold, 0.0).rotation_euler = (0, 0, a)
        cyl(0.82, 0.03, (0, 0, z + 0.27), principled("Schwarz", (0.01, 0.01, 0.012), 0.3, 0.3), 0.01)
        plate(star(0.7), 0.06, (0, 0, z + 0.28), principled("SternLicht", TINT[kind], emit=2.2))
    elif kind == "seelen":
        cyl(0.72, 0.16, (0, 0, z + 0.08), steel, 0.04)
        ball(0.3, (0, 0, z + 0.66), principled("Seele", TINT[kind], emit=16.0))
        ball(0.62, (0, 0, z + 0.66), film("Kugel", (0.86, 0.78, 1.0), 0.0, 0.01))
    else:
        chip(z, 1.0)


def chip(z, s):
    box((2.5 * s, 1.9 * s, 0.09), (0, 0, z + 0.05), principled("Platine", (0.004, 0.05, 0.06), 0.0, 0.35, 0.6), 0.02)
    box((1.15 * s, 1.15 * s, 0.2), (0, 0, z + 0.18), principled("Gehaeuse", (0.012, 0.012, 0.015), 0.0, 0.4), 0.03)
    box((0.62 * s, 0.62 * s, 0.04), (0, 0, z + 0.29), principled("ChipLicht", TINT["module"], emit=1.8), 0.01)
    gold = principled("Kontakt", (1.0, 0.6, 0.2), 1.0, 0.2)
    for k in range(-5, 6):
        box((0.12 * s, 0.26 * s, 0.03), (k * 0.2 * s, -0.8 * s, z + 0.105), gold, 0.0)
        for e in (-1, 1):
            box((0.05, 0.16, 0.03), (k * 0.1 * s, e * 0.66 * s, z + 0.11), gold, 0.0)


# --- C: die Seltenheit als Beschlag und Licht ----------------------------------------------
# Leuchtfarbe, Kraft der Lichtkanten und des Scheins auf dem Tisch; Gewöhnlich bleibt ohne Licht.
GLOW = [(0.8, 0.87, 1.0), (0.02, 0.22, 1.0), (0.5, 0.03, 1.0), (1.0, 0.3, 0.012)]
EDGE = [0.0, 4.0, 5.0, 5.0]
POOL = [0.0, 2.0, 3.2, 4.5]
SLIT = [0.0, 0.1, 0.16, 0.3]


def hardware(rarity):
    """Beschlag: das Metall der Seltenheit, mit etwas Eigenlicht, damit es im Dunkeln Farbe hält."""
    m = rarity_metal(rarity)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Emission"].default_value = (*GLOW[rarity], 1)
    b.inputs["Emission Strength"].default_value = (0.04, 0.13, 0.15, 0.05)[rarity]
    return m


def edge_light(rarity):
    if rarity == 0:
        return principled("Kante0", (0.3, 0.31, 0.33), 1.0, 0.2)
    return principled("Kante%d" % rarity, GLOW[rarity], emit=EDGE[rarity])


def shrine(rarity, size, x=0.0):
    """Der Schein auf dem Tisch: ein Lichtspalt ringsum unter der Ware."""
    if rarity:
        box((size[0] + SLIT[rarity], size[1] + SLIT[rarity], 0.05), (x, 0, 0.03), principled("Schein%d" % rarity, GLOW[rarity], emit=POOL[rarity]), 0.02)


def sleeve(rarity, x, width, size):
    """Breite Banderole mit Lichtkanten und Siegel."""
    hardware(rarity)
    band(rarity, x, width, size)
    for e in (-1, 1):
        box((0.07, size[1] + 0.09, size[2] + 0.09), (x + e * width * 0.5, 0, size[2] * 0.5), edge_light(rarity), 0.02)


def corners(rarity, x, size, sides=(1,)):
    """Metall-Ecken wie an einem Koffer."""
    m = hardware(rarity)
    for sx in sides:
        for sy in (-1, 1):
            ex, ey = x + sx * size[0] * 0.5, sy * size[1] * 0.5
            box((0.16, 0.95, size[2] + 0.05), (ex - sx * 0.07, ey - sy * 0.46, size[2] * 0.5), m, 0.035)
            box((0.95, 0.16, size[2] + 0.05), (ex - sx * 0.46, ey - sy * 0.07, size[2] * 0.5), m, 0.035)
            tri = [(0, 0), (-sx * 0.8, 0), (0, -sy * 0.8)]
            plate([(ex + a, ey + b) for a, b in (tri if sx * sy > 0 else tri[::-1])], 0.05, (0, 0, size[2]), m, 0.012)


# --- C: je Sorte eine echte Ware -----------------------------------------------------------
def goods(kind, rarity):
    global at
    keep = at.copy()
    black = bump(principled("Leder", (0.012, 0.012, 0.015), 0.0, 0.5, 0.2), 38, 0.35)
    metal, light = hardware(rarity), edge_light(rarity)
    if kind == "zahlen":
        # Versiegeltes Kartenspiel mit Metall-Ecken, der Rücken trägt die Augen.
        size = (4.8, 3.3, 1.0)
        box((4.7, 3.2, 1.0), (0, 0, 0.5), guilloche("Deck", LACQUER[kind], (0.75, 0.77, 0.8)), 0.06, 4)
        for x, y in [(0, 0), (-1, -1), (1, -1), (-1, 1), (1, 1)]:
            cyl(0.2, 0.04, (0.42 + x * 0.6, y * 0.6, 1.01), principled("AugenDeck", TINT[kind], emit=1.6), 0.01)
        sleeve(rarity, -1.55, 1.15, (1, 3.2, 1.0))
        corners(rarity, 0, size)
        shrine(rarity, size)
    elif kind == "material":
        # Juwelier-Etui, die Steine im Samt, Metallrahmen um das Fach.
        size = (4.8, 3.3, 0.75)
        box(size, (0, 0, 0.375), black, 0.16, 5)
        box((2.9, 2.5, 0.08), (0.65, 0, 0.74), principled("SamtRot", (0.05, 0.004, 0.02), 0.0, 0.95), 0.03)
        for e in (-1, 1):
            box((3.15, 0.16, 0.16), (0.65, e * 1.3, 0.78), metal, 0.04)
            box((0.16, 2.75, 0.16), (0.65 + e * 1.5, 0, 0.78), metal, 0.04)
        at = at + Vector((0.65, 0, 0))
        content(kind, 0.76)
        at = keep
        sleeve(rarity, -1.65, 1.0, (1, 3.3, 0.75))
        shrine(rarity, size)
    elif kind == "sonder":
        # Zigarrenrohr: Kappe, Banderole und Endring sind Beschlag.
        tube = bump(principled("Rohr", (0.75, 0.12, 0.01), 1.0, 0.26), 9, 0.1, (1, 26, 1))
        cyl(0.82, 3.6, (0.45, 0, 0.88), tube, 0.05, "x")
        cyl(0.9, 1.15, (-1.85, 0, 0.88), metal, 0.1, "x")
        for k in range(40):
            a = math.tau * k / 40
            box((0.72, 0.05, 0.05), (-1.85, 0.9 * math.cos(a), 0.88 + 0.9 * math.sin(a)), metal, 0.0)
        cyl(0.9, 0.42, (2.3, 0, 0.88), metal, 0.1, "x")
        cyl(0.85, 0.62, (-0.55, 0, 0.88), metal, 0.02, "x")
        for x in (-1.2, -0.92, -0.18, 2.02):
            cyl(0.87, 0.07, (x, 0, 0.88), light, 0.0, "x")
        plate([(x + 1.0, y) for x, y in star(0.42)], 0.03, (0, 0, 1.68), principled("SternLicht", TINT[kind], emit=2.2))
        box((4.4, 0.9, 0.1), (0.2, 0, 0.05), principled("Fuss", (0.012, 0.012, 0.015), 0.2, 0.3), 0.03)
        shrine(rarity, (4.6, 1.5), 0.2)
    elif kind == "seelen":
        # Gestell mit drei Drillings-Ampullen; ihre neun Rohre stellt PackGoodsBody (sie strömen).
        base = principled("Fuss", (0.012, 0.012, 0.015), 0.2, 0.3)
        box((5.0, 3.2, 0.1), (0, 0, 0.09), base, 0.03)
        for s in (-1, 1):
            box((5.1, 0.5, 0.85), (0, s * 1.42, 0.425), metal, 0.1)
            box((5.12, 0.07, 0.8), (0, s * 1.14, 0.4), light, 0.0)
        for x in (-1.62, 0, 1.62):
            for s in (-1, 1):
                box((1.44, 0.2, 0.62), (x, s * 0.99, 0.45), metal, 0.05)
            box((1.44, 0.78, 0.6), (x, 0, 0.47), metal, 0.05)
            box((1.24, 0.58, 0.04), (x, 0, 0.77), principled("Schild", (0.01, 0.01, 0.014), 0.2, 0.35, 0.5), 0.01)
            drop = [(0.2 * math.sin(a) * math.sin(a * 0.5) ** 1.4, 0.24 * math.cos(a)) for a in [math.tau * k / 28 for k in range(28)]]
            plate([(px, py) for px, py in drop[::-1]], 0.03, (x, 0, 0.785), principled("Tropfen", (0.8, 0.9, 1.0), emit=2.0), 0.0)
        shrine(rarity, (5.1, 3.3))
    else:
        # Antistatik-Schale mit Modul, Metallklammer am Kopf, Ecken am Fuß.
        size = (4.8, 3.3, 0.6)
        box((4.8, 3.3, 0.22), (0, 0, 0.11), black, 0.08)
        at = at + Vector((0.55, 0, 0))
        chip(0.24, 1.1)
        at = keep
        box((3.6, 3.1, 0.6), (0.55, 0, 0.5), film("Schale", (0.86, 0.93, 0.97), 0.0, 0.03), 0.16, 4)
        sleeve(rarity, -1.7, 1.15, (1, 3.3, 0.7))
        corners(rarity, 0, size)
        shrine(rarity, size)


# --- Export ---
# Höhe je Sorte: die Wannen der Theke fassen rund 1,1 (PackGoodsBody.HEIGHTS).
HEIGHTS = {"zahlen": 1.0, "material": 1.06, "sonder": 1.06, "seelen": 0.85, "module": 0.8}
NAMES = {"Metall3": "Beschlag", "Kante3": "Lichtkante", "Schein3": "Schein", "SiegelLicht": "Siegel"}


def export():
    """Je Sorte eine Datei; gebaut als Legendär, weil nur sie jedes Teil trägt."""
    for kind in KINDS:
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        goods(kind, 3)
        groups = {}
        for ob in list(bpy.data.objects):
            groups.setdefault(ob.data.materials[0].name, []).append(ob)
        for name, obs in groups.items():
            bpy.ops.object.select_all(action="DESELECT")
            for ob in obs:
                ob.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]
            bpy.ops.object.convert(target="MESH")
            if len(obs) > 1:
                bpy.ops.object.join()
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            ob = bpy.context.view_layer.objects.active
            ob.name = ob.data.name = NAMES.get(name, name)
            if kind == "sonder":
                for v in ob.data.vertices:
                    v.co.y *= 0.86
                    v.co.z *= 0.86
        # Umlaufende Beschläge sind dicker als die Ware: unter dem Glas endet nichts.
        for ob in bpy.data.objects:
            for v in ob.data.vertices:
                v.co.z = max(v.co.z, 0.0)
        squash = HEIGHTS[kind] / max(v.co.z for ob in bpy.data.objects for v in ob.data.vertices)
        for ob in bpy.data.objects:
            for v in ob.data.vertices:
                v.co.z *= squash
            ob.data.update()
        bpy.ops.object.select_all(action="SELECT")
        path = os.path.join(OUT, "pack_goods_%s.glb" % kind)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_materials="NONE",
                                  export_texcoords=False)
        tris = sum(len(p.vertices) - 2 for o in bpy.data.objects for p in o.data.polygons)
        top = max((o.matrix_world @ v.co).z for o in bpy.data.objects for v in o.data.vertices)
        wide = max(abs((o.matrix_world @ v.co).x) for o in bpy.data.objects for v in o.data.vertices)
        print("MODELL", kind, tris, "Dreiecke, hoch %.2f, halb breit %.2f" % (top, wide), sorted(o.name for o in bpy.data.objects))


if CONCEPT == "EXPORT":
    export()
    sys.exit(0)

# --- Szene ---------------------------------------------------------------------------------
build = {"A": carton, "B": cassette, "C": goods}[CONCEPT]
PITCH = 6.15
MATRIX = CONCEPT == "C"
if MATRIX:
    for row in range(4):
        for i, kind in enumerate(KINDS):
            at = Vector(((i - 2) * PITCH, (1.5 - row) * 5.3, 0))
            build(kind, row)
for i, (kind, rarity) in enumerate(() if MATRIX else zip(KINDS, (0, 1, 2, 3, 1))):
    at = Vector(((i - 2) * PITCH, 0, 0))
    build(kind, rarity)
for i in range(0 if MATRIX else 4):
    at = Vector(((i - 1.5) * PITCH, 5.6, 0))
    build({"A": "material", "B": "zahlen"}[CONCEPT], i)
at = Vector((0, 0, 0))
box((80, 60, 0.2), (0, 0, -0.1), bump(principled("Lack", (0.006, 0.007, 0.01), 0.0, 0.16, 0.6), 5, 0.015), 0.0)


def lamp(loc, size, energy, color, target=(0, 2, 0)):
    data = bpy.data.lights.new("Licht", "AREA")
    data.shape, data.size, data.size_y, data.energy, data.color = "RECTANGLE", size[0], size[1], energy, color
    ob = bpy.data.objects.new("Licht", data)
    ob.location = loc
    ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(ob)


lamp((-6, 30, 13), (30, 5), 4200, (1.0, 0.95, 0.88))
lamp((0, -12, 20), (24, 8), 3000, (1.0, 0.97, 0.94))
lamp((-24, 0, 7), (3, 16), 1300, (0.1, 0.75, 1.0))
lamp((24, 2, 7), (3, 16), 1300, (1.0, 0.12, 0.6))
scene.world = bpy.data.worlds.new("Welt")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.075, 0.08, 0.1, 1)
cam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
cam.data.lens = 70
cam.location = (0, 2.4 - 38, 48)
cam.rotation_euler = (Vector((0, 2.4, 0.3)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.collection.objects.link(cam)
scene.camera = cam
if MATRIX:
    cam.data.lens = 66
    cam.location = (0, -30, 56)
    cam.rotation_euler = (Vector((0, -0.3, 0.3)) - cam.location).to_track_quat("-Z", "Y").to_euler()
r = scene.render
r.engine = "CYCLES"
r.resolution_x, r.resolution_y, r.resolution_percentage = 1400, (960 if MATRIX else 560), PERCENT
c = scene.cycles
c.device, c.samples, c.use_denoising, c.denoiser = "CPU", SAMPLES, True, "OPENIMAGEDENOISE"
c.use_adaptive_sampling, c.adaptive_threshold = True, 0.05
c.max_bounces, c.transparent_max_bounces, c.transmission_bounces = 5, 10, 5
c.caustics_reflective = c.caustics_refractive = False
scene.view_settings.view_transform = "Filmic"
scene.view_settings.look = "Medium High Contrast"
scene.view_settings.exposure = 0.35
r.filepath = OUT
bpy.ops.render.render(write_still=True)
