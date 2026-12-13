"""Fumble: ENTWURF - der KÖRPER eines Stempels (2026-12-13). Zelle = Brett-Zelle 1,92 Welt,
Stempel stapeln nicht. Links ein Brett 6 × 6 mit drei gelegten Stempeln, rechts lose Stempel.
Drei Fassungen:
  a_plakette  massive Kachel im Material der Sorte, Wirkung groß auf dem Deckel
  b_fassung   offener Rahmen je Zelle, die Würfelzahl liest durch die Öffnung, Wirkung auf der Ecklasche
  c_fenster   Epoxid-Baustein mit getöntem Glasfenster je Zelle und Goldfingern am Umriß
Aufruf: blender -b -P tools/blender_stamp_body_variants.py -- <ausgabe-ordner> [a,b,c]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_place_variants as sv
import blender_chip_screens as cs

dm, led = sv.dm, sv.led

U = 1.92
TINT = {"zahl": "#50fa7b", "material": "#ff79c6", "rune": "#ffd319", "sonder": "#9bd8ff"}
INK = {"zahl": "#ffc94d", "material": "#ffd6e8", "rune": "#ffd319", "sonder": "#9bd8ff"}
WORDS = {"zahl": ["+2", "+3", "+5", "+1", "+4"], "material": ["RUB", "GLD", "OPL", "JAD"],
         "sonder": ["×2", "SPG", "PRS"]}
RUNES = [[[(0.3, 0.8), (0.3, 0.2), (0.5, 0.45), (0.7, 0.2), (0.7, 0.8)]],
         [[(0.5, 0.85), (0.5, 0.15)], [(0.25, 0.2), (0.5, 0.5), (0.75, 0.2)]],
         [[(0.55, 0.15), (0.3, 0.4), (0.55, 0.6)], [(0.45, 0.4), (0.7, 0.62), (0.45, 0.85)]]]
PUNKT = [(0, 0)]
PAAR = [(0, 0), (1, 0)]
LINIE3 = [(0, 0), (1, 0), (2, 0)]
WINKEL = [(0, 0), (0, 1), (1, 1)]
KREUZ = [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)]
X3 = [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)]
RING3 = [(x, y) for y in range(3) for x in range(3) if (x, y) != (1, 1)]
RING4 = [(x, y) for y in range(4) for x in range(4) if x in (0, 3) or y in (0, 3)]
BASE = [[4, 4, 4, 2, 4, 1], [2, 2, 152, 3, 2, 2], [3, 3, 3, 3, 3, 3], [4, 4, 4, 4, 24, 4],
        [5, 5, 5, 5, 5, 13], [6, 6, 6, 6, 6, 6]]
BOARD = (-7.0, 0.0)
DIE_TOP = 0.1
SIDES = [(0, -1), (1, 0), (0, 1), (-1, 0)]


def b(r, name, x, y, z0, w, d, h, material):
    return cs.boxes(r, name, [(x, y, z0 + h * 0.5, w, d, h)], material)


def seg(r, name, p0, p1, z0, w, h, material):
    """Schräger Steg von p0 nach p1."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    o = cs.boxes(r, name, [(0, 0, 0, math.hypot(dx, dy) + w * 0.6, w, h)], material)
    o.location = ((p0[0] + p1[0]) * 0.5, (p0[1] + p1[1]) * 0.5, z0 + h * 0.5)
    o.rotation_euler = (0, 0, math.atan2(dy, dx))
    return o


def m_body(sort):
    return {"zahl": sv.m_lack(),
            "material": led.mat("Quarz", (0.3, 0.08, 0.17), 0.0, 0.05, 0.0, 0.62),
            "rune": led.mat("Basalt", (0.028, 0.028, 0.034), 0.0, 0.3, clearcoat=0.5),
            "sonder": cs.m_board()}[sort]


def m_rim(sort):
    return {"zahl": cs.m_gold(), "material": led.mat("Rosegold", led.lin("#e0a58c"), 1.0, 0.25),
            "rune": sv.glow(TINT["rune"], 1.1), "sonder": cs.m_steel()}[sort]


def mark(r, sort, i, x, y, z, size, e=4.0):
    """Die Wirkung einer Zelle: Wort oder Futhark-Zeichen, Kantenlänge size."""
    material = sv.glow(INK[sort], e)
    if sort != "rune":
        word = WORDS[sort][i % len(WORDS[sort])]
        sv.text(r, word, sv.flat(z), x, y, size * (0.62 if len(word) > 2 else 0.8), material)
        return
    for stroke in RUNES[i % 3]:
        for k in range(len(stroke) - 1):
            p0 = (x + (stroke[k][0] - 0.5) * size, y + (0.5 - stroke[k][1]) * size)
            p1 = (x + (stroke[k + 1][0] - 0.5) * size, y + (0.5 - stroke[k + 1][1]) * size)
            seg(r, "Rune", p0, p1, z, size * 0.085, 0.012, material)


