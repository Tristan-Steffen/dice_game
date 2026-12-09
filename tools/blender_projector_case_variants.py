"""Fumble: ENTWURF - der flache TRANSPORTKOFFER des Projektors im Schubfach (2026-12-08).
Der Projektor ist 2,1 Welt hoch, das Maul des Sockels 1,1: verkauft wird er darum im Koffer
(höchstens 0,9 hoch, 7,4 × 5,8 im Fach 8,7 × 7,5). Drei Fassungen:
  a_flightcase  schwarzer Lackkoffer mit Stahlecken, Schnappern und Leucht-Umriß des Projektors
  b_bausatz     flache Schale unter Rauchglas: Linsenring, Sockelplatte und Kabel im Schaum
  c_kartusche   gerippte Stahlkartusche mit Bullauge über der Linse, Kabel in der Randnut
Aufruf: blender -b -P tools/blender_projector_case_variants.py -- <ausgabe-ordner> [a,b,c]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_place_variants as sv
import blender_shop_hood_refine as hr
import blender_shop_place_mech as mech
import blender_chip_screens as cs
import blender_shop_counter_variants as cv

dm, led = sv.dm, sv.led

ENERGY = "#a66bff"
PALE = "#c9d2ec"
GOLD = "#ffd319"
TRAY = (9.2, 8.0)
NOSE = 1.0
DECK = 1.25
BED = 0.1
CASE = (7.4, 5.8)


def b(r, name, x, y, z0, w, d, h, material):
    return cs.boxes(r, name, [(x, y, z0 + h * 0.5, w, d, h)], material)


def m_foam():
    return led.mat("Schaum", (0.02, 0.02, 0.025), 0.0, 0.95)


def m_alu():
    return led.mat("Alu", (0.55, 0.57, 0.62), 1.0, 0.35)


def m_cable():
    return led.mat("Kabel", (0.03, 0.03, 0.035), 0.0, 0.5)


def drawer(r):
    """Schubfach vor der Sockelfront samt Nase, Preis und Stück Theke dahinter."""
    w, d = TRAY
    b(r, "Schubboden", 0, 0, 0, w, d, BED, mech.m_bed())
    for s in (-1, 1):
        b(r, "Schubwand", s * (w * 0.5 - 0.13), 0, BED, 0.26, d, 0.46, hr.m_satin())
        b(r, "Schubrahmen", s * (w * 0.5 - 0.13), 0, BED + 0.46, 0.26, d, 0.03, cs.m_steel())
        b(r, "Lichtlippe", s * (w * 0.5 - 0.28), 0, 0.17, 0.03, d - 0.3, 0.05, sv.glow(ENERGY, 1.8))
    ny = -d * 0.5 - NOSE * 0.5
    b(r, "Schubnase", 0, ny, 0, w, NOSE, 0.72, sv.m_lack())
    b(r, "Nasenkante", 0, ny, 0.72, w, NOSE, 0.03, cs.m_steel())
    b(r, "Nasenlicht", 0, ny - NOSE * 0.5 - 0.005, 0.08, w - 0.6, 0.03, 0.08, sv.glow(ENERGY, 3.0))
    b(r, "Nasenschild", -0.75, ny, 0.75, w - 2.0, NOSE - 0.22, 0.01, sv.m_dark())
    top = sv.flat(0.762)
    sv.text(r, "PROJEKTOR", top, -w * 0.5 + 0.55, ny, 0.52, sv.glow(PALE, 1.6), "LEFT")
    sv.text(r, "5", top, 2.3, ny, 0.66, sv.glow(ENERGY, 4.5), "RIGHT")
    # Sockel der Theke mit Maul.
    wy = d * 0.5
    b(r, "Sockel", 0, wy + 2.0, 0, w + 6.0, 4.0, DECK, sv.m_lack())
    b(r, "Maul", 0, wy - 0.01, 0, w + 0.08, 0.03, DECK - 0.16, sv.m_dark())
    b(r, "Sockellicht", 0, wy - 0.012, DECK - 0.1, w + 5.0, 0.03, 0.05, sv.glow(ENERGY, 2.5))
    b(r, "Deckkante", 0, wy + 0.03, DECK, w + 6.0, 0.06, 0.03, cs.m_steel())
    sv.text(r, "UNTER DER THEKE", sv.flat(DECK + 0.005), 0, wy + 0.7, 0.5, sv.glow(ENERGY, 2.5))


def outline(r, x, y, z, s, material):
    """Draufsicht des Projektors als Leuchtlinie: Korpus, Emitter-Ring, Kabel mit Stecker."""
    sv.ring(r, "Umriss", x - 0.5 * s, y, z, (3.6 * s, 2.6 * s), (3.6 * s - 0.12, 2.6 * s - 0.12), 0.012, material)
    dm.cyl(r, "UmrissRing", 0.85 * s, 0.012, (x - 0.5 * s, y, z + 0.006), material, 48)
    dm.cyl(r, "UmrissKern", 0.85 * s - 0.07, 0.014, (x - 0.5 * s, y, z + 0.006), sv.m_dark(), 48)
    dm.cyl(r, "UmrissLinse", 0.3 * s, 0.016, (x - 0.5 * s, y, z + 0.006), material, 32)
    b(r, "UmrissKabel", x + 1.75 * s, y, z, 0.9 * s, 0.07, 0.012, material)
    b(r, "UmrissStecker", x + 2.4 * s, y, z, 0.42 * s, 0.34 * s, 0.012, material)


def build_flightcase(r):
    w, d = CASE
    z = BED
    h = 0.8
    b(r, "Koffer", 0, 0, z, w, d, h, sv.m_lack())
    # Alu-Schienen an allen Oberkanten, Naht zwischen Schale und Deckel.
    sv.ring(r, "Schiene", 0, 0, z + h, (w + 0.06, d + 0.06), (w - 0.22, d - 0.22), 0.04, m_alu())
    sv.ring(r, "Naht", 0, 0, z + h * 0.55, (w + 0.05, d + 0.05), (w - 0.02, d - 0.02), 0.05, m_alu())
    for sx in (-1, 1):
        for sy in (-1, 1):
            b(r, "Ecke", sx * (w * 0.5 - 0.3), sy * (d * 0.5 - 0.3), z, 0.66, 0.66, h + 0.06, cs.m_steel())
            dm.cyl(r, "Niete", 0.07, 0.02, (sx * (w * 0.5 - 0.3), sy * (d * 0.5 - 0.3), z + h + 0.07), m_alu(), 12)
    # Zwei Schnapper und der Griff an der Front.
    for sx in (-1, 1):
        b(r, "Schnapper", sx * 2.2, -d * 0.5 - 0.03, z + 0.2, 0.7, 0.06, 0.45, cs.m_steel())
        b(r, "SchnapperLicht", sx * 2.2, -d * 0.5 - 0.065, z + 0.36, 0.34, 0.02, 0.06, sv.glow(ENERGY, 3.0))
    b(r, "Griffmulde", 0, -d * 0.5 - 0.02, z + 0.22, 1.9, 0.04, 0.34, sv.m_dark())
    b(r, "Griff", 0, -d * 0.5 - 0.07, z + 0.33, 1.5, 0.08, 0.1, m_alu())
    # Deckel: Schildfeld mit Leucht-Umriß und Schablonenschrift.
    top = z + h + 0.04
    b(r, "Deckelfeld", 0, 0, top - 0.03, w - 1.5, d - 1.5, 0.035, sv.m_dark())
    outline(r, 0, 0.45, top + 0.006, 1.0, sv.glow(ENERGY, 3.5))
    sv.text(r, "PROJEKTOR", sv.flat(top + 0.012), 0, -1.55, 0.62, sv.glow(PALE, 2.0))
    sv.text(r, "PORT +1", sv.flat(top + 0.012), 0, -2.05, 0.3, sv.glow(ENERGY, 2.0))


def build_bausatz(r):
    w, d = CASE
    z = BED
    h = 0.62
    # Flache Schale mit Schaum-Einlage, Messingrand, Rauchglas-Deckel.
    sv.ring(r, "Schale", 0, 0, z, (w, d), (w - 0.5, d - 0.5), h, sv.m_lack())
    b(r, "Schaum", 0, 0, z, w - 0.5, d - 0.5, h - 0.28, m_foam())
    sv.ring(r, "Messing", 0, 0, z + h, (w + 0.04, d + 0.04), (w - 0.5, d - 0.5), 0.03, sv.m_brass())
    f = z + h - 0.28
    # Linsenkopf: Chromring, gestufte Schale, leuchtende Linse.
    cx, cy = -1.7, 0.5
    dm.cyl(r, "Kopfmulde", 1.55, 0.02, (cx, cy, f + 0.01), sv.m_dark(), 48)
    dm.cyl(r, "Chromring", 1.35, 0.2, (cx, cy, f + 0.1), cs.m_steel(), 48)
    dm.cyl(r, "Schale2", 1.1, 0.21, (cx, cy, f + 0.105), sv.m_dark(), 48)
    dm.cyl(r, "Lichtring", 0.82, 0.215, (cx, cy, f + 0.1075), sv.glow(ENERGY, 3.5), 48)
    dm.cyl(r, "Schale3", 0.72, 0.22, (cx, cy, f + 0.11), sv.m_dark(), 48)
    dm.cyl(r, "Linse", 0.36, 0.225, (cx, cy, f + 0.1125), sv.glow(PALE, 2.5), 32)
    # Sockelplatte mit Schlitz und Display.
    b(r, "Platte", 1.85, 1.0, f, 2.6, 2.6, 0.16, cs.m_steel())
    b(r, "Schlitz", 1.85, 0.25, f + 0.16, 2.0, 0.14, 0.01, sv.m_dark())
    b(r, "Display", 1.85, 1.55, f + 0.16, 1.7, 0.42, 0.01, sv.glow(ENERGY, 1.2))
    for sx in (-1, 1):
        for sy in (-1, 1):
            dm.cyl(r, "Schraube", 0.08, 0.02, (1.85 + sx * 1.1, 1.0 + sy * 1.1, f + 0.17), sv.m_dark(), 12)
    # Kabel als Wickel, Winkelstecker daneben.
    for k in range(4):
        dm.cyl(r, "Wickel%d" % k, 0.78 - k * 0.14, 0.12, (1.2, -1.7, f + 0.06 + k * 0.001), m_cable() if k % 2 == 0 else m_foam(), 40)
    b(r, "Stecker", 2.7, -1.7, f, 0.8, 0.5, 0.2, cs.m_steel())
    b(r, "Steckerlicht", 3.02, -1.7, f + 0.2, 0.12, 0.3, 0.01, sv.glow(ENERGY, 3.0))
    b(r, "Steckzunge", 3.25, -1.7, f + 0.05, 0.3, 0.36, 0.1, sv.m_brass())
    # Etikett im Schaum, Rauchglas darüber, Stahl-Clips.
    b(r, "Etikett", -1.7, -2.0, f, 2.9, 0.7, 0.012, sv.m_dark())
    sv.text(r, "PROJEKTOR", sv.flat(f + 0.02), -1.7, -2.0, 0.46, sv.glow(PALE, 2.0))
    b(r, "Glas", 0, 0, z + h - 0.02, w - 0.4, d - 0.4, 0.03, sv.m_glass(0.16))
    for sx in (-1, 1):
        b(r, "Clip", sx * 2.4, -d * 0.5 + 0.12, z + h, 0.6, 0.3, 0.05, cs.m_steel())


def build_kartusche(r):
    w, d = CASE
    z = BED
    h = 0.78
    # Stahlschale mit Rippen, Randnut mit Kabel, vorn Griffleiste.
    b(r, "Schale", 0, 0, z, w, d, h * 0.45, m_alu())
    b(r, "Nut", 0, 0, z + h * 0.45, w - 0.1, d - 0.1, 0.14, sv.m_dark())
    sv.ring(r, "Kabel", 0, 0, z + h * 0.45 + 0.02, (w + 0.02, d + 0.02), (w - 0.2, d - 0.2), 0.1, m_cable())
    b(r, "Deckel", 0, 0, z + h * 0.45 + 0.14, w, d, h * 0.55 - 0.14, m_alu())
    top = z + h
    for k in range(-5, 6):
        if abs(k) < 2:
            continue
        b(r, "Rippe", k * 0.6, 0, top, 0.22, d - 1.0, 0.045, cs.m_steel())
    # Bullauge über der Linse.
    dm.cyl(r, "Bullaugenring", 1.25, 0.07, (0, 0.35, top + 0.035), cs.m_steel(), 48)
    dm.cyl(r, "Bullauge", 1.05, 0.075, (0, 0.35, top + 0.0375), sv.m_dark(), 48)
    dm.cyl(r, "Lichtring", 0.8, 0.08, (0, 0.35, top + 0.04), sv.glow(ENERGY, 3.5), 48)
    dm.cyl(r, "Schale2", 0.68, 0.082, (0, 0.35, top + 0.041), sv.m_dark(), 48)
    dm.cyl(r, "Linse", 0.32, 0.084, (0, 0.35, top + 0.042), sv.glow(PALE, 2.5), 32)
    for a in range(6):
        t = math.radians(a * 60 + 30)
        dm.cyl(r, "Bolzen", 0.07, 0.02, (math.cos(t) * 1.15, 0.35 + math.sin(t) * 1.15, top + 0.075), sv.m_dark(), 10)
    # Schild und Stecker im Clip.
    b(r, "Schild", 0, -1.95, top, 3.0, 0.72, 0.012, sv.m_dark())
    sv.text(r, "PROJEKTOR", sv.flat(top + 0.02), 0, -1.95, 0.46, sv.glow(PALE, 2.0))
    b(r, "Steckerclip", w * 0.5 - 0.75, 1.9, top, 0.95, 0.6, 0.06, sv.m_dark())
    b(r, "Stecker", w * 0.5 - 0.75, 1.9, top + 0.06, 0.75, 0.42, 0.14, cs.m_steel())
    b(r, "Steckerlicht", w * 0.5 - 0.75, 1.9, top + 0.2, 0.3, 0.1, 0.01, sv.glow(ENERGY, 3.0))
    b(r, "Griffleiste", 0, -d * 0.5 - 0.05, z + 0.2, 2.6, 0.1, 0.3, cs.m_steel())
    b(r, "Grifflicht", 0, -d * 0.5 - 0.105, z + 0.32, 1.8, 0.02, 0.05, sv.glow(ENERGY, 3.0))
    for sx in (-1, 1):
        b(r, "Riegel", sx * (w * 0.5 + 0.02), -0.2, z + 0.18, 0.06, 0.9, 0.42, cs.m_steel())


BUILDERS = {"a_flightcase": build_flightcase, "b_bausatz": build_bausatz, "c_kartusche": build_kartusche}


def clear():
    doomed = set()
    for ob in bpy.data.objects:
        if ob.name.startswith("Koffer"):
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
    scene.render.resolution_x, scene.render.resolution_y = 1400, 1100
    sv.deck([])
    for name, fn in BUILDERS.items():
        if name[0] not in only:
            continue
        clear()
        r = cs.root("Koffer")
        drawer(r)
        fn(r)
        sv.shoot(cam, aim, scene, (0, -0.3, 0.4), (0, -7.0, 19.0), 50, os.path.join(out, "%s_spiel.png" % name))
        sv.shoot(cam, aim, scene, (0, -0.4, 0.5), (-8.5, -12.5, 6.5), 50, os.path.join(out, "%s_nah.png" % name))
    print("ok")
