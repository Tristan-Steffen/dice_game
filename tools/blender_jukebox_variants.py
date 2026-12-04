"""Fumble: drei grobe ENTWÜRFE für die JUKEBOX am Tisch (2026-12-03).
Die Platte ist der Song; der Spieler tauscht sie. EINE Plattengröße überall (R).
  a - DECK: flaches Plattenspieler-Pult, daneben eine Kiste mit stehenden Hüllen
  b - KARUSSELL: Glaszylinder, Platten stehen im Kreis, die laufende liegt oben
  c - VITRINE: hoher Schrank, die laufende Platte dreht aufrecht im Lichtring, darunter das Fach

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_variants.py -- <ausgabe-ordner>
Achsen: X = Bild-rechts, Y = Bild-oben, Z = Höhe, Tisch Z = 0.
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms

led = dm.led
R = 0.6
T = 0.03

SONGS = [(0.0, 0.85, 1.0), (0.55, 0.2, 1.0), (1.0, 0.7, 0.15), (1.0, 0.25, 0.6),
         (0.25, 1.0, 0.45), (1.0, 0.45, 0.1), (0.2, 0.4, 1.0), (0.9, 0.9, 0.95)]


def m_lack():
    return led.mat("Lack", (0.012, 0.012, 0.016), 0.0, 0.18, clearcoat=1.0)


def m_steel():
    return led.mat("Stahl", (0.62, 0.63, 0.66), 1.0, 0.28)


def m_brass():
    return led.mat("Messing", (0.78, 0.55, 0.22), 1.0, 0.3)


def m_glass():
    return led.mat("Glas", (0.6, 0.75, 0.9), 0.0, 0.05, alpha=0.12)


def m_dark():
    return led.mat("Dunkel", (0.03, 0.03, 0.04), 0.0, 0.6)


def m_glow(i_or_color, e=3.0):
    c = SONGS[i_or_color] if isinstance(i_or_color, int) else i_or_color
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


def text(parent, s, loc, size, material, rot=(math.pi / 2, 0, 0)):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    o = bpy.context.active_object
    o.data.body = s
    o.data.size = size
    o.data.align_x = "CENTER"
    o.data.align_y = "CENTER"
    o.data.extrude = 0.002
    o.data.materials.append(material)
    o.parent = parent
    return o


def record(parent, name, loc, rot, song):
    """Die Platte: schwarzes Vinyl, Rillen auf beiden Seiten, leuchtendes Etikett in Songfarbe."""
    r = empty(parent, name, loc, rot)
    vinyl = led.mat("Vinyl", (0.008, 0.008, 0.01), 0.0, 0.22, clearcoat=0.8)
    groove = led.mat("Rille", (0.06, 0.06, 0.07), 0.3, 0.3)
    dm.cyl(r, name + "_Vinyl", R, T, (0, 0, 0), vinyl)
    for side in (1, -1):
        z = side * (T / 2 + 0.0006)
        for k, rr in enumerate((0.27, 0.33, 0.4, 0.46, 0.52, 0.57)):
            dm.annulus(r, "%s_Rille%d_%d" % (name, side, k), 0, 0, z, rr, rr + 0.006, groove, 72)
    dm.cyl(r, name + "_Etikett", 0.2, T + 0.004, (0, 0, 0), m_glow(song, 1.2), 48)
    dm.cyl(r, name + "_Loch", 0.022, T + 0.01, (0, 0, 0), m_dark(), 16)
    return r


def sleeve(parent, name, loc, rot, song):
    """Hülle einer Platte: dunkler Karton, oben die Kante in Songfarbe (das liest von oben)."""
    s = empty(parent, name, loc, rot)
    w = 2 * R + 0.06
    box(s, name + "_Karton", (w, 0.035, w), (0, 0, 0), m_dark(), 0.0, 0.004)
    box(s, name + "_Kante", (w, 0.04, 0.035), (0, 0, w / 2), m_glow(song, 2.4), 0.0, 0.0)
    dm.cyl(s, name + "_Druck", 0.34, 0.004, (0, -0.02, 0), m_glow(song, 0.9), 48).rotation_euler = (
        math.pi / 2, 0, 0)
    return s


# --- A · DECK ------------------------------------------------------------------------------
def build_a(root):
    box(root, "Korpus", (3.7, 1.9, 0.28), (0, 0, 0.14), m_lack(), 0.16, 0.03)
    box(root, "Deckplatte", (1.75, 1.7, 0.02), (-0.85, 0, 0.29), m_steel(), 0.1, 0.005)
    dm.annulus(root, "Lichtring", -0.85, 0.0, 0.301, 0.68, 0.72, m_glow((0.0, 0.85, 1.0), 3.0))
    dm.cyl(root, "Teller", 0.64, 0.05, (-0.85, 0, 0.325), m_steel())
    record(root, "Platte", (-0.85, 0, 0.365), (0, 0, 0), 1)
    dm.cyl(root, "ArmLager", 0.09, 0.16, (-0.05, 0.62, 0.38), m_brass(), 32)
    rod(root, "Tonarm", (-0.05, 0.62, 0.45), (-0.55, -0.22, 0.43), 0.018, m_steel())
    box(root, "Kopf", (0.08, 0.16, 0.03), (-0.58, -0.28, 0.4), m_brass())
    box(root, "Kiste", (1.5, 1.55, 0.42), (1.0, 0, 0.42), m_lack(), 0.08, 0.02)
    box(root, "KisteInnen", (1.4, 1.45, 0.05), (1.0, 0, 0.62), m_dark())
    for k in range(6):
        sleeve(root, "Huelle%d" % k, (1.0, -0.5 + k * 0.2, 0.98), (math.radians(-14), 0, 0), k + 2)
    box(root, "Anzeige", (1.3, 0.03, 0.14), (-0.85, -0.955, 0.15), m_dark())
    text(root, "NEON LOUNGE", (-0.85, -0.975, 0.15), 0.09, m_glow((0.0, 0.85, 1.0), 3.0))


# --- B · KARUSSELL -------------------------------------------------------------------------
def build_b(root):
    dm.cyl(root, "Sockel", 1.75, 0.26, (0, 0, 0.13), m_lack())
    dm.annulus(root, "Lichtring", 0, 0, 0.262, 1.66, 1.72, m_glow((0.55, 0.2, 1.0), 3.0))
    dm.cyl(root, "Boden", 1.6, 0.02, (0, 0, 0.27), m_steel())
    slots = 10
    for k in range(slots):
        a = math.tau * k / slots - math.pi / 2
        if k in (0, 1):
            continue
        a += math.pi / slots
        x, y = math.cos(a) * 1.0, math.sin(a) * 1.0
        record(root, "Platte%d" % k, (x, y, 0.28 + R - 0.12), (math.pi / 2, 0, a + math.pi / 2),
               k % len(SONGS))
    dm.cyl(root, "Saeule", 0.14, 1.6, (0, 0, 1.08), m_steel(), 32)
    dm.cyl(root, "Teller", 0.64, 0.05, (0, 0, 1.9), m_steel())
    dm.annulus(root, "TellerLicht", 0, 0, 1.876, 0.64, 0.68, m_glow((0.55, 0.2, 1.0), 3.0))
    record(root, "Laeuft", (0, 0, 1.94), (0, 0, 0), 0)
    rod(root, "Greifer", (0, 0, 1.6), (0.0, -0.95, 1.3), 0.03, m_brass())
    dm.cyl(root, "Haube", 1.7, 1.95, (0, 0, 0.27 + 0.975), m_glass())
    dm.annulus(root, "HaubeRand", 0, 0, 2.25, 1.6, 1.72, m_steel())
    box(root, "Wahl", (1.3, 0.34, 0.22), (0, -1.86, 0.11), m_lack(), 0.06, 0.02)
    for k in range(8):
        dm.cyl(root, "Taste%d" % k, 0.055, 0.04, (-0.49 + k * 0.14, -1.86, 0.23), m_glow(k, 2.6),
               24)


# --- C · VITRINE ---------------------------------------------------------------------------
def build_c(root):
    H = 3.05
    box(root, "Sockel", (2.7, 1.05, 0.32), (0, 0, 0.16), m_lack(), 0.08, 0.03)
    box(root, "Rueckwand", (2.6, 0.14, H), (0, 0.38, 0.32 + H / 2), m_lack(), 0.0, 0.02)
    for side in (-1, 1):
        box(root, "Wange%d" % side, (0.16, 0.9, H), (side * 1.22, 0, 0.32 + H / 2), m_lack(), 0.0,
            0.03)
        box(root, "Leiste%d" % side, (0.03, 0.03, H - 0.2), (side * 1.13, -0.44, 0.32 + H / 2),
            m_glow((1.0, 0.7, 0.15), 2.6))
    box(root, "Dach", (2.7, 1.0, 0.16), (0, 0, 0.32 + H + 0.08), m_lack(), 0.08, 0.03)
    box(root, "Fachboden", (2.28, 0.72, 0.05), (0, 0, 0.36), m_steel())
    for k in range(9):
        x = -0.88 + k * 0.22
        record(root, "Fach%d" % k, (x, 0.0, 0.39 + R), (0, math.pi / 2, 0), k % len(SONGS))
    ring = empty(root, "Ringhalter", (0, 0.12, 0.39 + 2 * R + 0.25 + R + 0.06),
                 (math.pi / 2, 0, 0))
    dm.annulus(ring, "Lichtring", 0, 0, 0.0, R + 0.06, R + 0.11, m_glow((1.0, 0.7, 0.15), 3.0))
    dm.annulus(ring, "LichtringRueck", 0, 0, -0.03, R + 0.06, R + 0.11,
               m_glow((1.0, 0.7, 0.15), 3.0))
    record(root, "Laeuft", (0, 0.1, ring.location.z), (math.pi / 2, 0, 0), 2)
    rod(root, "Hubarm", (1.0, 0.25, 0.4), (0.0, 0.25, ring.location.z), 0.03, m_brass())
    box(root, "Scheibe", (2.28, 0.02, H - 0.1), (0, -0.44, 0.32 + H / 2), m_glass())
    for k in range(6):
        box(root, "Taste%d" % k, (0.26, 0.06, 0.1), (-0.85 + k * 0.34, -0.53, 0.18),
            m_glow(k, 2.4), 0.02, 0.01)


VARIANTS = [("A · DECK", build_a, -4.6), ("B · KARUSSELL", build_b, 0.0),
            ("C · VITRINE", build_c, 4.4)]


def scene(views):
    cam, aim = dm.empty_stage()
    s = bpy.context.scene
    s.render.resolution_x, s.render.resolution_y = 1600, 1000
    s.eevee.taa_render_samples = 48
    for title, fn, x in VARIANTS:
        dm.build(fn, title, (x, 0, 0.001))
        ms.label(title, x, -2.35, 0.26)
    return cam, aim


def shoot(cam, aim, out, name, loc, target, lens=40):
    cam.data.type = "PERSP"
    cam.location = loc
    aim.location = target
    cam.data.lens = lens
    bpy.context.scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("gerendert", name)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    cam, aim = scene(None)
    shoot(cam, aim, out, "vergleich_schraeg", (0.0, -12.5, 7.5), (0.0, 0.0, 0.9), 38)
    shoot(cam, aim, out, "vergleich_spielsicht", (0.0, -4.0, 17.0), (0.0, -0.3, 0.0), 38)
    for title, _fn, x in VARIANTS:
        key = title[0].lower()
        shoot(cam, aim, out, key + "_nah", (x + 2.2, -5.6, 3.6), (x, 0.0, 0.9), 42)
    print("ok")