def edges(cells):
    """Außenkanten: (Zelle, Richtung) ohne Nachbar."""
    have = set(cells)
    return [(c, d) for c in cells for d in SIDES if (c[0] + d[0], c[1] + d[1]) not in have]


def strip(r, name, x, y, d, inset, z0, w, h, material, length=U):
    """Leiste längs der Kante d einer Zelle, um inset nach innen gerückt."""
    px, py = x + d[0] * (U * 0.5 - inset), y - d[1] * (U * 0.5 - inset)
    if d[0] == 0:
        b(r, name, px, py, z0, length, w, h, material)
    else:
        b(r, name, px, py, z0, w, length, h, material)


def bridges(r, cells, ox, oy, z0, h, material):
    """Träger-Stege zwischen Zellen, die sich nur an der Ecke berühren."""
    have = set(cells)
    for c in cells:
        for d in ((1, 1), (-1, 1)):
            n = (c[0] + d[0], c[1] + d[1])
            if n in have and (c[0] + d[0], c[1]) not in have and (c[0], c[1] + d[1]) not in have:
                seg(r, "Steg", (ox + c[0] * U, oy - c[1] * U), (ox + n[0] * U, oy - n[1] * U), z0, 0.34, h, material)


def lamps(r, x, y, z, charges, cap, radius, inset):
    for k in range(cap):
        dm.cyl(r, "Ladung", radius, 0.03, (x + U * 0.5 - inset - 0.1 - k * radius * 3.2, y - U * 0.5 + inset, z),
               sv.glow("#ffffff", 5.0) if k < charges else sv.m_dark(), 20)


