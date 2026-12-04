"""Fumble: die JUKEBOX IST die Ecke (2026-12-04). Der Körper ist um 90° gebogen und schließt
hintere und rechte Wand an; die Front liegt auf dem Innen-Umriß (Radius 17 um die Eckmitte).
Im Innern steht der Plattenring, und in seiner Mitte der Plattenspieler mit der laufenden Platte.
Zwei Fassungen derselben Form: NEON und NOIR.

Gebaut wird die Jukebox flach (x = Bogenlänge auf der Front, y = Tiefe) und dann gebogen:
Winkel = 45° - x / RF, Radius = RF + (y + D / 2).

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_corner_bent.py -- <ausgabe-ordner>
"""
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_jukebox_corner_variants as jc

ja, led, dm = jc.ja, jc.led, jc.dm
RAD = jc.RAD
CENTER = Vector((-RAD, -RAD))
RF = RAD                      # Front = Innen-Umriß der Ecke
D = 14.7                      # Tiefe = Wandkörper bis zur Zarge
HALF_W = RF * math.pi / 4     # halbe Bogenlänge der Front
BAND = 2.6                    # Rahmen (Wangen und Krone)
HW = HALF_W - BAND            # halbe Fensterbreite
LEG = 12.6                    # Beinhöhe des Fensters: über der Reling (12,2)
RISE = 4.5                    # Stich des Bogens
SUNK = -12.0
RIM = 1.2

# Der Ring: Einheit wie in den Entwürfen (Platte R = 0,6), mal S.
S = 3.2
RC = 1.3                      # Mitte der Speichen-Platten; das Loch hat 0,7 Einheiten Radius
SPOKES = 12
RING_AT = CENTER + Vector((1, 1)).normalized() * (RF + D / 2)


def outline(a, z_bot, leg, b, segs=64):
    """Bogen-Umriß (x, z): Beine bei ±a, oben eine Halbellipse mit Stich b."""
    pts = [(a, z_bot)]
    for i in range(segs + 1):
        t = math.pi * i / segs
        pts.append((math.cos(t) * a, leg + math.sin(t) * b))
    pts.append((-a, z_bot))
    return pts


def ribbon(parent, name, inner, outer, y0, y1, material):
    """Rahmen zwischen zwei Umrissen gleicher Punktzahl, von y0 bis y1 tief."""
    n = len(inner)
    verts = []
    for (xi, zi), (xo, zo) in zip(inner, outer):
        verts += [(xi, y0, zi), (xo, y0, zo), (xo, y1, zo), (xi, y1, zi)]
    faces = []
    for i in range(n - 1):
        for k in range(4):
            a, b = i * 4 + k, i * 4 + (k + 1) % 4
            faces.append([a, b, b + 4, a + 4])
    faces += [[0, 1, 2, 3], [(n - 1) * 4 + 3, (n - 1) * 4 + 2, (n - 1) * 4 + 1, (n - 1) * 4]]
    return ja.mesh(parent, name, verts, faces, material)


def plate(parent, name, pts, y, thick, material):
    o = ja.mesh(parent, name, [(x, y, z) for x, z in pts], [list(range(len(pts)))], material, False)
    o.modifiers.new("Dicke", "SOLIDIFY").thickness = thick
    return o


def vault(parent, name, a, b, y0, y1, material, segs=64):
    verts, faces = [], []
    for i in range(segs + 1):
        t = math.pi * i / segs
        for y in (y0, y1):
            verts.append((math.cos(t) * a, y, LEG + math.sin(t) * b))
    for i in range(segs):
        faces.append([2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2])
    return ja.mesh(parent, name, verts, faces, material)


