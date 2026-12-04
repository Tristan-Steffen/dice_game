"""Fumble: die JUKEBOX IST die Ecke - drei Fassungen in Größe, Form und Stil (2026-12-04).
  1 - KATHEDRALE: hoch und spitz, gesteppter Leder-Rahmen, Messing, Blasenröhren, der Ring schwebt
  2 - LOUNGE: niedrig und breit, ragt als Bartresen in den Tisch, Chrom, Tempolinien, großer Ring
  3 - SONNENAUFGANG: drei gestufte Bögen in Perlmutt und Gold, Strahlenkranz hinter dem Ring
Gebaut flach (x = Bogenlänge auf der Front, y = Tiefe), dann um die Ecke gebogen.

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_corner_trio.py -- <ausgabe-ordner>
"""
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_jukebox_corner_variants as jc

ja, led, dm = jc.ja, jc.led, jc.dm
RAD = jc.RAD
CENTER = Vector((-RAD, -RAD))
WALL = 14.7
SUNK = -12.0
RIM = 1.2
VIOLET = (0.55, 0.2, 1.0)


# --- Formen ----------------------------------------------------------------------------------
def arch_f(c, shape):
    """Höhe des Bogens über dem Bein (0..1) bei |x| / a = c."""
    if shape == "spitz":
        return (1.0 - c) ** 0.62
    if shape == "flach":
        return (1.0 - c ** 4) ** 0.25
    return math.sqrt(max(0.0, 1.0 - c * c))


def outline(a, z_bot, leg, b, shape, segs=72):
    pts = [(a, z_bot)]
    for i in range(segs + 1):
        t = math.pi * i / segs
        c = math.cos(t)
        pts.append((c * a, leg + b * arch_f(abs(c), shape)))
    pts.append((-a, z_bot))
    return pts


def ribbon(parent, name, inner, outer, y0, y1, material):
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


def vault(parent, name, a, b, leg, shape, y0, y1, material, segs=72):
    verts, faces = [], []
    for i in range(segs + 1):
        c = math.cos(math.pi * i / segs)
        for y in (y0, y1):
            verts.append((c * a, y, leg + b * arch_f(abs(c), shape)))
    for i in range(segs):
        faces.append([2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2])
    return ja.mesh(parent, name, verts, faces, material)


def tube(parent, name, pts, r, material):
    return ja.neon(parent, name, pts, r, material)


# --- Biegen ----------------------------------------------------------------------------------
def descendants(o):
    out = []
    for c in o.children:
        out.append(c)
        out += descendants(c)
    return out


def bend(root, rf, depth):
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
            th = math.pi / 4 - v.co.x / rf
            r = rf + (v.co.y + depth / 2)
            v.co = Vector((CENTER.x + r * math.cos(th), CENTER.y + r * math.sin(th), v.co.z))
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()
        o.parent = None
        o.matrix_world = Matrix.Identity(4)


