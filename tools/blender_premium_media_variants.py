"""Fumble: EDLE Fassungen für Lochkarte und Kassette, im Geist des Runensteins (2026-12-04).
Umriß, Netz-Feld und Dicken wie im Spiel (tools/blender_data_media_export.py); hell ist allein
das Netz, alles andere lebt von Glanz, scharfen Kanten und feinen Metall-Einlagen.
  lochkarte: JETZT | A · TITAN | B · ONYX | C · GERAHMT
  kassette:  JETZT | A · METALLRAHMEN | B · KLAVIERLACK | C · RAUCHGLAS

Aufruf (kopflos):
  blender -b -P tools/blender_premium_media_variants.py -- <ausgabe-ordner> [lochkarte|kassette]
"""
import bpy, math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media_export as em

led, dm = em.led, em.dm
L, W, C, P, ARM, CELLS = em.L, em.W, em.C, em.P, em.ARM, em.CELLS
GREEN = dm.col("zahl")
PINK = dm.col("material")
LEG = em.CORNER_CUT / math.sqrt(2.0)
GOLD = (1.0, 0.71, 0.33)
ROSE = (0.93, 0.6, 0.5)
CHAMPAGNE = (0.86, 0.74, 0.54)


def mat(name, color, rough=0.5, glow=0.0, metal=0.0, coat=0.0, alpha=1.0):
    return led.mat("Edel_" + name, color, metal, rough, glow, alpha, clearcoat=coat)


