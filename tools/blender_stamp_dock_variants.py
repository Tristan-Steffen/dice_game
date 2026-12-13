"""Fumble: ENTWURF - der Stempel DOCKT am Brett an (2026-12-13). Die Würfelseiten liegen in einer
WANNE, so tief wie der Stempel dick ist: gelegt schließt er bündig mit dem Rahmen ab und liegt
direkt auf der Seite. Die SEITE selbst zeigt das Ergebnis, der Stempel ist ein klarer Glasblock
darüber; seine Gravur gibt die Wirkung über Kontakte an den Kreuzungen des Rasters ab.
  a_stifte  an jeder Kreuzung ein Federstift: er schießt hoch, wo ein Stempel liegt, greift in
            dessen Eck-Kerben und leuchtet in der Sortenfarbe
  b_pads    flache Gold-Rauten an den Kreuzungen, der Stempel hält magnetisch auf gefasten Ecken
Aufruf: blender -b -P tools/blender_stamp_dock_variants.py -- <ausgabe-ordner> [a,b]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_stamp_board_variants as bv

sb = bv.sb
sv, cs, dm, led = sb.sv, sb.cs, sb.dm, sb.led
b, U, TINT, BASE = sb.b, sb.U, sb.TINT, sb.BASE
T = 0.24
HOVER = 0.42
BOARD = (-7.0, 0.0)
# (Sorte, Form, Spalte, Reihe, Ladungen, Höchstzahl, Zustand)
LAID = [("zahl", sb.KREUZ, 1, 0, 2, 3, "placed"), ("material", sb.WINKEL, 4, 3, 1, 2, "placed"),
        ("sonder", sb.PAAR, 4, 0, 1, 1, "placed"), ("rune", sb.RING3, 0, 3, 2, 2, "hover")]
LOOSE = [("zahl", sb.RING4, 2.6, 4.6, 1, 1), ("rune", sb.X3, 11.6, 4.6, 1, 2), ("sonder", sb.LINIE3, 11.6, -2.4, 1, 1),
         ("material", sb.PAAR, 2.6, -4.4, 2, 2), ("zahl", sb.PUNKT, 7.8, -4.4, 3, 3)]


def cell_xy(col, row):
    return BOARD[0] + (col - 2.5) * U, BOARD[1] + (2.5 - row) * U


def face(r, x, y, word, ink, tone):
    body = led.mat("Wuerfelkoerper", (0.7, 0.71, 0.76), 0.0, 0.3, clearcoat=0.6)
    o = led.rounded_box(r, "Platte", (U - 0.03, U - 0.03, 0.1), (x, y, -0.05), body, 0.2, 0.0, 6)
    o.parent = r
    b(r, "Seite", x, y, 0, U * 0.78, U * 0.78, 0.002, led.mat("Seite_%.3f_%.3f" % (tone[0], tone[2]), tone, 0.0, 0.3))
    bv.num(r, word, x, y, 0.004, 0.96, ink, 2.6)


def board(r, variant):
    bx, by = BOARD
    field = 6 * U
    b(r, "Wannenboden", bx, by, -0.14, field + 1.0, field + 1.0, 0.04, sv.m_dark())
    sv.ring(r, "Wanne", bx, by, -0.1, (field + 1.0, field + 1.0), (field + 0.04, field + 0.04), T + 0.1, sv.m_lack())
    sv.ring(r, "Fase", bx, by, T, (field + 0.2, field + 0.2), (field + 0.04, field + 0.04), 0.012, cs.m_steel())
    placed, corners = {}, {}
    for sort, cells, col, row, _c, _m, state in LAID:
        if state != "placed":
            continue
        for i, c in enumerate(cells):
            placed[(col + c[0], row + c[1])] = (sort, i)
            for dx in (0, 1):
                for dy in (0, 1):
                    corners.setdefault((col + c[0] + dx, row + c[1] + dy), sort)
    for row in range(6):
        for col in range(6):
            x, y = cell_xy(col, row)
            if (col, row) in placed:
                sort, i = placed[(col, row)]
                ink = bv.RESULT_INK[sort] if sort != "material" else "#ffffff"
                face(r, x, y, bv.result(sort, i, BASE[row][col]), ink, bv.FACE[sort])
            else:
                face(r, x, y, str(BASE[row][col]), "#ffffff", (0.02, 0.02, 0.03))
    for iy in range(7):
        for ix in range(7):
            x, y = bx + (ix - 3) * U, by + (3 - iy) * U
            sort = corners.get((ix, iy))
            if variant == "a":
                if sort:
                    dm.cyl(r, "Stift", 0.105, T + 0.03, (x, y, (T + 0.03) * 0.5), cs.m_steel(), 24)
                    dm.cyl(r, "Stiftkopf", 0.075, 0.012, (x, y, T + 0.036), sv.glow(TINT[sort], 4.5), 24)
                else:
                    dm.cyl(r, "Stiftruhe", 0.105, 0.014, (x, y, 0.004), cs.m_gold(), 24)
            else:
                pad = b(r, "Raute", 0, 0, 0, 0.3, 0.3, 0.012, sv.glow(TINT[sort], 3.5) if sort else cs.m_gold())
                pad.location = (x, y, 0.002)
                pad.rotation_euler = (0, 0, math.pi * 0.25)


def stamp(r, variant, sort, cells, ox, oy, z0, charges, cap, state):
    tint = TINT[sort]
    n = 0.15 if variant == "a" else 0.1
    glass = led.mat("Stempelglas_" + sort, led.lin(tint), 0.0, 0.03, 0.0, 0.17)
    bv.bridges(r, cells, ox, oy, U, U, z0, T * 0.6, cs.m_steel())
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        b(r, "Glas", x, y, z0, U - 2 * n, U, T, glass)
        for side in (-1, 1):
            b(r, "Glas", x + side * (U * 0.5 - n * 0.5), y, z0, n, U - 2 * n, T, glass)
            for up in (-1, 1):
                # Goldkontakt in jeder Eck-Kerbe
                b(r, "Kontakt", x + side * (U * 0.5 - n - 0.015), y + up * (U * 0.5 - n - 0.015), z0, 0.03, 0.03, T, cs.m_gold())
        mid = z0 + T * 0.55
        if state == "loose":
            sb.mark(r, sort, i, x, y, mid, 1.0, 4.0)
        else:
            sb.mark(r, sort, i, x - U * 0.5 + 0.42, y + U * 0.5 - 0.34, mid, 0.46,
                    3.5 if state == "hover" or sort in ("material", "rune") else 1.8)
    bv.rim(r, cells, ox, oy, U, U, z0 + T, tint, 2.2, 0.04)
    if state == "placed":
        bv.rim(r, cells, ox, oy, U, U, z0 + 0.004, tint, 3.2, 0.03)
    sb.lamps(r, ox + cells[0][0] * U, oy - cells[0][1] * U, z0 + T + 0.015, charges, cap, 0.05, 0.2)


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
    only = argv[1].split(",") if len(argv) > 1 else ["a", "b"]
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    for variant, name in (("a", "a_stifte"), ("b", "b_pads")):
        if variant not in only:
            continue
        clear()
        r = cs.root("Stempelszene")
        board(r, variant)
        for sort, cells, col, row, charges, cap, state in LAID:
            x, y = cell_xy(col, row)
            stamp(r, variant, sort, cells, x, y, 0.006 + (HOVER if state == "hover" else 0.0), charges, cap, state)
        for sort, cells, x, y, charges, cap in LOOSE:
            stamp(r, variant, sort, cells, x, y, 0.0, charges, cap, "loose")
        for target, eye, lens, shot in [((2.6, -0.4, 0.0), (2.6, -11.0, 37.0), 38, "tisch"),
                                        ((-7.0, -1.6, 0.2), (-10.5, -11.5, 9.0), 50, "brett_nah"),
                                        ((-6.6, 3.4, 0.1), (-3.4, -2.6, 2.3), 50, "gelegt_flach"),
                                        ((-10.0, -3.6, 0.2), (-13.8, -9.0, 3.6), 50, "schwebt_flach")]:
            sv.shoot(cam, aim, scene, target, eye, lens, os.path.join(out, "%s_%s.png" % (name, shot)))
    print("ok")
