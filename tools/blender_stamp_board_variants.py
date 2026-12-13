"""Fumble: ENTWURF - BRETT und STEMPEL zusammen (2026-12-13). Grundwert UND Ergebnis jeder
getroffenen Zelle stehen zugleich im Bild, für jede Sorte. Stempel stapeln nicht.
  a_kerbe     die Würfelzahl rückt in die Ecke, der Stempel ist eine Glaskachel mit Eck-Kerbe und trägt das Ergebnis
  b_leiste    unter jeder Würfelseite ein Ergebnis-Fach; der Stempel liegt als Rahmen in den Fugen, seine Leiste im Fach
  c_zwilling  zwei Bretter: ORIGINAL bleibt frei, die Stempel liegen auf dem ERGEBNIS-Brett
  d_folie     halb durchsichtige Folie: schwebend liest der Grundwert durch, gelegt zeigt sie die neue Seite
Aufruf: blender -b -P tools/blender_stamp_board_variants.py -- <ausgabe-ordner> [a,b,c]
"""
import bpy, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_stamp_body_variants as sb

sv, cs, dm, led = sb.sv, sb.cs, sb.dm, sb.led
b, U, TINT, BASE = sb.b, sb.U, sb.TINT, sb.BASE
sb.WORDS["sonder"] = ["×2", "×3"]
RESULT_INK = {"zahl": "#50fa7b", "material": "#ffc4de", "rune": "#ffffff", "sonder": "#9bd8ff"}
LAID = [("zahl", sb.KREUZ, 1, 0, 2, 3), ("material", sb.WINKEL, 4, 3, 1, 2), ("rune", sb.RING3, 0, 3, 2, 2),
        ("sonder", sb.PAAR, 4, 0, 1, 1)]


def result(sort, i, base):
    word = sb.WORDS[sort][i % len(sb.WORDS[sort])] if sort in sb.WORDS else ""
    if sort == "zahl":
        return str(base + int(word))
    if sort == "sonder":
        return str(base * int(word[1]))
    return str(base)


def num(r, word, x, y, z, size, tint, e=2.4):
    sv.text(r, word, sv.flat(z), x, y, size * (1.0 if len(word) < 3 else 0.72), sv.glow(tint, e))


def hits():
    """(Spalte, Reihe) -> (Sorte, Zellindex) aller gelegten Stempel."""
    out = {}
    for sort, cells, col, row, _c, _m in LAID:
        for i, c in enumerate(cells):
            out[(col + c[0], row + c[1])] = (sort, i)
    return out


def values(cells, col, row):
    return [BASE[row + c[1]][col + c[0]] for c in cells]


def plate(r, x, y, word, corner=False):
    body = led.mat("Wuerfelkoerper", (0.7, 0.71, 0.76), 0.0, 0.3, clearcoat=0.6)
    b(r, "Platte", x, y, 0, U - 0.03, U - 0.03, 0.1, body)
    b(r, "Seite", x, y, 0.1, U * 0.78, U * 0.78, 0.002, led.mat("Wuerfelseite", (0.02, 0.02, 0.03), 0.0, 0.3))
    if corner:
        num(r, word, x - U * 0.5 + 0.5, y + U * 0.5 - 0.44, 0.104, 0.68, "#ffffff")
    else:
        num(r, word, x, y, 0.104, 0.96, "#ffffff", 2.2)


def base_plate(r, cx, cy, w, d):
    b(r, "Brett", cx, cy, -0.04, w, d, 0.06, sv.m_lack())
    sv.ring(r, "Brettkante", cx, cy, 0, (w, d), (w - 0.14, d - 0.14), 0.04, cs.m_steel())


def rim(r, cells, ox, oy, px, py, z, tint, e=2.4, w=0.05):
    """Lichtlinie auf dem Umriß eines Stempels, Raster px × py."""
    for c, d in sb.edges(cells):
        x, y = ox + c[0] * px, oy - c[1] * py
        if d[0] == 0:
            b(r, "Umriss", x, y - d[1] * (py * 0.5 - w * 0.5), z, px, w, 0.012, sv.glow(tint, e))
        else:
            b(r, "Umriss", x + d[0] * (px * 0.5 - w * 0.5), y, z, w, py, 0.012, sv.glow(tint, e))