def brushed(name, color, rough=0.3, metal=0.55, coat=0.0):
    """Gebürstet: feine Riefen längs X in Rauheit und Ton."""
    key = "Edel_" + name
    if key in led._mats:
        return led._mats[key]
    m = led.mat(key, color, metal, rough, clearcoat=coat)
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (3.0, 420.0, 3.0)
    nt.links.new(tc.outputs["Object"], mp.inputs[0])
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 1.0
    noise.inputs["Detail"].default_value = 6.0
    nt.links.new(mp.outputs[0], noise.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeMapRange")
    ramp.inputs["To Min"].default_value = max(0.02, rough - 0.1)
    ramp.inputs["To Max"].default_value = rough + 0.1
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Value"])
    nt.links.new(ramp.outputs["Result"], p.inputs["Roughness"])
    tint = nt.nodes.new("ShaderNodeMixRGB")
    tint.inputs["Color1"].default_value = (*[v * 0.82 for v in color], 1)
    tint.inputs["Color2"].default_value = (*color, 1)
    nt.links.new(noise.outputs["Fac"], tint.inputs["Fac"])
    nt.links.new(tint.outputs[0], p.inputs["Base Color"])
    return m


def fibre(name, color, rough=0.75):
    """Schweres Baumwoll-Papier: Wolken und Fasern, kaum Glanz."""
    key = "Edel_" + name
    if key in led._mats:
        return led._mats[key]
    m = led.mat(key, color, 0.0, rough)
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 60.0
    noise.inputs["Detail"].default_value = 8.0
    nt.links.new(tc.outputs["Object"], noise.inputs["Vector"])
    tint = nt.nodes.new("ShaderNodeMixRGB")
    tint.inputs["Color1"].default_value = (*[v * 0.92 for v in color], 1)
    tint.inputs["Color2"].default_value = (*color, 1)
    nt.links.new(noise.outputs["Fac"], tint.inputs["Fac"])
    nt.links.new(tint.outputs[0], p.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.05
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


def bevel(o, width=0.004, segs=3):
    mod = o.modifiers.new("Fase", "BEVEL")
    mod.width = width
    mod.segments = segs
    mod.limit_method = "ANGLE"
    return o


def outline(d=0.0, r=0.03, leg=LEG, chamfer=True, segs=5):
    """Umriß der Karte, um d eingerückt: runde Ecken, oben am Kopf die gekappte Ecke."""
    hx, hy = L * 0.5 - d, W * 0.5 - d
    r = max(r - d * 0.5, 0.004)

    def arc(cx, cy, a0):
        return [(cx + math.cos(a0 + k * math.pi * 0.5 / segs) * r,
                 cy + math.sin(a0 + k * math.pi * 0.5 / segs) * r) for k in range(segs + 1)]

    pts = arc(hx - r, -hy + r, -math.pi * 0.5) + arc(hx - r, hy - r, 0.0)
    if chamfer:
        e = d * (math.sqrt(2.0) - 1.0)
        pts += [(-L * 0.5 + leg + e, hy), (-hx, W * 0.5 - leg - e)]
    else:
        pts += arc(-hx + r, hy - r, math.pi * 0.5)
    pts += arc(-hx + r, -hy + r, math.pi)
    return pts


def slab(name, d, z0, z1, material, chamfer=True, r=0.03):
    return em.quad_prism(name, outline(d, r, chamfer=chamfer), z0, z1, material)


def ring(name, d_out, d_in, z0, z1, material, chamfer=True, r=0.03):
    o = slab(name, d_out, z0, z1, material, chamfer, r)
    hole = slab("Schnitt" + name, d_in, z0 - 0.05, z1 + 0.05, material, chamfer, r)
    led.cut(o, hole)
    return o


def punch_grid(skip=0.03):
    """Lochpositionen wie im Spiel: 14 Spalten, Ziffern 0-9, Netz und Ecke frei."""
    for i in range(14):
        x = -0.72 + i * 1.46 / 13
        for dgt in range(10):
            y = 0.42 - dgt * 0.86 / 9
            if em.in_net(x, y, skip) or (x + L * 0.5) + (W * 0.5 - y) < LEG + 0.07:
                continue
            yield i, dgt, x, y


def punch_net(z, glow_gain=1.0):
    """Das Netz der Lochkarte wie im Spiel: helle Kästen in Grün, dunkle große Werte."""
    lit = mat("Netz_gruen", GREEN, 0.4, 1.1 * glow_gain)
    ink = mat("Netz_tinte", (0.01, 0.02, 0.012), 0.6)
    bare = mat("Netz_leer", (0.01, 0.014, 0.011), 0.5, coat=0.4)
    rim = mat("Netz_saum", GREEN, 0.4, 0.5)
    vals = ["+3", "+1", "+5", "+2", "", "+4"]
    for k, (x, y) in enumerate(CELLS):
        if vals[k]:
            em.box("NetzZelle%d" % k, (C * 0.9, C * 0.9, 0.003), (x, y, z + 0.0015), lit, C * 0.06)
            em.glyph("NetzWert%d" % k, vals[k], x, y, z + 0.0031, C * 0.5, ink)
        else:
            em.box("NetzSaum%d" % k, (C * 0.9, C * 0.9, 0.002), (x, y, z + 0.001), rim, C * 0.06)
            em.box("NetzLeer%d" % k, (C * 0.82, C * 0.82, 0.002), (x, y, z + 0.0016), bare,
                   C * 0.05)


def tape_net(z):
    """Das Netz der Kassette: Platte in Kreuzform, dunkle Zellen mit Saum, eine trägt Gold."""
    rim = mat("Zellsaum", PINK, 0.3, 1.5)
    ground = mat("Zelle", (0.02, 0.016, 0.05), 0.45, coat=0.5)
    gold = mat("ZelleGold", (1.0, 0.72, 0.1), 0.3, 2.2)
    em.net_cross("Plattensaum", z, 0.034, mat("Plattensaum", PINK, 0.3, 0.45), 0.05)
    em.net_cross("Platte", z + 0.0006, 0.024, mat("Platte", (0.006, 0.005, 0.009), 0.5), 0.042)
    z += 0.0014
    for k, (x, y) in enumerate(CELLS):
        em.box("Zellsaum%d" % k, (C, C, 0.001), (x, y, z), rim, C * 0.1)
        em.box("Zelle%d" % k, (C * 0.84, C * 0.84, 0.001), (x, y, z + 0.0008),
               gold if k == 1 else ground, C * 0.08)


# --- LOCHKARTE ------------------------------------------------------------------------------

def punch_now():
    em.punch_card()
    punch_net(em.PT + 0.002)


def punch_titan():
    """A · TITAN: eine Metallkarte. Gebürstetes dunkles Titan mit polierter Fase, die Ziffern
    gelasert, die Stanzungen rund ausgeschliffen; eine grüne Haarfuge folgt dem Umriß."""
    t = 0.05
    body = bevel(slab("Koerper", 0.0, 0.0, t, brushed("Titan", (0.4, 0.41, 0.43), 0.3)),
                 0.006)
    etch = mat("Gelasert", (0.03, 0.032, 0.036), 0.8, metal=0.3)
    shapes = []
    rnd = random.Random(5)
    for i, dgt, x, y in punch_grid():
        if rnd.random() < 0.3:
            shapes.append(("rect", x - 0.019, y - 0.031, x + 0.019, y + 0.031))
        else:
            em.glyph("Ziffer%d_%d" % (i, dgt), str(dgt), x, y, t + 0.0004, 0.038, etch)
    led.cut(body, dm.hole_cutter(None, "SchnittStanzung", shapes, -0.1, 0.2))
    fuge = mat("Fuge", GREEN, 0.4, 0.35)
    ring("Haarfuge", 0.034, 0.038, t - 0.0006, t + 0.0006, fuge)
    em.line("Kopfzeile", t, -0.64, 0.5, 0.72, 0.5, 0.004, etch)
    em.glyph("Marke", "FUMBLE  ·  TI-80", 0.46, 0.5, t + 0.0004, 0.026,
             mat("Marke", (0.5, 0.52, 0.55), 0.3, metal=0.6))
    punch_net(t + 0.0008)


def punch_onyx():
    """B · ONYX: schwarze Lackkarte im Sandwich. Ein grüner Kern liegt zwischen zwei schwarzen
    Lagen, leuchtet an der Kante und im Grund jeder Stanzung; die Ziffern in Goldfolie."""
    t = 0.05
    black = mat("Onyx", (0.012, 0.012, 0.014), 0.12, coat=1.0)
    lower = bevel(slab("Unterlage", 0.0, 0.0, t * 0.42, black), 0.003)
    core = slab("Kern", 0.003, t * 0.42, t * 0.5, mat("Kernlage", GREEN, 0.4, 1.4))
    top = bevel(slab("Koerper", 0.0, t * 0.5, t, black), 0.004)
    foil = mat("Goldfolie", GOLD, 0.24, metal=0.6)
    shapes = []
    rnd = random.Random(5)
    for i, dgt, x, y in punch_grid():
        if rnd.random() < 0.3:
            shapes.append(("rect", x - 0.019, y - 0.031, x + 0.019, y + 0.031))
        else:
            em.glyph("Ziffer%d_%d" % (i, dgt), str(dgt), x, y, t + 0.0004, 0.038, foil)
    led.cut(top, dm.hole_cutter(None, "SchnittStanzung", shapes, t * 0.5 - 0.002, 0.2))
    ring("Goldsaum", 0.03, 0.036, t - 0.0004, t + 0.0005, foil)
    em.line("Kopfzeile", t, -0.64, 0.5, 0.72, 0.5, 0.004, foil)
    punch_net(t + 0.0008)


def punch_framed():
    """C · GERAHMT: die klassische Karte aus schwerem Baumwoll-Karton, gefaßt in einen
    schmalen Champagner-Rahmen; Ziffern in tiefem Grün-Schwarz, vier Nieten am Rahmen."""
    t = 0.05
    frame = bevel(ring("Rahmen", 0.0, 0.055, 0.0, t, brushed("Champagner", CHAMPAGNE, 0.2)),
                  0.004)
    card = slab("Koerper", 0.055, 0.0, t - 0.008, fibre("Karton", (0.92, 0.86, 0.74)))
    ink = mat("Tinte", (0.02, 0.05, 0.035), 0.7)
    shapes = []
    rnd = random.Random(5)
    for i, dgt, x, y in punch_grid():
        if abs(x) > L * 0.5 - 0.085 or abs(y) > W * 0.5 - 0.085:
            continue
        if rnd.random() < 0.3:
            shapes.append(("rect", x - 0.019, y - 0.031, x + 0.019, y + 0.031))
        else:
            em.glyph("Ziffer%d_%d" % (i, dgt), str(dgt), x, y, t - 0.0076, 0.038, ink)
    led.cut(card, dm.hole_cutter(None, "SchnittStanzung", shapes, -0.1, 0.2))
    em.box("Unterlage", (L - 0.06, W - 0.06, 0.004), (0, 0, 0.002),
           mat("Unterlage", (0.008, 0.03, 0.015), 0.3, 0.25), 0.02)
    rivet = mat("Niete", CHAMPAGNE, 0.18, metal=0.6)
    for k, (x, y) in enumerate(((0.785, 0.515), (0.785, -0.515), (-0.785, -0.515))):
        dm.cyl(None, "Niete%d" % k, 0.012, 0.004, (x, y, t + 0.002), rivet, 20)
    em.line("Kopfzeile", t - 0.008, -0.6, 0.47, 0.72, 0.47, 0.005, ink)
    punch_net(t - 0.006)


# --- KASSETTE -------------------------------------------------------------------------------

CT = em.CT
RX, RR = em.RX, em.RR
TRAP = [(-0.66, -0.536), (0.66, -0.536), (0.56, -0.2), (-0.56, -0.2)]
SCREWS = ((0.76, 0.49), (0.76, -0.49), (-0.76, 0.49), (-0.76, -0.49))


def cassette_now():
    em.cassette()
    tape_net(CT + 0.004)


def reels(z, hub_mat, tape_mat, gap=0.0, teeth=6):
    for s, fill in ((-1, 0.75), (1, 0.3)):
        x = s * RX
        dm.cyl(None, "Wickel%d" % (s + 1), RR * (0.72 + 0.34 * fill), 0.002, (x, P, z + 0.001),
               tape_mat, 48)
        dm.annulus(None, "Nabe%d" % (s + 1), x, P, z + 0.0035, RR * 0.38, RR * 0.62, hub_mat, 48)
        for k in range(teeth):
            a = k * math.tau / teeth
            em.line("Zahn%d_%d" % (s + 1, k), z + 0.0035, x + math.cos(a) * RR * 0.18,
                    P + math.sin(a) * RR * 0.18, x + math.cos(a) * RR * 0.4,
                    P + math.sin(a) * RR * 0.4, RR * 0.12, hub_mat, 0.0)


def capstans(z, rim_mat, hole_mat):
    for k, x in enumerate((-0.47, 0.47)):
        dm.annulus(None, "Capstanring%d" % k, x, -0.4, z + 0.0006, 0.04, 0.052, rim_mat, 32)
        dm.cyl(None, "Capstan%d" % k, 0.04, 0.001, (x, -0.4, z + 0.0004), hole_mat, 32)


def cassette_metal():
    """A · METALLRAHMEN: das Gehäuse ist ein gefrästes Aluminium-Chassis, oben ein großes
    Rauchglas über Chrom-Naben, das Etikett eine schwarz eloxierte Platte mit Haarlinie."""
    alu = brushed("Alu", (0.58, 0.59, 0.61), 0.28)
    body = bevel(em.box("Koerper", (L - 0.008, W - 0.008, CT), (0, 0, CT * 0.5), alu, 0.05,
                        0.0, 3), 0.008)
    z = CT
    pocket = em.box("SchnittFenster", (1.44, 0.4, 0.06), (0, P, z), alu, 0.07)
    led.cut(body, pocket)
    em.box("Schacht", (1.44, 0.4, 0.004), (0, P, z - 0.028), mat("Schacht", (0.01, 0.01, 0.012),
                                                                   0.5), 0.07)
    reels(z - 0.026, mat("Chrom", (0.9, 0.9, 0.92), 0.06, metal=0.6),
          mat("Band", (0.05, 0.035, 0.03), 0.3, coat=0.3))
    em.box("Rauchglas", (1.42, 0.38, 0.004), (0, P, z - 0.004),
           mat("Rauch", (0.03, 0.03, 0.035), 0.03, alpha=0.45, coat=1.0), 0.065)
    anod = brushed("Eloxal", (0.025, 0.025, 0.03), 0.32, metal=0.6)
    em.box("Etikett", (1.5, 0.34, 0.003), (0, -0.04, z + 0.0015), anod, 0.03)
    em.line("Haarlinie", z + 0.003, -0.72, 0.1, 0.72, 0.1, 0.006, mat("Linie", PINK, 0.3, 0.9),
            0.0004)
    em.quad_prism("Kopfpartie", TRAP, z - 0.001, z + 0.004, anod)
    capstans(z + 0.004, mat("ChromRing", (0.9, 0.9, 0.92), 0.08, metal=0.6),
             mat("Loch", (0.0, 0.0, 0.0), 0.8))
    hexs = mat("Inbus", (0.02, 0.02, 0.022), 0.3, metal=0.8)
    for k, (x, y) in enumerate(SCREWS):
        dm.cyl(None, "Schraube%d" % k, 0.026, 0.006, (x, y, z + 0.003), hexs, 6)
    em.glyph("Marke", "METAL  ·  TYPE IV", 0.42, -0.165, z + 0.0034, 0.03,
             mat("Gravur", (0.6, 0.6, 0.62), 0.3, metal=0.6))
    tape_net(z + 0.0045)


def cassette_lacquer():
    """B · KLAVIERLACK: tiefschwarzer Hochglanz mit scharfer Fase, eine Roségold-Einlage rings
    um den Rand, versenktes Sichtfenster mit polierten Naben, goldene Schrauben."""
    lack = mat("Lack", (0.01, 0.01, 0.012), 0.07, coat=1.0)
    body = bevel(em.box("Koerper", (L - 0.008, W - 0.008, CT), (0, 0, CT * 0.5), lack, 0.05,
                        0.0, 3), 0.01)
    z = CT
    rose = mat("Rosegold", ROSE, 0.25, 0.15, metal=0.6)
    inlay = em.box("Einlage", (L - 0.07, W - 0.07, 0.002), (0, 0, z + 0.001), rose, 0.03)
    led.cut(inlay, em.box("SchnittEinlage", (L - 0.082, W - 0.082, 0.05), (0, 0, z), rose, 0.025))
    pocket = em.box("SchnittFenster", (1.36, 0.3, 0.05), (0, P, z), lack, 0.12)
    led.cut(body, pocket)
    em.box("Schacht", (1.36, 0.3, 0.004), (0, P, z - 0.022), mat("Velours", (0.012, 0.004,
                                                                             0.01), 0.9), 0.12)
    reels(z - 0.02, mat("Poliert", (0.95, 0.93, 0.9), 0.05, metal=0.6),
          mat("BandLack", (0.03, 0.02, 0.02), 0.25, coat=0.5))
    em.box("Glas", (1.34, 0.28, 0.003), (0, P, z - 0.003),
           mat("KlarGlas", (0.06, 0.06, 0.07), 0.02, alpha=0.25, coat=1.0), 0.11)
    em.box("Etikett", (1.42, 0.3, 0.002), (0, -0.045, z + 0.001),
           mat("Lederplatte", (0.02, 0.018, 0.02), 0.55), 0.03)
    for k, y in enumerate((0.095, -0.185)):
        em.line("Goldlinie%d" % k, z + 0.002, -0.68, y, 0.68, y, 0.004, rose, 0.0004)
    em.quad_prism("Kopfpartie", TRAP, z - 0.001, z + 0.003, lack)
    capstans(z + 0.003, rose, mat("LochLack", (0.0, 0.0, 0.0), 0.8))
    for k, (x, y) in enumerate(SCREWS):
        dm.cyl(None, "Schraube%d" % k, 0.022, 0.005, (x, y, z + 0.0025), rose, 24)
    tape_net(z + 0.0045)


def cassette_smoke():
    """C · RAUCHGLAS: ein massiver Block aus getöntem Acryl, die Mechanik sichtbar im Inneren,
    die Kante leuchtet schwach rosa (kantenbeleuchtet), das Etikett mattiert."""
    smoke = mat("Acryl", (0.03, 0.025, 0.035), 0.04, alpha=0.45, coat=1.0)
    em.box("Koerper", (L - 0.008, W - 0.008, CT), (0, 0, CT * 0.5), smoke, 0.05, 0.012, 4)
    em.box("Boden", (L - 0.03, W - 0.03, 0.004), (0, 0, 0.002), mat("Bodenplatte",
                                                                     (0.008, 0.008, 0.01), 0.4),
           0.04)
    edge = em.box("Kantenlicht", (L - 0.004, W - 0.004, 0.006), (0, 0, CT * 0.5),
                  mat("Kante", PINK, 0.3, 0.8), 0.052)
    led.cut(edge, em.box("SchnittKante", (L - 0.03, W - 0.03, 0.05), (0, 0, CT * 0.5), smoke,
                         0.04))
    reels(CT * 0.45, mat("ChromInnen", (0.9, 0.9, 0.92), 0.06, metal=0.6),
          mat("BandInnen", (0.09, 0.05, 0.035), 0.35))
    for k, (x0, x1) in enumerate(((-RX, -0.08), (0.08, RX))):
        em.line("Bandweg%d" % k, CT * 0.45, x0, P - 0.14, x1, P - 0.14, 0.01,
                mat("BandInnen", (0.09, 0.05, 0.035), 0.35), 0.0)
    z = CT
    em.box("Etikett", (1.46, 0.3, 0.002), (0, -0.045, z + 0.001),
           mat("Mattglas", (0.75, 0.74, 0.76), 0.6, alpha=0.55), 0.03)
    em.line("Etikettlinie", z + 0.002, -0.68, 0.08, 0.68, 0.08, 0.005,
            mat("LinieRosa", PINK, 0.3, 0.6), 0.0004)
    chrome = mat("ChromAussen", (0.9, 0.9, 0.92), 0.06, metal=0.6)
    capstans(z, chrome, mat("LochGlas", (0.0, 0.0, 0.0), 0.8))
    for k, (x, y) in enumerate(SCREWS):
        dm.cyl(None, "Schraube%d" % k, 0.022, 0.005, (x, y, z + 0.0025), chrome, 24)
    tape_net(z + 0.0035)


ROUNDS = {
    "lochkarte": [("JETZT", punch_now), ("A · TITAN", punch_titan), ("B · ONYX", punch_onyx),
                  ("C · GERAHMT", punch_framed)],
    "kassette": [("JETZT", cassette_now), ("A · METALLRAHMEN", cassette_metal),
                 ("B · KLAVIERLACK", cassette_lacquer), ("C · RAUCHGLAS", cassette_smoke)],
}
VARIANTS = ROUNDS["lochkarte"]
SPOTS = [(-0.98, 0.7), (0.98, 0.7), (-0.98, -0.7), (0.98, -0.7)]


def build_all():
    ink = mat("Titel", (0.8, 0.8, 0.8), 0.6, 0.6)
    for k, ((title, fn), (x, y)) in enumerate(zip(VARIANTS, SPOTS)):
        before = set(bpy.data.objects)
        fn()
        for o in set(bpy.data.objects) - before:
            if o.name.startswith("Schnitt"):
                o.hide_render = True
            if o.parent is None:
                o.location.x += x
                o.location.y += y
        em.glyph("Titel%d" % k, title, x, y - 0.64, 0.002, 0.075, ink)


def render(out, name, flat, width, height):
    cam, aim = dm.empty_stage()
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = width, height
    build_all()
    if flat:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = 4.1
        aim.location = (0, -0.04, 0)
        cam.location = (0, -0.04, 12)
    else:
        aim.location = (0, -0.2, 0.0)
        cam.location = (0.3, -5.0, 4.2)
        cam.data.lens = 50
    scene.eevee.taa_render_samples = 64
    scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("gerendert", name)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    out = argv[0]
    which = argv[1] if len(argv) > 1 else "lochkarte"
    VARIANTS = ROUNDS[which]
    os.makedirs(out, exist_ok=True)
    render(out, "%s_schraeg" % which, False, 1800, 1100)
    render(out, "%s_draufsicht" % which, True, 1800, 1260)
    print("ok")
