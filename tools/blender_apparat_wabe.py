"""Fumble: ENTWURF - der Apparat als WABE, verfeinert (2026-12-17, docs/plan_apparate_und_topf.md).
Großer Sechseck-Sockel mit der Maschine, an fünf Seiten docken Umbau-Kacheln an, hinten der Anschluß.
Bilder: feld_spiel / feld_nah (drei Apparate), zustand_1..4 (Deckel, frisch, andocken, voll), kachel_nah.
Aufruf: blender -b -P tools/blender_apparat_wabe.py -- <ausgabe-ordner>
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_apparat_variants as av

sv, cs = av.sv, av.cs
BASE = av.BASE
CORE, TILE = 1.0, 0.8            # Inkreis von Sockel und Kachel
GAP = 0.05
CORE_H, TILE_H = 0.62, 0.36
SIDES = [270, 210, 330, 150, 30]  # vorn zuerst; 90 (hinten) ist der Anschluß
COMMON, RARE, LEGEND = av.COMMON, av.RARE, av.LEGEND
PIPS = {COMMON: 1, RARE: 2, LEGEND: 3}
OUTER = 1.0 / math.cos(math.pi / 6)

UNITS = [
    ("rad", "SCHWUNGRAD", av.GOLD, [("kette", RARE), ("muenze", COMMON), ("ziel", COMMON), ("ruecklauf", RARE), ("unendlich", LEGEND)]),
    ("tresor", "TRESOR", av.GREEN, [("schloss", COMMON), ("schild", RARE), ("pfeil", COMMON)]),
    ("presse", "PRESSE", av.CYAN, [("wachsen", RARE)]),
]


def arc(cx, cy, rx, ry, a0, a1, n=28, turn=0.0):
    out, t = [], math.radians(turn)
    for k in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * k / n)
        x, y = rx * math.cos(a), ry * math.sin(a)
        out.append((cx + x * math.cos(t) - y * math.sin(t), cy + x * math.sin(t) + y * math.cos(t)))
    return out


# Zeichen als Linienzüge in [-1, 1].
ICONS = {
    "kette": [arc(-0.34, -0.34, 0.56, 0.32, 0, 360, 36, 45), arc(0.34, 0.34, 0.56, 0.32, 0, 360, 36, 45)],
    "muenze": [arc(0, 0, 0.82, 0.82, 0, 360, 40), arc(0, 0.2, 0.26, 0.2, 30, 270, 14) + arc(0, -0.2, 0.26, 0.2, 90, -150, 14),
               [(0, 0.56), (0, -0.56)]],
    "ziel": [arc(0, 0, 0.56, 0.56, 0, 360, 40), arc(0, 0, 0.1, 0.1, 0, 360, 12), [(0, 0.34), (0, 0.92)], [(0, -0.34), (0, -0.92)],
             [(0.34, 0), (0.92, 0)], [(-0.34, 0), (-0.92, 0)]],
    "ruecklauf": [arc(0, 0, 0.7, 0.7, 60, 350, 40), [(0.02, 0.92), (0.36, 0.62), (0.06, 0.28)]],
    "unendlich": [[(0.92 * math.cos(t) / (1 + math.sin(t) ** 2) , 1.15 * math.sin(t) * math.cos(t) / (1 + math.sin(t) ** 2))
                   for t in [math.tau * k / 60 for k in range(61)]]],
    "schloss": [[(-0.6, 0.08), (0.6, 0.08), (0.6, -0.78), (-0.6, -0.78), (-0.6, 0.08)], [(-0.36, 0.08), (-0.36, 0.38)]
                + arc(0, 0.38, 0.36, 0.42, 180, 0, 20) + [(0.36, 0.08)], [(0, -0.22), (0, -0.5)]],
    "schild": [[(0, 0.84), (0.66, 0.58), (0.62, -0.06), (0.4, -0.48), (0, -0.84), (-0.4, -0.48), (-0.62, -0.06), (-0.66, 0.58), (0, 0.84)]],
    "pfeil": [[(0, -0.8), (0, 0.76)], [(-0.5, 0.26), (0, 0.8), (0.5, 0.26)], [(-0.6, -0.8), (0.6, -0.8)]],
    "wachsen": [[(-0.66, -0.66), (0.66, -0.66), (0.66, 0.66), (-0.66, 0.66), (-0.66, -0.66)], [(0, -0.36), (0, 0.36)], [(-0.36, 0), (0.36, 0)]],
}


def empty(parent, loc, rot=(0, 0, 0), scale=1.0):
    e = bpy.data.objects.new("Knoten", None)
    bpy.context.collection.objects.link(e)
    e.parent, e.location, e.rotation_euler, e.scale = parent, loc, rot, (scale,) * 3
    return e


def wire(parent, name, pts, rad, material):
    """Linienzug als runder Draht ohne Lücken an den Ecken."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution = "3D", rad, 3
    pts = [tuple(q) + (0.0,) * (3 - len(q)) for q in pts]
    closed = math.dist(pts[0], pts[-1]) < 1e-4
    if closed:
        pts = pts[:-1]
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for p, q in zip(sp.points, pts):
        p.co = (*q, 1.0)
    sp.use_cyclic_u = closed
    cu.use_fill_caps = True
    cu.materials.append(material)
    o = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(o)
    o.parent = parent
    return o