def bridges(r, cells, ox, oy, px, py, z0, h, material):
    have = set(cells)
    for c in cells:
        for d in ((1, 1), (-1, 1)):
            n = (c[0] + d[0], c[1] + d[1])
            if n in have and (c[0] + d[0], c[1]) not in have and (c[0], c[1] + d[1]) not in have:
                sb.seg(r, "Steg", (ox + c[0] * px, oy - c[1] * py), (ox + n[0] * px, oy - n[1] * py), z0, 0.34, h, material)


def m_frost(sort, alpha):
    c = led.lin(TINT[sort])
    return led.mat("Milchglas_%s_%.2f" % (sort, alpha), tuple(v * 0.16 + 0.004 for v in c), 0.0, 0.22, 0.0, alpha)


# --- A · KERBE ---------------------------------------------------------------------------------

NOTCH = 0.86


def stamp_kerbe(r, sort, cells, ox, oy, z0, charges, cap, base=None):
    h = 0.14
    bridges(r, cells, ox, oy, U, U, z0, h, cs.m_steel())
    glass = m_frost(sort, 0.9)
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        b(r, "Kachel", x + NOTCH * 0.5, y, z0, U - NOTCH, U, h, glass)
        b(r, "Kachelfuss", x - U * 0.5 + NOTCH * 0.5, y - NOTCH * 0.5, z0, NOTCH, U - NOTCH, h, glass)
        # Goldkante um die Kerbe
        b(r, "Kerbe", x - U * 0.5 + NOTCH * 0.5, y + U * 0.5 - NOTCH, z0 + h, NOTCH, 0.04, 0.01, cs.m_gold())
        b(r, "Kerbe", x - U * 0.5 + NOTCH, y + U * 0.5 - NOTCH * 0.5, z0 + h, 0.04, NOTCH, 0.01, cs.m_gold())
        top = z0 + h + 0.004
        if base is None:
            sb.mark(r, sort, i, x + 0.3, y - 0.22, top, 0.95)
        else:
            num(r, result(sort, i, base[i]), x + NOTCH * 0.5, y + 0.1, top, 0.84, RESULT_INK[sort], 4.5)
            sb.mark(r, sort, i, x - U * 0.5 + 0.46, y - U * 0.5 + 0.36, top, 0.52, 3.0)
    rim(r, cells, ox, oy, U, U, z0 + h, TINT[sort])
    sb.lamps(r, ox + cells[0][0] * U, oy - cells[0][1] * U, z0 + h + 0.015, charges, cap, 0.055, 0.1)


def scene_kerbe(r):
    bx, by = -7.0, 0.0
    base_plate(r, bx, by, 6 * U + 0.5, 6 * U + 0.5)
    hit = hits()
    for row in range(6):
        for col in range(6):
            plate(r, bx + (col - 2.5) * U, by + (2.5 - row) * U, str(BASE[row][col]), (col, row) in hit)
    for sort, cells, col, row, charges, cap in LAID:
        stamp_kerbe(r, sort, cells, bx + (col - 2.5) * U, by + (2.5 - row) * U, 0.104, charges, cap, values(cells, col, row))
    for sort, cells, x, y, charges, cap in [("zahl", sb.RING4, 2.6, 4.6, 1, 1), ("rune", sb.X3, 11.6, 4.6, 1, 2),
                                            ("sonder", sb.LINIE3, 11.6, -2.4, 1, 1), ("material", sb.PAAR, 2.6, -4.4, 2, 2),
                                            ("zahl", sb.PUNKT, 7.8, -4.4, 3, 3)]:
        stamp_kerbe(r, sort, cells, x, y, 0.0, charges, cap)
    return [((2.6, -0.4, 0.0), (2.6, -11.0, 37.0), 38, "tisch"), ((-7.0, -1.6, 0.2), (-10.5, -11.5, 9.0), 50, "brett_nah")]