def stamp_plakette(r, sort, cells, ox, oy, z0, charges, cap):
    h = 0.24
    tint = TINT[sort]
    bridges(r, cells, ox, oy, z0, h * 0.6, cs.m_steel())
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        if sort == "material":
            b(r, "Spiegel", x, y, z0, U, U, 0.04, led.mat("Spiegel", (0.5, 0.42, 0.45), 1.0, 0.08))
            b(r, "Kachel", x, y, z0 + 0.04, U, U, h - 0.04, m_body(sort))
        else:
            b(r, "Kachel", x, y, z0, U, U, h, m_body(sort))
        mark(r, sort, i, x, y, z0 + h + 0.004, U * 0.56)
    for c, d in edges(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        strip(r, "Einlage", x, y, d, 0.1, z0 + h, 0.06, 0.012, m_rim(sort), U - 0.14)
        strip(r, "Lichtkante", x, y, d, -0.004, z0 + h * 0.42, 0.012, 0.035, sv.glow(tint, 2.2), U - 0.1)
    x, y = ox + cells[0][0] * U, oy - cells[0][1] * U
    lamps(r, x, y, z0 + h + 0.015, charges, cap, 0.07, 0.3)


def stamp_fassung(r, sort, cells, ox, oy, z0, charges, cap):
    h, bar = 0.2, 0.19
    tint = TINT[sort]
    bridges(r, cells, ox, oy, z0, h * 0.7, cs.m_steel())
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        sv.ring(r, "Rahmen", x, y, z0, (U, U), (U - bar * 2, U - bar * 2), h, m_body(sort))
        sv.ring(r, "Lippe", x, y, z0 + 0.02, (U - bar * 2 + 0.02, U - bar * 2 + 0.02), (U - bar * 2 - 0.03, U - bar * 2 - 0.03),
                0.05, sv.glow(tint, 1.6))
        # Ecklasche oben links mit der Wirkung
        tx, ty = x - U * 0.5 + 0.42, y + U * 0.5 - 0.31
        b(r, "Lasche", tx, ty, z0, 0.84, 0.62, h + 0.02, m_body(sort) if sort != "material" else sv.m_lack())
        sv.ring(r, "Laschenrand", tx, ty, z0 + h + 0.02, (0.84, 0.62), (0.76, 0.54), 0.01, m_rim(sort))
        mark(r, sort, i, tx, ty, z0 + h + 0.026, 0.5, 5.0)
    for c, d in edges(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        strip(r, "Einlage", x, y, d, 0.06, z0 + h, 0.04, 0.012, m_rim(sort), U - 0.1)
    x, y = ox + cells[0][0] * U, oy - cells[0][1] * U
    lamps(r, x, y, z0 + h + 0.015, charges, cap, 0.055, 0.1)


def stamp_fenster(r, sort, cells, ox, oy, z0, charges, cap):
    h, bar = 0.22, 0.13
    tint = TINT[sort]
    epoxy = led.mat("Epoxid", (0.012, 0.012, 0.016), 0.0, 0.42)
    glass = led.mat("Fenster_" + sort, led.lin(tint), 0.0, 0.03, 0.0, 0.2)
    bridges(r, cells, ox, oy, z0, h, epoxy)
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        sv.ring(r, "Baustein", x, y, z0, (U, U), (U - bar * 2, U - bar * 2), h, epoxy)
        b(r, "Fenster", x, y, z0 + h - 0.07, U - bar * 2, U - bar * 2, 0.05, glass)
        sv.ring(r, "Fenstergrat", x, y, z0 + h, (U - bar * 2 + 0.05, U - bar * 2 + 0.05), (U - bar * 2, U - bar * 2), 0.008,
                sv.glow(tint, 2.4))
        # Wirkung gelasert ins Glas, oben links - die Würfelzahl bleibt in der Mitte frei
        mark(r, sort, i, x - U * 0.5 + bar + 0.34, y + U * 0.5 - bar - 0.27, z0 + h - 0.015, 0.5, 5.0)
    for c, d in edges(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        for k in (-2, -1, 0, 1, 2):
            px, py = x + d[0] * (U * 0.5 - 0.05), y - d[1] * (U * 0.5 - 0.05)
            if d[0] == 0:
                b(r, "Finger", px + k * 0.34, py, z0 + h - 0.01, 0.16, 0.1, 0.02, cs.m_gold())
            else:
                b(r, "Finger", px, py + k * 0.34, z0 + h - 0.01, 0.1, 0.16, 0.02, cs.m_gold())
    x, y = ox + cells[0][0] * U, oy - cells[0][1] * U
    dm.cyl(r, "Kerbe", 0.09, 0.02, (x - U * 0.5 + 0.02, y - U * 0.5 + 0.02, z0 + h), cs.m_steel(), 20)
    lamps(r, x, y, z0 + h + 0.012, charges, cap, 0.045, 0.065)


STAMPS = {"a_plakette": stamp_plakette, "b_fassung": stamp_fassung, "c_fenster": stamp_fenster}
# gelegt: (Sorte, Form, Spalte, Reihe, Ladungen, Höchstzahl)
LAID = [("zahl", KREUZ, 1, 0, 2, 3), ("material", WINKEL, 4, 3, 1, 2), ("rune", RING3, 0, 3, 2, 2)]
# lose: (Sorte, Form, x, y der Zelle 0|0, Ladungen, Höchstzahl)
LOOSE = [("zahl", RING4, 2.6, 4.6, 1, 1), ("rune", X3, 11.6, 4.6, 1, 2), ("sonder", LINIE3, 11.6, -2.4, 1, 1),
         ("material", PAAR, 2.6, -4.4, 2, 2), ("zahl", PUNKT, 7.8, -4.4, 3, 3)]


def board(r):
    cx, cy = BOARD
    b(r, "Brett", cx, cy, -0.04, 6 * U + 0.5, 6 * U + 0.5, 0.06, sv.m_lack())
    sv.ring(r, "Brettkante", cx, cy, 0, (6 * U + 0.5, 6 * U + 0.5), (6 * U + 0.36, 6 * U + 0.36), 0.04, cs.m_steel())
    body = led.mat("Wuerfelkoerper", (0.7, 0.71, 0.76), 0.0, 0.3, clearcoat=0.6)
    face = led.mat("Wuerfelseite", (0.02, 0.02, 0.03), 0.0, 0.3)
    for row in range(6):
        for col in range(6):
            x, y = cell_xy(col, row)
            b(r, "Platte", x, y, 0, U - 0.03, U - 0.03, DIE_TOP, body)
            b(r, "Seite", x, y, DIE_TOP, U * 0.78, U * 0.78, 0.002, face)
            word = str(BASE[row][col])
            sv.text(r, word, sv.flat(DIE_TOP + 0.004), x, y, U * (0.5 if len(word) < 3 else 0.36), sv.glow("#ffffff", 2.2))


def cell_xy(col, row):
    return BOARD[0] + (col - 2.5) * U, BOARD[1] + (2.5 - row) * U


def clear():
    doomed = set()
    for ob in bpy.data.objects:
        if ob.name.startswith("Stempelszene"):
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
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    for name, fn in STAMPS.items():
        if name[0] not in only:
            continue
        clear()
        r = cs.root("Stempelszene")
        board(r)
        for sort, cells, col, row, charges, cap in LAID:
            x, y = cell_xy(col, row)
            fn(r, sort, cells, x, y, DIE_TOP + 0.004, charges, cap)
        for sort, cells, x, y, charges, cap in LOOSE:
            fn(r, sort, cells, x, y, 0.0, charges, cap)
        sv.shoot(cam, aim, scene, (2.6, -0.4, 0.0), (2.6, -11.0, 37.0), 38, os.path.join(out, "%s_tisch.png" % name))
        sv.shoot(cam, aim, scene, (-7.0, -1.6, 0.2), (-10.5, -11.5, 9.0), 50, os.path.join(out, "%s_brett_nah.png" % name))
        sv.shoot(cam, aim, scene, (8.5, 1.0, 0.2), (5.0, -9.5, 9.5), 50, os.path.join(out, "%s_lose_nah.png" % name))
    print("ok")
