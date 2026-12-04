"""Fumble: ENTWÜRFE für die WALZE der Werkstatt (2026-12-04).
  a - LACK-ROTOR: ein Körper aus Klavierlack, je Seite dieselbe gefräste Mulde mit Roségold-Einlage,
      die Sorte nur als Lichtkante; Stahlscheiben zwischen den Scheiben, Achse in Lagerböcken
  b - INDEXER: gebürsteter Graphit mit breiter Fase, Messing-Rastringe mit Teilung, eine Rastscheibe
      am Ende - ein gedrehtes Maschinenteil
  c - PORTAL-LESEKOPF: Körper wie A, hinter dem Graben eine Schiene mit EINEM Lesekopf je Scheibe;
      geparkt steht er auf, beim Lesen klappt er flach auf die Karte, seine LED in der Sortenfarbe
Gemeinsam: leer liegt die Mulde OBEN (nicht auf Kante), gesperrt deckt eine Haube, der Graben trägt eine
Stahlfase mit EINER Lichtlinie, die Nummern sind in eine Stahlleiste graviert.
Welt-Maße wie im Spiel: Karte 5,18 × 3,46, Scheibe 5,49 lang, Vierkant 3,88.

Aufruf (kopflos):
  blender -b -P tools/blender_drum_variants.py -- <ausgabe-ordner> [job,...]
Jobs: a_spiel, a_nah, b_spiel, b_nah, c_spiel, c_nah, vergleich.
Achsen: X = Achse = Bild-rechts, Y = Bild-oben, Z = Höhe, Tisch Z = 0.
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms
import blender_chip_screens as cs
import blender_luck_variants as lv

led = dm.led
S = 0.1
CARD = (5.18, 3.46)
L = CARD[0] * 1.06
SIDE = CARD[1] * 1.12
GAP = 0.36
PITCH = L + GAP
N = 6
TOP = 0.12
dm.HEX["amber"] = "#ffb347"
dm.HEX["cyan"] = "#5fe3ff"
dm.HEX["sonder"] = "#b39dff"
SORTS = ["zahl", "material", "rune", "sonder"]
GLB = {"zahl": ("data_punch_card", 0.131), "material": ("data_cassette", 0.42),
       "rune": ("data_rune_stone", 0.42), "sonder": ("data_service_module", 0.243)}
# Scheibe i: (Inhalt, Sorte) - Inhalt "karte", "leer" oder "zu".
SLOTS = [("karte", "zahl"), ("karte", "material"), ("karte", "rune"), ("karte", "sonder"),
         ("leer", "zahl"), ("zu", "zahl")]
READING = 0
NET = [[-1, 1, -1, -1], [3, 0, 2, 5], [-1, 4, -1, -1]]
ASSET = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "hardware")


def m_rose():
    return led.mat("Rose", (0.93, 0.6, 0.5), 1.0, 0.22)


def m_brass():
    return led.mat("Messing", (0.8, 0.58, 0.26), 1.0, 0.28)


def m_graphite():
    return led.mat("Graphit", (0.045, 0.047, 0.053), 0.85, 0.36)


def m_pocket():
    return led.mat("Muldengrund", (0.006, 0.007, 0.01), 0.0, 0.55)


def pivot(r, name, loc, rot):
    p = cs.root(name)
    p.parent = r
    p.location = loc
    p.rotation_euler = rot
    return p


def slice_x(i):
    return (i - (N - 1) * 0.5) * PITCH


def total():
    return N * PITCH - GAP


# --- Karten -------------------------------------------------------------------------------------

def card(r, sort, x, z, dim=False):
    """Das echte Spiel-Modell der Sorte, flach, dazu ein Netz aus leuchtenden Zellen."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ASSET, GLB[sort][0] + ".glb"))
    holder = pivot(r, "Karte_%s_%.1f" % (sort, x), (x, 0, z), (0, 0, 0))
    for o in set(bpy.data.objects) - before:
        if o.parent is None:
            o.parent = holder
            o.scale = (3.2, 3.2, 3.2)
        if o.type == "MESH":
            for m in o.data.materials:
                if m and m.name.split("_")[0].split(".")[0] in ("Kern", "Saum", "Druck"):
                    p = m.node_tree.nodes.get("Principled BSDF")
                    if p:
                        p.inputs["Emission"].default_value = p.inputs["Base Color"].default_value
                        p.inputs["Emission Strength"].default_value = 0.6 if dim else 1.6
    c = 0.62
    top = GLB[sort][1] + 0.012
    cells, rims = [], []
    for row, line in enumerate(NET):
        for col, v in enumerate(line):
            if v < 0:
                continue
            cx, cy = (col - 1.5) * c, (1 - row) * c
            cells.append((cx, cy, top, c - 0.06, c - 0.06, 0.01))
            rims += cs.ring_items(cx, cy, c - 0.06, c - 0.06, c - 0.14, c - 0.14, top + 0.008, 0.012)
    cs.boxes(holder, "Netzgrund", cells, m_pocket())
    cs.boxes(holder, "Netzsaum", rims, dm.glow(sort, 0.5 if dim else 1.8))