# --- B · LEISTE --------------------------------------------------------------------------------

GAP, SLOT = 0.2, 0.66
PX, PY = U + GAP, U + SLOT + GAP


def stamp_leiste(r, sort, cells, ox, oy, z0, charges, cap, base=None):
    h = 0.13
    bridges(r, cells, ox, oy, PX, PY, z0, h, cs.m_steel())
    for i, c in enumerate(cells):
        x, y = ox + c[0] * PX, oy - c[1] * PY
        sv.ring(r, "Fugenrahmen", x, y, z0, (PX, PY), (PX - GAP, PY - GAP), h, sv.m_lack())
        ys = y - U * 0.5
        b(r, "Leiste", x, ys, z0, U - 0.04, SLOT - 0.04, h + 0.05, sb.m_body(sort) if sort != "material" else m_frost(sort, 0.92))
        sv.ring(r, "Leistenrand", x, ys, z0 + h + 0.05, (U - 0.04, SLOT - 0.04), (U - 0.12, SLOT - 0.12), 0.008, sb.m_rim(sort))
        top = z0 + h + 0.056
        if base is None:
            sb.mark(r, sort, i, x, ys, top, 0.6)
        else:
            sb.mark(r, sort, i, x - U * 0.5 + 0.4, ys, top, 0.46, 3.0)
            num(r, result(sort, i, base[i]), x + 0.36, ys, top, 0.74, RESULT_INK[sort], 4.5)
    rim(r, cells, ox, oy, PX, PY, z0 + h, TINT[sort], 2.4, 0.045)
    sb.lamps(r, ox + cells[0][0] * PX, oy - cells[0][1] * PY + SLOT * 0.5, z0 + h + 0.015, charges, cap, 0.04, 0.01)


def scene_leiste(r):
    bx, by = -7.4, 0.0
    base_plate(r, bx, by, 6 * PX + 0.4, 6 * PY + 0.4)
    for row in range(6):
        for col in range(6):
            x, y = bx + (col - 2.5) * PX, by + (2.5 - row) * PY
            plate(r, x, y + SLOT * 0.5, str(BASE[row][col]))
            b(r, "Fach", x, y - U * 0.5, 0, U - 0.03, SLOT - 0.03, 0.03, sv.m_dark())
            sv.ring(r, "Fachrand", x, y - U * 0.5, 0.03, (U - 0.03, SLOT - 0.03), (U - 0.1, SLOT - 0.1), 0.006, cs.m_steel())
    for sort, cells, col, row, charges, cap in LAID:
        stamp_leiste(r, sort, cells, bx + (col - 2.5) * PX, by + (2.5 - row) * PY, 0.0, charges, cap, values(cells, col, row))
    for sort, cells, x, y, charges, cap in [("zahl", sb.RING3, 2.6, 5.4, 1, 1), ("rune", sb.X3, 10.2, 5.4, 1, 2),
                                            ("sonder", sb.PAAR, 2.6, -5.6, 1, 1), ("material", sb.PAAR, 8.4, -5.6, 2, 2),
                                            ("zahl", sb.PUNKT, 14.2, -5.6, 3, 3)]:
        stamp_leiste(r, sort, cells, x, y, 0.0, charges, cap)
    return [((1.6, -0.6, 0.0), (1.6, -13.0, 45.0), 38, "tisch"), ((-7.4, -3.0, 0.2), (-11.0, -14.0, 9.5), 50, "brett_nah")]


# --- C · ZWILLING ------------------------------------------------------------------------------

