"""Fumble: ENTWURF - die neun OVERRIDES als echte PC-Teile, schlicht (2026-12-17,
docs/plan_apparate_und_topf.md). Jedes Teil trägt EINE echte Werkstoff-Farbe und ein kleines Licht; keine Würfel, keine Ware.
Aufruf: blender -b -P tools/blender_override_bodies.py -- <ausgabe-ordner> [namen,...|alle|feld]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_apparat_wabe as w

av, sv, cs, led = w.av, w.sv, w.cs, w.av.led
SIGNAL = "#6cff00"
INK = "#b9c0cc"
RED = "#ff3038"
BASE, CORE_H = w.BASE, w.CORE_H


def m_black():
    return led.mat("Kunststoff", (0.022, 0.024, 0.03), 0.0, 0.5)


def m_alu():
    return led.mat("Alu", (0.42, 0.44, 0.48), 0.85, 0.42)


def m_dim():
    return led.mat("Grau", (0.075, 0.08, 0.095), 0.2, 0.5)


def m_pins():
    return led.mat("Kontaktgold", (0.5, 0.36, 0.13), 0.9, 0.4)


def paint(name, rgb, metal=0.0, rough=0.4):
    """Lack, Platine oder eloxiertes Metall: Farbe aus dem Werkstoff, kein Leuchten."""
    return led.mat(name, rgb, metal, rough)


PETROL = ("Petrol", (0.02, 0.36, 0.42), 0.2, 0.4)
ORANGE = ("Orange", (0.72, 0.17, 0.015), 0.0, 0.42)
CREAM = ("Creme", (0.62, 0.55, 0.4), 0.0, 0.5)
BOARD_BLUE = ("PlatineBlau", (0.012, 0.07, 0.3), 0.05, 0.38)
BOARD_GREEN = ("PlatineGruen", (0.012, 0.17, 0.06), 0.05, 0.38)
WHITE = ("Weiss", (0.62, 0.64, 0.68), 0.0, 0.38)
COPPER = ("Kupfer", (0.78, 0.27, 0.11), 0.85, 0.36)
BLUE = ("EloxalBlau", (0.025, 0.14, 0.62), 0.5, 0.34)


def box(r, name, size, loc, m, corner=0.05):
    return led.rounded_box(r, name, size, loc, m, corner, 0.0, 5)


def b(r, name, items, m):
    return cs.boxes(r, name, items, m)


def lamp(r, x, y, z, tint):
    av.cyl(r, "Leuchte", x, y, z, 0.045, 0.03, sv.glow(tint, 4.0), 20)


def print_on(r, body, x, y, z, size):
    sv.text(r, body, sv.flat(z), x, y, size, sv.glow(INK, 0.55))


def rollback(r, x, y, z, tint):
    """Festplatte, Deckel ab: eine Scheibe, ein Arm."""
    box(r, "Rahmen", (1.45, 1.75, 0.34), (0, 0, 0.17), paint(*PETROL), 0.1)
    box(r, "Wanne", (1.3, 1.6, 0.02), (0, 0, 0.345), m_black(), 0.08)
    av.cyl(r, "Scheibe", 0, 0.16, 0.36, 0.61, 0.04, led.mat("Scheibe", (0.5, 0.52, 0.56), 1.0, 0.3), 96)
    av.cyl(r, "Nabe", 0, 0.16, 0.4, 0.17, 0.05, m_dim(), 40)
    av.cyl(r, "Lager", 0.42, -0.6, 0.36, 0.14, 0.12, m_alu(), 32)
    av.tube(r, "Arm", (0.42, -0.6, 0.47), (0.16, -0.12, 0.45), 0.045, paint(*COPPER))
    lamp(r, -0.52, -0.68, 0.35, tint)


def backup(r, x, y, z, tint):
    """Kleiner Netzwerkspeicher mit zwei Einschüben."""
    e = w.empty(r, (0, 0.1, 0.5), (math.radians(-24), 0, 0))
    box(r, "Fuss", (1.1, 0.8, 0.14), (0, 0.1, 0.07), m_dim(), 0.05)
    box(e, "Gehaeuse", (1.5, 0.75, 1.0), (0, 0.1, 0.1), m_black(), 0.07)
    for sx in (-1, 1):
        box(e, "Einschub", (0.62, 0.05, 0.84), (sx * 0.34, -0.29, 0.1), paint(*ORANGE), 0.02)
        b(e, "Griff", [(sx * 0.34, -0.33, 0.4, 0.46, 0.04, 0.07)], m_alu())
        b(e, "Leuchte", [(sx * 0.34, -0.325, -0.2, 0.12, 0.02, 0.05)], sv.glow(tint, 4.0))


def bootloader(r, x, y, z, tint):
    """BIOS-Baustein im Sockel."""
    box(r, "Fassung", (1.25, 1.7, 0.16), (0, 0, 0.08), paint(*CREAM), 0.04)
    for k in range(7):
        for sx in (-1, 1):
            b(r, "Bein", [(sx * 0.58, -0.63 + k * 0.21, 0.25, 0.2, 0.09, 0.05), (sx * 0.66, -0.63 + k * 0.21, 0.17, 0.05, 0.09, 0.2)], m_alu())
    box(r, "Baustein", (1.02, 1.56, 0.3), (0, 0, 0.34), m_black(), 0.03)
    av.cyl(r, "Kerbe", 0, 0.7, 0.485, 0.1, 0.012, m_dim(), 32)
    box(r, "Aufkleber", (0.8, 0.62, 0.012), (0, 0.08, 0.492), paint(*BOARD_BLUE), 0.03)
    print_on(r, "BIOS", 0, 0.08, 0.506, 0.4)
    lamp(r, -0.36, -0.6, 0.48, tint)


def overflow(r, x, y, z, tint):
    """Siebensegment-Anzeige: der Kontostand."""
    e = w.empty(r, (0, 0.05, 0.36), (math.radians(28), 0, 0))
    box(r, "Fuss", (1.5, 0.9, 0.12), (0, 0.05, 0.06), m_alu(), 0.06)
    box(e, "Anzeige", (1.75, 0.95, 0.3), (0, 0, 0.1), m_black(), 0.05)
    box(e, "Fenster", (1.58, 0.76, 0.01), (0, 0, 0.255), sv.m_dark(), 0.03)
    seg = {"a": (0, 1, 0), "b": (0.5, 0.5, 1), "c": (0.5, -0.5, 1), "d": (0, -1, 0), "e": (-0.5, -0.5, 1), "f": (-0.5, 0.5, 1), "g": (0, 0, 0)}
    for k, lit in enumerate(("g", "abcdg", "afgcd")):
        cx = -0.5 + k * 0.5
        for key, (u, v, up) in seg.items():
            size = (0.05, 0.2, 0.012) if up else (0.2, 0.05, 0.012)
            b(e, "Segment", [(cx + u * 0.28, v * 0.26, 0.268, *size)], sv.glow(RED, 2.6) if key in lit else paint("SegmentAus", (0.09, 0.02, 0.024), 0.0, 0.5))


def prognose(r, x, y, z, tint):
    """Kameramodul: Platine, Objektiv, Linse."""
    box(r, "Platine", (1.4, 1.4, 0.1), (0, 0, 0.05), paint(*BOARD_BLUE), 0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            av.cyl(r, "Schraube", sx * 0.57, sy * 0.57, 0.1, 0.075, 0.05, m_alu(), 24)
    box(r, "Halter", (0.98, 0.98, 0.26), (0, 0, 0.22), m_black(), 0.06)
    av.cyl(r, "Objektiv", 0, 0, 0.34, 0.45, 0.42, m_black(), 72)
    av.torus(r, "Fassung", (0, 0, 0.76), 0.4, 0.045, m_pins())
    av.cyl(r, "Tubus", 0, 0, 0.74, 0.36, 0.012, sv.m_dark(), 64)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=0.3, location=(0, 0, 0.72))
    o = bpy.context.active_object
    o.scale.z = 0.35
    o.data.materials.append(led.mat("Linse", (0.16, 0.03, 0.3), 0.3, 0.06, clearcoat=1.0))
    bpy.ops.object.shade_smooth()
    o.parent = r
    lamp(r, 0.36, -0.57, 0.1, tint)


def fan(r, x, y, z, rad, hub_light=None):
    av.cyl(r, "Luefterloch", x, y, z, rad, 0.012, sv.m_dark(), 64)
    for k in range(9):
        a = math.tau * k / 9
        pts = [(x + rad * t * math.cos(a + t * 0.75), y + rad * t * math.sin(a + t * 0.75)) for t in (0.25, 0.5, 0.75, 0.93)]
        for p, q in zip(pts, pts[1:]):
            av.tube(r, "Blatt", (*p, z + 0.03), (*q, z + 0.03), 0.045, m_dim())
    av.cyl(r, "Nabe", x, y, z + 0.01, rad * 0.3, 0.07, m_alu(), 40)
    av.torus(r, "Luefterring", (x, y, z + 0.02), rad, 0.025, m_dim())


def shader(r, x, y, z, tint):
    """Grafikkarte, liegend, zwei Lüfter."""
    b(r, "Karte", [(0.02, 0, 0.1, 1.84, 1.12, 0.05)], paint(*BOARD_GREEN))
    b(r, "Stecker", [(-0.15, -0.62, 0.1, 1.0, 0.14, 0.04)], m_pins())
    box(r, "Haube", (1.8, 1.06, 0.34), (0.04, 0.02, 0.3), paint(*WHITE), 0.08)
    b(r, "Slotblech", [(-0.92, 0.02, 0.3, 0.05, 1.2, 0.56)], m_alu())
    for sx in (-1, 1):
        fan(r, 0.04 + sx * 0.43, 0.02, 0.475, 0.38)
    b(r, "Lichtleiste", [(0.04, -0.515, 0.34, 0.5, 0.02, 0.035)], sv.glow(tint, 3.5))


def kompressor(r, x, y, z, tint):
    """Prozessorkühler: Bodenplatte und Lamellen."""
    box(r, "Boden", (1.5, 1.5, 0.14), (0, 0, 0.07), m_dim(), 0.06)
    b(r, "Lamellen", [(-0.63 + k * 0.126, 0, 0.5, 0.05, 1.36, 0.74) for k in range(11)], paint(*COPPER))
    b(r, "Klammer", [(0, 0, 0.9, 1.62, 0.16, 0.05)], m_black())
    for sx in (-1, 1):
        b(r, "Klammerarm", [(sx * 0.79, 0, 0.5, 0.05, 0.16, 0.82)], m_black())
    lamp(r, 0.0, 0.0, 0.92, tint)


def cache(r, x, y, z, tint):
    """Zwei Speicherriegel in ihren Steckplätzen."""
    for k, sy in enumerate((-1, 1)):
        yy = sy * 0.3
        box(r, "Steckplatz", (1.85, 0.24, 0.2), (0, yy, 0.1), m_black(), 0.03)
        for sx in (-1, 1):
            b(r, "Riegelhebel", [(sx * 0.88, yy, 0.3, 0.1, 0.16, 0.34)], m_dim())
        b(r, "Riegel", [(0, yy, 0.52, 1.64, 0.14, 0.66)], paint(*BLUE))
        b(r, "Nut", [(0, yy - 0.072, 0.56, 1.3, 0.01, 0.05), (0, yy - 0.072, 0.44, 1.3, 0.01, 0.05)], m_black())
        b(r, "Kamm", [(-0.66 + q * 0.22, yy, 0.88, 0.14, 0.14, 0.08) for q in range(7)], paint(*BLUE))
    b(r, "Leuchte", [(0.5, -0.378, 0.74, 0.16, 0.012, 0.05), (0.5, -0.3, 0.925, 0.14, 0.06, 0.012)], sv.glow(tint, 4.0))


def dual_core(r, x, y, z, tint):
    """Prozessor ohne Deckel: zwei blanke Kerne."""
    box(r, "Sockel", (1.75, 1.75, 0.14), (0, 0, 0.07), m_black(), 0.06)
    box(r, "Traeger", (1.5, 1.5, 0.1), (0, 0, 0.19), paint(*BOARD_GREEN), 0.03)
    b(r, "Kontakte", [(-0.6 + k * 0.15, sy * 0.67, 0.245, 0.07, 0.07, 0.012) for k in range(9) for sy in (-1, 1)], m_pins())
    for sx in (-1, 1):
        box(r, "Kern", (0.46, 0.84, 0.12), (sx * 0.31, 0, 0.3), led.mat("Silizium", (0.42, 0.45, 0.54), 0.7, 0.36), 0.02)
    b(r, "Bruecke", [(0, 0, 0.26, 0.16, 0.1, 0.03)], sv.glow(tint, 3.5))


BODIES = [("rollback", "ROLLBACK", rollback), ("backup", "BACKUP", backup), ("bootloader", "BOOTLOADER", bootloader),
          ("overflow", "OVERFLOW", overflow), ("prognose", "PROGNOSE", prognose), ("shader", "SHADER", shader),
          ("kompressor", "KOMPRESSOR", kompressor), ("cache", "CACHE", cache), ("dual_core", "DUAL-CORE", dual_core)]
FN = {key: fn for key, _, fn in BODIES}


def socket(r, x, y, key):
    """Ruhiger Sockel: dunkles Metall, feine helle Kante statt eines Lichtrahmens."""
    w.prism(r, "Sockelfuss", x, y, BASE, w.CORE, 0.14, m_black(), 0)
    w.prism(r, "Sockel", x, y, BASE + 0.12, w.CORE, CORE_H - 0.12, m_dim(), 0, w.CORE - 0.08)
    w.wire(r, "Sockelkante", w.hex_pts(x, y, BASE + CORE_H, w.CORE - 0.1, 0), 0.016, m_alu())
    FN[key](w.empty(r, (x, y, BASE + CORE_H), scale=0.86), 0, 0, 0, SIGNAL)


def patch(r, x, y, side, icon=None, rarity=None):
    """Patch-Kachel in Schwarz und Metall; Rand und Punkte zeigen die Seltenheit."""
    a = math.radians(side)
    d = w.CORE + w.GAP + w.TILE
    cx, cy = x + d * math.cos(a), y + d * math.sin(a)
    turn = 0
    if icon is None:
        w.prism(r, "Bett", cx, cy, BASE, w.TILE - 0.08, 0.012, sv.m_dark(), turn, bevel=0)
        w.wire(r, "Bettkante", w.hex_pts(cx, cy, BASE + 0.015, w.TILE - 0.06, turn), 0.014, m_dim())
        return
    w.prism(r, "Kachel", cx, cy, BASE, w.TILE, w.TILE_H, m_dim(), turn, w.TILE - 0.08)
    w.prism(r, "Feld", cx, cy, BASE + w.TILE_H - 0.01, w.TILE - 0.16, 0.02, m_black(), turn, bevel=0)
    w.wire(r, "Rand", w.hex_pts(cx, cy, BASE + w.TILE_H + 0.012, w.TILE - 0.14, turn), 0.024, sv.glow(rarity, 1.1))
    for pts in w.ICONS[icon]:
        w.wire(r, "Zeichen", [(cx + u * 0.38, cy + v * 0.38 + 0.06, BASE + w.TILE_H + 0.03) for u, v in pts], 0.026, sv.glow(INK, 1.0))
    n = w.PIPS[rarity]
    for k in range(n):
        av.cyl(r, "Punkt", cx + (k - (n - 1) * 0.5) * 0.16, cy - 0.46, BASE + w.TILE_H, 0.045, 0.03, sv.glow(rarity, 2.0), 16)


def override(r, x, y, key, ups):
    socket(r, x, y, key)
    for k, side in enumerate(w.SIDES):
        patch(r, x, y, side, *(ups[k] if k < len(ups) else ()))


def label(r, x, y, text, n):
    sv.text(r, text, sv.flat(BASE + 0.015), x, y + 0.3, 0.58, sv.glow(INK, 1.0))
    for k in range(5):
        w.prism(r, "Zaehler", x - 0.8 + k * 0.4, y - 0.45, BASE, 0.11, 0.03,
                sv.glow(SIGNAL, 1.8) if k < n else m_dim(), 0, bevel=0)


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else None
    cam, aim, scene = sv.setup()
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    matt = led.mat("Matt", (0.010, 0.011, 0.016), 0.0, 1.0)

    def fresh():
        av.clear()
        return cs.root("Apparate")

    for key, _, _ in BODIES:
        if only and key not in only:
            continue
        r = fresh()
        b(r, "Feld", [(0, 0, BASE * 0.5, 14, 14, BASE)], matt)
        socket(r, 0, 0, key)
        scene.render.resolution_x, scene.render.resolution_y = 760, 700
        sv.shoot(cam, aim, scene, (0, 0.0, 1.05), (-1.7, -6.0, 6.6), 78, os.path.join(out, key + ".png"))
    if not only or "alle" in only:
        r = fresh()
        b(r, "Feld", [(0, 0, BASE * 0.5, 30, 24, BASE)], matt)
        for i, (key, text, _) in enumerate(BODIES):
            x, y = (i % 3 - 1) * 4.2, (1 - i // 3) * 4.3 + 0.5
            socket(r, x, y, key)
            sv.text(r, text, sv.flat(BASE + 0.015), x, y - 1.65, 0.5, sv.glow(INK, 1.0))
        scene.render.resolution_x, scene.render.resolution_y = 1300, 1000
        sv.shoot(cam, aim, scene, (0, 0.2, 0.5), (0, -13.0, 25.0), 46, os.path.join(out, "spielkamera.png"))
    if not only or "feld" in only:
        rare, com, leg = w.RARE, w.COMMON, w.LEGEND
        r = fresh()
        av.plate(r)
        rows = [("rollback", "ROLLBACK", [("kette", rare), ("muenze", com), ("ziel", com), ("ruecklauf", rare), ("unendlich", leg)]),
                ("shader", "SHADER", [("wachsen", com), ("schild", rare), ("pfeil", com)]), ("cache", "CACHE", [("wachsen", rare)])]
        for i, (key, text, ups) in enumerate(rows):
            side = -1 if i % 2 == 0 else 1
            x, y = side * 2.5, (1 - i) * 4.75 + 0.35
            override(r, x, y, key, ups)
            label(r, -side * 2.75, y - 0.3, text, len(ups))
        av.neighbours(r)
        scene.render.resolution_x, scene.render.resolution_y = 1500, 1000
        sv.shoot(cam, aim, scene, (0, 0.2, 0.5), (0, -13.0, 25.0), 38, os.path.join(out, "feld_spiel.png"))
        sv.shoot(cam, aim, scene, (-0.4, 2.6, 0.9), (-5.0, -10.5, 12.5), 46, os.path.join(out, "feld_nah.png"))
    print("ok")