def hex_pts(x, y, z, inr, turn):
    return [(x + inr * OUTER * math.cos(math.radians(turn + 60 * k)), y + inr * OUTER * math.sin(math.radians(turn + 60 * k)), z)
            for k in range(7)]


def prism(parent, name, x, y, z0, inr, h, material, turn, top=None, bevel=0.05):
    """Sechseck-Block; top < inr zieht die Deckfläche ein (schräge Flanke)."""
    top = inr if top is None else top
    lo, hi = hex_pts(x, y, z0, inr, turn)[:6], hex_pts(x, y, z0 + h, top, turn)[:6]
    me = bpy.data.meshes.new(name)
    me.from_pydata(lo + hi, [], [(5, 4, 3, 2, 1, 0), (6, 7, 8, 9, 10, 11)] + [(k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6)])
    me.materials.append(material)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.parent = parent
    if bevel:
        m = o.modifiers.new("Fase", "BEVEL")
        m.width, m.segments = bevel, 3
    return o


def tile(r, x, y, side, icon, rarity, tint, lift=0.0, slide=0.0, z=BASE, fire=False):
    """Umbau-Kachel, am Sockelrand angeschlagen: lift klappt sie hoch, slide schiebt sie hinaus."""
    a = math.radians(side)
    hinge = CORE + GAP * 0.5 + slide
    e = empty(r, (x + hinge * math.cos(a), y + hinge * math.sin(a), z + (0.1 if lift else 0.0)), (0, -math.radians(lift), a))
    c = TILE + GAP * 0.5
    prism(e, "Kachelfuss", c, 0, 0.0, TILE, 0.12, av.satin(), 30)
    prism(e, "Kachel", c, 0, 0.1, TILE, TILE_H - 0.1, av.m_iron(), 30, TILE - 0.09)
    prism(e, "Zeichengrund", c, 0, TILE_H - 0.01, TILE - 0.17, 0.02, sv.m_dark(), 30, bevel=0)
    wire(e, "Seltenheit", hex_pts(c, 0, TILE_H + 0.015, TILE - 0.15, 30), 0.034, sv.glow(rarity, 3.2 if fire else 1.8))
    # Lasche mit Kontakten greift in den Sockel.
    cs.boxes(e, "Lasche", [(-0.02, 0, 0.2, 0.22, 0.5, 0.1)], sv.m_brass())
    g = empty(e, (c, 0, TILE_H + 0.05), (0, 0, -a))
    for pts in ICONS[icon]:
        wire(g, "Zeichen", [(u * 0.4, v * 0.4 + 0.05, 0.0) for u, v in pts], 0.032, sv.glow(tint, 7.0 if fire else 3.6))
    # Seltenheit auch ohne Farbe: ein bis drei Punkte an der Unterkante.
    n = PIPS[rarity]
    for k in range(n):
        av.cyl(g, "Punkt", (k - (n - 1) * 0.5) * 0.15, -0.5, -0.03, 0.04, 0.03, sv.glow(rarity, 2.4), 16)
    prism(e, "Kachelglas", c, 0, TILE_H, TILE - 0.17, 0.1, sv.m_glass(0.1), 30, TILE - 0.22, 0.02)


