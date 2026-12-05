"""Fumble: ENTWÜRFE für das MAGAZIN im Stil der Lack-Walze (2026-12-04).
  a - LACK: jede Lamelle Klavierlack, jede Mulde gekeyt wie die Seite der Walze (Umriß, Einlage,
      Gravur je Sorte), vorn je Platz die Lichtkante im Takt der Sorte; Fassung und Leiste in Lack
  b - LACK + GERÄT: wie a, dazu je Sorte EIN flaches Gerät-Detail - in der Mulde (Zahl Führungsstifte,
      Material Chrom-Naben, Runen ein Basalt-Kiesel, Sonder Goldkontakte) und auf der Leiste
Maße wie im Spiel: Tray 11,78 × 8,76, Grube 11,35 × 7,64, zwei Reihen zu zwei Plätzen (5,49 × 3,82),
Lamellen-Oberkante 0,30 unter dem Tisch.

Aufruf: blender -b -P tools/blender_magazin_lack_variants.py -- <ausgabe-ordner> [job,...]
Jobs: a_spiel, b_spiel, a_nah, b_nah, a_nah2, b_nah2, vergleich.
Achsen: X = Bild-rechts, Y = Bild-oben, Z = Höhe, Tisch Z = 0.
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_drum_keyed_variants as keyed

base = keyed.base
cs, dm, lv, led, ms = base.cs, base.dm, base.lv, base.led, base.ms
S = base.S
SORTS = base.SORTS
TRAY = (11.78, 8.76)
FRAME, BAR = 0.21, 0.91
HOLE = (11.35, 7.64)
SLOT_W, ROW_H = 5.49, 3.82
RAIL = 0.36
TRAY_PITCH = 12.1
LAM_TOP = -0.30
POCKET = (2.66, 1.74)
POCKET_DY = 0.08
LEFT = -19.15
GAP_TO_DRUM = 1.35
FILL = {"zahl": [1, 1, 0, 0], "material": [1, 0, 0, 0], "rune": [1, 1, 1, 0], "sonder": [0, 1, 0, 0]}
NAMES = {"zahl": "ZAHL", "material": "MATERIAL", "rune": "RUNE", "sonder": "SONDER"}
MODE = {"v": "a"}
# Im Tray leiser als auf der Walze: hier liegen viele leere Mulden nebeneinander.
_walze_etch = keyed.m_etch
keyed.m_etch = lambda sort, e=0.35: _walze_etch(sort, e * 0.6)


def m_lack():
    return led.mat("LackRotor", (0.022, 0.023, 0.03), 0.0, 0.07, clearcoat=1.0)


def m_chrome():
    return led.mat("Chrom", (0.8, 0.82, 0.86), 1.0, 0.12)


def m_basalt():
    return led.mat("Basalt", (0.035, 0.036, 0.04), 0.0, 0.18, clearcoat=0.8)


def card(r, sort, x, y, z):
    """Das echte Spiel-Modell der Sorte, flach, dazu ein Netz aus leuchtenden Zellen."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(base.ASSET, base.GLB[sort][0] + ".glb"))
    holder = base.pivot(r, "Karte_%s" % sort, (x, y, z), (0, 0, 0))
    for o in set(bpy.data.objects) - before:
        if o.parent is None:
            o.parent = holder
            o.scale = (3.2, 3.2, 3.2)
        if o.type == "MESH":
            for m in o.data.materials:
                if m and m.name.split("_")[0].split(".")[0] in ("Kern", "Saum", "Druck"):
                    p = m.node_tree.nodes.get("Principled BSDF")
                    if p:
                        p.inputs["Emission"].default_value = p.inputs["Base Color"].default_value
                        p.inputs["Emission Strength"].default_value = 1.6
    c = 0.62
    top = base.GLB[sort][1] + 0.012
    cells, rims = [], []
    for row, line in enumerate(base.NET):
        for col, v in enumerate(line):
            if v < 0:
                continue
            cx, cy = (col - 1.5) * c, (1 - row) * c
            cells.append((cx, cy, top, c - 0.06, c - 0.06, 0.01))
            rims += cs.ring_items(cx, cy, c - 0.06, c - 0.06, c - 0.14, c - 0.14, top + 0.008, 0.012)
    cs.boxes(holder, "Netzgrund", cells, base.m_pocket())
    cs.boxes(holder, "Netzsaum", rims, dm.glow(sort, 1.8))