# --- Bauteile --------------------------------------------------------------------------------
def body(root, sp):
    """Rahmen, Wangen, Glas, Rückwand. Gestufte Bögen: jede Stufe tritt zurück und wird höher."""
    d, hw, band, leg, rise, shape = sp["d"], sp["hw"], sp["band"], sp["leg"], sp["rise"], sp["shape"]
    y0, y1 = -d / 2, d / 2
    steps = sp.get("steps", 1)
    step = band / steps
    for k in range(steps):
        a0, a1 = hw + k * step, hw + (k + 1) * step
        yk = y0 + k * sp.get("setback", 0.0)
        mat = sp["frame"] if k % 2 == 0 else sp.get("frame2", sp["frame"])
        ribbon(root, "Stufe%d" % k, outline(a0, SUNK, leg, rise + k * step, shape),
               outline(a1, SUNK, leg, rise + (k + 1) * step, shape), yk, yk + RIM, mat)
        if k < len(sp["tubes"]):
            mat_t, r_t = sp["tubes"][k]
            tube(root, "Roehre%d" % k, [(x, yk - 0.2, z) for x, z in outline(
                a0 + step * 0.35, -1.0, leg, rise + k * step + step * 0.35, shape)], r_t, mat_t)
    ribbon(root, "KroneHinten", outline(hw, SUNK, leg, rise, shape),
           outline(hw + band, SUNK, leg, rise + band, shape), y1 - RIM, y1, sp["frame"])
    for side in (-1, 1):
        x = side * (hw + band / 2)
        ja.box(root, "Wange%d" % side, (band, d, leg - SUNK), (x, 0, (leg + SUNK) / 2), sp["frame"],
               0, 0)
        for k, z in enumerate(sp.get("rings_z", (1.0, leg - 0.5))):
            ja.box(root, "Ring%d_%d" % (side, k), (band + 0.3, d + 0.3, 0.45), (x, 0, z), sp["ring"],
                   0, 0.1)
    # Der Hohlraum reicht nur hollow tief; dahinter ist der Körper geschlossen.
    hollow = sp.get("hollow", d)
    yh = y0 + hollow
    vault(root, "Glasdach", hw + band - 0.2, rise + band - 0.2, leg, shape, y0 + RIM,
          yh if hollow < d else y1 - RIM, ja.m_glass())
    if hollow < d:
        vault(root, "DachHinten", hw + band - 0.05, rise + band - 0.05, leg, shape, yh, y1,
              sp["frame"])
        plate(root, "Rueckseite", outline(hw + band, SUNK, leg, rise + band, shape), y1 - 0.3, 0.3,
              sp["frame"])
    plate(root, "Rueckwand", outline(hw + band, SUNK, leg, rise + band, shape),
          (yh if hollow < d else y1) - 0.3, 0.3,
          sp.get("inside", led.mat("InnenDunkel", (0.01, 0.012, 0.04), 0.0, 0.5, emit=0.08)))
    if sp.get("glass_front", True):
        plate(root, "Scheibe", outline(hw, 0.0, leg, rise, shape), y0 + RIM / 2, 0.06,
              ja.m_glass())
    ja.box(root, "Innenboden", (2 * hw, hollow, 0.4), (0, y0 + hollow / 2, -0.2),
           led.mat("Innenboden", (0.02, 0.015, 0.03), 0.2, 0.5))
    top = leg + rise + band
    a, b = hw + band + 0.7, rise + band + 0.7
    tube(root, "Krone", [(math.cos(t) * a, y0 - 0.2, leg + b * arch_f(abs(math.cos(t)), shape))
                         for t in [math.radians(64 + 52 * i / 24) for i in range(25)]],
         0.16, sp["crest"])
    ja.rod(root, "Spitze", (0, y0 - 0.2, top + 0.6), (0, y0 - 0.2, top + 2.0), 0.25, sp["ring"])


def title_strip(root, sp, z, width_share=1.0):
    hw = sp["hw"]
    y = -sp["d"] / 2 - 0.15
    w = (2 * hw - 2.4) * width_share
    ja.box(root, "Leiste", (w + 0.6, 0.5, 3.4), (0, y + 0.3, z), sp["ring"], 0.0, 0.1)
    ja.box(root, "LeisteFeld", (w, 0.5, 2.8), (0, y + 0.1, z), ja.m_dark(), 0.0, 0.05)
    n = sp["spokes"] - 1
    step = w / n
    for k in range(n):
        x = -w / 2 + step * (k + 0.5)
        ja.box(root, "Titel%d" % k, (step * 0.82, 0.12, 1.1), (x, y - 0.2, z + 0.6),
               ja.m_glow((0.95, 0.9, 0.8), 0.9), 0.05, 0.0)
        ja.box(root, "Streifen%d" % k, (step * 0.82, 0.14, 0.25), (x, y - 0.22, z + 1.15),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 3.0), 0.0, 0.0)
        key = dm.cyl(root, "Taste%d" % k, min(0.3, step * 0.3), 0.3, (x, y - 0.25, z - 0.75),
                     ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 2.6), 24)
        key.rotation_euler = (math.pi / 2, 0, 0)