# --- Scheiben -----------------------------------------------------------------------------------

def face_items(sort, lit, inlay, light_w=0.07):
    """Was auf jeder Seite liegt, in Seiten-Koordinaten (+Z = die Seite)."""
    h = SIDE * 0.5
    pw, ph = L - 0.36, SIDE - 0.42
    pocket = [(0, 0, h + 0.004, pw, ph, 0.012)]
    ring = cs.ring_items(0, 0, pw + 0.12, ph + 0.12, pw + 0.02, ph + 0.02, h + 0.006, 0.014)
    light = [(0, h - 0.1, h + 0.012, pw - 0.4, light_w, 0.012)]
    return pocket, ring, light


def dress_faces(sp, top_sort, state, inlay_mat):
    for k in range(4):
        sort = SORTS[(SORTS.index(top_sort) + k) % 4]
        f = pivot(sp, "Seite%d" % k, (0, 0, 0), (k * math.pi * 0.5, 0, 0))
        pocket, ring, light = face_items(sort, k == 0, inlay_mat)
        up = k == 0
        floor_mat = m_pocket()
        if up and state == "leer":
            floor_mat = led.mat("LeerGrund", (0.02, 0.07, 0.085), 0.0, 0.4, 0.35)
        cs.boxes(f, "Mulde", pocket, floor_mat)
        cs.boxes(f, "Einlage", ring, inlay_mat)
        above = k == 1
        e = 2.2 if (above and state == "karte") else (0.9 if above and state == "leer" else 0.1)
        key = "cyan" if (above and state == "leer") else SORTS[(SORTS.index(top_sort) + k - 1) % 4]
        if state == "zu":
            key, e = "amber", (0.5 if above else 0.06)
        cs.boxes(f, "Lichtkante", light, dm.glow(key, e))


def body_a(sp):
    o = pivot(sp, "Koerper", (0, 0, 0), (0, math.pi * 0.5, 0))
    led.rounded_box(o, "Lack", (SIDE, SIDE, L), (0, 0, 0),
                    led.mat("LackRotor", (0.022, 0.023, 0.03), 0.0, 0.07, clearcoat=1.0), 0.2, 0.04, 6)


def body_b(sp):
    o = pivot(sp, "Koerper", (0, 0, 0), (0, math.pi * 0.5, 0))
    b = led.chamfer_box(o, "Graphit", (SIDE, SIDE, L), (0, 0, 0), m_graphite(), 0.0, 0.05)
    m = b.modifiers.new("Laengsfase", "BEVEL")
    m.limit_method = "WEIGHT"
    m.width = 0.36
    m.segments = 1
    b.modifiers.move(len(b.modifiers) - 1, 0)


def hood(sp, i):
    h = SIDE * 0.5
    led.rounded_box(sp, "Haube", (L - 0.14, SIDE - 0.14, 0.1), (0, 0, h + 0.05), lv.m_lack(), 0.1, 0.02, 4)
    cs.boxes(sp, "HaubenRand", cs.ring_items(0, 0, L - 0.3, SIDE - 0.3, L - 0.42, SIDE - 0.42, h + 0.106, 0.012),
             dm.glow("amber", 0.9))
    stripes = [(-L * 0.5 + 0.55 + k * 0.32, 0, h + 0.104, 0.14, SIDE - 0.6, 0.01) for k in range(3)]
    stripes += [(L * 0.5 - 0.55 - k * 0.32, 0, h + 0.104, 0.14, SIDE - 0.6, 0.01) for k in range(3)]
    cs.boxes(sp, "Warnstreifen", stripes, dm.glow("amber", 0.35))
    cs.text(sp, "FREISCHALTEN", 0, 0.32, h + 0.11, 0.42, dm.glow("amber", 1.2))
    cs.text(sp, "%d ENERGIE" % (i - 2), 0, -0.4, h + 0.11, 0.6, dm.glow("amber", 2.0))