def bay(r, x, y, side, tint):
    """Leerer Platz: versenktes Bett mit Kontakten, kaum beleuchtet."""
    a = math.radians(side)
    e = empty(r, (x + (CORE + GAP * 0.5) * math.cos(a), y + (CORE + GAP * 0.5) * math.sin(a), BASE), (0, 0, a))
    c = TILE + GAP * 0.5
    wire(e, "Bettrahmen", hex_pts(c, 0, 0.02, TILE - 0.05, 30), 0.035, cs.m_steel())
    prism(e, "Bett", c, 0, 0.0, TILE - 0.08, 0.012, sv.m_dark(), 30, bevel=0)
    for k in (-1, 0, 1):
        cs.boxes(e, "Kontakt", [(0.24, k * 0.2, 0.02, 0.2, 0.1, 0.02)], cs.m_gold())
    wire(e, "Platzlicht", hex_pts(c, 0, 0.015, TILE - 0.2, 30), 0.012, sv.glow(tint, 0.5))


def core(r, x, y, kind, tint, count, fire=False):
    prism(r, "Sockelfuss", x, y, BASE, CORE, 0.14, av.satin(), 0)
    prism(r, "Sockel", x, y, BASE + 0.12, CORE, CORE_H - 0.12, av.m_iron(), 0, CORE - 0.08)
    prism(r, "Sockeldeck", x, y, BASE + CORE_H - 0.01, CORE - 0.14, 0.02, av.satin(), 0, bevel=0)
    wire(r, "Sockellicht", hex_pts(x, y, BASE + CORE_H + 0.015, CORE - 0.11, 0), 0.034, sv.glow(tint, 4.5 if fire else 2.6))
    # Die Maschine in mattem Gußstahl: blanker Stahl überstrahlt unter dem Softkasten.
    steel, cs.m_steel = cs.m_steel, av.m_iron
    av.MACHINES[kind](empty(r, (x, y, BASE + CORE_H), scale=0.84), 0, 0, 0, tint)
    cs.m_steel = steel
    cs.boxes(r, "Stecker", [(x, y + CORE + 0.12, BASE + 0.2, 0.7, 0.3, 0.32)], sv.m_brass())
    for t in (-0.14, 0.14):
        cs.boxes(r, "Ader", [(x + t, y + CORE + 0.55, BASE + 0.02, 0.07, 0.6, 0.03)], sv.glow(tint, 2.2 if count else 1.0))


def rim(r, x, y, tint, e=3.0):
    """Voll ausgebaut: EIN Lichtzug um alle Kacheln."""
    pts = []
    for side in (150, 210, 270, 330, 30):
        a = math.radians(side)
        cx, cy = x + (CORE + GAP + TILE) * math.cos(a), y + (CORE + GAP + TILE) * math.sin(a)
        for k in (-90, -30, 30, 90):
            b = math.radians(side + k)
            pts.append((cx + (TILE + 0.06) * OUTER * math.cos(b), cy + (TILE + 0.06) * OUTER * math.sin(b), BASE + 0.03))
    wire(r, "Vollsaum", pts, 0.035, sv.glow(tint, e))


def apparat(r, x, y, unit, count=None, fire=False):
    kind, _, tint, ups = unit
    ups = ups if count is None else ups[:count]
    core(r, x, y, kind, tint, len(ups), fire)
    for k, side in enumerate(SIDES):
        if k < len(ups):
            tile(r, x, y, side, ups[k][0], ups[k][1], tint, fire=fire)
        else:
            bay(r, x, y, side, tint)
    if len(ups) == 5:
        rim(r, x, y, tint, 5.0 if fire else 2.6)