def stamp_zwilling(r, sort, cells, ox, oy, z0, charges, cap, base=None):
    h = 0.12
    bridges(r, cells, ox, oy, U, U, z0, h, cs.m_steel())
    glass = led.mat("Klarglas_" + sort, led.lin(TINT[sort]), 0.0, 0.03, 0.0, 0.16)
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        b(r, "Kachel", x, y, z0, U, U, h, glass)
        tx, ty = x - U * 0.5 + 0.4, y + U * 0.5 - 0.3
        top = z0 + h + 0.004
        if base is None:
            sb.mark(r, sort, i, x, y, top, 1.0)
        else:
            b(r, "Marke", tx, ty, z0 + h, 0.74, 0.54, 0.012, sv.m_lack())
            sb.mark(r, sort, i, tx, ty, z0 + h + 0.016, 0.44, 4.0)
    for c, d in sb.edges(cells):
        sb.strip(r, "Fassung", ox + c[0] * U, oy - c[1] * U, d, 0.04, z0, 0.08, h + 0.01, sb.m_rim(sort), U)
    rim(r, cells, ox, oy, U, U, z0 + h + 0.01, TINT[sort], 1.8, 0.03)
    sb.lamps(r, ox + cells[0][0] * U, oy - cells[0][1] * U, z0 + h + 0.02, charges, cap, 0.055, 0.14)


def scene_zwilling(r):
    ax, bx, by = -15.6, -3.2, 0.0
    hit = hits()
    for cx, name in ((ax, "ORIGINAL"), (bx, "ERGEBNIS")):
        base_plate(r, cx, by, 6 * U + 0.5, 6 * U + 0.5)
        sv.text(r, name, sv.flat(0.01), cx, by + 3 * U + 0.9, 0.7, sv.glow("#c9d2ec", 1.6))
    b(r, "Koppel", (ax + bx) * 0.5, by, 0, bx - ax - 6 * U - 0.5, 0.12, 0.03, sv.glow("#4fd8e8", 1.6))
    screen = sv.m_screen()
    for row in range(6):
        for col in range(6):
            dx, y = (col - 2.5) * U, by + (2.5 - row) * U
            word = str(BASE[row][col])
            plate(r, ax + dx, y, word)
            b(r, "Anzeige", bx + dx, y, 0, U - 0.03, U - 0.03, 0.06, screen)
            sv.ring(r, "Anzeigerand", bx + dx, y, 0.06, (U - 0.03, U - 0.03), (U - 0.09, U - 0.09), 0.004, cs.m_steel())
            if (col, row) in hit:
                sort, i = hit[(col, row)]
                sv.ring(r, "Treffer", ax + dx, y, 0.1, (U - 0.05, U - 0.05), (U - 0.2, U - 0.2), 0.012, sv.glow(TINT[sort], 2.2))
                num(r, result(sort, i, BASE[row][col]), bx + dx, y - 0.08, 0.064, 0.96, RESULT_INK[sort], 4.5)
            else:
                num(r, word, bx + dx, y, 0.064, 0.96, "#8a93a8", 0.6)
    for sort, cells, col, row, charges, cap in LAID:
        stamp_zwilling(r, sort, cells, bx + (col - 2.5) * U, by + (2.5 - row) * U, 0.066, charges, cap, values(cells, col, row))
    for sort, cells, x, y, charges, cap in [("zahl", sb.RING4, 6.2, 4.6, 1, 1), ("rune", sb.X3, 15.2, 4.6, 1, 2),
                                            ("sonder", sb.LINIE3, 15.2, -2.4, 1, 1), ("material", sb.PAAR, 6.2, -4.4, 2, 2),
                                            ("zahl", sb.PUNKT, 11.4, -4.4, 3, 3)]:
        stamp_zwilling(r, sort, cells, x, y, 0.0, charges, cap)
    return [((0.0, -0.4, 0.0), (0.0, -13.0, 52.0), 38, "tisch"), ((-9.4, -1.2, 0.2), (-9.4, -15.0, 13.0), 50, "brett_nah")]


# --- D · FOLIE ---------------------------------------------------------------------------------

FACE = {"zahl": (0.012, 0.03, 0.018), "material": (0.42, 0.06, 0.2), "rune": (0.02, 0.02, 0.025), "sonder": (0.012, 0.022, 0.035)}
HOVER = 0.7