def drum(r, variant):
    axis_z = TOP - SIDE * 0.5
    inlay = m_rose() if variant != "b" else m_brass()
    for i, (state, sort) in enumerate(SLOTS):
        x = slice_x(i)
        sp = pivot(r, "Scheibe%d" % i, (x, 0, axis_z), (0, 0, 0))
        (body_b if variant == "b" else body_a)(sp)
        dress_faces(sp, sort, state, inlay)
        if state == "karte":
            card(r, sort, x, TOP + 0.016, dim=False)
        elif state == "zu":
            hood(sp, i)
    # Abstandsscheiben, Achse, Lagerböcke.
    ends = [slice_x(0) - L * 0.5 - GAP * 0.5, slice_x(N - 1) + L * 0.5 + GAP * 0.5]
    for i in range(N + 1):
        x = slice_x(0) - L * 0.5 - GAP * 0.5 + i * PITCH
        p = pivot(r, "Distanz%d" % i, (x, 0, axis_z), (0, math.pi * 0.5, 0))
        if variant == "b":
            dm.cyl(p, "Rastring", SIDE * 0.6, GAP * 0.85, (0, 0, 0), m_brass(), 96)
            ticks = []
            for k in range(24):
                a = k * math.tau / 24
                rr = SIDE * 0.6
                ticks.append((math.cos(a) * rr, math.sin(a) * rr, 0, 0.06 if k % 6 else 0.12,
                              0.06 if k % 6 else 0.12, GAP * 0.9))
            cs.boxes(p, "Teilung", ticks, lv.m_mulde())
        else:
            dm.cyl(p, "Distanz", SIDE * 0.53, GAP * 0.6, (0, 0, 0), cs.m_steel(), 96)
            dm.cyl(p, "DistanzKante", SIDE * 0.535, GAP * 0.12, (0, 0, 0), dm.glow("cyan", 0.25), 96)
    for s, x in ((-1, ends[0]), (1, ends[1])):
        p = pivot(r, "Achse%d" % s, (x + s * 0.7, 0, axis_z), (0, math.pi * 0.5, 0))
        dm.cyl(p, "Welle", 0.42, 1.6, (0, 0, 0), cs.m_steel(), 48)
        bx = x + s * 1.25
        led.rounded_box(r, "Lagerbock%d" % s, (1.0, SIDE * 0.9, axis_z + SIDE * 0.5 + 0.6 + 0.3),
                        (bx, 0, (axis_z - SIDE * 0.5 - 0.6 + TOP - 0.2) * 0.5 + 0.05), lv.m_lack(), 0.12, 0.04, 4)
        q = pivot(r, "Lager%d" % s, (bx, 0, axis_z), (0, math.pi * 0.5, 0))
        dm.cyl(q, "Lagerring", 0.75, 1.06, (0, 0, 0), m_brass() if variant == "b" else cs.m_steel(), 64)
        if variant == "b" and s > 0:
            dm.cyl(q, "Rastscheibe", SIDE * 0.66, 0.24, (0, 0, -0.66), m_brass(), 8)
            cs.boxes(r, "Klinke", [(bx - 0.2, 0, axis_z + SIDE * 0.66 + 0.1, 0.3, 0.4, 0.3)], cs.m_steel())
    if variant == "c":
        gantry(r)


def gantry(r):
    """Schiene hinter dem Graben, je Scheibe ein Lesekopf am Scharnier."""
    y0 = SIDE * 0.5 + 1.05
    cs.boxes(r, "Schiene", [(0, y0, 0.3, total() + 1.0, 0.5, 0.6)], cs.m_steel())
    cs.boxes(r, "SchienenNut", [(0, y0 - 0.26, 0.42, total() + 0.8, 0.02, 0.08)], dm.glow("cyan", 0.6))
    for i, (state, sort) in enumerate(SLOTS):
        x = slice_x(i)
        cs.boxes(r, "Wagen%d" % i, [(x, y0, 0.72, 1.5, 0.7, 0.3)], lv.m_lack())
        down = i == READING
        hinge_z = 0.9
        ang = 0.0 if down else math.radians(-82)
        p = pivot(r, "Kopf%d" % i, (x, y0 - 0.35, hinge_z), (ang, 0, 0))
        reach = y0 - 0.35 - 0.2
        top = TOP + 0.016 + (GLB[sort][1] if state == "karte" else 0.0)
        drop = hinge_z - top - 0.2
        cs.boxes(p, "Arm", [(0, -reach * 0.5, 0, 1.1, reach, 0.14)], cs.m_steel())
        cs.boxes(p, "Kopf", [(0, -reach + 0.35, -drop * 0.5, 1.4, 0.5, drop)], lv.m_lack())
        lit = state == "karte"
        e = 2.6 if down else (1.0 if lit else 0.08)
        key = sort if state != "zu" else "amber"
        cs.boxes(p, "KopfLED", [(0, -reach + 0.09, -drop * 0.5, 1.2, 0.02, 0.08)], dm.glow(key, e))
        if down:
            cs.boxes(p, "Abtaster", [(0, -reach + 0.35, -drop - 0.01, 1.3, 0.4, 0.02)], dm.glow(sort, 1.6))


