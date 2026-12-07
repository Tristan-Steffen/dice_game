"""Fumble: ENTWURF - der Paket-Platz des Ladens als BAUTEIL (2026-12-07).
Fünf Fassungen: Platte, Schild und Preis tauschen MIT dem Paket.
  1 rack     Einschub mit kantenbeleuchteter Glas-Tafel
  2 neon     Vitrine mit Neon-Schild
  3 walze    Drehprisma wie die Walze der Werkstatt
  4 karte    Steckkarte auf der Platine
  5 haube    Ausgabe-Fach mit Haube

Aufruf (kopflos):
  blender -b -P tools/blender_shop_place_variants.py -- <ausgabe-ordner> [variante,...]
Achsen: X = Bild-rechts, Y = Bild-oben, Z = Höhe, Tischfläche bei Z = 0; Maße in Welt-Einheiten
des Spiels (Platte 7,4 × 6,1, Spalten 9,1, Reihen 7,07 auseinander).
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_card_box as box
import blender_chip_screens as cs
import blender_combo_module_variants as cv

led = dm.led
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = os.path.join(REPO, "assets", "fonts", "BarlowCondensed-Bold.ttf")

W, D = 7.4, 6.1            # die Platte
PACK = (5.4, 3.6, 0.45)    # Paket liegend
COL, ROW = 9.1, 7.07
MONEY = "#5dff9a"

# (Art, Farbe, Wort, Größe, Güte, Preis)
OFFERS = [("module", "#4fd8e8", "Modul-Paket", 4, None, 18),
          ("card", "#b68cff", "Sonder-Paket", 3, "Edel", 30),
          ("dice", "#ffd319", "Runen-Würfelpaket", 2, None, 15),
          ("card", "#50fa7b", "Zahlen-Paket", 4, None, 10),
          ("module", "#4fd8e8", "Modul-Paket", 3, None, 10),
          ("dice", "#a66bff", "Seelen-Paket", 2, "Edel", 34)]
NEXT = [("card", "#ff79c6", "Material-Paket", 5, "Royal", 41),
        ("dice", "#50fa7b", "Würfel-Paket", 4, None, 20)]


def name_of(o):
    return "%der %s%s" % (o[3], o[2], " · " + o[4] if o[4] else "")


def word_of(o):
    return o[2].split("-")[0].upper()


# --- Materialien -----------------------------------------------------------------------------

def glow(hex_color, e=2.0):
    return led.mat("G_%s_%.2f" % (hex_color, e), led.lin(hex_color), 0.0, 0.3, e)


def m_lack():
    return led.mat("Klavierlack", (0.008, 0.008, 0.012), 0.0, 0.07, clearcoat=1.0)


def m_brass():
    return led.mat("Messing", led.lin("#c9a253"), 1.0, 0.26)


def m_dark():
    return led.mat("Schwarz", (0.003, 0.003, 0.005), 0.0, 0.5)


def m_glass(alpha=0.18):
    return led.mat("Glas_%.2f" % alpha, (0.6, 0.7, 0.8), 0.0, 0.04, 0.0, alpha)


def m_screen():
    return led.mat("Schirmglas", (0.006, 0.007, 0.012), 0.0, 0.1, clearcoat=1.0)


def m_page():
    return led.mat("Seite", led.lin("#1d2244"), 0.0, 0.6, 0.35)


def m_pit():
    return led.mat("Schacht", (0.02, 0.024, 0.04), 0.3, 0.5)


def m_pcb():
    return led.mat("Platine", led.lin("#0b1f17"), 0.0, 0.55, clearcoat=0.4)


# --- Bausteine --------------------------------------------------------------------------------

def lean(origin, back):
    """Senkrechte Fläche, oben um back Grad nach hinten (+Y) gekippt; Normale zum Betrachter."""
    b = math.radians(back)
    return box.frame(origin, (1, 0, 0), (0, math.sin(b), math.cos(b)))


def flat(z):
    return box.frame((0, 0, z), (1, 0, 0), (0, 1, 0))


def text(r, body, fr, a, b, size, material, align="CENTER", neon=0.0):
    t = box.text(r, body, fr, a, b, size, material)
    t.data.font = bpy.data.fonts.load(FONT, check_existing=True)
    t.data.align_x = align
    if neon > 0.0:
        t.data.fill_mode = "NONE"
        t.data.extrude = 0.0
        t.data.bevel_depth = neon
        t.data.bevel_resolution = 3
    return t


def tilted_box(r, name, size, base, back, material, corner=0.0):
    """Ein Brett, das bei base (Unterkante-Mitte) steht und um back Grad nach hinten lehnt."""
    o = led.rounded_box(r, name, size, (0, 0, 0), material, corner, 0.0, 6)
    b = math.radians(back)
    up = Vector((0, math.sin(b), math.cos(b)))
    o.rotation_euler = (-b, 0, 0)
    o.location = Vector(base) + up * (size[2] * 0.5)
    return o


def pack(r, offer, x, y, z):
    """Platzhalter-Paket je Art (die echten Hüllen sind im Spiel)."""
    kind, tint = offer[0], offer[1]
    p = cs.root("Paket")
    p.parent = r
    sx, sy, sz = PACK
    if kind == "module":
        led.rounded_box(p, "Huelle", (sx, sy, sz * 0.7), (0, 0, sz * 0.35),
                        led.mat("ModulKarton", (0.012, 0.04, 0.05), 0.0, 0.5), 0.15, 0.03)
        for k in (-1, 0, 1):
            o = dm.cyl(p, "Roehre", 0.42, sx - 1.2, (0, k * 1.05, sz * 0.7), m_glass(0.35), 32)
            o.rotation_euler = (0, math.radians(90), 0)
            cs.boxes(p, "Modul", [(x0, k * 1.05, sz * 0.72, 0.5, 0.45, 0.25) for x0 in (-1.2, 0.0, 1.2)],
                     led.mat("ModulChip", (0.02, 0.02, 0.03), 0.0, 0.4))
        cs.boxes(p, "Kappe", [(s * (sx * 0.5 - 0.35), 0, sz * 0.55, 0.7, sy, sz * 1.1) for s in (-1, 1)],
                 glow(tint, 0.6))
    elif kind == "card":
        led.rounded_box(p, "Huelle", (sx, sy, sz), (0, 0, sz * 0.5), led.mat("KartonDunkel", (0.02, 0.02, 0.03),
                                                                            0.0, 0.4, clearcoat=0.3), 0.12, 0.03)
        cs.boxes(p, "Streifen", [(-sx * 0.5 + 0.45, 0, sz + 0.005, 0.6, sy - 0.3, 0.01)], glow(tint, 1.2))
        cells = [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2), (1, 3)]
        cs.boxes(p, "Netz", [(0.4 + (c - 1) * 0.62, 1.05 - rr * 0.62, sz + 0.008, 0.52, 0.52, 0.01)
                             for c, rr in cells], glow(tint, 2.6))
    else:
        led.rounded_box(p, "Schale", (sx, sy, sz), (0, 0, sz * 0.5),
                        led.mat("Schale_" + tint, tuple(c * 0.55 for c in led.lin(tint)), 0.0, 0.35,
                                clearcoat=0.5), 0.15, 0.04)
        wells = [(-1.5 + c * 1.35, 0.8 - rr * 1.6) for rr in range(2) for c in range(3)]
        cs.boxes(p, "Mulde", [(wx, wy, sz + 0.002, 1.15, 1.35, 0.02) for wx, wy in wells], m_dark())
        for wx, wy in wells[:offer[3]]:
            led.rounded_box(p, "Wuerfel", (0.8, 0.8, 0.8), (wx, wy, sz + 0.4),
                            led.mat("Wuerfel", (0.85, 0.85, 0.88), 0.0, 0.3), 0.0, 0.08)
    p.location = (x, y, z)
    return p


def ring(r, name, cx, cy, z, outer, inner, h, material):
    cs.boxes(r, name, cs.ring_items(cx, cy, outer[0], outer[1], inner[0], inner[1], z + h * 0.5, h), material)


# --- 1 RACK: Einschub mit Glas-Tafel ----------------------------------------------------------

def place_rack(r, o):
    tint = o[1]
    led.rounded_box(r, "Einschub", (W, D, 0.34), (0, 0, 0.17), m_lack(), 0.3, 0.04)
    ring(r, "Blende", 0, -0.45, 0.34, (6.3, 4.4), (5.9, 4.0), 0.05, cs.m_steel())
    cs.boxes(r, "Mulde", [(0, -0.45, 0.345, 5.9, 4.0, 0.01)], m_dark())
    cs.boxes(r, "Lichtkante", [(0, -D * 0.5 + 0.04, 0.2, W - 1.0, 0.06, 0.06)], glow(tint, 3.0))
    pack(r, o, 0, -0.45, 0.35)
    # Fuß-Schiene mit Lichtleiste, darin die Acryl-Tafel
    cs.boxes(r, "Fuss", [(0, 2.45, 0.45, 6.9, 0.42, 0.22)], cs.m_steel())
    cs.boxes(r, "Lichtleiste", [(0, 2.45, 0.565, 6.5, 0.12, 0.02)], glow(tint, 5.0))
    back = 14
    tilted_box(r, "Tafel", (6.7, 0.08, 1.75), (0, 2.45, 0.56), back, m_glass(0.12))
    b = math.radians(back)
    up = Vector((0, math.sin(b), math.cos(b)))
    top = Vector((0, 2.45, 0.56)) + up * 1.75
    cs.boxes(r, "Oberkante", [(0, top.y, top.z, 6.7, 0.09, 0.04)], glow(tint, 4.0))
    fr = lean(Vector((0, 2.45, 0.56)) + Vector((0, -0.05, 0)), back)
    text(r, name_of(o), fr, -3.1, 1.2, 0.62, glow(tint, 4.5), "LEFT")
    text(r, "$%d" % o[5], fr, 3.1, 0.45, 0.7, glow(MONEY, 4.0), "RIGHT")
    text(r, "PAKET · %dER" % o[3], fr, -3.1, 0.45, 0.32, glow("#9aa6c8", 1.6), "LEFT")


# --- 2 NEON: Vitrine mit Neon-Schild ----------------------------------------------------------

def place_neon(r, o, lit=True):
    tint = o[1]
    led.rounded_box(r, "Sockel", (W, D, 0.14), (0, 0, 0.07), m_lack(), 0.3, 0.03)
    ring(r, "Vitrine", 0, -0.25, 0.14, (6.6, 4.7), (6.2, 4.3), 0.55,
         led.mat("Rauchglas", (0.03, 0.03, 0.045), 0.0, 0.1, 0.0, 0.75))
    ring(r, "Messingkante", 0, -0.25, 0.69, (6.62, 4.72), (6.18, 4.28), 0.04, m_brass())
    cs.boxes(r, "Ecken", [(sx * 3.2, -0.25 + sy * 2.25, 0.42, 0.22, 0.22, 0.58)
                          for sx in (-1, 1) for sy in (-1, 1)], m_brass())
    cs.boxes(r, "Deckel", [(0, -0.25, 0.72, 6.2, 4.3, 0.03)], m_glass(0.14))
    pack(r, o, 0, -0.25, 0.15)
    # Neon-Schild auf zwei Messing-Pfosten
    back = 20
    for sx in (-2.6, 2.6):
        dm.cyl(r, "Pfosten", 0.08, 1.2, (sx, 2.62, 0.6), m_brass(), 24)
    base = Vector((0, 2.6, 1.05))
    tilted_box(r, "Traeger", (6.9, 0.07, 1.9), base, back, led.mat("Traeger", (0.006, 0.006, 0.01), 0.0, 0.35))
    fr = lean(base + Vector((0, -0.06, 0)), back)
    off = led.mat("RoehreAus", (0.12, 0.12, 0.14), 0.0, 0.2, alpha=0.6)
    text(r, word_of(o), fr, 0.0, 1.12, 1.15, glow(tint, 9.0) if lit else off, "CENTER", 0.04)
    sub = "%der Paket%s" % (o[3], " · " + o[4] if o[4] else "")
    text(r, sub, fr, 0.0, 0.38, 0.42, glow("#fff1e0", 5.0) if lit else off, "CENTER", 0.022)
    # Preis: Messing-Plakette vorn
    cs.boxes(r, "Plakette", [(0, -2.78, 0.16, 1.9, 0.48, 0.05)], m_brass())
    cs.boxes(r, "PlaketteGrund", [(0, -2.78, 0.19, 1.7, 0.36, 0.01)], m_dark())
    text(r, "$%d" % o[5], flat(0.2), 0, -2.8, 0.34, glow(MONEY, 4.0))


# --- 3 WALZE: Drehprisma ---------------------------------------------------------------------

S3 = D                          # Seite des Dreiecks = Plattentiefe
IN_R = S3 / (2 * math.sqrt(3))
CIRC = 2 * IN_R
PRISM_L = 7.2


def prism_face(r, o, k):
    f = cs.root("Seite%d" % k)
    f.parent = r
    z = IN_R
    tint = o[1]
    cs.boxes(f, "Mulde", [(0, -0.5, z + 0.002, 5.9, 3.9, 0.01)], m_dark())
    ring(f, "Fase", 0, -0.5, z, (6.2, 4.2), (5.9, 3.9), 0.04, cs.m_steel())
    pack(f, o, 0, -0.5, z + 0.01)
    cs.boxes(f, "Schild", [(0, 2.2, z + 0.004, 6.6, 1.0, 0.01)], m_screen())
    cs.boxes(f, "SchildKante", [(0, 1.68, z + 0.01, 6.6, 0.05, 0.02)], glow(tint, 3.0))
    text(f, name_of(o), flat(z + 0.012), -3.1, 2.2, 0.55, glow(tint, 4.0), "LEFT")
    text(f, "$%d" % o[5], flat(z + 0.012), 3.1, 2.2, 0.62, glow(MONEY, 4.0), "RIGHT")
    f.rotation_euler = (math.radians(120 * k), 0, 0)


def place_walze(r, o, turn=0.0):
    w = cs.root("Prisma")
    w.parent = r
    tri = [(-S3 * 0.5, IN_R), (S3 * 0.5, IN_R), (0.0, -CIRC)]
    cv.prism(w, "Koerper", -PRISM_L * 0.5, PRISM_L * 0.5, tri, m_lack())
    cap = [(y * 1.04, z * 1.04) for y, z in tri]
    for s in (-1, 1):
        cv.prism(w, "Endkappe", s * PRISM_L * 0.5 - 0.06, s * PRISM_L * 0.5 + 0.06, cap, cs.m_steel())
    for k, offer in enumerate([o] + NEXT):
        prism_face(w, offer, k)
    w.rotation_euler = (math.radians(turn), 0, 0)
    w.location = (0, 0, -IN_R + 0.04)
    # Lagerböcke am Rand des Schlitzes
    cs.boxes(r, "Lager", [(s * (PRISM_L * 0.5 + 0.12), 0, 0.12, 0.12, 1.2, 0.24) for s in (-1, 1)], cs.m_steel())


# --- 4 KARTE: Steckkarte auf der Platine ------------------------------------------------------

def place_karte(r, o, lift=0.0):
    tint = o[1]
    led.rounded_box(r, "Traeger", (W, D, 0.12), (0, 0, 0.06), m_pcb(), 0.25, 0.02)
    lines = [[(-3.4, -2.8), (-3.4, 2.1)], [(3.4, -2.8), (3.4, 2.1)], [(-3.4, -2.8), (3.4, -2.8)]]
    cs.strips(r, "Bahnen", lines, 0.05, 0.125, cs.m_gold())
    cs.boxes(r, "Klemmen", [(s * 2.95, -0.6, 0.35, 0.22, 1.8, 0.5) for s in (-1, 1)], cs.m_steel())
    pack(r, o, 0, -0.6, 0.12)
    cs.boxes(r, "Sockel", [(0, 2.55, 0.32, 6.9, 0.55, 0.4)], m_dark())
    cs.boxes(r, "SockelPins", [(-3.2 + i * 0.2, 2.25, 0.14, 0.08, 0.1, 0.05) for i in range(33)], cs.m_gold())
    c = cs.root("Karte")
    c.parent = r
    back = 22
    base = Vector((0, 2.55, 0.42))
    tilted_box(c, "Platine", (6.7, 0.08, 2.4), base, back, m_pcb(), 0.12)
    fr = lean(base + Vector((0, -0.05, 0)), back)
    b = math.radians(back)
    up = Vector((0, math.sin(b), math.cos(b)))
    nrm = Vector((0, -math.cos(b), math.sin(b)))

    def on(a, v, sx, sv, material, name, lift_n=0.02):
        o2 = led.rounded_box(c, name, (sx, 0.02, sv), (0, 0, 0), material, 0.0, 0.0, 2)
        o2.rotation_euler = (-b, 0, 0)
        o2.location = base + Vector((a, 0, 0)) + up * v + nrm * (0.05 + lift_n)
        return o2

    on(0, 0.15, 6.4, 0.18, cs.m_gold(), "Goldfinger")
    on(0, 1.75, 6.2, 0.85, m_screen(), "Anzeige")
    text(c, name_of(o), lean(base + nrm * 0.09, back), -2.95, 1.75, 0.62, glow(tint, 5.0), "LEFT")
    text(c, "$%d" % o[5], lean(base + nrm * 0.09, back), -2.95, 0.85, 0.7, glow(MONEY, 4.5), "LEFT")
    on(2.9, 0.85, 0.22, 0.22, glow(MONEY, 6.0), "Status", 0.03)
    for a in (0.4, 1.4):
        on(a, 0.8, 0.7, 0.45, led.mat("Chip", (0.02, 0.02, 0.025), 0.0, 0.4), "SMD", 0.04)
    c.location = (0, 0, lift)


# --- 5 HAUBE: Ausgabe-Fach mit Haube ---------------------------------------------------------

def place_haube(r, o, opened=-112.0):
    tint = o[1]
    led.rounded_box(r, "Fach", (W, D, 0.3), (0, 0, 0.15), m_lack(), 0.3, 0.04)
    ring(r, "Rahmen", 0, -0.85, 0.3, (6.3, 4.4), (5.9, 4.0), 0.07, cs.m_steel())
    cs.boxes(r, "Mulde", [(0, -0.85, 0.305, 5.9, 4.0, 0.01)], m_dark())
    cs.boxes(r, "Lichtkante", [(0, -D * 0.5 + 0.04, 0.18, W - 1.0, 0.06, 0.05)], glow(tint, 3.0))
    pack(r, o, 0, -0.85, 0.31)
    hinge_y = 2.75
    lying = dm.cyl(r, "Scharnier", 0.13, 6.9, (0, hinge_y, 0.42), cs.m_steel(), 24)
    lying.rotation_euler = (0, math.radians(90), 0)
    h = cs.root("Haube")
    h.parent = r
    L = 2.7
    led.rounded_box(h, "Deckel", (6.9, L, 0.12), (0, -L * 0.5, 0.06), m_lack(), 0.18, 0.03)
    cs.boxes(h, "Leuchtfeld", [(0, -L * 0.5, -0.004, 6.5, L - 0.3, 0.01)], glow("#10142a", 1.0))
    inner = box.frame((0, 0, -0.012), (1, 0, 0), (0, -1, 0))
    text(h, word_of(o), inner, -3.0, 1.75, 0.95, glow(tint, 5.0), "LEFT")
    text(h, "%der Paket" % o[3], inner, -3.0, 0.75, 0.42, glow("#c9d2ec", 2.2), "LEFT")
    text(h, "$%d" % o[5], inner, 3.0, 0.95, 0.85, glow(MONEY, 4.5), "RIGHT")
    if o[4]:
        cs.boxes(h, "Folie", [(2.35, -2.2, -0.008, 1.6, 0.36, 0.01)], led.mat("Folie", (0.9, 0.9, 0.95), 1.0, 0.15))
        text(h, o[4].upper(), inner, 2.35, 2.2, 0.26, m_dark())
    h.location = (0, hinge_y, 0.42)
    h.rotation_euler = (math.radians(opened), 0, 0)


# --- der Tisch und die Bühne ------------------------------------------------------------------

def deck(holes):
    for ob in list(bpy.data.objects):
        mats = getattr(ob.data, "materials", None) if ob.data is not None else None
        if mats and mats[0] is not None and mats[0].name == "Filz":
            bpy.data.objects.remove(ob)
    r = cs.root("Tisch")
    slab = led.rounded_box(r, "Seite", (80, 80, 8), (0, 0, -4.0), m_page(), 0.0, 0.0)
    for i, (x, y) in enumerate(holes):
        cutter = led.rounded_box(r, "Loch%d" % i, (W, D, 12), (x, y, -6.0), m_pit(), 0.0, 0.0)
        led.cut(slab, cutter)
        # Schachtwände und Boden, dunkel und ein wenig metallisch.
        wall = 0.06
        cs.boxes(r, "Schacht%d" % i, cs.ring_items(x, y, W, D, W - wall * 2, D - wall * 2, -3.0, 6.0)
                 + [(x, y, -6.0, W, D, 0.05)], m_pit())
        ring(r, "Lochkante%d" % i, x, y, -0.02, (W + 0.24, D + 0.24), (W, D), 0.04, cs.m_steel())
        # Licht im Schacht, damit ein fahrendes Bauteil darin lesbar bleibt.
        bpy.ops.object.light_add(type="POINT", location=(x, y - 1.5, -0.6))
        lamp = bpy.context.active_object
        lamp.data.energy = 40.0
        lamp.data.color = (0.6, 0.75, 1.0)
        lamp.data.shadow_soft_size = 1.0
    return r


def spots():
    return [((c - 1) * COL, (0.5 - rr) * ROW) for rr in range(2) for c in range(3)]


BUILDERS = {}


def variant(name):
    def wrap(fn):
        BUILDERS[name] = fn
        return fn
    return wrap


def place_at(fn, offer, x, y, z=0.0, **kw):
    r = cs.root("Platz")
    fn(r, offer, **kw)
    r.location = (x, y, z)
    return r


@variant("1_rack")
def v_rack(swap):
    for i, (x, y) in enumerate(spots()):
        place_at(place_rack, OFFERS[i], x, y, -1.6 if swap and i == 4 else 0.0)


@variant("2_neon")
def v_neon(swap):
    for i, (x, y) in enumerate(spots()):
        sw = swap and i == 4
        place_at(place_neon, OFFERS[i], x, y, -1.1 if sw else 0.0, lit=not sw)


@variant("3_walze")
def v_walze(swap):
    for i, (x, y) in enumerate(spots()):
        place_at(place_walze, OFFERS[i], x, y, turn=62.0 if swap and i == 4 else 0.0)


@variant("4_karte")
def v_karte(swap):
    for i, (x, y) in enumerate(spots()):
        place_at(place_karte, OFFERS[i], x, y, -1.9 if swap and i == 4 else 0.0,
                 lift=2.2 if swap and i == 4 else 0.0)


@variant("5_haube")
def v_haube(swap):
    for i, (x, y) in enumerate(spots()):
        place_at(place_haube, OFFERS[i], x, y, opened=-8.0 if swap and i == 4 else -112.0)


def setup():
    cam, aim = dm.empty_stage()
    for ob in bpy.data.objects:
        mats = getattr(ob.data, "materials", None) if ob.data is not None else None
        if mats and mats[0] is not None and mats[0].name.startswith("Softbox"):
            ob.location.z += 60.0
    scene = bpy.context.scene
    scene.eevee.taa_render_samples = 48
    scene.eevee.bloom_intensity = 0.05
    scene.render.resolution_x, scene.render.resolution_y = 1600, 1000
    return cam, aim, scene


def shoot(cam, aim, scene, target, eye, lens, path):
    aim.location = target
    cam.location = eye
    cam.data.lens = lens
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else []
    for name, fn in BUILDERS.items():
        if only and name not in only:
            continue
        cam, aim, scene = setup()
        deck(spots())
        fn(True)
        # Hub-Station: von vorn oben, etwa 60 Grad Neigung.
        shoot(cam, aim, scene, (0, 0.4, 0.4), (0, -21.5, 37.0), 50, os.path.join(OUT, name + "_raster.png"))
        x, y = spots()[1]
        shoot(cam, aim, scene, (x, y + 0.3, 0.9), (x, y - 8.2, 13.6), 50, os.path.join(OUT, name + "_nah.png"))
    print("ok")