def ring(parent, sp):
    """Speichen-Ring, im Loch der Plattenspieler. Optional auf einer Säule (z)."""
    s, z, n = sp["ring_s"], sp.get("ring_z", 0.0), sp["spokes"]
    at = CENTER + Vector((1, 1)).normalized() * sp.get("ring_r", sp["rf"] + sp["d"] / 2)
    if z > 0:
        dm.cyl(parent, "Saeule", 1.2, z, (at.x, at.y, z / 2), sp["ring"], 48)
    r = ja.empty(parent, "Ring", (at.x, at.y, z))
    r.scale = (s, s, s)
    rc = 1.3
    facing = math.atan2(-1, -1)
    if sp.get("open_ring"):
        # Offenes Gestell: Nabe, Felge und je Platte eine Strebe - von oben sieht man durch.
        dm.cyl(r, "Nabe", 0.75, 0.06, (0, 0, 0.03), ja.m_chrome())
        dm.annulus(r, "Felge", 0, 0, 0.06, rc + ja.R - 0.02, rc + ja.R + 0.08, sp["ring"])
        dm.annulus(r, "RingLicht", 0, 0, 0.065, rc + ja.R + 0.02, rc + ja.R + 0.07,
                   sp["ring_glow"])
        for k in range(n):
            a = facing + math.tau * k / n
            ja.rod(r, "Strebe%d" % k, (math.cos(a) * 0.7, math.sin(a) * 0.7, 0.05),
                   (math.cos(a) * (rc + ja.R), math.sin(a) * (rc + ja.R), 0.05), 0.035, sp["ring"])
    else:
        dm.cyl(r, "Drehteller", rc + ja.R + 0.08, 0.06, (0, 0, 0.03), ja.m_chrome())
        dm.annulus(r, "RingLicht", 0, 0, 0.065, rc + ja.R + 0.02, rc + ja.R + 0.07,
                   sp["ring_glow"])
    for k in range(1, n):
        a = facing + math.tau * k / n
        ja.record(r, "Speiche%d" % k, (math.cos(a) * rc, math.sin(a) * rc, 0.08 + ja.R),
                  (math.pi / 2, 0, a), k)
    dm.cyl(r, "Sockel", 0.66, 0.3, (0, 0, 0.21), ja.m_dark())
    dm.annulus(r, "TellerLicht", 0, 0, 0.37, 0.66, 0.7, ja.m_glow(ja.CYAN, 3.4))
    dm.cyl(r, "Teller", 0.64, 0.05, (0, 0, 0.385), ja.m_chrome())
    ja.record(r, "Laeuft", (0, 0, 0.425), (0, 0, 0), 0)
    out, side = Vector((1, 1)).normalized(), Vector((-1, 1)).normalized()
    pivot = out * 0.5 + side * 0.5
    ja.rod(r, "ArmLager", (pivot.x, pivot.y, 0.36), (pivot.x, pivot.y, 0.55), 0.06, jc.m_gold())
    tip = -out * 0.15 + side * 0.35
    ja.rod(r, "Tonarm", (pivot.x, pivot.y, 0.53), (tip.x, tip.y, 0.47), 0.014, ja.m_chrome())
    bpy.ops.object.light_add(type="AREA", location=(at.x, at.y, z + 14.0))
    lamp = bpy.context.active_object
    lamp.name = "Innenlicht"
    lamp.data.size = 14.0
    lamp.data.energy = 1500
    lamp.parent = parent


# --- die drei --------------------------------------------------------------------------------
def spec(rf, d, band, leg, rise, shape, **kw):
    sp = dict(rf=rf, d=d, band=band, leg=leg, rise=rise, shape=shape,
              hw=rf * math.pi / 4 - band)
    sp.update(kw)
    return sp