def etch(f, sort):
    """Die Gravur der Walzen-Seite, ohne das Sortenwort - die Leiste nennt die Sorte."""
    made = []
    orig = cs.text

    def track(*a, **k):
        o = orig(*a, **k)
        made.append(o)
        return o

    cs.text = track
    try:
        keyed.detail(f, sort, 0.0)
    finally:
        cs.text = orig
    if made:
        bpy.data.objects.remove(made[-1])


def rhythm(f, sort, y, w, e):
    """Die Lichtkante des Platzes im Takt der Sorte (wie auf der Walze)."""
    z = 0.012
    mat = dm.glow(sort, e)
    if sort == "zahl":
        items = [(-w / 2 + 0.16 + i * (w - 0.32) / 15, y, z, 0.2, 0.07, 0.012) for i in range(16)]
    elif sort == "material":
        items = [(-w / 4 - 0.12, y, z, w / 2 - 0.5, 0.07, 0.012), (w / 4 + 0.12, y, z, w / 2 - 0.5, 0.07, 0.012),
                 (-0.18, y, z, 0.12, 0.12, 0.012), (0.18, y, z, 0.12, 0.12, 0.012)]
    elif sort == "rune":
        seg = (w - 0.6) / 3
        items = [(-w / 2 + seg / 2 + i * (seg + 0.3), y, z, seg, 0.07, 0.012) for i in range(3)]
        for i in range(2):
            x = -w / 2 + seg + 0.15 + i * (seg + 0.3)
            p = base.pivot(f, "Raute%d" % i, (x, y, z), (0, 0, math.pi / 4))
            cs.boxes(p, "Raute", [(0, 0, 0, 0.12, 0.12, 0.012)], mat)
    else:
        items = [(-w / 2 + i * w / 29, y, z, 0.05, 0.11, 0.012) for i in range(30)]
    cs.boxes(f, "Lichtkante", items, mat)


def gear_pocket(f, sort):
    """Variante b: EIN flaches Gerät-Detail je Mulde."""
    z = 0.01
    if sort == "zahl":
        for k, x in enumerate((-1.6, 1.6)):
            dm.cyl(f, "Fuehrungsstift%d" % k, 0.11, 0.03, (x, POCKET[1] - 0.25, z), cs.m_steel(), 24)
        p = base.pivot(f, "Anschlag", (-POCKET[0] + 0.42, POCKET[1] - 0.42, z), (0, 0, math.pi / 4))
        cs.boxes(p, "Anschlag", [(0, 0, 0, 0.62, 0.08, 0.03)], cs.m_steel())
    elif sort == "material":
        for k, x in enumerate((-1.35, 1.35)):
            dm.cyl(f, "Nabe%d" % k, 0.26, 0.03, (x, 0.05, z), m_chrome(), 36)
            dm.cyl(f, "NabenKern%d" % k, 0.1, 0.035, (x, 0.05, z), base.m_pocket(), 18)
    elif sort == "rune":
        led.rounded_box(f, "Kiesel", (0.9, 0.62, 0.05), (0, 0.05, z), m_basalt(), 0.2, 0.02, 4)
        dm.rune_glyph(f, "KieselZeichen", dm.top(z + 0.03), 0, 0.05, 0.3, 3, 0.05, dm.glow("rune", 1.1))
    else:
        cs.boxes(f, "Kontakte", [(POCKET[0] - 0.12, -0.6 + k * 0.24, z, 0.22, 0.12, 0.02) for k in range(6)],
                 cs.m_gold())


def gear_bar(r, sort, cx, cy, w):
    """Variante b: dasselbe Gerät-Detail auf der Leiste."""
    z = 0.06
    if sort == "zahl":
        cs.boxes(r, "LeistenLoecher", [(cx - w / 2 + 0.6 + i * 0.32, cy, z, 0.1, 0.16, 0.012) for i in range(10)],
                 cs.m_steel())
    elif sort == "material":
        for k, x in enumerate((cx - w / 2 + 0.7, cx + w / 2 - 0.7)):
            dm.cyl(r, "LeistenNabe%d" % k, 0.26, 0.04, (x, cy, z), m_chrome(), 36)
    elif sort == "rune":
        for k in range(3):
            x = cx - w / 2 + 0.6 + k * 0.62
            led.rounded_box(r, "LeistenKiesel%d" % k, (0.46, 0.4, 0.05), (x, cy, z), m_basalt(), 0.12, 0.02, 4)
            dm.rune_glyph(r, "LeistenZeichen%d" % k, dm.top(z + 0.03), x, cy, 0.22, k, 0.04, dm.glow("rune", 1.0))
    else:
        cs.boxes(r, "LeistenKontakte", [(cx - w / 2 + 0.55 + i * 0.22, cy, z, 0.13, 0.4, 0.012) for i in range(10)],
                 cs.m_gold())


