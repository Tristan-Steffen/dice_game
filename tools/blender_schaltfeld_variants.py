"""Fumble: ENTWURF - das SCHALTFELD für die Schaltungen der Leiterbahn (2026-12-11).
Hochkant in der Stationsreihe zwischen Wetten und Chip-Tray: 10,8 × 15,2 Welt (so hoch wie
die Reihe). Links fünf Sockel DIESER AKT (R1 unten bis R5 oben), rechts vier Plätze DAUERHAFT
(je Boss einer, mit Messingklammer und Lötpunkten), darunter der Anschluß der Ader.
Drei Fassungen der Kartusche (Grundriß 3,2 × 2,2):
  a_glas     Lackkörper, Zeichen leuchtet unter einem Glasdeckel
  b_block    klarer Lichtblock auf Stahlsockel, Zeichen schwebt im Glas
  c_relais   Relais unter Klarsicht: Kupferspule hinten, Zeichenplatte vorn
Aufruf: blender -b -P tools/blender_schaltfeld_variants.py -- <ausgabe-ordner> [a,b,c]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_place_variants as sv
import blender_chip_screens as cs

dm, led = sv.dm, sv.led

MONEY = "#5dff9a"
ENERGY = "#a66bff"
PALE = "#c9d2ec"
GOLD = "#ffd319"
CYAN = "#4fd8e8"
PLATE = (10.8, 15.2)
BASE = 0.35
CW, CD = 3.2, 2.2
K = CD / 3.0
HEAD = 1.0
FOOT = 0.35
PITCH = (PLATE[1] - HEAD - FOOT) / 5.0
COL_AKT, COL_PERM = -2.05, 3.4
# (Zeichen, Farbe) je Runde von unten
AKT = [("2×", PALE), ("$3", MONEY), ("+1", ENERGY), None, None]
PERM = [("+25", MONEY), None, None, None]
# Nachbarn der Reihe: (Name, Mitte x, Breite)
ROW = [("WETTEN", -11.9, 10.35), ("CHIPS", 11.9, 10.4), ("ENERGIE", 21.65, 6.7)]


def b(r, name, x, y, z0, w, d, h, material):
    return cs.boxes(r, name, [(x, y, z0 + h * 0.5, w, d, h)], material)


def glyph(r, body, x, y, z, tint, size, e=4.0):
    sv.text(r, body, sv.flat(z), x, y, size, sv.glow(tint, e))


def row_y(i):
    return -PLATE[1] * 0.5 + FOOT + (i + 0.5) * PITCH


def socket(r, x, y, tint, number):
    """Sockel: Stahlrahmen, dunkles Bett, Kontakte; links Nummer und Zustandslicht."""
    z = BASE
    sv.ring(r, "Sockelrahmen", x, y, z, (CW + 0.4, CD + 0.4), (CW + 0.08, CD + 0.08), 0.1, cs.m_steel())
    b(r, "Sockelbett", x, y, z, CW + 0.08, CD + 0.08, 0.02, sv.m_dark())
    for sx in (-1, 1):
        for k in range(3):
            b(r, "Kontakt", x + sx * (CW * 0.5 - 0.25), y - 0.55 + k * 0.55, z + 0.02, 0.3, 0.2, 0.02, cs.m_gold())
    lit = tint is not None
    b(r, "Sockellicht", x - CW * 0.5 - 0.4, y, z, 0.1, CD - 0.3, 0.05, sv.glow(tint if lit else PALE, 3.0 if lit else 0.25))
    sv.text(r, number, sv.flat(z + 0.01), x - CW * 0.5 - 1.0, y, 0.5, sv.glow(tint if lit else PALE, 2.0 if lit else 0.9))


def clamp(r, x, y, top):
    """Dauerhaft: Messingklammern über beide Flanken und vier Lötpunkte am Rahmen."""
    for sx in (-1, 1):
        b(r, "Klammer", x + sx * (CW * 0.5 + 0.02), y, BASE + 0.1, 0.16, CD * 0.62, top - BASE - 0.06, sv.m_brass())
        b(r, "Klammerkopf", x + sx * (CW * 0.5 - 0.16), y, top + 0.02, 0.52, CD * 0.62, 0.06, sv.m_brass())
        for sy in (-1, 1):
            dm.cyl(r, "Lot", 0.15, 0.1, (x + sx * (CW * 0.5 + 0.12), y + sy * (CD * 0.5 + 0.12), BASE + 0.15),
                   led.mat("Lot", led.lin(GOLD), 1.0, 0.2, 0.6), 20)


def cart_glas(r, x, y, tint, mark):
    z = BASE + 0.02
    led.rounded_box(r, "Kartusche", (CW, CD, 0.62), (x, y, z + 0.31), sv.m_lack(), 0.2, 0.0, 6)
    sv.ring(r, "Deckelrahmen", x, y, z + 0.62, (CW - 0.2, CD - 0.2), (CW - 0.44, CD - 0.44), 0.05, cs.m_steel())
    b(r, "Zeichengrund", x, y, z + 0.62, CW - 0.44, CD - 0.44, 0.01, sv.m_dark())
    sv.ring(r, "Lichtsaum", x, y, z + 0.63, (CW - 0.46, CD - 0.46), (CW - 0.56, CD - 0.56), 0.012, sv.glow(tint, 2.2))
    glyph(r, mark, x, y, z + 0.645, tint, CD * 0.55)
    b(r, "Glasdeckel", x, y, z + 0.67, CW - 0.44, CD - 0.44, 0.05, sv.m_glass(0.14))
    b(r, "Frontlicht", x, y - CD * 0.5 - 0.005, z + 0.2, CW - 1.0, 0.02, 0.08, sv.glow(tint, 3.0))
    return z + 0.72


def cart_block(r, x, y, tint, mark):
    z = BASE + 0.02
    b(r, "Blocksockel", x, y, z, CW, CD, 0.22, cs.m_steel())
    sv.ring(r, "Kantenlicht", x, y, z + 0.22, (CW - 0.1, CD - 0.1), (CW - 0.26, CD - 0.26), 0.03, sv.glow(tint, 4.0))
    b(r, "Blockgrund", x, y, z + 0.22, CW - 0.26, CD - 0.26, 0.012, sv.m_dark())
    glyph(r, mark, x, y, z + 0.55, tint, CD * 0.58, 5.0)
    b(r, "Lichtblock", x, y, z + 0.25, CW - 0.16, CD - 0.16, 0.75, sv.m_glass(0.16))
    sv.ring(r, "Blockgrat", x, y, z + 1.0, (CW - 0.16, CD - 0.16), (CW - 0.24, CD - 0.24), 0.012, sv.glow(PALE, 0.8))
    for sx in (-1, 1):
        for sy in (-1, 1):
            b(r, "Pfosten", x + sx * (CW * 0.5 - 0.1), y + sy * (CD * 0.5 - 0.1), z + 0.22, 0.14, 0.14, 0.8, cs.m_steel())
    return z + 1.02


def cart_relais(r, x, y, tint, mark):
    z = BASE + 0.02
    b(r, "Relaissockel", x, y, z, CW, CD, 0.2, sv.m_lack())
    sv.ring(r, "Sockelkante", x, y, z + 0.2, (CW, CD), (CW - 0.14, CD - 0.14), 0.02, cs.m_steel())
    coil = dm.cyl(r, "Spule", 0.42 * K, CW - 1.3, (x, y + 0.72 * K, z + 0.2 + 0.44 * K), cs.m_copper(), 32)
    coil.rotation_euler = (0, math.pi * 0.5, 0)
    for sx in (-1, 1):
        b(r, "Spulenbock", x + sx * (CW * 0.5 - 0.5), y + 0.72 * K, z + 0.2, 0.16, 1.0 * K, 0.9 * K, sv.m_brass())
    b(r, "Zeichenplatte", x, y - 0.7 * K, z + 0.2, CW - 0.5, 1.3 * K, 0.5, sv.m_dark())
    sv.ring(r, "Plattensaum", x, y - 0.7 * K, z + 0.7, (CW - 0.5, 1.3 * K), (CW - 0.62, 1.3 * K - 0.12), 0.012, sv.glow(tint, 2.5))
    glyph(r, mark, x, y - 0.7 * K, z + 0.715, tint, CD * 0.35)
    b(r, "Haube", x, y, z + 0.2, CW - 0.12, CD - 0.12, 0.9, sv.m_glass(0.12))
    sv.ring(r, "Haubenkante", x, y, z + 1.1, (CW - 0.12, CD - 0.12), (CW - 0.2, CD - 0.2), 0.012, sv.glow(PALE, 0.7))
    return z + 1.12


CARTS = {"a_glas": cart_glas, "b_block": cart_block, "c_relais": cart_relais}


def board(r, cart):
    w, d = PLATE
    b(r, "Feld", 0, 0, 0, w, d, BASE, sv.m_lack())
    sv.ring(r, "Fase", 0, 0, BASE, (w, d), (w - 0.3, d - 0.3), 0.03, cs.m_steel())
    sv.ring(r, "Messingkante", 0, 0, 0, (w + 0.12, d + 0.12), (w, d), 0.12, sv.m_brass())
    top = sv.flat(BASE + 0.01)
    head_y = d * 0.5 - HEAD * 0.55
    sv.text(r, "DIESER AKT", top, -2.7, head_y, 0.46, sv.glow(PALE, 1.6))
    sv.text(r, "DAUERHAFT", top, 2.7, head_y, 0.46, sv.glow(GOLD, 2.2))
    b(r, "Kopflicht", 0, d * 0.5 - HEAD, BASE, w - 0.9, 0.05, 0.02, sv.glow(PALE, 0.8))
    b(r, "Trennlicht", 0.1, -HEAD * 0.5 + FOOT * 0.5, BASE, 0.06, d - HEAD - FOOT - 0.5, 0.02, sv.glow(GOLD, 1.6))
    for i, entry in enumerate(AKT):
        y = row_y(i)
        socket(r, COL_AKT, y, entry[1] if entry else None, "R%d" % (i + 1))
        if entry:
            cart(r, COL_AKT, y, entry[1], entry[0])
    for i, entry in enumerate(PERM):
        y = row_y(i + 1)
        socket(r, COL_PERM, y, entry[1] if entry else None, "B%d" % (i + 1))
        if entry:
            clamp(r, COL_PERM, y, cart(r, COL_PERM, y, entry[1], entry[0]))
    # Unten rechts der Anschluß: Kontaktleiste, Name, die Ader kommt von Bild-unten (Hub).
    y0 = row_y(0)
    sv.text(r, "SCHALTFELD", top, 2.75, y0 + 0.45, 0.44, sv.glow(PALE, 1.0))
    for k in range(8):
        b(r, "Leiste", 1.0 + k * 0.5, y0 - 0.5, BASE, 0.3, 0.55, 0.03, cs.m_gold())
    for k in (-1, 1):
        b(r, "Ader", 2.75 + k * 0.14, -d * 0.5 - 3.0, 0, 0.1, 6.0, 0.02, sv.glow(CYAN, 2.0))


def neighbours(r):
    """Die Reihe als flache Platzhalter: Wetten links, Chips und Energie nach rechts gerückt."""
    d = PLATE[1]
    for name, x, w in ROW:
        b(r, "Nachbar", x, 0, 0, w, d, 0.06, sv.m_dark())
        sv.ring(r, "Nachbarrand", x, 0, 0, (w, d), (w - 0.2, d - 0.2), 0.09, cs.m_steel())
        sv.text(r, name, sv.flat(0.08), x, 0, 1.1, sv.glow(PALE, 0.7))


def clear():
    doomed = set()
    for ob in bpy.data.objects:
        if ob.name.startswith("Schaltfeld"):
            doomed.add(ob)
            doomed.update(ob.children_recursive)
    for ob in doomed:
        bpy.data.objects.remove(ob, do_unlink=True)


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else ["a", "b", "c"]
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1000
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    for name, fn in CARTS.items():
        if name[0] not in only:
            continue
        clear()
        r = cs.root("Schaltfeld")
        board(r, fn)
        neighbours(r)
        sv.shoot(cam, aim, scene, (4.0, 0, 0.3), (4.0, -12.0, 56.0), 38, os.path.join(out, "%s_reihe.png" % name))
        sv.shoot(cam, aim, scene, (0, 0, 0.3), (0, -7.0, 27.0), 38, os.path.join(out, "%s_spiel.png" % name))
        sv.shoot(cam, aim, scene, (-1.5, -3.0, 0.5), (-9.0, -13.0, 7.0), 50, os.path.join(out, "%s_nah.png" % name))
    print("ok")
