"""MOCK-UP der ESSENZEN (bisher Seelen): drei Ampullen im Umriß des Riegels, je mit Paket und Fassung.
A Glasrohr, B Leuchtscheibe, C Neonzeichen; THEKE zeigt dazu AB (Gestell mit Scheiben). Nachbarn (Pakete, Stempel) zum Vergleich.
  blender -b -P tools/blender_essenz_variants.py -- <ziel.png> <AMPULLEN|THEKE|WERKSTATT> [samples] [prozent]
"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
_args = sys.argv[sys.argv.index("--") + 1:]
OUT_PNG, VIEW = _args[0], _args[1]
N_SAMPLES = int(_args[2]) if len(_args) > 2 else 48
N_PERCENT = int(_args[3]) if len(_args) > 3 else 100
sys.argv = ["x", "--", OUT_PNG, "C"]
# Materialien, Körper und die echten Paket-Waren kommen aus blender_pack_goods.py.
exec(open(os.path.join(HERE, "blender_pack_goods.py"), encoding="utf-8").read().split("# --- Szene ---")[0])
from mathutils import Matrix

FONT = bpy.data.fonts.load(os.path.join(HERE, "..", "assets", "fonts", "BarlowCondensed-Bold.ttf"))
lin = lambda c: tuple(v ** 2.2 for v in c)
ESSENCES = [("Ne", lin((1.0, 0.35, 0.15)), 0), ("Tc", lin((0.2, 0.45, 1.0)), 1),
            ("Sw", lin((1.0, 0.8, 0.3)), 2), ("Pl", lin((0.35, 1.0, 0.6)), 3)]
WHITE = lin((0.82, 0.88, 1.0))
VARIANTS = ["A", "B", "C"]
LEN, WIDE = 4.4, 1.7
INK = lambda: principled("Tinte", (0.8, 0.84, 0.9), emit=0.9)
BLACK = lambda: principled("Schwarzglas", (0.006, 0.007, 0.011), 0.0, 0.12, 1.0)


def text(word, size, loc, mat, tube=0.0, depth=0.015):
    cu = bpy.data.curves.new("Schrift", "FONT")
    cu.body, cu.font, cu.size, cu.align_x, cu.align_y = word, FONT, size, "CENTER", "CENTER"
    if tube:
        cu.fill_mode, cu.bevel_depth, cu.bevel_resolution = "NONE", tube, 3
    else:
        cu.extrude = depth
    ob = bpy.data.objects.new("Schrift", cu)
    ob.location = at + Vector(loc)
    cu.materials.append(mat)
    scene.collection.objects.link(ob)
    return ob


def glow(name, color, gain):
    return principled("Licht_" + name, color, emit=gain)


def plasma(name, color, rarity, gain=2.6):
    """Das Licht in der Ampulle: still, strömend, in Schüben, siedend."""
    key = "Plasma_%s_%d" % (name, rarity)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    co, mp = t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeMapping")
    no, ra = t.nodes.new("ShaderNodeTexNoise"), t.nodes.new("ShaderNodeValToRGB")
    em, out = t.nodes.new("ShaderNodeEmission"), t.nodes.new("ShaderNodeOutputMaterial")
    mp.inputs["Scale"].default_value = [(1, 1, 1), (1.7, 0.45, 1), (0.8, 1.3, 1), (1.3, 1.0, 1)][rarity]
    no.inputs["Scale"].default_value = [0.35, 0.9, 0.9, 1.3][rarity]
    no.inputs["Distortion"].default_value = [0.0, 0.6, 1.0, 1.6][rarity]
    no.inputs["Detail"].default_value = [0, 0, 0, 1][rarity]
    low = [0.85, 0.35, 0.16, 0.14][rarity]
    e = ra.color_ramp.elements
    e[0].position, e[0].color = 0.3, (*[c * low for c in color], 1)
    e[1].position, e[1].color = 0.72, (*[c * 0.75 + 0.25 for c in color], 1)
    e.new(0.55).color = (*color, 1)
    em.inputs["Strength"].default_value = gain
    for a, b in ((co.outputs["Object"], mp.inputs[0]), (mp.outputs[0], no.inputs["Vector"]), (no.outputs["Fac"], ra.inputs[0]),
                 (ra.outputs[0], em.inputs[0]), (em.outputs[0], out.inputs[0])):
        t.links.new(a, b)
    _mats[key] = m
    return m


def cyl_y(radius, depth, loc, mat, bevel=0.03, sides=40):
    ob = cyl(radius, depth, loc, mat, bevel, "z", sides)
    ob.rotation_euler = (math.pi / 2, 0, 0)
    return ob


def placed(build, matrix):
    """Baut am Ursprung und stellt das Gebaute an seinen Ort."""
    global at
    keep, before = at.copy(), set(bpy.data.objects)
    at = Vector((0, 0, 0))
    build()
    at = keep
    bpy.context.view_layer.update()
    for ob in set(bpy.data.objects) - before:
        ob.matrix_world = Matrix.Translation(at) @ matrix @ ob.matrix_world


# --- Riegel und Ampullen: +Y zum freien Ende, Ursprung = Steckerspitze -----------------------
def plug():
    box((WIDE, 0.75, 0.07), (0, 0.375, 0.035), principled("Platine2", (0.004, 0.03, 0.02), 0.0, 0.35, 0.6), 0.01)
    gold = principled("Kontakt", (1.0, 0.6, 0.2), 1.0, 0.2)
    for k in range(-5, 6):
        if k != 1:
            box((0.09, 0.4, 0.012), (k * 0.14, 0.2, 0.075), gold, 0.0)


def stamp():
    plug()
    green = glow("Zahl", lin((0.31, 0.98, 0.48)), 1.5)
    box((WIDE - 0.12, 3.8, 0.15), (0, 2.5, 0.145), principled("Onyx", (0.005, 0.005, 0.007), 0.0, 0.2, 1.0), 0.03)
    box((WIDE - 0.1, 0.08, 0.24), (0, LEN - 0.03, 0.12), green, 0.0)
    for x, y in ((0, 0), (1, 0), (-1, 0), (0, -1)):
        box((0.36, 0.36, 0.02), (x * 0.42, 2.4 + y * 0.42, 0.23), green, 0.0)
    text("+6", 0.75, (0, 3.2, 0.23), green)
    for x in (-0.15, 0.15):
        cyl(0.08, 0.03, (x, 4.05, 0.23), principled("Lampe", (0.9, 0.85, 0.75), emit=1.2), 0.0)


def ampoule(variant, word, color, rarity):
    plug()
    metal, light = hardware(rarity), glow(word, color, 2.0)
    gas = plasma(word, color, rarity)
    glass = film("Ampulle", (0.96, 0.98, 1.0), 0.0, 0.01)
    if variant == "A":
        # Rohr zwischen zwei Backen, das Zeichen auf der Kappe am freien Ende.
        box((WIDE - 0.1, 0.55, 0.34), (0, 0.9, 0.17), metal, 0.06)
        box((WIDE - 0.1, 1.5, 0.34), (0, LEN - 0.76, 0.17), metal, 0.06)
        box((WIDE - 0.36, 0.86, 0.03), (0, LEN - 0.56, 0.345), BLACK(), 0.01)
        text(word, 0.98, (0, LEN - 0.56, 0.37), light)
        for y in (1.2, 2.72):
            cyl_y(0.56, 0.16, (0, y, 0.42), metal, 0.03)
        cyl_y(0.36, 1.45, (0, 1.96, 0.42), gas, 0.12)
        cyl_y(0.52, 1.5, (0, 1.96, 0.42), glass, 0.08)
        box((WIDE - 0.1, 0.07, 0.36), (0, LEN - 0.02, 0.17), light, 0.0)
    elif variant == "B":
        # Flache Scheibe voller Licht, das Zeichen dunkel davor.
        for s in (-1, 1):
            box((0.13, 3.75, 0.32), (s * (WIDE * 0.5 - 0.1), 2.5, 0.16), metal, 0.04)
        box((WIDE - 0.1, 0.4, 0.32), (0, 0.8, 0.16), metal, 0.05)
        box((WIDE - 0.1, 0.16, 0.32), (0, LEN - 0.08, 0.16), metal, 0.05)
        box((WIDE - 0.32, 3.2, 0.2), (0, 2.62, 0.14), gas, 0.06)
        box((WIDE - 0.28, 3.25, 0.3), (0, 2.62, 0.17), glass, 0.08)
        text(word, 1.45, (0, 2.62, 0.34), principled("Dunkel", (0.004, 0.004, 0.006), 0.0, 0.4))
    else:
        # Schwarzglas, das Zeichen selbst ist die Neonröhre.
        box((WIDE - 0.1, 3.8, 0.2), (0, 2.5, 0.12), BLACK(), 0.05)
        box((WIDE - 0.08, 0.36, 0.3), (0, 0.8, 0.16), metal, 0.05)
        box((WIDE - 0.08, 0.2, 0.3), (0, LEN - 0.1, 0.16), metal, 0.05)
        text(word, 1.42, (0, 2.62, 0.3), glow(word, color, 3.0), 0.045)
        for s in (-1, 1):
            cyl_y(0.045, 2.9, (s * 0.7, 2.62, 0.26), gas, 0.0, 12)
        if rarity > 1:
            for y in (1.35, 3.9):
                box((1.1, 0.05, 0.05), (0, y, 0.27), gas, 0.02)
    if rarity == 3:
        for k in range(14):
            ball(0.028 + 0.012 * (k % 3), ((0.5 + 0.22 * (k * 0.37 % 1.0)) * (-1) ** k, 1.3 + (k * 0.61 % 1.0) * 1.8, 0.62 + (k * 0.23 % 1.0) * 0.5), glow(word, color, 3.0))


# --- Pakete: drei neutrale Ampullen ----------------------------------------------------------
def pack(variant, rarity):
    metal, edge = hardware(rarity), edge_light(rarity)
    black = bump(principled("Leder", (0.012, 0.012, 0.015), 0.0, 0.5, 0.2), 38, 0.35)
    gas, glass = plasma("neutral", WHITE, 1, 1.9), film("Ampulle", (0.96, 0.98, 1.0), 0.0, 0.01)
    if variant in ("A", "AB"):
        # Gestell: zwei Schienen klemmen drei Rohre, die Umrisse der Rohre sind die Silhouette.
        for s in (-1, 1):
            box((5.1, 0.62, 0.9), (0, s * 1.42, 0.45), metal, 0.1)
            box((5.14, 0.06, 0.94), (0, s * 1.09, 0.45), edge, 0.0)
        for x in (-1.65, 0, 1.65):
            if variant == "AB":
                box((1.2, 2.1, 0.3), (x, 0, 0.6), gas, 0.08)
                box((1.34, 2.15, 0.46), (x, 0, 0.62), glass, 0.1)
                continue
            cyl_y(0.42, 2.0, (x, 0, 0.56), gas, 0.14)
            cyl_y(0.66, 2.15, (x, 0, 0.6), glass, 0.1)
        box((5.0, 3.3, 0.1), (0, 0, 0.1), black, 0.02)
        shrine(rarity, (5.1, 3.4))
    elif variant == "B":
        # Acryl-Kassette: drei Scheiben aufgefächert.
        box((4.8, 3.3, 0.25), (0, 0, 0.125), black, 0.08)
        for i, x in enumerate((-0.6, 0.55, 1.7)):
            box((1.0, 2.5, 0.16), (x, 0, 0.42), gas, 0.05)
            for s in (-1, 1):
                box((1.06, 0.2, 0.3), (x, s * 1.3, 0.42), metal, 0.04)
        box((3.6, 3.1, 0.62), (0.62, 0, 0.5), film("Schale", (0.86, 0.93, 0.97), 0.0, 0.03), 0.12, 4)
        sleeve(rarity, -1.75, 1.05, (1, 3.3, 0.8))
        box((0.22, 3.34, 0.86), (2.4, 0, 0.43), metal, 0.05)
        shrine(rarity, (4.8, 3.3))
    else:
        # Leuchttafel: drei Phiolen als Neonkontur.
        box((4.8, 3.3, 0.7), (0, 0, 0.35), BLACK(), 0.12)
        neon = glow("neutral", WHITE, 2.4)
        for x in (-0.6, 0.5, 1.6):
            cu = bpy.data.curves.new("Phiole", "CURVE")
            cu.dimensions, cu.bevel_depth, cu.bevel_resolution = "3D", 0.05, 3
            pts = [(-.16, 1.05), (-.16, .55), (-.4, .2), (-.4, -.85), (-.25, -1.05), (.25, -1.05), (.4, -.85), (.4, .2), (.16, .55), (.16, 1.05)]
            sp = cu.splines.new("POLY")
            sp.points.add(len(pts) - 1)
            for p, (a, b) in zip(sp.points, pts):
                p.co = (a, b, 0, 1)
            sp.use_cyclic_u = True
            cu.materials.append(neon)
            ob = bpy.data.objects.new("Phiole", cu)
            ob.location = at + Vector((x, 0, 0.76))
            scene.collection.objects.link(ob)
            cyl(0.13, 0.06, (x, -0.45, 0.74), neon, 0.0)
        sleeve(rarity, -1.7, 1.05, (1, 3.3, 0.72))
        box((0.22, 3.34, 0.78), (2.4, 0, 0.39), metal, 0.05)
        shrine(rarity, (4.8, 3.3))


# --- Werkstatt -------------------------------------------------------------------------------
def store(variant):
    """Vier Lager-Plätze in echten Maßen: Stempel, dann drei Essenzen, die letzte herausgefahren."""
    lack, steel = principled("Pult", (0.012, 0.014, 0.02), 0.2, 0.3, 0.5), principled("Stahl", (0.4, 0.42, 0.47), 1.0, 0.3)
    tilt = Matrix.Rotation(math.radians(60), 4, "X")
    run = Vector((0, 0.5, math.sin(math.radians(60))))
    box((9.4, 2.7, 0.4), (0, 0.0, -0.2), lack, 0.03)
    for i in range(4):
        x = (i - 1.5) * 2.25
        box((2.18, 1.04, 0.03), (x, -0.55, 0.005), steel, 0.0)
        box((2.1, 0.96, 0.04), (x, -0.55, 0.01), BLACK(), 0.0)
        box((1.92, 0.5, 0.04), (x, 0.45, 0.005), steel, 0.0)
        box((1.84, 0.42, 0.05), (x, 0.45, 0.01), principled("Maul", (0.001, 0.001, 0.002), 0.0, 1.0), 0.0)
        out = 3.0 if i == 3 else 0.7
        origin = Vector((x, 0.45, 0.02)) - run * (LEN - out)
        if i == 0:
            placed(stamp, Matrix.Translation(origin) @ tilt)
            text("+6", 0.8, (x, -0.55, 0.04), glow("Zahl", lin((0.31, 0.98, 0.48)), 1.5))
            continue
        word, color, rarity = ESSENCES[(0, 1, 3)[i - 1]]
        placed(lambda: ampoule(variant, word, color, rarity), Matrix.Translation(origin) @ tilt)
        socket(variant, x, -0.55, 2.0, 0.86, word, color, rarity, 0.03)


def socket(variant, x, y, w, h, word, color, rarity, z):
    """Das Fenster einer Essenz (Lager und Bank): Licht hinter Glas, mittig das Zeichen."""
    if word == "":
        box((w, h, 0.05), (x, y, z), BLACK(), 0.02)
        return
    if variant == "C":
        text(word, h * 1.12, (x, y, z + 0.06), glow(word, color, 2.6), 0.026)
        return
    if variant == "A":
        side = w * 0.5 - 0.14
        for s in (-1, 1):
            cyl_y(0.1, h * 0.84, (x + s * side, y, z + 0.05), plasma(word, color, rarity), 0.03, 16)
        text(word, h * 1.02, (x, y, z + 0.04), glow(word, color, 2.0))
        return
    box((w, h, 0.05), (x, y, z), plasma(word, color, rarity, 1.5), 0.03)
    text(word, h * 1.02, (x, y, z + 0.05), principled("Dunkel", (0.004, 0.004, 0.006), 0.0, 0.4))


def bench(variant):
    """Der Kopf der Prägebank: Nummern, sechs Fassungen, die erste Reihe Würfelseiten."""
    box((12.7, 5.2, 0.4), (0, 0, -0.2), principled("Pult", (0.012, 0.014, 0.02), 0.2, 0.3, 0.5), 0.04)
    fill = [ESSENCES[0], None, ESSENCES[1], ESSENCES[2], None, ESSENCES[3]]
    ink = INK()
    for i, entry in enumerate(fill):
        x = (i - 2.5) * 2.07
        text(str(i + 1), 0.75, (x, 2.05, 0.02), ink)
        metal = hardware(entry[2]) if entry else principled("Leer", (0.1, 0.11, 0.13), 1.0, 0.4)
        box((1.92, 1.62, 0.12), (x, 0.7, 0.06), metal, 0.05)
        box((1.72, 1.42, 0.1), (x, 0.7, 0.09), BLACK(), 0.03)
        socket(variant, x, 0.7, 1.62, 1.32, *(entry if entry else ("", None, 0)), 0.13)
        rim = glow(entry[0], entry[1], 1.6) if entry else principled("Rand", (0.75, 0.78, 0.82), emit=0.8)
        box((1.8, 1.8, 0.1), (x, -1.35, 0.05), rim, 0.03)
        box((1.62, 1.62, 0.12), (x, -1.35, 0.06), BLACK(), 0.03)
        text("1", 1.1, (x, -1.35, 0.14), ink)


# --- Szene -----------------------------------------------------------------------------------
at = Vector((0, 0, 0))
big = principled("Titel", (0.9, 0.93, 1.0), emit=1.0)
if VIEW == "AMPULLEN":
    size, span = (1500, 1220), 19.0
    for row, v in enumerate(VARIANTS):
        y = (1 - row) * 5.4
        text(v, 1.8, (-8.0, y, 0.05), big)
        placed(stamp, Matrix.Translation((-5.4, y - LEN * 0.5, 0.05)))
        for i, (word, color, rarity) in enumerate(ESSENCES):
            placed(lambda: ampoule(v, word, color, rarity), Matrix.Translation((-2.2 + i * 2.9, y - LEN * 0.5, 0.05)))
elif VIEW == "THEKE":
    size, span = (1800, 960), 41.5
    for row, v in enumerate(VARIANTS + ["AB"]):
        y = (1.5 - row) * 5.2
        text(v, 1.9, (-18.6, y, 0.05), big)
        at = Vector((-14.4, y, 0))
        goods("material", 1)
        for r_ in range(4):
            at = Vector((-8.2 + r_ * 6.2, y, 0))
            pack(v, r_)
        at = Vector((-8.2 + 4 * 6.2, y, 0))
        goods("module", 2)
        at = Vector((0, 0, 0))
else:
    size, span = (1700, 1060), 26.5
    for row, v in enumerate(VARIANTS):
        y = (1 - row) * 5.75
        text(v, 1.9, (-12.4, y, 0.05), big)
        at = Vector((-6.4, y - 0.9, 0.4))
        store(v)
        at = Vector((5.8, y, 0.2))
        bench(v)
        at = Vector((0, 0, 0))
at = Vector((0, 0, 0))
if True:
    box((80, 60, 0.2), (0, 0, -0.1), bump(principled("Lack", (0.006, 0.007, 0.01), 0.0, 0.16, 0.6), 5, 0.015), 0.0)


def lamp(loc, dims, energy, color):
    data = bpy.data.lights.new("Licht", "AREA")
    data.shape, data.size, data.size_y, data.energy, data.color = "RECTANGLE", dims[0], dims[1], energy, color
    ob = bpy.data.objects.new("Licht", data)
    ob.location = loc
    ob.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(ob)


lamp((-6, 30, 13), (30, 5), 3000, (1.0, 0.95, 0.88))
lamp((0, -12, 20), (24, 8), 1800, (1.0, 0.97, 0.94))
scene.world = bpy.data.worlds.new("Welt")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.055, 0.07, 1)
cam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
cam.data.type, cam.data.ortho_scale = "ORTHO", span
cam.location = (0, -24, 56)
cam.rotation_euler = (Vector((0, 0, 0.3)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.collection.objects.link(cam)
scene.camera = cam
r = scene.render
r.engine = "CYCLES"
r.resolution_x, r.resolution_y, r.resolution_percentage = *size, N_PERCENT
c = scene.cycles
c.device, c.samples, c.use_denoising, c.denoiser = "CPU", N_SAMPLES, True, "OPENIMAGEDENOISE"
c.use_adaptive_sampling, c.adaptive_threshold = True, 0.05
c.max_bounces, c.transparent_max_bounces, c.transmission_bounces = 4, 10, 4
c.caustics_reflective = c.caustics_refractive = False
scene.view_settings.view_transform = "Filmic"
scene.view_settings.look = "Medium High Contrast"
scene.view_settings.exposure = 0.3
# Weicher Schein um das Licht, wie der Bloom im Spiel.
scene.use_nodes = True
nt = scene.node_tree
gl = nt.nodes.new("CompositorNodeGlare")
gl.glare_type, gl.quality, gl.threshold, gl.size, gl.mix = "FOG_GLOW", "HIGH", 1.0, 6, -0.75
nt.links.new(nt.nodes["Render Layers"].outputs[0], gl.inputs[0])
nt.links.new(gl.outputs[0], nt.nodes["Composite"].inputs[0])
r.filepath = OUT_PNG
bpy.ops.render.render(write_still=True)
