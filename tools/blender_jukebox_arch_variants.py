"""Fumble: die JUKEBOX als Neon-Bogen, die untere Hälfte steckt im Tisch (2026-12-04).
Über dem Tisch stehen nur der Bogen mit dem Wechsler dahinter und das Wahl-Pult.
Die Platten stehen als SPEICHEN im Kreis (keine berührt die andere).
  a - KRONE: Wechsler mit senkrechter Achse, die gewählte Platte steht gehoben im Bogen
  b - REVOLVER: Wechsler mit waagerechter Achse auf Tischhöhe, die oberste Platte zeigt zum Spieler
  c - TELLER: flacher Bogen, die gewählte Platte liegt vorn auf einem Teller unter einer Glasblase

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_arch_variants.py -- <ausgabe-ordner>
Achsen: X = Bild-rechts, Y = Bild-oben (vom Spieler weg), Z = Höhe, Tisch Z = 0.
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms

led = dm.led
R = 0.6
T = 0.03
SUNK = -1.6
PINK = (1.0, 0.08, 0.55)
CYAN = (0.05, 0.85, 1.0)
GOLD = (1.0, 0.62, 0.12)
SONGS = [CYAN, (0.55, 0.2, 1.0), GOLD, PINK, (0.25, 1.0, 0.45), (1.0, 0.35, 0.1),
         (0.2, 0.4, 1.0), (0.95, 0.95, 1.0), (1.0, 0.9, 0.2), (0.6, 1.0, 0.95)]


def m_lack():
    return led.mat("Lack", (0.09, 0.012, 0.11), 0.2, 0.18, clearcoat=1.0)


def m_chrome():
    return led.mat("Chrom", (0.85, 0.86, 0.9), 1.0, 0.08)


def m_glass():
    return led.mat("Glas", (0.6, 0.75, 0.95), 0.0, 0.03, alpha=0.1)


def m_inside():
    return led.mat("Innen", (0.02, 0.03, 0.12), 0.0, 0.5, emit=0.25)


def m_dark():
    return led.mat("Dunkel", (0.03, 0.03, 0.04), 0.0, 0.6)


def m_glow(c, e=3.0):
    return led.mat("Licht_%.2f_%.2f_%.2f_%.1f" % (*c, e), c, 0.0, 0.5, emit=e)


def empty(parent, name, loc, rot=(0, 0, 0)):
    bpy.ops.object.empty_add(location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.parent = parent
    return o


def box(parent, name, size, loc, material, corner=0.0, edge=0.01):
    return led.rounded_box(parent, name, size, loc, material, corner, edge, 6)


def rod(parent, name, p0, p1, r, material):
    a, b = Vector(p0), Vector(p1)
    d = b - a
    o = dm.cyl(parent, name, r, d.length, (a + b) / 2, material, 24)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("Z", "Y")
    return o


def mesh(parent, name, verts, faces, material, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(40)
    o.parent = parent
    return o


def arch_points(hw, z_bot, top, segs=48):
    """Umriß des Bogens (x, z): rechtes Bein hoch, Halbkreis, linkes Bein hinunter."""
    pts = [(hw, z_bot)]
    for i in range(segs + 1):
        a = math.pi * i / segs
        pts.append((math.cos(a) * hw, top + math.sin(a) * hw))
    pts.append((-hw, z_bot))
    return pts


def arch_plate(parent, name, hw, z_bot, top, y, thick, material):
    pts = arch_points(hw, z_bot, top)
    o = mesh(parent, name, [(x, y, z) for x, z in pts], [list(range(len(pts)))], material, False)
    m = o.modifiers.new("Dicke", "SOLIDIFY")
    m.thickness = thick
    return o


def arc_band(parent, name, r0, r1, cz, y0, y1, material, segs=48):
    """Halber Ring um die Y-Achse, von y0 bis y1 tief: Krone und Glasdach."""
    verts, faces = [], []
    for i in range(segs + 1):
        a = math.pi * i / segs
        c, s = math.cos(a), math.sin(a)
        for r, y in ((r0, y0), (r1, y0), (r1, y1), (r0, y1)):
            verts.append((c * r, y, cz + s * r))
    for i in range(segs):
        for k in range(4):
            a, b = i * 4 + k, i * 4 + (k + 1) % 4
            faces.append([a, b, b + 4, a + 4])
    faces.append([0, 1, 2, 3])
    n = segs * 4
    faces.append([n + 3, n + 2, n + 1, n])
    return mesh(parent, name, verts, faces, material)


def neon(parent, name, pts, r, material):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1.0)
    cu.bevel_depth = r
    cu.bevel_resolution = 3
    cu.use_fill_caps = True
    o = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    o.parent = parent
    return o


def record(parent, name, loc, rot, song):
    r = empty(parent, name, loc, rot)
    vinyl = led.mat("Vinyl", (0.008, 0.008, 0.01), 0.0, 0.22, clearcoat=0.8)
    groove = led.mat("Rille", (0.06, 0.06, 0.07), 0.3, 0.3)
    dm.cyl(r, name + "_Vinyl", R, T, (0, 0, 0), vinyl)
    for side in (1, -1):
        z = side * (T / 2 + 0.0006)
        for k, rr in enumerate((0.27, 0.36, 0.45, 0.53)):
            dm.annulus(r, "%s_Rille%d_%d" % (name, side, k), 0, 0, z, rr, rr + 0.006, groove, 72)
    dm.cyl(r, name + "_Etikett", 0.2, T + 0.004, (0, 0, 0), m_glow(SONGS[song % len(SONGS)], 1.2),
           48)
    dm.cyl(r, name + "_Loch", 0.022, T + 0.01, (0, 0, 0), m_dark(), 16)
    return r


def halo(parent, name, loc, rot, color):
    """Lichtring hinter der gewählten Platte."""
    h = empty(parent, name, loc, rot)
    dm.annulus(h, name + "_Ring", 0, 0, 0, R + 0.05, R + 0.1, m_glow(color, 3.2))
    return h


def cabinet(root, hw, top, depth, glass_roof=True):
    """Der Bogen: Wangen, Krone, Neon, Rückwand, Glas. Alles unter Z = 0 verdeckt der Tisch."""
    y0, y1 = -depth / 2, depth / 2
    band = 0.5
    for side in (-1, 1):
        x = side * (hw + band / 2)
        box(root, "Wange%d" % side, (band, depth, top - SUNK), (x, 0, (top + SUNK) / 2), m_lack(),
            0.0, 0.04)
        for k, z in enumerate((0.3, top - 0.1)):
            box(root, "Chromring%d_%d" % (side, k), (band + 0.08, depth + 0.08, 0.12), (x, 0, z),
                m_chrome(), 0.0, 0.03)
    rim = 0.4 if glass_roof else depth / 2
    arc_band(root, "KroneVorn", hw, hw + band, top, y0, y0 + rim, m_lack())
    arc_band(root, "KroneHinten", hw, hw + band, top, y1 - rim, y1, m_lack())
    if glass_roof:
        arc_band(root, "Glasdach", hw + band - 0.06, hw + band - 0.03, top, y0 + rim, y1 - rim,
                 m_glass())
    arch_plate(root, "Rueckwand", hw + band, SUNK, top, y1, 0.08, m_inside())
    arch_plate(root, "Scheibe", hw, SUNK, top, y0 + 0.05, 0.02, m_glass())
    yf = y0 - 0.06
    neon(root, "NeonAussen", [(x, yf, z) for x, z in arch_points(hw + band - 0.12, SUNK, top)],
         0.07, m_glow(PINK, 4.0))
    neon(root, "NeonInnen", [(x, yf, z) for x, z in arch_points(hw + 0.12, SUNK, top)], 0.06,
         m_glow(CYAN, 4.0))
    crest = [(math.cos(a) * (hw + band + 0.18), yf, top + math.sin(a) * (hw + band + 0.18))
             for a in [math.radians(65 + 50 * i / 16) for i in range(17)]]
    neon(root, "Krone", crest, 0.05, m_glow(GOLD, 4.0))
    rod(root, "Spitze", (0, yf, top + hw + band), (0, yf, top + hw + band + 0.35), 0.06,
        m_chrome())
    w = 2 * (hw + band)
    for k, (sx, sy, x, y) in enumerate(((w + 0.3, 0.12, 0, y0 - 0.06), (w + 0.3, 0.12, 0, y1 + 0.06),
                                        (0.12, depth + 0.24, -w / 2 - 0.09, 0),
                                        (0.12, depth + 0.24, w / 2 + 0.09, 0))):
        box(root, "Kragen%d" % k, (sx, sy, 0.05), (x, y, 0.025), m_chrome(), 0.0, 0.01)


def menu(root, y, width, n=8, tilt=0.6):
    """Das Wahl-Pult: Titelkarten in Songfarbe, darunter je Song eine Taste."""
    box(root, "Pult", (width, 0.75, 0.34), (0, y, 0.17), m_lack(), 0.08, 0.04)
    p = empty(root, "Pultflaeche", (0, y, 0.36), (tilt, 0, 0))
    box(p, "Rahmen", (width - 0.16, 0.6, 0.04), (0, 0, 0), m_chrome(), 0.03, 0.01)
    box(p, "Feld", (width - 0.3, 0.5, 0.02), (0, 0, 0.025), m_dark(), 0.02, 0.005)
    step = (width - 0.5) / n
    for k in range(n):
        x = -(width - 0.5) / 2 + step * (k + 0.5)
        box(p, "Titel%d" % k, (step * 0.84, 0.2, 0.012), (x, 0.1, 0.04),
            m_glow((0.95, 0.9, 0.8), 0.9), 0.01, 0.0)
        box(p, "Streifen%d" % k, (step * 0.84, 0.04, 0.014), (x, 0.17, 0.042),
            m_glow(SONGS[k], 3.0), 0.0, 0.0)
        dm.cyl(p, "Taste%d" % k, min(0.06, step * 0.3), 0.05, (x, -0.13, 0.05),
               m_glow(SONGS[k], 2.6), 24)


def spokes_vertical(root, cx, cy, deck, rc, n, skip):
    """Senkrechte Achse: jede Platte steht in ihrer Speiche, keine berührt die nächste."""
    dm.cyl(root, "Drehteller", rc + R + 0.08, 0.06, (cx, cy, deck), m_chrome())
    dm.cyl(root, "Nabe", 0.12, 2 * R + 0.25, (cx, cy, deck + R + 0.12), m_chrome(), 32)
    for k in range(n):
        if k in skip:
            continue
        a = -math.pi / 2 + math.tau * k / n
        record(root, "Speiche%d" % k, (cx + math.cos(a) * rc, cy + math.sin(a) * rc,
                                       deck + 0.05 + R), (math.pi / 2, 0, a), k)


# --- A · KRONE -----------------------------------------------------------------------------
def build_a(root):
    hw, top, depth = 1.55, 1.6, 3.0
    cabinet(root, hw, top, depth)
    spokes_vertical(root, 0, 0.15, 0.05, 0.75, 8, (0,))
    record(root, "Gewaehlt", (0, -0.85, 2.2), (math.pi / 2, 0, 0), 0)
    halo(root, "Halo", (0, -0.8, 2.2), (math.pi / 2, 0, 0), GOLD)
    rod(root, "Hubarm", (0, 0.15, 1.45), (0, -0.82, 2.2), 0.035, m_chrome())
    menu(root, -depth / 2 - 0.45, 2 * hw + 0.6)


# --- B · REVOLVER --------------------------------------------------------------------------
def build_b(root):
    hw, top, depth, rc, n = 0.95, 1.0, 3.0, 0.8, 10
    cabinet(root, hw, top, depth)
    hub = dm.cyl(root, "Achse", 0.16, 1.5, (0, 0, 0), m_chrome(), 32)
    hub.rotation_euler = (0, math.pi / 2, 0)
    for k in range(n):
        t = math.pi / 2 + math.tau * k / n
        record(root, "Speiche%d" % k, (0, math.cos(t) * rc, math.sin(t) * rc), (t, 0, 0), k)
    halo(root, "Halo", (0, 0.06, rc), (math.pi / 2, 0, 0), GOLD)
    rod(root, "Tonarm", (0.75, 0.3, 1.75), (0.15, -0.05, rc + 0.25), 0.025, m_chrome())
    menu(root, -depth / 2 - 0.45, 2 * hw + 1.4)


# --- C · TELLER ----------------------------------------------------------------------------
def build_c(root):
    hw, top, depth = 1.7, 0.55, 3.0
    cabinet(root, hw, top, depth)
    spokes_vertical(root, 0, 0.2, 0.05, 0.75, 9, (0,))
    y = -depth / 2 - 0.85
    box(root, "Sims", (2 * hw + 1.0, 1.4, 0.3), (0, y, 0.15), m_lack(), 0.1, 0.04)
    dm.annulus(root, "TellerLicht", 0, y, 0.302, 0.7, 0.76, m_glow(CYAN, 3.2))
    dm.cyl(root, "Teller", 0.66, 0.05, (0, y, 0.325), m_chrome())
    record(root, "Gewaehlt", (0, y, 0.365), (0, 0, 0), 0)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.8, location=(0, y, 0.3), segments=48,
                                         ring_count=24)
    bubble = bpy.context.active_object
    bubble.name = "Glasblase"
    bubble.scale = (1, 1, 0.55)
    bubble.data.materials.append(m_glass())
    bpy.ops.object.shade_smooth()
    bubble.parent = root
    menu(root, y - 1.05, 2 * hw + 1.0)


VARIANTS = [("A · KRONE", build_a, -5.6), ("B · REVOLVER", build_b, 0.0),
            ("C · TELLER", build_c, 5.8)]


def scene():
    cam, aim = dm.empty_stage()
    s = bpy.context.scene
    s.render.resolution_x, s.render.resolution_y = 1600, 1000
    s.eevee.taa_render_samples = 48
    for title, fn, x in VARIANTS:
        dm.build(fn, title, (x, 0, 0.001))
        ms.label(title, x, -3.9, 0.3)
    return cam, aim


def shoot(cam, aim, out, name, loc, target, lens=40):
    cam.location = loc
    aim.location = target
    cam.data.lens = lens
    bpy.context.scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("gerendert", name)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    cam, aim = scene()
    shoot(cam, aim, out, "bogen_vergleich_schraeg", (0.0, -19.0, 7.5), (0.0, -0.6, 1.0), 36)
    shoot(cam, aim, out, "bogen_vergleich_spielsicht", (0.0, -4.5, 15.5), (0.0, -0.8, 0.0), 30)
    for title, _fn, x in VARIANTS:
        key = title[0].lower()
        shoot(cam, aim, out, "bogen_" + key + "_nah", (x + 1.8, -8.0, 4.4), (x, -0.6, 1.3), 40)
    print("ok")