def bubble_tubes(root, sp):
    """Blasenröhren auf den Wangen: Glasrohre mit leuchtenden Perlen."""
    hw, band, leg, y = sp["hw"], sp["band"], sp["leg"], -sp["d"] / 2 - 0.5
    for side in (-1, 1):
        for j in range(3):
            x = side * (hw + band * (j + 0.5) / 3)
            dm.cyl(root, "Rohr%d_%d" % (side, j), 0.32, leg - 2.0, (x, y, leg / 2), ja.m_glass(), 24)
            for b in range(9):
                bpy.ops.mesh.primitive_ico_sphere_add(radius=0.18 + 0.05 * (b % 3), subdivisions=2,
                                                      location=(x, y, 1.6 + b * (leg - 3.2) / 8))
                o = bpy.context.active_object
                o.name = "Perle%d_%d_%d" % (side, j, b)
                o.data.materials.append(ja.m_glow(jc.AMBER if (b + j) % 2 else ja.PINK, 3.0))
                o.parent = root


def gothic_ribs(root, sp):
    """Goldene Rippen über das Glasdach, von vorn nach hinten."""
    a, b = sp["hw"] + sp["band"] - 0.1, sp["rise"] + sp["band"] - 0.1
    for k in range(1, 6):
        c = -1 + 2 * k / 6
        z = sp["leg"] + b * arch_f(abs(c), sp["shape"])
        y_end = -sp["d"] / 2 + sp.get("hollow", sp["d"]) - (0.0 if "hollow" in sp else RIM)
        ja.rod(root, "Rippe%d" % k, (c * a, -sp["d"] / 2 + RIM, z), (c * a, y_end, z),
               0.14, jc.m_gold())


def counter(root, sp):
    """Der Bartresen vor dem Glas: Chrom-Kante, Lichtsaum, darauf Karten und Tasten."""
    hw, y0 = sp["hw"] + sp["band"], -sp["d"] / 2
    ja.box(root, "Tresen", (2 * hw, 3.0, 3.6), (0, y0 - 1.5, 1.8), sp["frame"], 0.0, 0.15)
    ja.box(root, "TresenPlatte", (2 * hw, 3.4, 0.25), (0, y0 - 1.6, 3.7), ja.m_chrome(), 0.0, 0.08)
    tube(root, "TresenLicht", [(x, y0 - 3.15, 3.2) for x in (-hw, hw)], 0.12,
         ja.m_glow(ja.CYAN, 3.4))
    n = sp["spokes"] - 1
    w = 2 * hw - 3.0
    for k in range(n):
        x = -w / 2 + w * (k + 0.5) / n
        ja.box(root, "Titel%d" % k, (w / n * 0.8, 1.2, 0.08), (x, y0 - 1.2, 3.86),
               ja.m_glow((0.95, 0.9, 0.8), 0.9), 0.05, 0.0)
        ja.box(root, "Streifen%d" % k, (w / n * 0.8, 0.25, 0.1), (x, y0 - 0.55, 3.87),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 3.0), 0.0, 0.0)
        dm.cyl(root, "Taste%d" % k, 0.32, 0.25, (x, y0 - 2.5, 3.9),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 2.6), 24)
    for side in (-1, 1):
        for j in range(3):
            ja.box(root, "Tempolinie%d_%d" % (side, j), (sp["band"] * 0.8, 0.15, 0.18),
                   (side * (sp["hw"] + sp["band"] / 2), y0 - 0.1, 5.0 + j * 0.9), ja.m_chrome(),
                   0.0, 0.03)


def sun_rays(root, sp):
    """Strahlenkranz auf der Rückwand, aus der Höhe des Rings."""
    y = sp["d"] / 2 - 0.5
    z0 = 4.0
    for k in range(13):
        a = math.radians(-78 + 156 * k / 12)
        a_out, b_out = sp["hw"] + sp["band"] - 0.8, sp["rise"] + sp["band"] - 0.8
        length = 0.0
        while True:
            x, z = math.sin(a) * (length + 0.2), z0 + math.cos(a) * (length + 0.2)
            if abs(x) > a_out or z > sp["leg"] + b_out * arch_f(min(1.0, abs(x) / a_out),
                                                                 sp["shape"]):
                break
            length += 0.2
        length *= 1.0 if k % 2 == 0 else 0.7
        o = ja.box(root, "Strahl%d" % k, (0.35, 0.08, length), (0, y, z0 + length / 2),
                   ja.m_glow(jc.AMBER if k % 2 == 0 else (1.0, 0.85, 0.55), 1.6), 0.0, 0.0)
        o.location = (math.sin(a) * length / 2, y, z0 + math.cos(a) * length / 2)
        o.rotation_euler = (0, a, 0)


