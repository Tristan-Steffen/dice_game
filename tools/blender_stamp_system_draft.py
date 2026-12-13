"""Fumble: ENTWURF - das STEMPEL-SYSTEM mit Federstiften (2026-12-13), verfeinert aus
blender_stamp_dock_variants.py "a_stifte", dazu das STEMPELLAGER auf dem Grundriß des Magazins.
  brett   Wanne 6 × 6, Würfelseiten versenkt, Federstifte an den Kreuzungen, drei gelegte Stempel
          und einer in der Hand
  lager   Schlitten 25 × 4 Zellen in derselben Wanne mit demselben Stiftraster, vier Sorten-
          Abschnitte, Hauben an beiden Enden (der Schlitten fährt darunter), Leiste und Rollschiene
Aufruf: blender -b -P tools/blender_stamp_system_draft.py -- <ausgabe-ordner> [brett,lager]
"""
import bpy, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_stamp_board_variants as bv

sb = bv.sb
sv, cs, dm, led = sb.sv, sb.cs, sb.dm, sb.led
b, U, TINT, BASE = sb.b, sb.U, sb.TINT, sb.BASE
T = 0.24
NOTCH = 0.15
HOVER = 0.36
HOCH3 = [(0, 0), (0, 1), (0, 2)]
NAMES = {"zahl": "ZAHL", "material": "MATERIAL", "rune": "RUNE", "sonder": "SONDER"}
# (Sorte, Form, Spalte, Reihe, Ladungen, Höchstzahl, Zustand)
LAID = [("zahl", sb.KREUZ, 1, 0, 2, 3, "placed"), ("material", sb.WINKEL, 4, 3, 1, 2, "placed"),
        ("rune", sb.PAAR, 4, 0, 1, 1, "placed"), ("rune", sb.RING3, 0, 3, 2, 2, "hover")]
STORE = [("zahl", sb.RING4, 0, 0, 1, 1), ("zahl", sb.KREUZ, 5, 0, 2, 3), ("zahl", sb.PUNKT, 5, 3, 3, 3),
         ("zahl", sb.PAAR, 7, 3, 1, 2), ("zahl", sb.WINKEL, 9, 0, 2, 2),
         ("material", sb.RING3, 12, 0, 2, 2), ("material", sb.PAAR, 16, 0, 1, 1), ("material", sb.WINKEL, 16, 2, 1, 2),
         ("rune", sb.X3, 19, 0, 1, 2), ("rune", sb.PAAR, 21, 3, 2, 2),
         ("sonder", HOCH3, 24, 0, 1, 1)]
COLS, ROWS = 25, 4
# Abschnitte: (Sorte, erste Spalte, Spalten, Bestand)
SECTIONS = [("zahl", 0, 11, 5), ("material", 12, 6, 3), ("rune", 19, 4, 2), ("sonder", 24, 1, 4)]


def pin(r, x, y, tint, e):
    dm.cyl(r, "Stiftkragen", 0.135, 0.02, (x, y, 0.012), cs.m_gold(), 24)
    dm.cyl(r, "Stift", 0.1, T + 0.03, (x, y, (T + 0.03) * 0.5), cs.m_steel(), 24)
    dm.cyl(r, "Stiftkopf", 0.07, 0.012, (x, y, T + 0.036), sv.glow(tint, e), 24)


def rest(r, x, y):
    dm.cyl(r, "Stiftruhe", 0.09, 0.012, (x, y, 0.004), cs.m_gold(), 20)


def stamp(r, sort, cells, ox, oy, z0, charges, cap, state):
    tint = TINT[sort]
    n = NOTCH
    glass = led.mat("Stempelglas_" + sort, led.lin(tint), 0.0, 0.03, 0.0, 0.17)
    bv.bridges(r, cells, ox, oy, U, U, z0, T * 0.6, cs.m_steel())
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        b(r, "Glas", x, y, z0, U - 2 * n, U, T, glass)
        for side in (-1, 1):
            b(r, "Glas", x + side * (U * 0.5 - n * 0.5), y, z0, n, U - 2 * n, T, glass)
            for up in (-1, 1):
                # flaches Goldpad im Grund jeder Eck-Kerbe
                b(r, "Kontakt", x + side * (U * 0.5 - n - 0.05), y + up * (U * 0.5 - n - 0.05), z0, 0.1, 0.1, 0.035, cs.m_gold())
        mid = z0 + T * 0.55
        if state in ("loose", "stored"):
            sb.mark(r, sort, i, x, y, mid, 1.0, 4.0)
        else:
            sb.mark(r, sort, i, x - U * 0.5 + 0.42, y + U * 0.5 - 0.34, mid, 0.46, 3.5 if state == "hover" else 1.8)
    bv.rim(r, cells, ox, oy, U, U, z0 + T, tint, 2.2, 0.04)
    if state == "placed":
        bv.rim(r, cells, ox, oy, U, U, z0 + 0.004, tint, 3.2, 0.03)
    sb.lamps(r, ox + cells[0][0] * U, oy - cells[0][1] * U, z0 + T + 0.015, charges, cap, 0.05, 0.2)


