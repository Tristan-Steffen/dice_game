"""Fumble: exportiert die HÜLLEN der vier Datenträger (Welle 3, 2026-11-18) nach
assets/models/hardware/ - data_punch_card.glb, data_crystal.glb, data_rune_stone.glb,
data_service_module.glb. Vorbild ist tools/blender_data_media_set.py (der Kristall seit dem 2026-12-05 nach
tools/blender_material_medium_variants.py); dies ist die Fassung OHNE
Inhalt: kein Netz, keine Werte, keine Runen, kein Text. Das Netz backt Godot (StampNetOven).

Aufruf (kopflos):
  blender -b -P tools/blender_data_media_export.py -- <ausgabe-ordner> [render <bild-ordner>]

Achsen: X = Länge (Kopf -X, Fuß +X), Y = Breite, Z = Höhe, Ursprung = Mitte der Grundfläche.
Der Umriß ist der der liegenden Karte (1,62 x 1,08), das Netz-Feld liegt GENAU wie im Spiel
(DataCellView: Mitte 0,0486 zum Kopf, Zelle 0,2924, Teilung 0,3216, Querbalken in Reihe 2
vom Kopf). Jedes Objekt heißt nach seiner ROLLE (Koerper, Kern, Saum, Druck, Metall, Dunkel,
Glanz, Ton, Hell, Band, Kerbe, Glas, Spiegel, Facette); je Rolle wird EIN Netz exportiert, Godot gibt die Materialien nach dem Namen.
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_card_cassette_led as led
import blender_data_media as dm

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else "assets/models/hardware"
RENDER = ARGS[2] if len(ARGS) > 2 and ARGS[1] == "render" else ""

L, W = 1.62, 1.08
C = 1.08 * (1.0 - 2.0 * 0.0668) / 3.2   # Zelle wie DataCellView.net_size()
P = C * 1.1                              # Teilung samt Fuge
NX = -1.62 * (0.135 - 0.075) * 0.5       # Netz-Mitte, zum Kopf verschoben
ARM = [NX - (1.5 - k) * P for k in range(4)]
CELLS = [(x, 0.0) for x in ARM] + [(ARM[1], P), (ARM[1], -P)]
FREE = [(ARM[0], P), (ARM[0], -P), (ARM[2], P), (ARM[2], -P), (ARM[3], P), (ARM[3], -P)]
NET_HX, NET_HY = 2.15 * C, 1.6 * C
ROLES = ("Koerper", "Kern", "Saum", "Druck", "Metall", "Dunkel", "Glanz", "Ton", "Hell", "Band",
         "Kerbe", "Bahn", "Pad", "Keramik", "Schrift", "Gold", "Rose", "Glas", "Spiegel",
         "Facette")
LIFT = 0.0015


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    led._mats.clear()
    led.base_materials()


def mats(key):
    """Vorschau-Materialien je Rolle; Godot ersetzt sie alle."""
    glow = dm.col(key)
    return {
        "Kern": led.mat("Kern_" + key, glow, 0.0, 0.3, 2.4),
        "Saum": led.mat("Saum_" + key, glow, 0.0, 0.3, 1.5),
        "Druck": led.mat("Druck_" + key, glow, 0.0, 0.6, 0.12),
        "Metall": led.mat("Metall", (0.62, 0.64, 0.68), 0.9, 0.25),
        "Dunkel": led.mat("Dunkel", (0.006, 0.006, 0.008), 0.0, 0.6),
        "Glanz": led.mat("Glanz", (0.02, 0.035, 0.05), 0.0, 0.05, clearcoat=1.0),
        "Ton": led.mat("Ton", (0.29, 0.22, 0.16), 0.0, 0.92),
        "Hell": led.mat("Hell", (0.78, 0.74, 0.68), 0.0, 0.8),
        "Band": led.mat("Band", (0.2, 0.1, 0.06), 0.3, 0.35),
        "Kerbe": led.mat("Kerbe", (0.1, 0.07, 0.045), 0.0, 0.95),
        "Bahn": led.mat("Bahn", (0.3, 0.21, 0.08), 0.3, 0.5),
        "Pad": led.mat("Pad", (0.5, 0.36, 0.13), 0.5, 0.4),
        "Keramik": led.mat("Keramik", (0.2, 0.16, 0.24), 0.0, 0.5),
        "Schrift": led.mat("Schrift", (0.3, 0.3, 0.33), 0.0, 0.7),
    }


def box(name, size, loc, material, corner=0.0, edge=0.0, segs=3):
    return led.rounded_box(None, name, size, loc, material, corner, edge, segs)


def slab(name, x0, y0, x1, y1, z0, z1, material):
    return box(name, (abs(x1 - x0), abs(y1 - y0), z1 - z0),
               ((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), material)


def line(name, z, a0, b0, a1, b1, w, material, lift=LIFT):
    """Ein flacher Streifen, Normale nach OBEN (Godot kappt Rückseiten)."""
    d = Vector((a1 - a0, b1 - b0))
    p = Vector((-d.y, d.x)).normalized() * w * 0.5
    zz = z + lift
    pts = [(a0 - p.x, b0 - p.y, zz), (a1 - p.x, b1 - p.y, zz), (a1 + p.x, b1 + p.y, zz),
           (a0 + p.x, b0 + p.y, zz)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(pts, [], [[0, 1, 2, 3]])
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    return o


def prism(name, tris, z0, z1, material):
    """Flache Dreiecks-Prismen in EINEM Netz (Keile, Kerben)."""
    verts, faces = [], []
    for tri in tris:
        k = len(verts)
        verts += [(x, y, z0) for x, y in tri] + [(x, y, z1) for x, y in tri]
        faces += [[k + 2, k + 1, k], [k + 3, k + 4, k + 5], [k, k + 1, k + 4, k + 3],
                  [k + 1, k + 2, k + 5, k + 4], [k + 2, k, k + 3, k + 5]]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    return o


def wedge(x, y, s, ang):
    ca, sa = math.cos(ang), math.sin(ang)
    return [(x + a * ca - b * sa, y + a * sa + b * ca)
            for a, b in ((0.0, s * 0.5), (0.0, -s * 0.5), (s, 0.0))]


def in_net(x, y, pad):
    """Liegt der Punkt in einer Netz-Zelle (samt Rand)?"""
    half = C * 0.5 + pad
    return any(abs(x - cx) < half and abs(y - cy) < half for cx, cy in CELLS)


def in_field(x, y, pad=0.0):
    return abs(x - NX) < NET_HX + pad and abs(y) < NET_HY + pad


def corner_cutter(size):
    bpy.ops.mesh.primitive_cube_add(size=size, location=(-L * 0.5, W * 0.5, 0.0),
                                    rotation=(0, 0, math.radians(45)))
    o = bpy.context.active_object
    o.name = "SchnittEcke"
    return o


# --- ZAHLEN: die Lochkarte ------------------------------------------------------------------

PT, PLAYER, PCORE = 0.04, 0.017, 0.006
CORNER_CUT = 0.22


def punch_card():
    """ONYX (Spieler-Wahl 2026-12-04, tools/blender_premium_media_variants.py "B"): schwarze
    Lackkarte in drei Lagen mit gekappter Ecke. Zwischen den schwarzen Lagen liegt der KERN in
    der Sortenfarbe; er leuchtet als feine Linie an der Kante und im Grund jeder Stanzung. Die
    Ziffern und ein Saum rings um den Rand sind Goldfolie."""
    m = mats("zahl")
    black = led.mat("Onyx", (0.012, 0.012, 0.014), 0.0, 0.12, clearcoat=1.0)
    gold = gold_mat()
    bevel(slab_outline("KoerperUnterlage", 0.0, 0.0, PT * 0.42, black), 0.002)
    slab_outline("Kern", 0.003, PT * 0.42, PT * 0.5, m["Kern"])
    top = bevel(slab_outline("Koerper", 0.0, PT * 0.5, PT, black), 0.003)
    rnd = random.Random(5)
    shapes = []
    cols = 14
    for i in range(cols):
        x = -0.72 + i * 1.46 / (cols - 1)
        for d in range(10):
            y = 0.42 - d * 0.86 / 9
            if in_net(x, y, 0.03) or (x + L * 0.5) + (W * 0.5 - y) < LEG + 0.07:
                continue
            if rnd.random() < 0.3:
                shapes.append(("rect", x - 0.019, y - 0.031, x + 0.019, y + 0.031))
            else:
                glyph("Gold%d_%d" % (i, d), str(d), x, y, PT + LIFT, 0.038, gold)
    led.cut(top, dm.hole_cutter(None, "SchnittStanzungen", shapes, PT * 0.5 - 0.001, 0.1))
    rim = slab_outline("GoldSaum", 0.03, PT - 0.0004, PT + 0.0005, gold)
    led.cut(rim, slab_outline("SchnittSaum", 0.036, -0.1, 0.1, gold))
    line("GoldKopfzeile", PT, -0.64, 0.5, 0.72, 0.5, 0.004, gold)


LEG = CORNER_CUT / math.sqrt(2.0)


def gold_mat():
    return led.mat("Gold", (1.0, 0.71, 0.33), 0.6, 0.24)


def rose_mat():
    return led.mat("Rose", (0.93, 0.6, 0.5), 0.6, 0.25, 0.15)


def bevel(o, width, segs=3):
    mod = o.modifiers.new("Fase", "BEVEL")
    mod.width = width
    mod.segments = segs
    mod.limit_method = "ANGLE"
    return o


def outline(d=0.0, r=0.03, segs=5):
    """Umriß der Lochkarte, um d eingerückt: runde Ecken, am Kopf oben die gekappte Ecke."""
    hx, hy = L * 0.5 - d, W * 0.5 - d
    r = max(r - d * 0.5, 0.004)

    def arc(cx, cy, a0):
        return [(cx + math.cos(a0 + k * math.pi * 0.5 / segs) * r,
                 cy + math.sin(a0 + k * math.pi * 0.5 / segs) * r) for k in range(segs + 1)]

    e = d * (math.sqrt(2.0) - 1.0)
    return (arc(hx - r, -hy + r, -math.pi * 0.5) + arc(hx - r, hy - r, 0.0) +
            [(-L * 0.5 + LEG + e, hy), (-hx, W * 0.5 - LEG - e)] +
            arc(-hx + r, -hy + r, math.pi))


def slab_outline(name, d, z0, z1, material):
    return quad_prism(name, outline(d), z0, z1, material)


def glyph(name, body, x, y, z, size, material):
    """Ein Schriftzeichen als flaches Netz (Normale nach oben)."""
    bpy.ops.object.text_add(location=(x, y, z))
    t = bpy.context.active_object
    t.data.body = body
    t.data.size = size
    t.data.align_x = "CENTER"
    t.data.align_y = "CENTER"
    bpy.ops.object.convert(target="MESH")
    t = bpy.context.active_object
    t.name = name
    t.data.materials.append(material)
    return t


def quad_prism(name, pts, z0, z1, material):
    n = len(pts)
    verts = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    faces += [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    return o


# --- MATERIAL: der QUARZ-KRISTALL (Spieler-Wahl 2026-12-05) -----------------------------------

CT = 0.126
PLATE_PAD = 0.03
# Spulenmaße der gestorbenen Kassette - die alten Entwurfs-Skripte lesen sie noch.
RX, RR = 0.52, 0.135
# Die Fase der Ecken: der Umriß der Material-Mulde (DrumFaceDress, Fase 0,32 k, 0,14 k
# eingerückt) um die Einrückung parallel gewachsen - Karte und Mulde passen zusammen.
CHAMFER = 0.1255


def net_cross(name, z, pad, material, corner):
    """Das Kreuz des Netzes als zwei flache Platten: Arm und Querbalken."""
    box(name + "Arm", (3 * P + C + 2 * pad, C + 2 * pad, 0.0004), ((ARM[0] + ARM[3]) * 0.5, 0, z),
        material, corner)
    box(name + "Quer", (C + 2 * pad, 2 * P + C + 2 * pad, 0.0004), (ARM[1], 0, z), material,
        corner)


def facet_outline(d=0.0, c=CHAMFER):
    hx, hy = L * 0.5 - d, W * 0.5 - d
    c = max(c - d * 0.4, 0.01)
    return [(-hx + c, -hy), (hx - c, -hy), (hx, -hy + c), (hx, hy - c), (hx - c, hy), (-hx + c, hy),
            (-hx, hy - c), (-hx, -hy + c)]


def crystal():
    """KRISTALL (tools/blender_material_medium_variants.py "A"): dunkler, klarer Quarz-Block mit
    gefasten Ecken auf einem Spiegelboden mit Roségold-Kante, ein polierter Facetten-Grat um die
    Oberkante, im Inneren das gelaserte Punktgitter in drei Lagen (Netz-Feld frei) und ein feiner
    Innenrahmen, die Gravur "SiO2 · 5D". Unter dem Netz die Kreuz-Platte mit Saum."""
    m = mats("material")
    rose = rose_mat()
    glass = led.mat("Quarz", (0.16, 0.13, 0.2), 0.0, 0.02, 0.0, 0.32, clearcoat=1.0)
    crest_m = led.mat("Facettenlicht", (1.0, 0.86, 0.94), 0.0, 0.1, 0.35)
    mirror = led.mat("Spiegel", (0.012, 0.01, 0.016), 0.4, 0.05, clearcoat=1.0)
    quad_prism("SpiegelBoden", facet_outline(0.002), 0.0, 0.006, mirror)
    edge = quad_prism("RoseBodenKante", facet_outline(0.0), 0.0, 0.008, rose)
    led.cut(edge, quad_prism("SchnittBodenKante", facet_outline(0.012), -0.01, 0.02, rose))
    bevel(quad_prism("Glas", facet_outline(0.004), 0.008, CT, glass), 0.012, 2)
    crest = quad_prism("Facette", facet_outline(0.006), CT - 0.002, CT + 0.0005, crest_m)
    led.cut(crest, quad_prism("SchnittFacette", facet_outline(0.016), 0.0, CT + 0.01, rose))
    # Das Punktgitter: flache Punkte (Normale oben), tiefere Lagen kleiner.
    rnd = random.Random(7)
    for layer, z in enumerate((CT * 0.3, CT * 0.5, CT * 0.7)):
        s = (0.006, 0.008, 0.01)[layer]
        for i in range(30):
            for j in range(20):
                x = -0.74 + i * 1.48 / 29 + (0.012 if layer == 1 else 0.0)
                y = -0.46 + j * 0.92 / 19 + (0.012 if layer == 2 else 0.0)
                if in_net(x, y, 0.03) or rnd.random() < 0.45:
                    continue
                line("KernPunkt_%d_%d_%d" % (layer, i, j), z, x - s * 0.5, y, x + s * 0.5, y, s,
                     m["Kern"], 0.0)
    frame = quad_prism("KernRahmen", facet_outline(0.05, 0.08), CT * 0.5, CT * 0.5 + 0.003,
                       m["Kern"])
    led.cut(frame, quad_prism("SchnittRahmen", facet_outline(0.058, 0.075), 0.0, CT, rose))
    glyph("DruckGravur", "SiO2 · 5D", 0.5, -0.43, CT + 0.0012, 0.04, m["Druck"])
    net_cross("SaumPlatte", CT + 0.0027, PLATE_PAD, m["Saum"], 0.05)
    net_cross("DunkelPlatte", CT + 0.0033, PLATE_PAD - 0.01, m["Dunkel"], 0.042)


# --- RUNEN: der RUNENSTEIN (BASALT, Spieler-Wahl 2026-12-03) ----------------------------------

TT = 0.128

# Die vier Futhark-Zeichen (-1..1, y nach oben), wie tools/blender_rune_stone_variants.py.
FUTHARK = [
    [(-0.64, -0.88, -0.64, 0.88), (-0.64, 0.88, 0.0, 0.2), (0.0, 0.2, 0.64, 0.88),
     (0.64, 0.88, 0.64, -0.88)],
    [(0.0, -0.88, 0.0, 0.88), (0.0, -0.04, -0.72, 0.8), (0.0, -0.04, 0.72, 0.8)],
    [(-0.12, 0.88, -0.72, 0.4), (-0.72, 0.4, -0.12, -0.08), (0.12, 0.08, 0.72, -0.4),
     (0.72, -0.4, 0.12, -0.88)],
    [(-0.52, -0.88, -0.52, 0.88), (-0.52, 0.88, 0.08, 0.32), (0.08, 0.32, 0.68, 0.84),
     (-0.52, -0.88, 0.08, -0.32), (0.08, -0.32, 0.68, -0.84)],
]


def rune_stone():
    """Polierter schwarzer Basalt mit scharfen Kanten; die Zeichen und eine Randfuge glimmen
    schwach in der Sortenfarbe (Rolle Druck), hell ist allein das Netz."""
    m = mats("rune")
    basalt = led.mat("Basalt", (0.03, 0.03, 0.036), 0.0, 0.25)
    box("Koerper", (L - 0.008, W - 0.008, TT), (0, 0, TT * 0.5), basalt, 0.012, 0.006, 4)
    fuge = box("DruckFuge", (L - 0.05, W - 0.05, 0.003), (0, 0, TT + 0.0015), m["Druck"], 0.03)
    led.cut(fuge, box("SchnittFuge", (L - 0.064, W - 0.064, 0.05), (0, 0, TT), m["Dunkel"], 0.025))
    bpy.data.objects["SchnittFuge"].display_type = "WIRE"
    rnd = random.Random(7)
    size, step, rim = 0.05, 0.16, 0.08
    y, k = W * 0.5 - rim - size, 0
    while y > -W * 0.5 + rim + size * 0.5:
        x = -L * 0.5 + rim + size
        while x < L * 0.5 - rim - size * 0.5:
            if not in_net(x, y, 0.06):
                for n, (a0, b0, a1, b1) in enumerate(rnd.choice(FUTHARK)):
                    line("DruckZeichen%d_%d" % (k, n), TT, x + a0 * size, y + b0 * size,
                         x + a1 * size, y + b1 * size, size * 0.22, m["Druck"])
                k += 1
            x += step
        y -= step * 1.05


# --- SONDERBESTAND: das Service-Modul (2026-11-19) ---------------------------------------------

MT = 0.034


def trace(name, pts, w=0.006, vias=None, m=None):
    """Eine Leiterbahn als Linienzug; ihr Ende sammelt sich als Via."""
    for k in range(len(pts) - 1):
        a, b = pts[k], pts[k + 1]
        line("%s_%d" % (name, k), MT, a[0], a[1], b[0], b[1], w, m)
    if vias is not None:
        vias.append((pts[-1][0], pts[-1][1], MT + 0.001))


def service_module():
    """Mattschwarze Platine: feine matte Leiterbahnen, EPROM mit Fenster, QFP, Pad-Feld,
    SMD-Reihen, Kontaktleiste am Fuß. Nichts davon leuchtet - hell ist allein das Netz."""
    m = mats("gold")
    black = led.mat("Mattschwarz", (0.012, 0.012, 0.014), 0.0, 0.6, clearcoat=0.2)
    box("Koerper", (L - 0.006, W - 0.006, MT), (0, 0, MT * 0.5), black, 0.05, 0.004, 3)
    ring = box("SaumRand", (L, W, 0.006), (0, 0, MT * 0.5), m["Saum"], 0.053)
    led.cut(ring, box("SchnittRand", (L - 0.02, W - 0.02, 0.05), (0, 0, MT * 0.5), m["Dunkel"],
                      0.04))
    bpy.data.objects["SchnittRand"].display_type = "WIRE"
    bahn, pad = m["Bahn"], m["Pad"]
    vias = []
    for k in range(11):
        y = (k - 5) * 0.085
        slab("PadKontakt%d" % k, 0.725, y - 0.028, 0.802, y + 0.028, MT, MT + 0.002, pad)
    e = 0.025
    rim = [(-L * 0.5 + e, -W * 0.5 + e), (0.705, -W * 0.5 + e), (0.705, W * 0.5 - e),
           (-L * 0.5 + e, W * 0.5 - e)]
    for k in range(4):
        a, b = rim[k], rim[(k + 1) % 4]
        line("BahnRand%d" % k, MT, a[0], a[1], b[0], b[1], 0.006, bahn)
    arm_r = ARM[3] + C * 0.5
    arm_l = ARM[0] - C * 0.5
    edge = C * 0.5 + 0.02
    # Von den Kontakten zum Netz und in die Fuß-Felder.
    for k in range(11):
        y = (k - 5) * 0.085
        d = abs(k - 5)
        if d <= 1:
            pts = [(0.725, y), (arm_r + 0.02, y)]
        else:
            s = 1 if k > 5 else -1
            x_turn = 0.7 - d * 0.014
            ty = s * (edge + (5 - d) * 0.022)
            pts = [(0.725, y), (x_turn, y), (x_turn - abs(y - ty), ty), (0.05 + (5 - d) * 0.05, ty)]
        trace("BahnKontakt%d" % k, pts, vias=vias, m=bahn)
    # Der EPROM im Fuß-Feld über dem Netz, seine Beine laufen zum Arm.
    cx, cy, cw, ch = 0.3, 0.375, 0.48, 0.17
    for k in range(12):
        x = cx - cw * 0.42 + k * cw * 0.84 / 11
        for s in (-1, 1):
            slab("PadBein%d_%d" % (k, s + 1), x - 0.011, cy + s * (ch * 0.5 + 0.012) - 0.028,
                 x + 0.011, cy + s * (ch * 0.5 + 0.012) + 0.028, MT, MT + 0.004, pad)
        bend = 0.235 - (k % 4) * 0.01
        trace("BahnChip%d" % k, [(x, cy - ch * 0.5 - 0.04), (x, bend), (x - 0.02, bend - 0.02),
                                 (x - 0.02, edge + 0.115 if k % 3 else edge + 0.13)], vias=vias,
              m=bahn)
    box("KeramikChip", (cw, ch, 0.04), (cx, cy, MT + 0.02), m["Keramik"], 0.012, 0.005, 2)
    zc = MT + 0.04
    dm.cyl(None, "DunkelChipkerbe", 0.02, 0.002, (cx - cw * 0.46, cy, zc + 0.001), m["Dunkel"], 12)
    dm.annulus(None, "PadFassung", cx, cy, zc + 0.0012, 0.065, 0.08, pad, 28)
    dm.cyl(None, "DunkelFenster", 0.065, 0.001, (cx, cy, zc + 0.0006), m["Dunkel"], 28)
    slab("KernDie", cx - 0.028, cy - 0.028, cx + 0.028, cy + 0.028, zc + 0.0012, zc + 0.002,
         m["Kern"])
    for k in range(8):
        a = k * math.tau / 8
        line("PadBond%d" % k, zc + 0.0005, cx + math.cos(a) * 0.036, cy + math.sin(a) * 0.036,
             cx + math.cos(a) * 0.062, cy + math.sin(a) * 0.062, 0.003, pad)
    # Das Fuß-Feld unter dem Netz: ein Bündel zum Rand, darüber eine SMD-Reihe.
    for k in range(0, 14, 2):
        x = -0.02 + k * 0.042
        y_out = -0.3 - k * 0.012
        trace("BahnFuss%d" % k, [(x, -edge), (x, y_out + 0.04), (x + 0.04, y_out), (0.7, y_out)],
              vias=vias, m=bahn)
    # Das Kopf-Feld: QFP oben, Pad-Feld unten, Bahnen am Kopfrand.
    qx, qy = -0.6, 0.37
    slab("DunkelQFP", qx - 0.065, qy - 0.065, qx + 0.065, qy + 0.065, MT, MT + 0.014, m["Dunkel"])
    for k in range(8):
        o = (k - 3.5) * 0.015
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            ax, ay = qx + dx * 0.075 + (o if dx == 0 else 0), qy + dy * 0.075 + (o if dy == 0 else
                                                                                0)
            hx, hy = (0.004, 0.012) if dx == 0 else (0.012, 0.004)
            slab("PadQFP%d_%d_%d" % (k, dx + 1, dy + 1), ax - hx, ay - hy, ax + hx, ay + hy, MT,
                 MT + 0.003, pad)
    dm.cyl(None, "PadQFPMarke", 0.008, 0.001, (qx - 0.045, qy + 0.045, MT + 0.0146), pad, 10)
    for k in range(6):
        y = qy - 0.05 + k * 0.02
        trace("BahnQFP%d" % k, [(qx + 0.087, y), (qx + 0.13 + k * 0.012, y),
                                (qx + 0.13 + k * 0.012, edge + 0.01 + (5 - k) * 0.004)], 0.005,
              vias, bahn)
    for k in range(5):
        y = -0.1 + k * 0.05
        trace("BahnKopf%d" % k, [(arm_l - 0.02, y), (-0.72 - k * 0.012, y),
                                 (-0.72 - k * 0.012, 0.2 + k * 0.012)], vias=vias, m=bahn)
    dm.dots(None, "PadVias", vias, 0.01, pad)
    # Das Schild: ein freies Feld im Bündel, darin die matte Schrift.
    slab("KoerperSchild", 0.03, -0.49, 0.6, -0.41, MT, MT + 0.0012, black)
    glyph("SchriftSchild", "FUMBLE SERVICE  ·  REV C", 0.315, -0.45, MT + 0.0026, 0.034,
          m["Schrift"])


# --- Abschluß ------------------------------------------------------------------------------

def bake_down():
    """Schnitte anwenden, Schnittkörper fort, je ROLLE ein Netz."""
    for o in list(bpy.data.objects):
        if o.type != "MESH" or o.display_type == "WIRE":
            continue
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    for o in list(bpy.data.objects):
        if o.type == "MESH" and (o.display_type == "WIRE" or o.name.startswith("Schnitt")):
            bpy.data.objects.remove(o, do_unlink=True)
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    for role in ROLES:
        parts = [o for o in bpy.data.objects if o.name.startswith(role)]
        if not parts:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        if len(parts) > 1:
            bpy.ops.object.join()
        parts[0].name = role
        parts[0].data.name = role
    stray = [o.name for o in bpy.data.objects if o.name not in ROLES]
    assert not stray, "ohne Rolle: %s" % stray


def report(name):
    dg = bpy.context.evaluated_depsgraph_get()
    total = 0
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in bpy.data.objects:
        bm = bmesh.new()
        bm.from_object(o, dg)
        bm.transform(o.matrix_world)
        tris = len(bm.calc_loop_triangles())
        total += tris
        for v in bm.verts:
            lo = Vector(min(a, b) for a, b in zip(lo, v.co))
            hi = Vector(max(a, b) for a, b in zip(hi, v.co))
        bm.free()
        print("  %-8s %5d Dreiecke" % (o.name, tris))
    print("TRAEGER %-18s %5d Dreiecke  X %.4f..%.4f  Y %.4f..%.4f  Z %.4f..%.4f" %
          (name, total, lo.x, hi.x, lo.y, hi.y, lo.z, hi.z))


CARRIERS = [("data_punch_card", punch_card), ("data_crystal", crystal),
            ("data_rune_stone", rune_stone), ("data_service_module", service_module)]


def export_all():
    os.makedirs(OUT, exist_ok=True)
    for name, build in CARRIERS:
        reset()
        build()
        bake_down()
        report(name)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB",
                                  export_apply=True)


def render_all():
    """Die exportierten Hüllen nebeneinander, zum Vergleich mit dem Entwurf."""
    os.makedirs(RENDER, exist_ok=True)
    for view, flat in (("huellen_draufsicht", True), ("huellen_schraeg", False)):
        cam, aim = dm.empty_stage()
        for i, (name, _build) in enumerate(CARRIERS):
            bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, name + ".glb"))
            for o in bpy.context.selected_objects:
                if o.parent is None:
                    o.location.x += -3.45 + i * 2.3
        aim.location = (0, 0, 0)
        if flat:
            cam.data.type = "ORTHO"
            cam.data.ortho_scale = 9.4
            cam.location = (0, 0, 13)
        else:
            aim.location = (0, 0.1, 0.05)
            cam.location = (0.8, -7.2, 4.4)
            cam.data.lens = 40
        bpy.context.scene.eevee.taa_render_samples = 48
        bpy.context.scene.render.filepath = os.path.join(RENDER, view + ".png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    export_all()
    if RENDER:
        render_all()
    print("ok")