def lid(r, x, y):
    """Vor dem Boss: sechs Dreiecks-Klappen schließen den Schacht bündig."""
    prism(r, "Deckel", x, y, BASE, 1.5, 0.1, av.m_iron(), 0)
    wire(r, "Deckelrand", hex_pts(x, y, BASE + 0.1, 1.5, 0), 0.04, cs.m_steel())
    for k in range(3):
        a = math.radians(60 * k)
        p = 1.45 * OUTER
        wire(r, "Fuge", [(x - p * math.cos(a), y - p * math.sin(a), BASE + 0.105), (x + p * math.cos(a), y + p * math.sin(a), BASE + 0.105)],
             0.02, sv.m_dark())
    prism(r, "Siegel", x, y, BASE + 0.1, 0.62, 0.08, sv.m_dark(), 0)
    wire(r, "Siegelrand", hex_pts(x, y, BASE + 0.18, 0.6, 0), 0.03, sv.m_brass())
    sv.text(r, "BOSS", sv.flat(BASE + 0.19), x, y, 0.46, sv.glow("#ff4d5e", 3.0))


def label(r, x, y, unit, n):
    top = sv.flat(BASE + 0.015)
    sv.text(r, unit[1], top, x, y + 0.3, 0.62, sv.glow(unit[2], 2.4))
    for k in range(5):
        prism(r, "Zaehler", x - 0.88 + k * 0.44, y - 0.5, BASE, 0.14, 0.03,
              sv.glow(unit[2], 2.6) if k < n else sv.glow(av.PALE, 0.15), 0, bevel=0)


def field(r):
    av.plate(r)
    for i, unit in enumerate(UNITS):
        side = -1 if i % 2 == 0 else 1
        x, y = side * 2.5, (1 - i) * 4.75 + 0.35
        apparat(r, x, y, unit)
        label(r, -side * 2.75, y - 0.3, unit, len(unit[3]))


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    cam, aim, scene = sv.setup()
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()

    def shot(name, fill, target, eye, lens, size):
        av.clear()
        r = cs.root("Apparate")
        fill(r)
        scene.render.resolution_x, scene.render.resolution_y = size
        sv.shoot(cam, aim, scene, target, eye, lens, os.path.join(out, name + ".png"))

    def whole(r):
        field(r)
        av.neighbours(r)

    shot("feld_spiel", whole, (0, 0.2, 0.5), (0, -13.0, 25.0), 38, (1500, 1000))
    shot("feld_nah", whole, (-0.4, 2.6, 0.9), (-5.0, -10.5, 12.5), 46, (1500, 1000))

    def stage(fill):
        def go(r):
            cs.boxes(r, "Feld", [(0, 0, BASE * 0.5, 14, 14, BASE)], av.led.mat("Matt", (0.010, 0.011, 0.016), 0.0, 1.0))
            fill(r)
        return go

    rad = UNITS[0]

    def docking(r):
        apparat(r, 0, 0, rad, 2)
        tile(r, 0, 0, SIDES[2], rad[3][2][0], rad[3][2][1], rad[2], 38.0, 0.12)

    views = [("zustand_1_deckel", lambda r: lid(r, 0, 0)), ("zustand_2_frisch", lambda r: apparat(r, 0, 0, rad, 0)),
             ("zustand_3_andocken", docking), ("zustand_4_voll", lambda r: apparat(r, 0, 0, rad, 5, True))]
    for name, fill in views:
        shot(name, stage(fill), (0, -0.3, 0.7), (-2.2, -7.6, 9.6), 50, (1000, 800))
    shot("kachel_nah", stage(lambda r: apparat(r, 0, 0, rad)), (-0.5, -1.4, 0.7), (-2.6, -6.2, 4.6), 60, (1200, 800))
    print("ok")