def stamp_folie(r, sort, cells, ox, oy, z0, charges, cap, base=None, placed=True):
    """Lose: getöntes Glas mit der Wirkung. Schwebend: klar, der Grundwert liest durch. Gelegt: die neue Seite."""
    h = 0.05
    loose = base is None
    if not loose and not placed:
        z0 += HOVER
    if loose:
        sheet = led.mat("Folie_" + sort, led.lin(TINT[sort]), 0.0, 0.05, 0.0, 0.3)
    elif placed:
        sheet = led.mat("Folienseite_" + sort, FACE[sort], 0.0, 0.2, 0.0, 0.94, clearcoat=1.0)
    else:
        sheet = led.mat("Folienklar_" + sort, led.lin(TINT[sort]), 0.0, 0.03, 0.0, 0.1)
    bridges(r, cells, ox, oy, U, U, z0, h, cs.m_steel())
    top = z0 + h + 0.004
    for i, c in enumerate(cells):
        x, y = ox + c[0] * U, oy - c[1] * U
        b(r, "Folie", x, y, z0, U, U, h, sheet)
        if loose:
            sb.mark(r, sort, i, x, y, top, 1.0)
        elif placed:
            num(r, result(sort, i, base[i]), x, y, top, 0.96, RESULT_INK[sort] if sort != "material" else "#ffffff", 3.6)
            if sort in ("material", "rune"):
                sb.mark(r, sort, i, x - U * 0.5 + 0.36, y + U * 0.5 - 0.3, top, 0.42, 3.0)
        else:
            sb.mark(r, sort, i, x - U * 0.5 + 0.4, y + U * 0.5 - 0.32, top, 0.5, 3.5)
    rim(r, cells, ox, oy, U, U, z0 + h, TINT[sort], 2.6 if loose or not placed else 1.6, 0.045)
    sb.lamps(r, ox + cells[0][0] * U, oy - cells[0][1] * U, z0 + h + 0.015, charges, cap, 0.055, 0.14)


def scene_folie(r):
    bx, by = -7.0, 0.0
    base_plate(r, bx, by, 6 * U + 0.5, 6 * U + 0.5)
    for row in range(6):
        for col in range(6):
            plate(r, bx + (col - 2.5) * U, by + (2.5 - row) * U, str(BASE[row][col]))
    for sort, cells, col, row, charges, cap in LAID:
        stamp_folie(r, sort, cells, bx + (col - 2.5) * U, by + (2.5 - row) * U, 0.104, charges, cap, values(cells, col, row),
                    sort != "rune")
    for sort, cells, x, y, charges, cap in [("zahl", sb.RING4, 2.6, 4.6, 1, 1), ("rune", sb.X3, 11.6, 4.6, 1, 2),
                                            ("sonder", sb.LINIE3, 11.6, -2.4, 1, 1), ("material", sb.PAAR, 2.6, -4.4, 2, 2),
                                            ("zahl", sb.PUNKT, 7.8, -4.4, 3, 3)]:
        stamp_folie(r, sort, cells, x, y, 0.0, charges, cap)
    return [((2.6, -0.4, 0.0), (2.6, -11.0, 37.0), 38, "tisch"), ((-7.0, -1.6, 0.2), (-10.5, -11.5, 9.0), 50, "brett_nah"),
            ((-9.5, -3.6, 0.3), (-13.5, -9.5, 4.2), 50, "schwebt_nah")]


SCENES = {"a_kerbe": scene_kerbe, "b_leiste": scene_leiste, "c_zwilling": scene_zwilling, "d_folie": scene_folie}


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
    for name, fn in SCENES.items():
        if name[0] not in only:
            continue
        clear()
        for target, eye, lens, shot in fn(cs.root("Stempelszene")):
            sv.shoot(cam, aim, scene, target, eye, lens, os.path.join(out, "%s_%s.png" % (name, shot)))
    print("ok")
