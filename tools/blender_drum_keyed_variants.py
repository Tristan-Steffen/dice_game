"""Fumble: die SEITEN der Lack-Walze sagen wieder ihre SORTE (2026-12-04).
  d - GEKEYT: jede Mulde hat den Umriß ihres Datenträgers (Zahl gekappte Ecke, Material gefaste
      Kassetten-Ecken, Runen runde Stein-Ecken, Sonder ein Kontakt-Schlüssel an der Stirn), die
      Einlage in der Sortenfarbe, dazu auf jeder Seite eine Lichtkante (0,3, belegt hell)
  f - GEKEYT MIT CHARAKTER: wie d, dazu je Sorte eine leise Gravur im Muldengrund (Zahl ein
      Lochraster mit Spaltenziffern, Material zwei Spulenringe samt Bandweg, Runen ein Kranz aus
      Futhark-Zeichen, Sonder Leiterbahnen vom Kontakt-Schlüssel zu einem Chip-Umriß), ein
      gelasertes Sortenwort und eine Lichtkante mit eigenem Rhythmus je Sorte
  e - NUR LICHT: gleiche Mulden mit Roségold, aber jede Seite trägt ihre Lichtkante dauernd (0,5)
Leere Scheiben zeigen hier verschiedene Seiten oben, damit man die Sorten vergleicht.

Aufruf: blender -b -P tools/blender_drum_keyed_variants.py -- <ausgabe-ordner> [job,...]
Jobs: d_spiel, d_nah, d_seiten, e_spiel, e_nah, vergleich.
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_drum_variants as base

cs, dm, lv, led, ms = base.cs, base.dm, base.lv, base.led, base.ms
L, SIDE, SORTS = base.L, base.SIDE, base.SORTS
CHX, CHY = 2.59 - 0.14, 1.73 - 0.14
RING = 0.06
MODE = {"v": "d"}
SLOTS_SPIEL = [("karte", "zahl"), ("karte", "material"), ("leer", "rune"), ("leer", "sonder"),
               ("leer", "material"), ("zu", "zahl")]
# Die Seiten-Ansicht: jede Scheibe zeigt oben eine andere Sorte, leer.
SLOTS_SEITEN = [("leer", "zahl"), ("leer", "material"), ("leer", "rune"), ("leer", "sonder"),
                ("karte", "rune"), ("karte", "sonder")]


def arc(cx, cy, r, a0, a1, n=6):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n))
            for i in range(n + 1)]


def outline(sort, g=0.0):
    """Der Umriß der Mulde je Datenträger, um g gewachsen (x längs der Achse, y quer)."""
    hx, hy = CHX + g, CHY + g
    if sort == "zahl":
        c = 0.5
        return [(-hx + c, hy), (hx, hy), (hx, -hy), (-hx, -hy), (-hx, hy - c)]
    if sort == "material":
        c = 0.32
        return [(-hx + c, hy), (hx - c, hy), (hx, hy - c), (hx, -hy + c), (hx - c, -hy),
                (-hx + c, -hy), (-hx, -hy + c), (-hx, hy - c)]
    if sort == "rune":
        r = 0.55
        pts = arc(hx - r, hy - r, r, 0, math.pi / 2) + arc(-hx + r, hy - r, r, math.pi / 2, math.pi)
        pts += arc(-hx + r, -hy + r, r, math.pi, 1.5 * math.pi) + arc(hx - r, -hy + r, r, 1.5 * math.pi, 2 * math.pi)
        return pts
    # Sonder: eckig, an der rechten Stirn der Kontakt-Schlüssel (Zunge mit Kerbe).
    t, k = 0.1, 0.5 + g
    return [(-hx, hy), (hx, hy), (hx, 0.9 + g), (hx + t, 0.9 + g), (hx + t, 0.18 - g), (hx, 0.18 - g),
            (hx, -0.18 + g), (hx + t, -0.18 + g), (hx + t, -0.9 - g), (hx, -0.9 - g), (hx, -hy), (-hx, -hy)]


def ngon(parent, name, pts, z, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x, y, z) for x, y in pts], [], [list(range(len(pts)))])
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    o.parent = parent
    return o


def strip(f, key, e):
    h = SIDE * 0.5
    cs.boxes(f, "Lichtkante", [(0, h - 0.1, h + 0.012, L - 0.76, 0.07, 0.012)], dm.glow(key, e))


def inlay_metal(sort):
    """Die Einlage als getöntes Metall in der Sortenfarbe."""
    r, g, b = dm.col(sort)
    return led.mat("Einlage_" + sort, (0.25 + r * 0.6, 0.25 + g * 0.6, 0.25 + b * 0.6), 1.0, 0.25,
                   0.35)


def m_etch(sort, e=0.35):
    return dm.glow(sort, e)


WORDS = {"zahl": "ZAHL", "material": "MATERIAL", "rune": "RUNEN", "sonder": "SONDER"}


def detail(f, sort, h):
    """Die Gravur im Muldengrund: leise, in der Sortenfarbe."""
    z = h + 0.012
    mat = m_etch(sort)
    if sort == "zahl":
        dots = []
        for c in range(14):
            for r in range(5):
                if (c * 7 + r * 3) % 5 in (0, 2):
                    dots.append((-1.95 + c * 0.3, -0.7 + r * 0.3, z, 0.07, 0.11, 0.004))
        cs.boxes(f, "Lochraster", dots, mat)
        for c in range(0, 14, 2):
            cs.text(f, "%d" % (c // 2), -1.95 + c * 0.3, -1.1, z, 0.16, m_etch(sort, 0.22))
        cs.boxes(f, "Eckmarke", [(-CHX + 0.62, CHY - 0.2, z, 0.3, 0.05, 0.004)], m_etch(sort, 0.8))
    elif sort == "material":
        for s_, x in (("L", -1.35), ("R", 1.35)):
            dm.annulus(f, "Spule" + s_, x, 0.05, z, 0.62, 0.66, mat)
            dm.annulus(f, "Nabe" + s_, x, 0.05, z, 0.2, 0.25, mat)
            cs.boxes(f, "Zaehne" + s_, [(x + 0.2 * math.cos(a), 0.05 + 0.2 * math.sin(a), z, 0.06, 0.06, 0.004)
                                       for a in [k * math.tau / 6 for k in range(6)]], mat)
        cs.boxes(f, "Bandweg", [(0, -0.62, z, 2.7, 0.04, 0.004), (-1.35, -0.6, z, 0.04, 0.05, 0.004)], mat)
        cs.boxes(f, "Schrauben", [(sx * (CHX - 0.35), sy * (CHY - 0.32), z, 0.1, 0.1, 0.004)
                                  for sx in (-1, 1) for sy in (-1, 1)], base.m_rose())
    elif sort == "rune":
        n = 12
        for i in range(n):
            a = i * math.tau / n
            dm.rune_glyph(f, "Rune%d" % i, dm.top(z), 1.05 * math.cos(a) * 1.5, 0.05 + 1.05 * math.sin(a) * 0.95,
                          0.17, i, 0.035, mat, a - math.pi / 2)
        dm.annulus(f, "Kreis", 0, 0.05, z, 0.42, 0.45, mat)
        dm.rune_glyph(f, "Mitte", dm.top(z), 0, 0.05, 0.3, 3, 0.05, m_etch(sort, 0.6))
    else:
        cs.boxes(f, "Chip", cs.ring_items(-0.9, 0.05, 1.3, 1.3, 1.18, 1.18, z, 0.004), mat)
        cs.boxes(f, "ChipBeine", [(-0.9 + (k - 3) * 0.17, 0.05 + s * 0.75, z, 0.06, 0.16, 0.004)
                                  for k in range(7) for s in (-1, 1)], mat)
        lines = []
        for k, y in enumerate((-0.7, -0.35, 0.45, 0.8)):
            lines.append([(-0.25, 0.05 + (k - 1.5) * 0.3), (0.6, 0.05 + (k - 1.5) * 0.3), (1.2, y), (CHX - 0.1, y)])
        cs.strips(f, "Bahnen", lines, 0.04, z, mat)
        cs.boxes(f, "Pads", [(CHX - 0.12, y, z + 0.001, 0.14, 0.14, 0.004) for y in (-0.7, -0.35, 0.45, 0.8)],
                 cs.m_gold())
    cs.text(f, WORDS[sort], CHX - 0.75, CHY - 0.28, z, 0.2, m_etch(sort, 0.5))


def strip_rhythm(f, sort, key, e):
    """Die Lichtkante je Sorte in eigenem Takt."""
    h = SIDE * 0.5
    y, z, w = -(h - 0.1), h + 0.012, L - 0.76
    mat = dm.glow(key, e)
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


def dress_keyed(sp, top_sort, state, _inlay):
    h = SIDE * 0.5
    for k in range(4):
        sort = SORTS[(SORTS.index(top_sort) + k) % 4]
        f = base.pivot(sp, "Seite%d" % k, (0, 0, 0), (k * math.pi * 0.5, 0, 0))
        if MODE["v"] in ("d", "f"):
            ngon(f, "Einlage", outline(sort, RING), h + 0.006, inlay_metal(sort))
            ngon(f, "Mulde", outline(sort), h + 0.009, base.m_pocket())
            if MODE["v"] == "f":
                detail(f, sort, h)
        else:
            pocket, ring, _ = base.face_items(sort, k == 0, None)
            cs.boxes(f, "Mulde", pocket, base.m_pocket())
            cs.boxes(f, "Einlage", ring, base.m_rose())
        edge_sort = SORTS[(SORTS.index(top_sort) + k - 1) % 4]
        above = k == 1
        if state == "zu":
            strip(f, "amber", 0.5 if above else 0.06)
            continue
        rest = 0.5 if MODE["v"] == "e" else 0.3
        e = 2.2 if (above and state == "karte") else (1.2 if above else rest)
        if MODE["v"] == "f":
            up = k == 0
            e = 2.2 if (up and state == "karte") else (1.2 if up else rest)
            strip_rhythm(f, sort, sort, e)
        else:
            strip(f, edge_sort, e)


base.dress_faces = dress_keyed


def unit(key, slots, y=0.0):
    MODE["v"] = key
    base.SLOTS[:] = slots
    r = cs.root("Walze_" + key)
    base.trench(r, "a")
    base.drum(r, "a")
    r.location = (0, y, 0.001)
    r.scale = (base.S, base.S, base.S)
    return r


NAMES = {"f": "F · GEKEYT MIT CHARAKTER", "d": "D · GEKEYT + SORTEN-EINLAGE + LICHTKANTE", "e": "E · NUR LICHTKANTE"}


def run(job, out):
    cam, aim = base.clean_stage()
    path = os.path.join(out, job + ".png")
    if job == "vergleich_df":
        unit("d", SLOTS_SEITEN, 0.55)
        ms.label(NAMES["d"], -0.1, 0.55 - 0.45, 0.07)
        unit("f", SLOTS_SEITEN, -0.55)
        ms.label(NAMES["f"], -0.1, -0.55 - 0.45, 0.07)
        lv.shoot(cam, aim, path, (0, -0.05, -0.1), (0, -3.9, 4.2), 40)
        return
    if job == "vergleich":
        unit("d", SLOTS_SPIEL, 0.55)
        ms.label(NAMES["d"], -0.1, 0.55 - 0.45, 0.07)
        unit("e", SLOTS_SPIEL, -0.55)
        ms.label(NAMES["e"], -0.1, -0.55 - 0.45, 0.07)
        lv.shoot(cam, aim, path, (0, -0.05, -0.1), (0, -3.9, 4.2), 40)
        return
    key, kind = job.split("_")
    unit(key, SLOTS_SEITEN if kind == "seiten" else SLOTS_SPIEL)
    ms.label(NAMES[key], 0, -0.62, 0.08)
    if kind == "nah":
        lv.shoot(cam, aim, path, (-0.35, 0.0, -0.12), (0.1, -2.0, 0.95), 45)
    elif kind == "oben":
        lv.shoot(cam, aim, path, (-0.9, -0.0, -0.1), (-0.9, -0.35, 2.0), 40)
    elif kind == "seiten":
        lv.shoot(cam, aim, path, (0, -0.02, -0.12), (0, -3.3, 2.5), 40)
    else:
        lv.shoot(cam, aim, path, (0, -0.02, -0.12), (0, -3.3, 2.5), 40)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    jobs = ["f_seiten", "f_nah", "f_spiel", "f_oben", "vergleich_df"]
    if len(argv) > 1:
        jobs = argv[1].split(",")
    for job in jobs:
        run(job, out)
    print("ok")