# --- Graben -------------------------------------------------------------------------------------

def trench(r, variant):
    """Vorn offener als hinten: die Vorderseite der Scheiben und die Distanzscheiben lesen mit."""
    w = total() + 3.6
    front, back = SIDE * 0.5 + 1.6, SIDE * 0.5 + 0.25
    d = front + back
    cy = (back - front) * 0.5
    depth = SIDE + 0.7
    cs.boxes(r, "Deck", cs.ring_items(0, cy, w + 120, d + 80, w, d, -0.06, 0.12), lv.m_pcb())
    cs.boxes(r, "Wand", cs.ring_items(0, cy, w, d, w - 0.2, d - 0.2, -depth * 0.5, depth), lv.m_mulde())
    cs.boxes(r, "Boden", [(0, cy, -depth, w, d, 0.05)], lv.m_mulde())
    cs.boxes(r, "Fase", cs.ring_items(0, cy, w + 0.5, d + 0.5, w, d, 0.03, 0.06), cs.m_steel())
    cs.boxes(r, "Lichtlinie", cs.ring_items(0, cy, w - 0.02, d - 0.02, w - 0.2, d - 0.2, -0.25, 0.04),
             dm.glow("cyan", 0.9))
    d = back * 2.0
    # Nummernleiste hinten: Stahl, gravierte Ziffern, ein Fenster je Scheibe.
    ny = d * 0.5 + (2.3 if variant == "c" else 0.75)
    cs.boxes(r, "Nummernleiste", [(0, ny, 0.04, total(), 0.9, 0.08)], led.mat("StahlMatt", (0.3, 0.31, 0.34), 1.0, 0.45))
    for i, (state, sort) in enumerate(SLOTS):
        x = slice_x(i)
        cs.text(r, "%d" % (i + 1), x - 0.5, ny, 0.082, 0.62, lv.m_mulde())
        key, e = (sort, 2.0) if state == "karte" else (("cyan", 0.8) if state == "leer" else ("amber", 0.5))
        cs.boxes(r, "Fenster%d" % i, [(x + 0.45, ny, 0.082, 0.9, 0.22, 0.01)], dm.glow(key, e))


VARIANTS = {"a": "A · LACK-ROTOR", "b": "B · INDEXER", "c": "C · PORTAL-LESEKOPF"}


def unit(key, y=0.0):
    r = cs.root("Walze_" + key)
    trench(r, key)
    drum(r, key)
    r.location = (0, y, 0.001)
    r.scale = (S, S, S)
    return r


def clean_stage():
    cam, aim = lv.stage()
    for o in bpy.data.objects:
        mats = getattr(o.data, "materials", None) if o.data is not None else None
        if o.type == "MESH" and mats and mats[0] is not None and mats[0].name == "Platine":
            o.hide_render = True
    return cam, aim


def run(job, out):
    cam, aim = clean_stage()
    path = os.path.join(out, job + ".png")
    if job == "vergleich":
        for k, key in enumerate("abc"):
            y = (1 - k) * 0.95
            unit(key, y)
            ms.label(VARIANTS[key], -2.3, y + 0.02, 0.075)
        lv.shoot(cam, aim, path, (-0.25, -0.05, -0.1), (-0.25, -4.8, 5.4), 40)
        return
    key, kind = job.split("_")
    unit(key)
    ms.label(VARIANTS[key], 0, -0.62, 0.1)
    if kind == "spiel":
        lv.shoot(cam, aim, path, (0, -0.02, -0.12), (0, -3.3, 2.5), 40)
    else:
        lv.shoot(cam, aim, path, (-0.95, 0.0, -0.12), (-0.45, -2.0, 0.95), 45)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    jobs = ["%s_%s" % (k, v) for k in VARIANTS for v in ("spiel", "nah")] + ["vergleich"]
    if len(argv) > 1:
        jobs = argv[1].split(",")
    for job in jobs:
        run(job, out)
    print("ok")