def tray(r, cx, cy, cols, rows, floor):
    w, d = cols * U, rows * U
    b(r, "Wannenboden", cx, cy, -0.14, w + 1.0, d + 1.0, 0.04 if floor is None else 0.14, sv.m_dark() if floor is None else floor)
    sv.ring(r, "Wanne", cx, cy, -0.1, (w + 1.0, d + 1.0), (w + 0.04, d + 0.04), T + 0.1, sv.m_lack())
    sv.ring(r, "Fase", cx, cy, T, (w + 0.2, d + 0.2), (w + 0.04, d + 0.04), 0.012, cs.m_steel())


def pins(r, cx, cy, cols, rows, laid, e):
    """Stifte an allen Kreuzungen: hoch und leuchtend an den Ecken liegender Stempel, sonst bündig."""
    corners = {}
    for sort, cells, col, row in laid:
        for c in cells:
            for dx in (0, 1):
                for dy in (0, 1):
                    corners.setdefault((col + c[0] + dx, row + c[1] + dy), sort)
    for iy in range(rows + 1):
        for ix in range(cols + 1):
            x, y = cx + (ix - cols * 0.5) * U, cy + (rows * 0.5 - iy) * U
            if (ix, iy) in corners:
                pin(r, x, y, TINT[corners[(ix, iy)]], e)
            else:
                rest(r, x, y)


# --- Brett -------------------------------------------------------------------------------------

def face(r, x, y, word, ink, tone):
    body = led.mat("Wuerfelkoerper", (0.7, 0.71, 0.76), 0.0, 0.3, clearcoat=0.6)
    led.rounded_box(r, "Platte", (U - 0.03, U - 0.03, 0.1), (x, y, -0.05), body, 0.2, 0.0, 6).parent = r
    b(r, "Seite", x, y, 0, U * 0.78, U * 0.78, 0.002, led.mat("Seite_%.3f_%.3f" % (tone[0], tone[2]), tone, 0.0, 0.3))
    bv.num(r, word, x, y, 0.004, 0.96, ink, 2.6)


def scene_brett(r):
    bx, by = -7.0, 0.0
    tray(r, bx, by, 6, 6, None)
    placed = {}
    for sort, cells, col, row, _c, _m, state in LAID:
        if state == "placed":
            for i, c in enumerate(cells):
                placed[(col + c[0], row + c[1])] = (sort, i)
    for row in range(6):
        for col in range(6):
            x, y = bx + (col - 2.5) * U, by + (2.5 - row) * U
            if (col, row) not in placed:
                face(r, x, y, str(BASE[row][col]), "#ffffff", (0.02, 0.02, 0.03))
                continue
            sort, i = placed[(col, row)]
            face(r, x, y, bv.result(sort, i, BASE[row][col]), bv.RESULT_INK[sort] if sort != "material" else "#ffffff",
                 bv.FACE[sort])
            if sort == "rune":
                # die neue Seite trägt ihre Rune selbst
                sb.mark(r, sort, i, x + U * 0.5 - 0.5, y - U * 0.5 + 0.46, 0.004, 0.52, 3.5)
    pins(r, bx, by, 6, 6, [(s, c, col, row) for s, c, col, row, _a, _b, state in LAID if state == "placed"], 4.5)
    for sort, cells, col, row, charges, cap, state in LAID:
        stamp(r, sort, cells, bx + (col - 2.5) * U, by + (2.5 - row) * U, 0.006 + (HOVER if state == "hover" else 0.0),
              charges, cap, state)
    for sort, cells, x, y, charges, cap in [("zahl", sb.RING4, 2.6, 4.6, 1, 1), ("rune", sb.X3, 11.6, 4.6, 1, 2),
                                            ("sonder", sb.LINIE3, 11.6, -2.4, 1, 1), ("material", sb.PAAR, 2.6, -4.4, 2, 2)]:
        stamp(r, sort, cells, x, y, 0.0, charges, cap, "loose")
    return [((2.6, -0.4, 0.0), (2.6, -11.0, 37.0), 38, "brett_tisch"), ((-7.0, -1.6, 0.2), (-10.5, -11.5, 9.0), 50, "brett_nah"),
            ((-6.6, 3.4, 0.1), (-3.4, -2.6, 2.3), 50, "brett_flach")]