def tray(r, sort, x0, y_top):
    """Ein Tray: Fassung, Grube, zwei Lamellen zu zwei Plätzen, Rollschiene, Leiste."""
    W, H = TRAY
    cx = x0 + W / 2
    hole_l = x0 + FRAME
    hole_t = y_top - FRAME
    hole_cx, hole_cy = hole_l + HOLE[0] / 2, hole_t - HOLE[1] / 2
    # Fassung in Lack, Stahlfase an der Lochkante.
    fy = y_top - (H - BAR) / 2
    cs.boxes(r, "Fassung_" + sort, cs.ring_items(hole_cx, hole_cy, HOLE[0] + 2 * FRAME, HOLE[1] + 2 * FRAME,
                                                  HOLE[0], HOLE[1], 0.015, 0.03), m_lack())
    cs.boxes(r, "Fase_" + sort, cs.ring_items(hole_cx, hole_cy, HOLE[0] + 0.16, HOLE[1] + 0.16, HOLE[0], HOLE[1],
                                               0.035, 0.03), cs.m_steel())
    # Grube: dunkle Wand, Lichtlinie in der Sortenfarbe knapp unter der Kante.
    depth = 1.6
    cs.boxes(r, "Wand_" + sort, cs.ring_items(hole_cx, hole_cy, HOLE[0], HOLE[1], HOLE[0] - 0.1, HOLE[1] - 0.1,
                                               -depth / 2, depth), lv.m_mulde())
    cs.boxes(r, "Grubenboden_" + sort, [(hole_cx, hole_cy, -depth, HOLE[0], HOLE[1], 0.05)], lv.m_mulde())
    cs.boxes(r, "Lichtlinie_" + sort, cs.ring_items(hole_cx, hole_cy, HOLE[0] - 0.1, HOLE[1] - 0.1,
                                                    HOLE[0] - 0.16, HOLE[1] - 0.16, -0.16, 0.03),
             dm.glow(sort, 0.5))
    # Leiste unten: Lack, Lichtlinie und Name in der Sortenfarbe.
    by = y_top - H + BAR / 2
    led.rounded_box(r, "Leiste_" + sort, (W - 0.1, BAR - 0.12, 0.05), (cx, by, 0.025), m_lack(), 0.08, 0.015, 4)
    cs.boxes(r, "LeistenLicht_" + sort, [(cx, by + BAR / 2 - 0.14, 0.052, W - 0.8, 0.05, 0.01)], dm.glow(sort, 0.9))
    n = sum(FILL[sort])
    cs.text(r, "%s  %d" % (NAMES[sort], n), cx, by - 0.05, 0.052, 0.36, dm.glow(sort, 1.2))
    if MODE["v"] == "b":
        gear_bar(r, sort, cx + W / 2 - 2.4, by - 0.05, 3.6)
    # Rollschiene rechts: Lack-Bett, Rinne, Schieber (alles paßt ins Fenster: gedimmt voll).
    rx = hole_l + 2 * SLOT_W + RAIL / 2
    cs.boxes(r, "Schienenbett_" + sort, [(rx, hole_cy, LAM_TOP - 0.05, RAIL, HOLE[1], 0.1)], m_lack())
    cs.boxes(r, "Rinne_" + sort, [(rx, hole_cy, LAM_TOP + 0.002, 0.14, HOLE[1] - 0.3, 0.01)], base.m_pocket())
    cs.boxes(r, "Schieber_" + sort, [(rx, hole_cy, LAM_TOP + 0.012, 0.1, HOLE[1] - 0.4, 0.012)], dm.glow(sort, 0.35))
    # Lamellen: je Reihe ein Lack-Stück, hinten das Stahl-Scharnier.
    lam_cx = hole_l + SLOT_W
    for row in range(2):
        ry = hole_t - ROW_H * (row + 0.5)
        cs.boxes(r, "Lamelle_%s_%d" % (sort, row), [(lam_cx, ry, LAM_TOP - 0.05, 2 * SLOT_W, ROW_H - 0.04, 0.1)],
                 m_lack())
        cs.boxes(r, "Scharnier_%s_%d" % (sort, row), [(lam_cx, ry + ROW_H / 2 - 0.05, LAM_TOP + 0.004,
                                                         2 * SLOT_W - 0.2, 0.04, 0.012)], cs.m_steel())
        for a in range(2):
            k = row * 2 + a
            loaded = FILL[sort][k] == 1
            sx = hole_l + SLOT_W * (a + 0.5)
            f = base.pivot(r, "Platz_%s_%d" % (sort, k), (sx, ry, LAM_TOP), (0, 0, 0))
            p = base.pivot(f, "Mulde", (0, POCKET_DY, 0), (0, 0, 0))
            keyed.CHX, keyed.CHY = POCKET
            keyed.ngon(p, "Einlage", keyed.outline(sort, keyed.RING), 0.003, keyed.inlay_metal(sort))
            keyed.ngon(p, "Grund", keyed.outline(sort), 0.006, base.m_pocket())
            if MODE["v"] == "b":
                gear_pocket(p, sort)
            if loaded:
                card(r, sort, sx, ry + POCKET_DY, LAM_TOP + 0.008)
            else:
                etch(p, sort)
            rhythm(f, sort, -ROW_H / 2 + 0.1, SLOT_W - 0.6, 1.6 if loaded else 0.3)


