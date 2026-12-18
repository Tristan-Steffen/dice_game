"""Fumble: ENTWURF - die APPARATE mit fünf Steckplätzen (2026-12-16, docs/plan_apparate_und_topf.md).
Feld rechts neben der Grube, 10,35 x 15,2 Welt (heute die Nebenwetten). Drei Grundformen, in jeder
dieselben drei Maschinen (Schwungrad, Tresor, Presse) mit 5, 3 und 1 Umbau:
  a_ring      fünf Fassungen im Kreis um die Maschine
  b_konsole   fünf Fassungen in einer Reihe neben der Maschine
  c_turm      fünf gestapelte Scheiben, die Maschine obenauf
Runde 2:
  d_faecher   fünf Fassungen auf Stufen im Halbkreis hinter der Maschine
  e_bluete    fünf Blätter falten sich um die Maschine auf, je Umbau eines
  f_wabe      sechseckige Kacheln docken an die Maschine an
Aufruf: blender -b -P tools/blender_apparat_variants.py -- <ausgabe-ordner> [a,b,c,d,e,f]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_place_variants as sv
import blender_chip_screens as cs

dm, led = sv.dm, sv.led

CYAN, GOLD, GREEN, VIOLET, PALE = "#4fd8e8", "#ffd319", "#5dff9a", "#a66bff", "#c9d2ec"
COMMON, RARE, LEGEND = "#aab4cc", "#2f62ff", "#ff9416"
PLATE = (10.35, 15.2)
BASE = 0.35
# (Maschine, Name, Farbe, Umbauten als (Zeichen, Seltenheit))
UNITS = [
    ("rad", "SCHWUNGRAD", GOLD, [("×2", RARE), ("+1", COMMON), ("$", COMMON), ("½", LEGEND), ("×4", RARE)]),
    ("tresor", "TRESOR", GREEN, [("$", COMMON), ("+1", RARE), ("½", COMMON), None, None]),
    ("presse", "PRESSE", CYAN, [("+3", RARE), None, None, None, None]),
]


def satin():
    """Seidenmatter Lack: spiegelt Lichter weich statt den Softkasten als Fleck."""
    return led.mat("Satin", (0.011, 0.012, 0.018), 0.0, 0.42, clearcoat=0.25)


def m_iron():
    return led.mat("Gussstahl", (0.2, 0.22, 0.27), 0.9, 0.42)


def b(r, name, x, y, z0, w, d, h, m):
    return cs.boxes(r, name, [(x, y, z0 + h * 0.5, w, d, h)], m)


def cyl(r, name, x, y, z0, rad, h, m, verts=64):
    return dm.cyl(r, name, rad, h, (x, y, z0 + h * 0.5), m, verts)


def torus(r, name, loc, major, minor, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=80,
                                     minor_segments=14, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    o.parent = r
    return o


def tube(r, name, p0, p1, rad, m):
    return dm.beam(r, name, p0, p1, rad, m)


def sign(r, body, x, y, z, size, m, lean=0.0):
    """Zeichen, um lean Grad zum Betrachter aufgerichtet."""
    a = math.radians(lean)
    fr = sv.box.frame((x, y, z), (1, 0, 0), (0, math.cos(a), math.sin(a)))
    return sv.text(r, body, fr, 0, 0, size, m)


# --- Der UMBAU: überall dieselbe Kapsel ---------------------------------------------------------

def fitting(r, x, y, z, lit):
    """Runde Fassung: Stahlkragen, dunkles Bett, Kontaktkranz."""
    cyl(r, "Kragen", x, y, z, 0.62, 0.1, cs.m_steel())
    cyl(r, "Bett", x, y, z + 0.1, 0.5, 0.012, sv.m_dark())
    if not lit:
        for k in range(5):
            a = math.tau * k / 5 + 0.3
            cyl(r, "Kontakt", x + 0.3 * math.cos(a), y + 0.3 * math.sin(a), z + 0.11, 0.065, 0.02, cs.m_gold(), 16)


def capsule(r, x, y, z, mark, rarity, tint):
    z += 0.1
    cyl(r, "Fuss", x, y, z, 0.47, 0.2, cs.m_steel())
    torus(r, "Seltenheit", (x, y, z + 0.22), 0.43, 0.045, sv.glow(rarity, 1.7))
    cyl(r, "Kerngrund", x, y, z + 0.2, 0.39, 0.02, sv.m_dark())
    sign(r, mark, x, y - 0.02, z + 0.42, 0.64, sv.glow(tint, 3.2), 24)
    cyl(r, "Glaswand", x, y, z + 0.22, 0.4, 0.3, sv.m_glass(0.12))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=0.4, location=(x, y, z + 0.52))
    o = bpy.context.active_object
    o.name = "Kuppel"
    o.data.materials.append(sv.m_glass(0.12))
    bpy.ops.object.shade_smooth()
    o.parent = r


# --- Die drei MASCHINEN (Grundriß Radius 1,15) --------------------------------------------------

def m_rad(r, x, y, z, tint):
    """Schwungrad in einer Gabel, zum Betrachter geneigt."""
    cyl(r, "Lagerfuss", x, y, z, 0.55, 0.2, cs.m_steel())
    tilt = math.radians(24)
    c = (x, y, z + 0.78)
    for sx in (-1, 1):
        tube(r, "Gabel", (x + sx * 0.35, y, z + 0.15), (x + sx * 1.05, y, z + 0.35), 0.09, sv.m_brass())
        tube(r, "Gabelarm", (x + sx * 1.05, y, z + 0.3), (x + sx * 1.05, y, z + 0.84), 0.09, sv.m_brass())
    torus(r, "Schwungring", c, 0.82, 0.14, cs.m_steel(), (tilt, 0, 0))
    torus(r, "Radlicht", c, 0.66, 0.035, sv.glow(tint, 4.0), (tilt, 0, 0))
    for k in range(5):
        a = math.tau * k / 5 + 0.3
        dx, dy = math.cos(a) * 0.74, math.sin(a) * 0.74
        tube(r, "Speiche", c, (c[0] + dx, c[1] + dy * math.cos(tilt), c[2] + dy * math.sin(tilt)), 0.065, cs.m_steel())
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=0.23, location=c)
    o = bpy.context.active_object
    o.data.materials.append(sv.glow(tint, 2.6))
    bpy.ops.object.shade_smooth()
    o.parent = r


def m_tresor(r, x, y, z, tint):
    """Gläserner Safe: Chips unter Glas, oben das Handrad."""
    cyl(r, "Tresorfuss", x, y, z, 1.0, 0.18, cs.m_steel())
    torus(r, "Tresorlicht", (x, y, z + 0.2), 0.92, 0.04, sv.glow(tint, 2.6))
    spots = [(-0.36, -0.24, 4), (0.34, -0.3, 2), (0.02, 0.36, 5)]
    tones = ["#ffd319", "#5dff9a", "#ff5fd2"]
    for i, (dx, dy, n) in enumerate(spots):
        for k in range(n):
            cyl(r, "Chip", x + dx, y + dy, z + 0.2 + k * 0.13, 0.33, 0.11, sv.glow(tones[(i + k) % 3], 0.55), 40)
    cyl(r, "Tresorglas", x, y, z + 0.18, 0.86, 0.9, sv.m_glass(0.14))
    for k in range(4):
        a = math.pi * 0.25 + k * math.pi * 0.5
        cyl(r, "Holm", x + 0.88 * math.cos(a), y + 0.88 * math.sin(a), z + 0.1, 0.07, 1.0, sv.m_brass(), 24)
    torus(r, "Deckelring", (x, y, z + 1.1), 0.82, 0.1, cs.m_steel())
    for k in range(3):
        a = math.tau * k / 3 + 0.5
        tube(r, "Handspeiche", (x, y, z + 1.16), (x + 0.76 * math.cos(a), y + 0.76 * math.sin(a), z + 1.16), 0.045, sv.m_brass())
    cyl(r, "Nabe", x, y, z + 1.08, 0.15, 0.18, sv.m_brass(), 32)


def m_presse(r, x, y, z, tint):
    """Presse: das Joch steht hinten, der Würfel liegt vorn frei unter dem Stempelarm."""
    led.rounded_box(r, "Pressbett", (1.8, 1.75, 0.22), (x, y, z + 0.11), m_iron(), 0.22, 0.0, 6)
    b(r, "Bettlicht", x, y - 0.88, z + 0.07, 1.3, 0.02, 0.07, sv.glow(tint, 2.6))
    sv.ring(r, "Zielrahmen", x, y - 0.28, z + 0.22, (1.12, 1.0), (1.02, 0.9), 0.02, sv.glow(tint, 2.2))
    for sx in (-1, 1):
        cyl(r, "Saeule", x + sx * 0.68, y + 0.6, z + 0.2, 0.1, 1.05, sv.m_brass(), 32)
    led.rounded_box(r, "Querhaupt", (1.75, 0.42, 0.28), (x, y + 0.6, z + 1.3), m_iron(), 0.1, 0.0, 6)
    b(r, "Hauptlicht", x, y + 0.385, z + 1.26, 1.2, 0.02, 0.07, sv.glow(tint, 2.6))
    white = led.mat("Wuerfel", (0.72, 0.74, 0.8), 0.0, 0.3, 0.18)
    led.rounded_box(r, "Wuerfel", (0.64, 0.64, 0.64), (x, y - 0.28, z + 0.55), white, 0.08, 0.0, 6)
    sv.text(r, "6", sv.flat(z + 0.885), x, y - 0.28, 0.52, sv.m_dark())
    for sx in (-1, 1):
        tube(r, "Druckarm", (x + sx * 0.5, y + 0.5, z + 1.2), (x + sx * 0.5, y - 0.28, z + 1.02), 0.07, cs.m_steel())
        b(r, "Druckbacke", x + sx * 0.42, y - 0.28, z + 0.3, 0.12, 0.6, 0.7, cs.m_steel())


MACHINES = {"rad": m_rad, "tresor": m_tresor, "presse": m_presse}


# --- Die drei GRUNDFORMEN ------------------------------------------------------------------------

def plate(r):
    w, d = PLATE
    b(r, "Feld", 0, 0, 0, w, d, BASE, satin())
    sv.ring(r, "Fase", 0, 0, BASE, (w, d), (w - 0.3, d - 0.3), 0.03, cs.m_steel())
    sv.ring(r, "Messingkante", 0, 0, 0, (w + 0.12, d + 0.12), (w, d), 0.12, sv.m_brass())


def label(r, x, y, unit):
    _, name, tint, ups = unit
    top = sv.flat(BASE + 0.015)
    sv.text(r, name, top, x, y + 0.3, 0.62, sv.glow(tint, 2.4))
    for k in range(5):
        b(r, "Zaehler", x - 0.88 + k * 0.44, y - 0.5, BASE, 0.32, 0.12, 0.03,
          sv.glow(tint, 2.6) if ups[k] else sv.glow(PALE, 0.2))


def a_ring(r):
    plate(r)
    for i, unit in enumerate(UNITS):
        side = -1 if i % 2 == 0 else 1
        x, y = side * 2.45, (1 - i) * 4.75
        tint, ups = unit[2], unit[3]
        cyl(r, "Teller", x, y, BASE, 2.5, 0.28, satin(), 128)
        torus(r, "Tellerkante", (x, y, BASE + 0.28), 2.46, 0.06, cs.m_steel())
        torus(r, "Innenlicht", (x, y, BASE + 0.3), 1.12, 0.03, sv.glow(tint, 2.5))
        MACHINES[unit[0]](r, x, y, BASE + 0.28, tint)
        for k, up in enumerate(ups):
            a = -math.pi * 0.5 + math.tau * k / 5
            px, py = x + 1.8 * math.cos(a), y + 1.8 * math.sin(a)
            fitting(r, px, py, BASE + 0.28, up is not None)
            if up:
                capsule(r, px, py, BASE + 0.28, up[0], up[1], tint)
        label(r, -side * 2.7, y, unit)


def b_konsole(r):
    plate(r)
    for i, unit in enumerate(UNITS):
        y = (1 - i) * 4.85
        tint, ups = unit[2], unit[3]
        led.rounded_box(r, "Konsole", (9.5, 4.1, 0.34), (0, y, BASE + 0.17), satin(), 0.35, 0.0, 8)
        top = BASE + 0.34
        sv.ring(r, "Mulde", -3.05, y, top, (2.9, 3.3), (2.76, 3.16), 0.04, cs.m_steel())
        MACHINES[unit[0]](r, -3.05, y, top, tint)
        b(r, "Schiene", 1.6, y - 0.45, top, 6.0, 0.07, 0.03, sv.glow(tint, 2.2))
        for k, up in enumerate(ups):
            px = -0.9 + k * 1.28
            fitting(r, px, y - 0.45, top, up is not None)
            if up:
                capsule(r, px, y - 0.45, top, up[0], up[1], tint)
        sv.text(r, unit[1], sv.flat(top + 0.015), 1.66, y + 0.95, 0.66, sv.glow(tint, 2.4))


def disc(r, x, y, z, up, tint):
    """Der Umbau des Turms: eine Glasscheibe mit Metallkern, Zeichen vorn auf der Kante."""
    cyl(r, "Scheibenkern", x, y, z, 1.02, 0.4, cs.m_steel())
    torus(r, "Scheibenlicht", (x, y, z + 0.2), 1.05, 0.07, sv.glow(up[1], 1.5))
    cyl(r, "Scheibenglas", x, y, z + 0.02, 1.3, 0.36, sv.m_glass(0.16), 96)
    b(r, "Schild", x, y - 1.3, z + 0.02, 0.72, 0.07, 0.36, sv.m_dark())
    fr = sv.box.frame((x, y - 1.345, z + 0.2), (1, 0, 0), (0, 0, 1))
    sv.text(r, up[0], fr, 0, 0, 0.36, sv.glow(tint, 4.0))


def c_turm(r):
    plate(r)
    step = 0.52
    for i, unit in enumerate(UNITS):
        side = -1 if i % 2 == 0 else 1
        x, y = side * 2.45, (1 - i) * 4.75 - 0.4
        tint, ups = unit[2], unit[3]
        cyl(r, "Fussplatte", x, y, BASE, 1.75, 0.26, satin(), 96)
        torus(r, "Fusskante", (x, y, BASE + 0.26), 1.72, 0.05, cs.m_steel())
        z0 = BASE + 0.3
        filled = [u for u in ups if u]
        for k, up in enumerate(filled):
            disc(r, x, y, z0 + k * step, up, tint)
        # Der Turm wächst: die Maschine steht auf der obersten Scheibe.
        z1 = z0 + len(filled) * step
        cyl(r, "Kopfplatte", x, y, z1, 1.3, 0.14, satin(), 96)
        torus(r, "Kopfkante", (x, y, z1 + 0.14), 1.27, 0.04, cs.m_steel())
        MACHINES[unit[0]](r, x, y, z1 + 0.14, tint)
        label(r, -side * 2.6, y + 0.4, unit)


# --- Runde 2 -------------------------------------------------------------------------------------

def d_faecher(r):
    plate(r)
    for i, unit in enumerate(UNITS):
        side = -1 if i % 2 == 0 else 1
        x, y = side * 2.45, (1 - i) * 4.75 - 0.85
        tint, ups = unit[2], unit[3]
        cyl(r, "Buehne", x, y, BASE, 1.28, 0.22, satin(), 96)
        torus(r, "Buehnenkante", (x, y, BASE + 0.22), 1.25, 0.05, cs.m_steel())
        MACHINES[unit[0]](r, x, y, BASE + 0.22, tint)
        for k, up in enumerate(ups):
            a = math.radians(188 - 49 * k)
            px, py = x + 1.9 * math.cos(a), y + 1.9 * math.sin(a)
            h = 0.25 + 0.75 * max(0.0, math.sin(a))
            cyl(r, "Stufe", px, py, BASE, 0.68, h, m_iron(), 64)
            torus(r, "Stufenlicht", (px, py, BASE + h - 0.06), 0.69, 0.025, sv.glow(tint, 2.4) if up else sv.glow(PALE, 0.15))
            fitting(r, px, py, BASE + h, up is not None)
            if up:
                capsule(r, px, py, BASE + h, up[0], up[1], tint)
        label(r, -side * 2.7, y + 0.85, unit)


def petal(r, x, y, z, ang, lift, tint, lit):
    """Ein Blatt am Scharnier bei Radius 1,12; lift 0 = offen, 72 = an die Maschine gefaltet."""
    c, s = math.cos(ang), math.sin(ang)
    cl, sl = math.cos(math.radians(lift)), math.sin(math.radians(lift))

    def at(u, v, w):
        rad = 1.12 + u * cl - w * sl
        return (x + rad * c - v * s, y + rad * s + v * c, z + u * sl + w * cl)
    # Blattumriß: schmal am Scharnier, rund ausgestellt, leichte Spitze.
    half = []
    for k in range(15):
        t = k / 14.0
        half.append((1.42 * t, 0.5 + 0.3 * math.sin(math.pi * min(1.0, t * 1.25)) if t < 0.5
                     else 0.777 * math.sqrt(max(0.0, 1.0 - ((t - 0.5) / 0.5) ** 2.3))))
    edge = [(u, -v) for u, v in half] + [(u, v) for u, v in reversed(half[:-1])]
    n = len(edge)
    verts = [at(u, v, 0.0) for u, v in edge] + [at(u, v, 0.14) for u, v in edge]
    faces = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    faces += [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
    me = bpy.data.meshes.new("Blatt")
    me.from_pydata(verts, [], faces)
    me.materials.append(m_iron())
    o = bpy.data.objects.new("Blatt", me)
    bpy.context.collection.objects.link(o)
    o.parent = r
    rim = sv.glow(tint, 2.4) if lit else sv.glow(PALE, 0.25)
    for k in range(n - 1):
        tube(r, "Blattsaum", at(*edge[k], 0.14), at(*edge[k + 1], 0.14), 0.028, rim)
    tube(r, "Scharnier", at(0, -0.6, 0.06), at(0, 0.6, 0.06), 0.08, sv.m_brass())


def e_bluete(r):
    plate(r)
    for i, unit in enumerate(UNITS):
        side = -1 if i % 2 == 0 else 1
        x, y = side * 2.45, (1 - i) * 4.75
        tint, ups = unit[2], unit[3]
        cyl(r, "Kelch", x, y, BASE, 1.15, 0.3, satin(), 96)
        MACHINES[unit[0]](r, x, y, BASE + 0.3, tint)
        for k, up in enumerate(ups):
            a = -math.pi * 0.5 + math.tau * k / 5
            petal(r, x, y, BASE + 0.12, a, 0 if up else 66, tint, up is not None)
            if up:
                px, py = x + 1.8 * math.cos(a), y + 1.8 * math.sin(a)
                fitting(r, px, py, BASE + 0.26, True)
                capsule(r, px, py, BASE + 0.26, up[0], up[1], tint)
        label(r, -side * 2.75, y, unit)


def hexa(r, name, x, y, z0, rad, h, m):
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=rad, depth=h, location=(x, y, z0 + h * 0.5),
                                        rotation=(0, 0, math.radians(30)))
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    mod = o.modifiers.new("Fase", "BEVEL")
    mod.width, mod.segments = 0.04, 3
    o.parent = r


def hexline(r, name, x, y, z, rad, w, m):
    pts = [(x + rad * math.cos(math.radians(60 * k)), y + rad * math.sin(math.radians(60 * k)), z) for k in range(6)]
    for k in range(6):
        tube(r, name, pts[k], pts[(k + 1) % 6], w, m)


def f_wabe(r):
    plate(r)
    ap = 0.82
    rad = ap / math.cos(math.pi / 6)
    for i, unit in enumerate(UNITS):
        side = -1 if i % 2 == 0 else 1
        x, y = side * 2.5, (1 - i) * 4.75
        tint, ups = unit[2], unit[3]
        # Hinten der Anschluß: dort verdeckte die Maschine eine Kachel.
        hexa(r, "Kern", x, y, BASE, rad * 0.98, 0.5, satin())
        hexline(r, "Kernlicht", x, y, BASE + 0.5, rad * 0.9, 0.03, sv.glow(tint, 2.6))
        b(r, "Stecker", x, y + ap, BASE, 0.6, 0.34, 0.3, sv.m_brass())
        for t in (-0.12, 0.12):
            b(r, "Ader", x + t, y + ap + 0.62, BASE, 0.07, 0.95, 0.03, sv.glow(tint, 1.8))
        sub = bpy.data.objects.new("Maschine", None)
        bpy.context.collection.objects.link(sub)
        sub.parent = r
        sub.location = (x, y, BASE + 0.5)
        sub.scale = (0.74, 0.74, 0.74)
        MACHINES[unit[0]](sub, 0, 0, 0, tint)
        for k, up in enumerate(ups):
            a = math.radians([270, 210, 330, 150, 30][k])
            px, py = x + 2 * ap * math.cos(a), y + 2 * ap * math.sin(a)
            if not up:
                hexline(r, "Leerplatz", px, py, BASE + 0.02, rad * 0.86, 0.022, sv.glow(PALE, 0.35))
                for t in (-0.2, 0.0, 0.2):
                    qx, qy = px - 0.6 * math.cos(a) - t * math.sin(a), py - 0.6 * math.sin(a) + t * math.cos(a)
                    cyl(r, "Kontakt", qx, qy, BASE, 0.06, 0.03, cs.m_gold(), 16)
                continue
            hexa(r, "Kachel", px, py, BASE, rad * 0.96, 0.4, m_iron())
            hexa(r, "Kachelgrund", px, py, BASE + 0.38, rad * 0.82, 0.04, sv.m_dark())
            hexline(r, "Seltenheit", px, py, BASE + 0.43, rad * 0.82, 0.04, sv.glow(up[1], 1.7))
            sign(r, up[0], px, py, BASE + 0.46, 0.92, sv.glow(tint, 3.2))
            hexa(r, "Kachelglas", px, py, BASE + 0.42, rad * 0.8, 0.14, sv.m_glass(0.1))
            mx, my = x + ap * math.cos(a), y + ap * math.sin(a)
            tube(r, "Steg", (mx - 0.22 * math.sin(a), my + 0.22 * math.cos(a), BASE + 0.44),
                 (mx + 0.22 * math.sin(a), my - 0.22 * math.cos(a), BASE + 0.44), 0.06, sv.m_brass())
        label(r, -side * 2.75, y, unit)


FORMS = {"a_ring": a_ring, "b_konsole": b_konsole, "c_turm": c_turm, "d_faecher": d_faecher,
         "e_bluete": e_bluete, "f_wabe": f_wabe}


def neighbours(r):
    """Links die Grube, rechts die gerückten Nebenwetten, beide als Platzhalter."""
    d = PLATE[1]
    for name, x, w in (("GRUBE", -13.6, 15.5), ("WETTEN", 11.4, 10.8)):
        b(r, "Nachbar", x, 0, 0, w, d, 0.06, sv.m_dark())
        sv.ring(r, "Nachbarrand", x, 0, 0, (w, d), (w - 0.2, d - 0.2), 0.09, cs.m_steel())
        sv.text(r, name, sv.flat(0.08), x, 0, 1.1, sv.glow(PALE, 0.7))


def clear():
    doomed = set()
    for ob in bpy.data.objects:
        if ob.name.startswith("Apparate"):
            doomed.add(ob)
            doomed.update(ob.children_recursive)
    for ob in doomed:
        bpy.data.objects.remove(ob, do_unlink=True)


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else list("abcdef")
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1000
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    for name, fn in FORMS.items():
        if name[0] not in only:
            continue
        clear()
        r = cs.root("Apparate")
        fn(r)
        neighbours(r)
        sv.shoot(cam, aim, scene, (0, 0.2, 0.5), (0, -13.0, 25.0), 38, os.path.join(out, name + "_spiel.png"))
        sv.shoot(cam, aim, scene, (-0.4, 2.6, 1.5), (-5.0, -10.5, 12.5), 46, os.path.join(out, name + "_nah.png"))
        sv.shoot(cam, aim, scene, (-3.0, 0, 0.5), (-3.0, -20.0, 46.0), 38, os.path.join(out, name + "_reihe.png"))
    print("ok")