def build_flat(root, dress):
    frame, outer_tube, inner_tube, crest, ring, outer_r = dress
    y0, y1 = -D / 2, D / 2
    inner = outline(HW, SUNK, LEG, RISE)
    outer = outline(HW + BAND, SUNK, LEG, RISE + BAND)
    ribbon(root, "KroneVorn", inner, outer, y0, y0 + RIM, frame)
    ribbon(root, "KroneHinten", inner, outer, y1 - RIM, y1, frame)
    for side in (-1, 1):
        x = side * (HW + BAND / 2)
        ja.box(root, "Wange%d" % side, (BAND, D, LEG - SUNK), (x, 0, (LEG + SUNK) / 2), frame, 0, 0)
        for k, z in enumerate((1.0, LEG - 0.5)):
            ja.box(root, "Ring%d_%d" % (side, k), (BAND + 0.3, D + 0.3, 0.5), (x, 0, z), ring, 0,
                   0.1)
    vault(root, "Glasdach", HW + BAND - 0.2, RISE + BAND - 0.2, y0 + RIM, y1 - RIM, ja.m_glass())
    plate(root, "Rueckwand", outline(HW + BAND, SUNK, LEG, RISE + BAND), y1 - 0.3, 0.3,
          led.mat("InnenDunkel", (0.01, 0.012, 0.04), 0.0, 0.5, emit=0.08))
    plate(root, "Scheibe", outline(HW, 0.0, LEG, RISE), y0 + RIM / 2, 0.06, ja.m_glass())
    ja.box(root, "Innenboden", (2 * HW, D, 0.4), (0, 0, -0.2),
           led.mat("Innenboden", (0.02, 0.015, 0.03), 0.6, 0.35))
    yf = y0 - 0.2
    ja.neon(root, "RoehreAussen", [(x, yf, z) for x, z in outline(HW + BAND - 0.6, -1.0, LEG,
                                                                  RISE + BAND - 0.6)],
            outer_r * S, outer_tube)
    ja.neon(root, "RoehreInnen", [(x, yf, z) for x, z in outline(HW + 0.5, -1.0, LEG, RISE + 0.5)],
            0.06 * S, inner_tube)
    a, b = HW + BAND + 0.7, RISE + BAND + 0.7
    ja.neon(root, "Krone", [(math.cos(t) * a, yf, LEG + math.sin(t) * b)
                            for t in [math.radians(62 + 56 * i / 24) for i in range(25)]],
            0.05 * S, crest)
    ja.rod(root, "Spitze", (0, yf, LEG + b), (0, yf, LEG + b + 1.4), 0.25, ring)
    title_strip(root, yf + 0.05)


def title_strip(root, y):
    """Die Titelleiste im Fenster: je Song eine Karte mit Farbstreifen, darunter seine Taste."""
    w = 2 * HW - 2.4
    ja.box(root, "Leiste", (w + 0.6, 0.5, 3.4), (0, y + 0.3, 9.9), ja.m_chrome(), 0.0, 0.1)
    ja.box(root, "LeisteFeld", (w, 0.5, 2.8), (0, y + 0.1, 9.9), ja.m_dark(), 0.0, 0.05)
    n = SPOKES - 1
    step = w / n
    for k in range(n):
        x = -w / 2 + step * (k + 0.5)
        ja.box(root, "Titel%d" % k, (step * 0.82, 0.12, 1.1), (x, y - 0.2, 10.5),
               ja.m_glow((0.95, 0.9, 0.8), 0.9), 0.05, 0.0)
        ja.box(root, "Streifen%d" % k, (step * 0.82, 0.14, 0.25), (x, y - 0.22, 11.05),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 3.0), 0.0, 0.0)
        key = dm.cyl(root, "Taste%d" % k, 0.3, 0.3, (x, y - 0.25, 9.15),
                     ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 2.6), 24)
        key.rotation_euler = (math.pi / 2, 0, 0)


def descendants(o):
    out = []
    for c in o.children:
        out.append(c)
        out += descendants(c)
    return out