def magazine(r, y_top, x_left=LEFT):
    holes = []
    for i, sort in enumerate(SORTS):
        x0 = x_left + i * TRAY_PITCH
        tray(r, sort, x0, y_top)
        holes.append((x0 + FRAME, y_top - FRAME - HOLE[1], x0 + FRAME + HOLE[0], y_top - FRAME))
    return holes


def deck(r, outer, holes):
    """Die Platine als Kacheln um die Löcher herum."""
    xs = sorted({outer[0], outer[2]} | {h[0] for h in holes} | {h[2] for h in holes})
    ys = sorted({outer[1], outer[3]} | {h[1] for h in holes} | {h[3] for h in holes})
    cells = []
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            mx, my = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
            if any(h[0] < mx < h[2] and h[1] < my < h[3] for h in holes):
                continue
            cells.append((mx, my, -0.06, xs[i + 1] - xs[i], ys[j + 1] - ys[j], 0.12))
    cs.boxes(r, "Deck", cells, lv.m_pcb())


def scene(key, with_drum=True, y=0.0):
    MODE["v"] = key
    r = cs.root("Magazin_" + key)
    holes = []
    if with_drum:
        d = keyed.unit("f", keyed.SLOTS_SPIEL)
        for o in list(d.children):
            if o.name.startswith("Deck"):
                bpy.data.objects.remove(o)
        front, back = base.SIDE * 0.5 + 1.6, base.SIDE * 0.5 + 0.25
        w = base.total() + 3.6
        holes.append((-w / 2, -front, w / 2, back))
        y_top = -front - GAP_TO_DRUM
    else:
        y_top = TRAY[1] / 2
    holes += magazine(r, y_top)
    # Ohne Walze nur ein knapper Deck-Streifen: zwei Magazine nebeneinander deckten sich sonst zu.
    outer = (-80, y_top - 60, 80, 60) if with_drum else (LEFT - 0.4, y_top - TRAY[1] - 0.4, 40, y_top + 0.4)
    deck(r, outer, holes)
    r.location = (0, y, 0.001)
    r.scale = (S, S, S)
    return r


LABEL = {"a": "A · LACK", "b": "B · LACK + GERÄT"}


def run(job, out):
    cam, aim = base.clean_stage()
    path = os.path.join(out, job + ".png")
    if job == "vergleich":
        scene("a", False, 0.5)
        ms.label(LABEL["a"], 0.5, 0.5 + 0.5, 0.08)
        scene("b", False, -0.5)
        ms.label(LABEL["b"], 0.5, -0.5 - 0.53, 0.08)
        lv.shoot(cam, aim, path, (0.5, -0.02, -0.1), (0.5, -2.6, 4.4), 40)
        return
    key, kind = job.split("_")
    scene(key)
    if kind == "spiel":
        ms.label(LABEL[key], 0.5, 0.42, 0.09)
        lv.shoot(cam, aim, path, (0.5, -0.6, -0.1), (0.5, -2.9, 5.6), 36)
    elif kind == "nah":
        lv.shoot(cam, aim, path, (-0.72, -0.95, -0.05), (-0.72, -2.75, 2.0), 40)
    else:
        lv.shoot(cam, aim, path, (1.70, -0.95, -0.05), (1.70, -2.75, 2.0), 40)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    jobs = ["a_spiel", "b_spiel", "a_nah", "b_nah", "a_nah2", "b_nah2", "vergleich"]
    if len(argv) > 1:
        jobs = argv[1].split(",")
    for job in jobs:
        run(job, out)
    print("ok")