# --- Lager -------------------------------------------------------------------------------------

def scene_lager(r):
    w, d = COLS * U, ROWS * U
    tray(r, 0, 0, COLS, ROWS, led.mat("Schlitten", (0.012, 0.013, 0.017), 0.0, 0.5))
    x0, y0 = -w * 0.5 + U * 0.5, d * 0.5 - U * 0.5
    # feines Raster auf dem Schlitten
    for ix in range(1, COLS):
        b(r, "Rasterlinie", -w * 0.5 + ix * U, 0, 0, 0.012, d, 0.003, sv.glow("#c9d2ec", 0.12))
    for iy in range(1, ROWS):
        b(r, "Rasterlinie", 0, d * 0.5 - iy * U, 0, w, 0.012, 0.003, sv.glow("#c9d2ec", 0.12))
    pins(r, 0, 0, COLS, ROWS, [(s, c, col, row) for s, c, col, row, _a, _b in STORE], 1.6)
    for sort, cells, col, row, charges, cap in STORE:
        for c in cells:
            # Leuchtgrund unter jeder belegten Zelle
            b(r, "Leuchtgrund", x0 + (col + c[0]) * U, y0 - (row + c[1]) * U, 0, U * 0.8, U * 0.8, 0.004, sv.glow(TINT[sort], 0.22))
        stamp(r, sort, cells, x0 + col * U, y0 - row * U, 0.006, charges, cap, "stored")
    bar_y = -d * 0.5 - 1.25
    b(r, "Leiste", 0, bar_y, 0, w + 1.0, 1.1, 0.12, sv.m_lack())
    for k, (sort, first, span, count) in enumerate(SECTIONS):
        left = -w * 0.5 + first * U
        if k > 0:
            b(r, "Teiler", left - U * 0.5, 0, 0, 0.05, d - 0.3, 0.02, sv.glow(TINT[sort], 1.6))
        wide = min(span * U, w * 0.5 - left)
        b(r, "Leistenlicht", left + wide * 0.5, bar_y + 0.42, 0.12, wide - 0.2, 0.05, 0.012, sv.glow(TINT[sort], 2.6))
        sv.text(r, "%s %d" % (NAMES[sort], count), sv.flat(0.125), left + 0.15, bar_y - 0.08, 0.62, sv.glow(TINT[sort], 2.6),
                align="LEFT")
    # Hauben an beiden Enden: der Schlitten fährt darunter weiter
    for side in (-1, 1):
        x = side * (w * 0.5 + 0.05)
        b(r, "Haube", x, 0, T, 1.5, d + 1.0, 0.1, sv.m_lack())
        b(r, "Haubenkante", x - side * 0.75, 0, T + 0.1, 0.06, d + 1.0, 0.012, cs.m_steel())
        b(r, "Haubenlicht", x - side * 0.7, 0, T - 0.01, 0.04, d, 0.012, sv.glow("#c9d2ec", 1.2))
    rail_y = bar_y - 0.95
    b(r, "Rollschiene", 0, rail_y, 0, w, 0.16, 0.04, sv.m_dark())
    b(r, "Schieber", -w * 0.5 + w * 0.36, rail_y, 0.04, w * 0.72, 0.16, 0.03, cs.m_steel())
    return [((0.0, -1.0, 0.0), (0.0, -17.0, 60.0), 38, "lager_tisch"), ((-15.0, -0.6, 0.2), (-17.0, -12.0, 13.0), 50, "lager_nah"),
            ((-13.0, 1.0, 0.1), (-8.0, -8.0, 3.0), 50, "lager_flach")]


SCENES = {"brett": scene_brett, "lager": scene_lager}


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
    only = argv[1].split(",") if len(argv) > 1 else list(SCENES)
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    for name, fn in SCENES.items():
        if name not in only:
            continue
        clear()
        for target, eye, lens, shot in fn(cs.root("Stempelszene")):
            sv.shoot(cam, aim, scene, target, eye, lens, os.path.join(out, "%s.png" % shot))
    print("ok")