def bend(root):
    """Alle Netze unter root: Modifikatoren anwenden, längs x fein schneiden, um die Ecke biegen."""
    objs = [o for o in descendants(root) if o.type in ("MESH", "CURVE")]
    for o in objs:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.convert(target="MESH")
    for o in objs:
        mw = o.matrix_world.copy()
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.transform(mw)
        xs = [v.co.x for v in bm.verts]
        x = math.floor(min(xs) / 0.5) * 0.5
        while x < max(xs):
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
                                   plane_co=(x, 0, 0), plane_no=(1, 0, 0))
            x += 0.5
        for v in bm.verts:
            th = math.pi / 4 - v.co.x / RF
            r = RF + (v.co.y + D / 2)
            v.co = Vector((CENTER.x + r * math.cos(th), CENTER.y + r * math.sin(th), v.co.z))
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()
        o.parent = None
        o.matrix_world = Matrix.Identity(4)


def turntable(parent):
    """Der Ring aus Speichen-Platten und in seinem Loch der Plattenspieler."""
    r = ja.empty(parent, "Ring", (RING_AT.x, RING_AT.y, 0.0))
    r.scale = (S, S, S)
    dm.cyl(r, "Drehteller", RC + ja.R + 0.08, 0.06, (0, 0, 0.03), ja.m_chrome())
    dm.annulus(r, "RingLicht", 0, 0, 0.065, RC + ja.R + 0.02, RC + ja.R + 0.07,
               ja.m_glow(ja.PINK, 3.0))
    facing = math.atan2(-1, -1)  # zum Spieler (Tischmitte)
    for k in range(SPOKES):
        a = facing + math.tau * k / SPOKES
        if k == 0:
            continue
        ja.record(r, "Speiche%d" % k, (math.cos(a) * RC, math.sin(a) * RC, 0.08 + ja.R),
                  (math.pi / 2, 0, a), k)
    dm.cyl(r, "Sockel", 0.66, 0.3, (0, 0, 0.21), ja.m_dark())
    dm.annulus(r, "TellerLicht", 0, 0, 0.37, 0.66, 0.7, ja.m_glow(ja.CYAN, 3.4))
    dm.cyl(r, "Teller", 0.64, 0.05, (0, 0, 0.385), ja.m_chrome())
    ja.record(r, "Laeuft", (0, 0, 0.425), (0, 0, 0), 0)
    out = Vector((1, 1)).normalized()
    side = Vector((-1, 1)).normalized()
    pivot = out * 0.5 + side * 0.5
    ja.rod(r, "ArmLager", (pivot.x, pivot.y, 0.36), (pivot.x, pivot.y, 0.55), 0.06, jc.m_gold())
    tip = -out * 0.15 + side * 0.35
    ja.rod(r, "Tonarm", (pivot.x, pivot.y, 0.53), (tip.x, tip.y, 0.47), 0.014, ja.m_chrome())
    ja.empty(parent, "Ende", (0, 0, 0))
    bpy.ops.object.light_add(type="AREA", location=(RING_AT.x, RING_AT.y, 16.0))
    lamp = bpy.context.active_object
    lamp.name = "Innenlicht"
    lamp.data.size = 14.0
    lamp.data.energy = 1500
    lamp.parent = parent


def build(root, dress):
    jc.table(root, lambda p: p.x > -RAD + 1e-3 and p.y > -RAD + 1e-3)
    flat = ja.empty(root, "Flach", (0, 0, 0))
    build_flat(flat, dress)
    bend(flat)
    turntable(root)


DRESSES = [("neon", jc.NEON + (0.07,)), ("noir", jc.noir())]


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    for key, dress in DRESSES:
        cam, aim = jc.stage()
        bpy.ops.object.empty_add()
        root = bpy.context.active_object
        root.name = key
        build(root, dress)
        jc.shoot(cam, aim, out, "ecke_gebogen_%s_spieler" % key, (-52, -78, 52), (-6, -6, 7), 40)
        jc.shoot(cam, aim, out, "ecke_gebogen_%s_nah" % key, (-30, -38, 24), (-1, -1, 6), 35)
        jc.shoot(cam, aim, out, "ecke_gebogen_%s_oben" % key, (-10, -40, 92), (-10, -8, 0), 45)
    print("ok")
