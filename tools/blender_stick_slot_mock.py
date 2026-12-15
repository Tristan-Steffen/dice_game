"""Fumble: ENTWURF - Stempel als RIEGEL, Runde 3 (2026-12-14). Das Brett steht erhöht auf einem
Sockel, DREI Riegel fahren tief in seine Front wie eine Diskette in den Projektor, nur das Ende
mit Lichtkante und Ladungen schaut heraus. Jeder Riegel trägt EINEN Wert für alle seine Zellen.
  a_schlitz  kein Leser: drei Schlitze direkt in der Sockelfront, der Wert steht klein auf dem Rahmen
  b_sockel   die ganze Vorderseite des Sockels ist breiter, die Fenster liegen bündig in diesem Band
Aufruf: blender -b -P tools/blender_stick_slot_mock.py -- <ausgabe-ordner> [a,b]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_stamp_board_variants as bv

sb = bv.sb
sv, cs, dm, led = sb.sv, sb.cs, sb.dm, sb.led
b, U, TINT, BASE = sb.b, sb.U, sb.TINT, sb.BASE

BX, BY = -3.5, 3.0
F = 6 * U
H = 1.0                      # Sockelhöhe
EDGE = 0.6                   # Rahmen um das Feld
YF = BY - F * 0.5 - EDGE     # Frontwand
XR = BX + F * 0.5 + EDGE     # rechte Flanke
TOP = H + 0.1                # Oberseite der Würfelplatten
W, L, T = 1.7, 4.4, 0.22     # Riegel
STUB = 0.95                  # so viel schaut heraus
READER = 1.3                 # Tiefe der Leser-Leiste
YS = YF - READER             # ihre Front
RPITCH = 2.5
TX, TY, TW, TD, TDEEP = -1.5, -11.0, 19.2, 5.0, 0.6
PITCH = 2.05

STUFE = [(0, 0), (0, 1), (1, 1), (1, 2)]
T4 = [(0, 0), (1, 0), (2, 0), (1, 1)]
QUADRAT = [(0, 0), (1, 0), (0, 1), (1, 1)]
BARREN = [(x, y) for y in range(2) for x in range(4)]
# (Sorte, Form, Spalte, Reihe, Ladungen, Höchstzahl, Leser, Fugen-x der Bahn, Zielreihe)
LAID = [("rune", STUFE, 0, 3, 2, 2, 0, None, 5),
        ("zahl", sb.KREUZ, 2, 0, 2, 3, 1, None, 2),
        ("material", sb.WINKEL, 4, 3, 1, 2, 2, BX + U, 4)]
# Lager: Platz -> (Sorte, Form, Ladungen, Höchstzahl)
STORE = {0: ("zahl", sb.LINIE3, 1, 1), 1: ("zahl", QUADRAT, 3, 3), 2: ("material", sb.PAAR, 2, 2),
         4: ("rune", T4, 1, 2), 5: ("rune", BARREN, 2, 2), 7: ("sonder", sb.LINIE3, 1, 1), 8: ("material", STUFE, 1, 3)}
HELD = (3, ("zahl", sb.WINKEL, 2, 2))


def cell_xy(col, row):
    return BX + (col - 2.5) * U, BY + (2.5 - row) * U


def label(s, sort, cells, charges, cap, lying, turn):
    """Deckel-Anzeige: Form im Mini-Raster, Wirkung, Ladungen - immer aufrecht zum Brett."""
    l = cs.root("Anzeige")
    l.parent = s
    l.location = (0, -(0.6 + (L - 0.7) * 0.5), T)
    l.rotation_euler = (0, 0, -turn)
    gx, gy = (-1.05, 0.0) if lying else (0.0, 0.98)
    wx, wy = (0.5, 0.0) if lying else (0.0, -0.4)
    b(l, "Schirm", gx, gy, 0, 1.44, 1.44, 0.008, sv.m_screen())
    sv.ring(l, "Schirmrand", gx, gy, 0.008, (1.48, 1.48), (1.4, 1.4), 0.006, sb.m_rim(sort))
    xs, ys = [c[0] for c in cells], [c[1] for c in cells]
    mx, my = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5
    for c in cells:
        b(l, "Pixel", gx + (c[0] - mx) * 0.33, gy - (c[1] - my) * 0.33, 0.008, 0.28, 0.28, 0.012, sv.glow(TINT[sort], 3.5))
    sb.mark(l, sort, 0, wx, wy, 0.012, 0.86, 3.5)
    for k in range(cap):
        off = (k - (cap - 1) * 0.5) * 0.3
        x, y = (1.5, off) if lying else (off, -1.5)
        dm.cyl(l, "Ladung", 0.09, 0.03, (x, y, 0.015), sv.glow("#ffffff", 5.0) if k < charges else sv.m_dark(), 20)


def stick(r, sort, cells, charges, cap, loc, turn=0.0, tilt=0.0):
    """Riegel: Stecker bei lokal y = 0 (zeigt +Y), Körper bis y = -L."""
    s = cs.root("Riegel")
    s.parent = r
    s.location = loc
    s.rotation_euler = (tilt, 0, turn)
    b(s, "Platine", 0, -L * 0.5, 0, W, L, 0.07, cs.m_board())
    for k in range(-5, 6):
        if k != 1:
            b(s, "Finger", k * 0.14, -0.21, 0.07, 0.09, 0.4, 0.008, cs.m_gold())
    b(s, "Deckel", 0, -(0.6 + (L - 0.7) * 0.5), 0.07, W - 0.12, L - 0.7, T - 0.07, sb.m_body(sort))
    sv.ring(s, "Einlage", 0, -(0.6 + (L - 0.7) * 0.5), T, (W - 0.2, L - 0.78), (W - 0.28, L - 0.86), 0.006, sb.m_rim(sort))
    b(s, "Lichtkante", 0, -L + 0.04, 0.07, W - 0.1, 0.06, T - 0.05, sv.glow(TINT[sort], 2.6))
    label(s, sort, cells, charges, cap, abs(turn) > 0.1, turn)
    return s


def reader_x(k):
    return BX + (k - 1) * RPITCH


def mini(l, sort, cells, gx, gy, pitch):
    xs, ys = [c[0] for c in cells], [c[1] for c in cells]
    mx, my = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5
    for c in cells:
        b(l, "Pixel", gx + (c[0] - mx) * pitch, gy - (c[1] - my) * pitch, 0, pitch * 0.85, pitch * 0.85, 0.012, sv.glow(TINT[sort], 3.5))


def reader(r, k, laid, ys, window):
    """Steckplatz in der Leser-Front, kurze Lippe davor, Fenster obenauf."""
    x = reader_x(k)
    tint = TINT[laid[0]] if laid else None
    b(r, "Maul", x, ys - 0.012, 0.05, W + 0.08, 0.03, 0.3, sv.m_dark())
    cs.boxes(r, "Maulrahmen", [(x, ys - 0.02, 0.38, W + 0.24, 0.05, 0.06), (x - W * 0.5 - 0.08, ys - 0.02, 0.2, 0.08, 0.05, 0.3),
                               (x + W * 0.5 + 0.08, ys - 0.02, 0.2, 0.08, 0.05, 0.3)], cs.m_steel())
    b(r, "Lampe", x, ys - 0.02, 0.52, W - 0.2, 0.04, 0.07, sv.glow(tint, 3.2) if tint else sv.glow("#3a4670", 0.5))
    b(r, "Lippe", x, ys - 0.55, 0, W + 0.16, 1.1, 0.05, sv.m_lack())
    for side_x in (-1, 1):
        b(r, "Schiene", x + side_x * (W * 0.5 + 0.06), ys - 0.55, 0.05, 0.04, 1.1, 0.07, cs.m_steel())
    if not window:
        if laid:
            sb.mark(r, laid[0], 0, x, ys + EDGE * 0.5, H + 0.004, 0.5, 3.0)
        return
    wy = ys + READER * 0.5
    b(r, "Fenster", x, wy, H, 2.1, 0.96, 0.01, sv.m_screen())
    sv.ring(r, "Fensterrand", x, wy, H + 0.01, (2.14, 1.0), (2.1, 0.96), 0.006, cs.m_steel())
    if laid:
        w = cs.root("Fensterbild")
        w.parent = r
        w.location = (0, 0, H + 0.012)
        mini(w, laid[0], laid[1], x - 0.5, wy, 0.2)
        sb.mark(w, laid[0], 0, x + 0.5, wy, 0.004, 0.7, 3.5)


def face(r, x, y, word, ink, tone):
    body = led.mat("Wuerfelkoerper", (0.7, 0.71, 0.76), 0.0, 0.3, clearcoat=0.6)
    b(r, "Platte", x, y, H, U - 0.03, U - 0.03, 0.1, body)
    b(r, "Seite", x, y, TOP, U * 0.78, U * 0.78, 0.002, led.mat("Seite_%.3f_%.3f" % (tone[0], tone[2]), tone, 0.0, 0.3))
    bv.num(r, word, x, y, TOP + 0.004, 0.96, ink, 2.6)


def trace(r, k, seam, row, tint, y0):
    """Dünne Leiterbahn: Fenster -> Rahmen -> in der Fuge bis an die Unterkante der Zielzelle."""
    g = sv.glow(tint, 1.4)
    x = reader_x(k)
    sx = x if seam is None else seam
    turn = YF + 0.18 + k * 0.12
    end = cell_xy(0, row)[1] - U * 0.5
    b(r, "Bahn", x, (y0 + turn) * 0.5, H + 0.004, 0.035, turn - y0, 0.01, g)
    if abs(sx - x) > 0.01:
        b(r, "Bahn", (x + sx) * 0.5, turn, H + 0.004, abs(sx - x) + 0.035, 0.035, 0.01, g)
    b(r, "Bahn", sx, (turn + YF + EDGE) * 0.5, H + 0.004, 0.035, YF + EDGE - turn, 0.01, g)
    if end > YF + EDGE + 0.01:
        b(r, "Bahn", sx, (YF + EDGE + end) * 0.5, TOP + 0.004, 0.035, end - YF - EDGE, 0.01, g)


def board(r, variant):
    side = F + EDGE * 2
    wide = variant == "b"
    ys = YS if wide else YF
    deep = side + (READER if wide else 0.0)
    cy = BY - (READER * 0.5 if wide else 0.0)
    b(r, "Sockel", BX, cy, 0, side, deep, H, sv.m_lack())
    sv.ring(r, "Sockelkante", BX, cy, H, (side, deep), (side - 0.1, deep - 0.1), 0.03, cs.m_steel())
    sv.ring(r, "Fase", BX, BY, H, (F + 0.16, F + 0.16), (F + 0.02, F + 0.02), 0.11, cs.m_steel())
    sv.ring(r, "Fusslicht", BX, cy, 0, (side + 0.06, deep + 0.06), (side, deep), 0.03, sv.glow("#4fd8e8", 0.8))
    hit = {}
    for sort, cells, col, row, _c, _m, _k, _s, _t in LAID:
        for c in cells:
            hit[(col + c[0], row + c[1])] = sort
    for row in range(6):
        for col in range(6):
            x, y = cell_xy(col, row)
            if (col, row) in hit:
                sort = hit[(col, row)]
                face(r, x, y, bv.result(sort, 0, BASE[row][col]), bv.RESULT_INK[sort] if sort != "material" else "#ffffff", bv.FACE[sort])
            else:
                face(r, x, y, str(BASE[row][col]), "#ffffff", (0.02, 0.02, 0.03))
    by_reader = {item[6]: item for item in LAID}
    for k in range(3):
        reader(r, k, by_reader.get(k), ys, wide)
    for sort, cells, col, row, charges, cap, k, seam, target in LAID:
        x, y = cell_xy(col, row)
        bv.rim(r, cells, x, y, U, U, TOP + 0.004, TINT[sort], 3.2, 0.06)
        trace(r, k, seam, target, TINT[sort], ys + (READER * 0.5 + 0.5 if wide else 0.04))
        stick(r, sort, cells, charges, cap, (reader_x(k), ys + L - STUB, 0.05))


def store(r):
    slab = bpy.data.objects["Seite"]
    cutter = led.rounded_box(r, "Lagerloch", (TW, TD, TDEEP * 2), (TX, TY, 0.0), sv.m_pit(), 0.0, 0.0)
    led.cut(slab, cutter)
    floor = -TDEEP
    b(r, "Lagerboden", TX, TY, floor - 0.04, TW, TD, 0.04, sv.m_lack())
    sv.ring(r, "Lagerwand", TX, TY, floor, (TW, TD), (TW - 0.08, TD - 0.08), TDEEP, sv.m_pit())
    sv.ring(r, "Lagerkante", TX, TY, -0.02, (TW + 0.24, TD + 0.24), (TW, TD), 0.04, cs.m_steel())
    b(r, "Lagerlicht", TX, TY + TD * 0.5 - 0.06, floor + 0.3, TW - 0.4, 0.03, 0.04, sv.glow("#4fd8e8", 1.6))
    bpy.ops.object.light_add(type="AREA", location=(TX, TY, 6.0))
    lamp = bpy.context.active_object
    lamp.data.energy = 900.0
    lamp.data.size = 14.0
    lamp.parent = r
    for k in range(9):
        x = TX + (k - 4) * PITCH
        b(r, "Lagerbett", x, TY, floor, W + 0.12, L + 0.2, 0.04, led.mat("Lagerbett", (0.02, 0.022, 0.03), 0.0, 0.4))
        if k < 8:
            b(r, "Rippe", x + PITCH * 0.5, TY, floor, 0.05, L + 0.2, 0.16, cs.m_steel())
        if k in STORE:
            sort, cells, charges, cap = STORE[k]
            stick(r, sort, cells, charges, cap, (x, TY + L * 0.5, floor + 0.04))
    k, (sort, cells, charges, cap) = HELD
    stick(r, sort, cells, charges, cap, (TX + (k - 4) * PITCH, TY + L * 0.5 + 0.6, 1.7), 0.0, 0.32)


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else ["a", "b"]
    store(cs.root("Lager"))
    for variant, name in (("a", "a_schlitz"), ("b", "b_sockel")):
        if variant not in only:
            continue
        doomed = set()
        for ob in bpy.data.objects:
            if ob.name.startswith("Riegelszene"):
                doomed.add(ob)
                doomed.update(ob.children_recursive)
        for ob in doomed:
            bpy.data.objects.remove(ob, do_unlink=True)
        r = cs.root("Riegelszene")
        board(r, variant)
        for target, eye, lens, shot in [((-2.2, -3.4, 0.0), (-2.2, -16.5, 43.0), 38, "tisch"),
                                        ((-3.5, -4.2, 0.5), (-9.5, -12.7, 6.0), 50, "front_nah"),
                                        ((-3.5, -3.8, 0.6), (-2.0, -9.7, 8.5), 50, "front_oben")]:
            sv.shoot(cam, aim, scene, target, eye, lens, os.path.join(out, "%s_%s.png" % (name, shot)))
    print("ok")