def pearl():
    return led.mat("Perlmutt", (0.72, 0.68, 0.64), 0.25, 0.22, clearcoat=1.0)


VARIANTS = [
    ("1_kathedrale", spec(
        17.0, WALL, 2.2, 16.0, 11.0, "spitz", frame=jc.m_leather(), ring=jc.m_gold(),
        crest=jc.m_light(jc.AMBER, 3.6), tubes=[(jc.m_gold(), 0.35)],
        ring_glow=jc.m_light(jc.AMBER, 3.0), spokes=14, ring_s=2.9, ring_z=6.0,
        rings_z=(1.0, 8.0, 15.5)),
     lambda r, sp: (title_strip(r, sp, 3.0, 0.8), bubble_tubes(r, sp), gothic_ribs(r, sp))),
    ("2_lounge", spec(
        12.0, WALL + 5.0, 2.4, 6.5, 3.2, "flach", frame=jc.m_table_lack(), ring=ja.m_chrome(),
        crest=ja.m_glow(VIOLET, 3.6), tubes=[(ja.m_glow(VIOLET, 4.0), 0.22)],
        ring_glow=ja.m_glow(VIOLET, 3.0), spokes=16, ring_s=3.9, rings_z=(1.0,)),
     lambda r, sp: counter(r, sp)),
    ("3_sonnenaufgang", spec(
        17.0, WALL, 4.2, 11.0, 7.0, "rund", frame=pearl(), frame2=jc.m_gold(), ring=jc.m_gold(),
        crest=ja.m_glow(ja.PINK, 4.0), steps=3, setback=0.9,
        tubes=[(ja.m_glow(ja.CYAN, 4.0), 0.2), (ja.m_glow(VIOLET, 4.0), 0.2),
               (ja.m_glow(ja.PINK, 4.0), 0.2)],
        ring_glow=ja.m_glow(ja.PINK, 3.0), spokes=12, ring_s=3.0,
        inside=led.mat("InnenNacht", (0.02, 0.01, 0.05), 0.0, 0.5, emit=0.1)),
     lambda r, sp: (title_strip(r, sp, 13.6, 0.85), sun_rays(r, sp))),
]


def build(root, sp, extras):
    jc.table(root, lambda p: p.x > -RAD + 1e-3 and p.y > -RAD + 1e-3)
    flat = ja.empty(root, "Flach", (0, 0, 0))
    body(flat, sp)
    extras(flat, sp)
    bend(flat, sp["rf"], sp["d"])
    ring(root, sp)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    only = sys.argv[sys.argv.index("--") + 2:] if len(sys.argv) > sys.argv.index("--") + 2 else None
    for key, sp, extras in VARIANTS:
        if only and key not in only:
            continue
        cam, aim = jc.stage()
        bpy.ops.object.empty_add()
        root = bpy.context.active_object
        root.name = key
        build(root, sp, extras)
        top = sp["leg"] + sp["rise"] + sp["band"]
        k = max(0.0, top - 20.0)
        jc.shoot(cam, aim, out, "trio_%s_spieler" % key, (-52 - k, -78 - k, 52 + k),
                 (-6, -6, 6 + top * 0.1), 40)
        jc.shoot(cam, aim, out, "trio_%s_nah" % key, (-30 - k, -38 - k, 14 + top * 0.5),
                 (-1, -1, top * 0.38), 35)
        jc.shoot(cam, aim, out, "trio_%s_oben" % key, (-10, -40, 92), (-10, -8, 0), 45)
    print("ok")
