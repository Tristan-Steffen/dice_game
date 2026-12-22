"""MOCK-UP der ESSENZEN, Runde 2: flache Ampullen (passen in Lager und Leser, höchstens 0,34 dick), durch
die Flüssigkeit fließt, und die Prägebank mit einer liegenden Ampulle über jedem Würfel.
  blender -b -P tools/blender_essenz_liquid.py -- <ziel.png> <RIEGEL|LAGER|BANK> [samples] [prozent]
"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
_code = open(os.path.join(HERE, "blender_essenz_variants.py"), encoding="utf-8").read()
exec(_code.split("# --- Szene ----")[0])
DESIGNS = ["1", "2", "3", "4"]


def liquid(name, color, rarity, axis="y", gain=2.3):
    """Strömende Flüssigkeit: Schlieren längs der Achse, dunkler zum Rohrrand."""
    key = "Fluss_%s_%d_%s" % (name, rarity, axis)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    N, K = t.nodes.new, t.links.new
    co, mp, no, ra = N("ShaderNodeTexCoord"), N("ShaderNodeMapping"), N("ShaderNodeTexNoise"), N("ShaderNodeValToRGB")
    lw, ed, mu, em, out = N("ShaderNodeLayerWeight"), N("ShaderNodeValToRGB"), N("ShaderNodeMixRGB"), N("ShaderNodeEmission"), N("ShaderNodeOutputMaterial")
    along, cross = 0.55, 2.6
    mp.inputs["Scale"].default_value = {"x": (along, cross, cross), "y": (cross, along, cross), "z": (cross, cross, along), "uv": (7, 1.3, 1)}[axis]
    no.inputs["Scale"].default_value = 0.9 + 0.12 * rarity
    no.inputs["Distortion"].default_value = 0.4 + 0.3 * rarity
    no.inputs["Detail"].default_value = 1
    e = ra.color_ramp.elements
    e[0].position, e[0].color = 0.32, (*[c * (0.5, 0.3, 0.2, 0.16)[rarity] for c in color], 1)
    e[1].position, e[1].color = 0.7, (*[c * 0.72 + 0.28 for c in color], 1)
    e.new(0.52).color = (*color, 1)
    lw.inputs[0].default_value = 0.45
    ed.color_ramp.elements[0].color = (1, 1, 1, 1)
    ed.color_ramp.elements[1].color = (0.16, 0.16, 0.16, 1)
    ed.color_ramp.elements[1].position = 0.85
    mu.blend_type = "MULTIPLY"
    mu.inputs[0].default_value = 1.0
    K(co.outputs["UV" if axis == "uv" else "Object"], mp.inputs[0])
    K(mp.outputs[0], no.inputs["Vector"])
    K(no.outputs["Fac"], ra.inputs[0])
    K(lw.outputs["Facing"], ed.inputs[0])
    K(ra.outputs[0], mu.inputs[1])
    K(ed.outputs[0], mu.inputs[2])
    K(mu.outputs[0], em.inputs[0])
    em.inputs[1].default_value = gain
    K(em.outputs[0], out.inputs[0])
    _mats[key] = m
    return m


GLASS = lambda: film("Ampulle", (0.96, 0.98, 1.0), 0.0, 0.01)
SHINE = lambda: principled("Glanz", (1, 1, 1), emit=1.6)
DARK = lambda: principled("Dunkel", (0.004, 0.004, 0.006), 0.0, 0.4)
pale = lambda word, color: principled("Blase_" + word, tuple(c * 0.35 + 0.65 for c in color), emit=1.9)


def bubbles(word, color, spots, z):
    for x, y, r_ in spots:
        ball(r_, (x, y, z), pale(word, color))


def collar(y, width, metal, height=0.34, depth=0.2):
    """Metallkragen mit Rille, wie an der Ampulle."""
    box((width, depth, height), (0, y, height * 0.5), metal, 0.05)
    box((width + 0.03, 0.035, height + 0.02), (0, y, height * 0.5), principled("Rille", (0.03, 0.03, 0.035), 1.0, 0.4), 0.0)


def tube_curve(points, radius, mat, z):
    cu = bpy.data.curves.new("Rohr", "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.resolution_u, cu.use_fill_caps = "3D", radius, 5, 14, True
    sp = cu.splines.new("NURBS")
    sp.points.add(len(points) - 1)
    for p, (a, b) in zip(sp.points, points):
        p.co = (a, b, 0, 1)
    sp.use_endpoint_u, sp.order_u = True, 3
    cu.materials.append(mat)
    ob = bpy.data.objects.new("Rohr", cu)
    ob.location = at + Vector((0, 0, z))
    scene.collection.objects.link(ob)


def outline(half, y0, y1, neck, inset=0.0):
    """Umriß einer flachen Ampulle: Bauch, Hals, Bauch (neck = halbe Halsbreite)."""
    pts, steps = [], 28
    for i in range(steps + 1):
        s = i / steps
        dip = math.exp(-((s - 0.30) / 0.10) ** 2)
        ends = min(1.0, (min(s, 1 - s) * 9 + 0.55))
        pts.append(((half * ends - (half - neck) * dip) - inset, y0 + inset + (y1 - y0 - 2 * inset) * s))
    return pts + [(-x, y) for x, y in reversed(pts)]


def flask(design, word, color, rarity):
    plug()
    metal, flow, glass, light = hardware(rarity), liquid(word, color, rarity), GLASS(), glow(word, color, 2.0)
    top = LEN - 0.1
    if design == "1":
        # Flachampulle: ein breites Rohr zwischen zwei Kragen, das Zeichen dunkel in der Flüssigkeit.
        box((WIDE - 0.1, 0.35, 0.3), (0, 0.78, 0.15), metal, 0.05)
        collar(1.06, WIDE - 0.3, metal)
        collar(LEN - 0.12, WIDE - 0.1, metal)
        box((WIDE - 0.5, 2.95, 0.22), (0, 2.65, 0.16), flow, 0.105, 6)
        box((WIDE - 0.3, 3.05, 0.32), (0, 2.65, 0.17), glass, 0.15, 6)
        box((0.045, 2.5, 0.01), (-0.5, 2.7, 0.33), SHINE(), 0.0)
        bubbles(word, color, [(0.36, 3.85, 0.06), (0.22, 3.62, 0.04), (0.42, 3.45, 0.035), (-0.3, 1.6, 0.05), (0.1, 1.4, 0.035), (0.38, 1.75, 0.04)], 0.27)
        text(word, 1.35, (0, 2.6, 0.345), DARK())
    elif design == "2":
        # Schlange: ein Glasrohr windet sich durch Schwarzglas zum Stecker, das Zeichen auf der Kappe.
        box((WIDE - 0.1, 3.8, 0.14), (0, 2.5, 0.08), BLACK(), 0.04)
        box((WIDE - 0.1, 0.35, 0.3), (0, 0.78, 0.15), metal, 0.05)
        box((WIDE - 0.1, 0.16, 0.32), (0, LEN - 0.08, 0.16), metal, 0.05)
        w = 0.72
        pts = [(0.48, 4.3), (0.48, 3.9), (0.48, 3.62), (w, 3.4), (-w, 3.4), (-w, 2.92), (w, 2.92)]
        pts = [(-0.5, 4.3), (-0.5, 3.98), (-0.5, 3.85), (0.62, 3.85), (0.62, 3.4), (-0.62, 3.4), (-0.62, 2.95), (-0.62, 1.95),
               (-0.62, 1.55), (0.62, 1.55), (0.62, 1.15), (0, 1.15), (0, 0.9)]
        tube_curve(pts, 0.105, liquid(word, color, rarity, "uv"), 0.2)
        tube_curve(pts, 0.15, glass, 0.2)
        text(word, 1.2, (0.12, 2.48, 0.16), light)
    elif design == "3":
        # Drillingsrohr: drei schlanke Rohre zwischen Kragen, davor die Zeichenplatte.
        box((WIDE - 0.1, 0.35, 0.3), (0, 0.78, 0.15), metal, 0.05)
        collar(1.06, WIDE - 0.1, metal)
        collar(LEN - 0.12, WIDE - 0.1, metal)
        for x in (-0.5, 0, 0.5):
            cyl_y(0.15, 3.0, (x, 2.65, 0.17), liquid(word, color, rarity, "z"), 0.03, 24)
            cyl_y(0.215, 3.05, (x, 2.65, 0.17), glass, 0.02, 24)
            box((0.03, 2.8, 0.01), (x - 0.08, 2.65, 0.375), SHINE(), 0.0)
        box((WIDE - 0.1, 1.1, 0.36), (0, 2.45, 0.19), metal, 0.05)
        box((WIDE - 0.3, 0.9, 0.03), (0, 2.45, 0.375), BLACK(), 0.01)
        text(word, 1.08, (0, 2.45, 0.4), light)
    else:
        # Phiole mit Hals: oben der Vorrat, durch den Hals läuft er in den Stecker.
        box((WIDE - 0.1, 3.8, 0.07), (0, 2.5, 0.04), BLACK(), 0.02)
        box((WIDE - 0.1, 0.35, 0.3), (0, 0.78, 0.15), metal, 0.05)
        collar(LEN - 0.12, WIDE - 0.1, metal)
        plate(outline(0.74, 0.95, LEN - 0.2, 0.2, 0.09), 0.2, (0, 0, 0.09), flow, 0.09)
        plate(outline(0.74, 0.95, LEN - 0.2, 0.2), 0.28, (0, 0, 0.07), glass, 0.1)
        box((0.66, 0.24, 0.36), (0, 0.95 + 0.3 * (LEN - 1.15), 0.18), metal, 0.05)
        box((0.045, 1.5, 0.01), (-0.54, 3.2, 0.355), SHINE(), 0.0)
        bubbles(word, color, [(0.42, 3.95, 0.06), (0.25, 3.8, 0.04), (0.45, 3.7, 0.035), (-0.2, 1.35, 0.05), (0.2, 1.2, 0.04), (0.05, 1.45, 0.03)], 0.27)
        text(word, 1.2, (0, 3.12, 0.36), DARK())


def shelf(design):
    """Vier Lager-Plätze in echten Maßen, der letzte herausgefahren."""
    lack, steel = principled("Pult", (0.012, 0.014, 0.02), 0.2, 0.3, 0.5), principled("Stahl", (0.4, 0.42, 0.47), 1.0, 0.3)
    tilt = Matrix.Rotation(math.radians(60), 4, "X")
    run = Vector((0, 0.5, math.sin(math.radians(60))))
    box((9.4, 2.7, 0.4), (0, 0, -0.2), lack, 0.03)
    for i in range(4):
        x = (i - 1.5) * 2.25
        box((2.18, 1.04, 0.03), (x, -0.55, 0.005), steel, 0.0)
        box((2.1, 0.96, 0.04), (x, -0.55, 0.01), BLACK(), 0.0)
        box((1.92, 0.5, 0.04), (x, 0.45, 0.005), steel, 0.0)
        box((1.84, 0.42, 0.05), (x, 0.45, 0.01), principled("Maul", (0.001, 0.001, 0.002), 0.0, 1.0), 0.0)
        origin = Vector((x, 0.45, 0.02)) - run * (LEN - (3.0 if i == 3 else 0.7))
        if i == 0:
            placed(stamp, Matrix.Translation(origin) @ tilt)
            text("+6", 0.8, (x, -0.55, 0.04), glow("Zahl", lin((0.31, 0.98, 0.48)), 1.5))
            continue
        word, color, rarity = ESSENCES[(0, 1, 3)[i - 1]]
        placed(lambda: flask(design, word, color, rarity), Matrix.Translation(origin) @ tilt)
        lying(x, -0.55, 0.05, 1.96, 0.36, word, color, rarity, 1.0)


def lying(x, y, z, length, radius, word, color, rarity, fill, sign=True):
    """Die liegende Ampulle der Bank und des Lager-Fensters: Glasrohr zwischen Kragen, das Zeichen darauf."""
    metal = hardware(rarity) if word else principled("Leer", (0.1, 0.11, 0.13), 1.0, 0.4)
    cz = z + radius
    for s in (-1, 1):
        cyl(radius * 1.1, length * 0.11, (x + s * length * 0.445, y, cz), metal, 0.03, "x")
    inner = length * 0.78
    if word and fill > 0:
        cyl(radius * 0.8, inner * fill, (x - inner * (1 - fill) * 0.5, y, cz), liquid(word, color, rarity, "z"), 0.05, "x")
        for k in range(3):
            bx = x - inner * 0.5 + inner * fill * (0.72 + 0.09 * k)
            ball(radius * (0.13 - 0.02 * k), (bx, y + radius * (0.42 - 0.14 * k), cz + radius * 0.72), pale(word, color))
    cyl(radius, length * 0.8, (x, y, cz), GLASS(), 0.02, "x")
    box((length * 0.7, radius * 0.07, 0.01), (x, y + radius * 0.55, cz + radius * 0.88), SHINE() if word else principled("GlanzMatt", (0.3, 0.32, 0.36), emit=0.6), 0.0)
    if word and sign and fill >= 1:
        text(word, radius * 1.85, (x, y - radius * 0.43, cz + radius + 0.02), DARK())


def die_column(x, y, color, name, share):
    """Zwei Würfelseiten; share = so weit ist die Flüssigkeit im Kantenrahmen gelaufen (von oben)."""
    ink, white = INK(), principled("Rand", (0.75, 0.78, 0.82), emit=0.8)
    for row in range(2):
        cy = y - row * 2.05
        part = min(1.0, max(0.0, share * 2 - row))
        box((1.8, 1.8, 0.1), (x, cy, 0.05), white if part < 1 else glow(name, color, 1.7), 0.03)
        if 0 < part < 1:
            box((1.82, 1.8 * part, 0.12), (x, cy + 0.9 * (1 - part), 0.055), glow(name, color, 1.7), 0.02)
        box((1.6, 1.6, 0.14), (x, cy, 0.07), BLACK(), 0.03)
        text(str(row + 1), 1.1, (x, cy, 0.16), ink)


def press(mode):
    """Kopf der Prägebank. ruhe = sechs Würfel; fuellen = EIN Würfel in sechs Schritten."""
    box((12.7, 7.0, 0.4), (0, 0, -0.2), principled("Pult", (0.012, 0.014, 0.02), 0.2, 0.3, 0.5), 0.04)
    rest = [ESSENCES[0], None, ESSENCES[1], ESSENCES[2], None, ESSENCES[3]]
    # Füllstand der Ampulle, Anteil des Kantenrahmens.
    steps = [(0.0, 0.0), (0.35, 0.0), (0.75, 0.0), (1.0, 0.3), (1.0, 0.75), (1.0, 1.0)]
    for i in range(6):
        x = (i - 2.5) * 2.07
        entry, fill, share = rest[i], 1.0, 1.0
        if mode == "fuellen":
            entry, (fill, share) = ESSENCES[1], steps[i]
        else:
            text(str(i + 1), 0.72, (x, 2.95, 0.02), INK())
        word, color, rarity = entry if entry else ("", None, 0)
        if fill == 0:
            word = ""
        box((1.94, 1.5, 0.08), (x, 1.75, 0.04), principled("Wanne", (0.004, 0.005, 0.008), 0.2, 0.3, 0.6), 0.04)
        # Der Stutzen: von der Ampulle in den Rahmen des Würfels.
        on = word != "" and share > 0
        for s in (-1, 1):
            box((0.16, 0.62, 0.1), (x + s * 0.82, 1.12, 0.09), glow(word, color, 1.7) if on else principled("Rille", (0.03, 0.03, 0.035), 1.0, 0.4), 0.03)
        lying(x, 1.78, 0.08, 1.9, 0.52, word, color, rarity, fill)
        die_column(x, -0.05, color, word, share if word else 0.0)


at = Vector((0, 0, 0))
big = principled("Titel", (0.9, 0.93, 1.0), emit=1.0)
if VIEW == "RIEGEL":
    span = 25.6
    for k, d in enumerate(DESIGNS):
        ox, y = (-5.4, 7.5)[k % 2], (2.75, -2.75)[k // 2]
        text(d, 1.7, (ox - 6.2, y, 0.05), big)
        for i, (word, color, rarity) in enumerate(ESSENCES):
            placed(lambda: flask(d, word, color, rarity), Matrix.Translation((ox - 4.0 + i * 2.6, y - LEN * 0.5, 0.05)))
    size = (1700, 760)
elif VIEW == "LAGER":
    size, span = (1600, 760), 24.5
    for k, d in enumerate(DESIGNS):
        ox, y = (-5.7, 6.3)[k % 2], (2.0, -3.9)[k // 2]
        text(d, 1.6, (ox - 5.6, y, 0.05), big)
        at = Vector((ox, y, 0.4))
        shelf(d)
        at = Vector((0, 0, 0))
else:
    size, span = (1300, 1420), 13.6 * 1420 / 1300
    for k, mode in enumerate(("ruhe", "fuellen")):
        at = Vector((0, (3.9, -3.7)[k], 0.2))
        press(mode)
    at = Vector((0, 0, 0))
box((80, 60, 0.2), (0, 0, -0.1), bump(principled("Lack", (0.006, 0.007, 0.01), 0.0, 0.16, 0.6), 5, 0.015), 0.0)
exec("def lamp(" + _code.split("\ndef lamp(")[1])
