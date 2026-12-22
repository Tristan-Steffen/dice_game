"""Fumble: die KATHEDRALE, dritte Runde (2026-12-04).
Der Hohlraum ist eine runde APSIS eng um den Ring (Wand mit Pyramiden-Relief und Bernstein-Leisten,
oben ein Rosettenfenster), darüber ein rundes Oberlicht im Leder-Dach. Das Fenster des Bogens ist so
breit wie die Apsis, die Wangen sind breiter. Die Song-Tasten liegen als Bühnenrand vor der Apsis
auf dem Tischboden, zum Spieler hin.

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_kathedrale3.py -- <ausgabe-ordner>
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_jukebox_corner_trio as jt

ja, jc, led, dm = jt.ja, jt.jc, jt.led, jt.dm
C = jt.CENTER
RF = 17.0
D = jt.WALL
DIR = Vector((1, 1)).normalized()

RING_S = 4.0
RING_R = 16.5                                  # Abstand der Ringmitte von der Eckmitte
RING_AT = C + DIR * RING_R
RING_OUT = (1.3 + 0.6 + 0.08) * RING_S          # Außenradius des Rings
APSE = RING_OUT + 0.9                           # Radius der Apsis um die Ringmitte
# Die Beine enden auf Höhe der Leder-Reling des Tisches (12,2).
LEG, RISE = 12.2, 6.5
HALF_ARC = RF * math.pi / 4
# Fensterbreite = wo die Apsis die Front schneidet, als Bogenlänge auf der Front
_half_chord = math.sqrt(APSE ** 2 - (RF - RING_R) ** 2)
HW = RF * math.asin(min(1.0, _half_chord / RF))
BAND = HALF_ARC - HW

SPEC = jt.spec(RF, D, BAND, LEG, RISE, "spitz", frame=jc.m_leather(), ring=jc.m_gold(),
               crest=jc.m_light(jc.AMBER, 3.6), tubes=[(jc.m_gold(), 0.35)],
               ring_glow=jc.m_light(jc.AMBER, 3.0), spokes=14, ring_s=RING_S, ring_z=4.5,
               ring_r=RING_R, open_ring=True)
SPEC["hw"] = HW
A_OUT, B_OUT = HW + BAND, RISE + BAND
# Wo die Blasenröhren aufsetzen: im Spiel auf dem Säulenfuß (JukeboxView.PLINTH_TOP + PLINTH_CAP).
BUBBLE_FOOT = 0.0
# Im Spiel baut JukeboxLight Rosette und Blasenröhren selbst (Shader); hier bleiben die Kappen.
GAME = False


def roof_z(p):
    """Höhe des Dachs über einem Weltpunkt (das Dach hängt nur am Winkel um die Eckmitte)."""
    th = math.atan2(p.y - C.y, p.x - C.x)
    x = (math.pi / 4 - th) * RF
    return LEG + B_OUT * jt.arch_f(min(1.0, abs(x) / A_OUT), "spitz")


def in_apse(p, pad=0.0):
    return (Vector((p.x, p.y)) - RING_AT).length < APSE + pad


# --- der Körper (flach gebaut, dann gebogen) -------------------------------------------------
def roof_grid(parent, nx=96, ny=40):
    y0, y1 = -D / 2, D / 2
    verts, faces = [], []
    for i in range(nx + 1):
        c = math.cos(math.pi * i / nx)
        for j in range(ny + 1):
            verts.append((c * A_OUT, y0 + (y1 - y0) * j / ny,
                          LEG + B_OUT * jt.arch_f(abs(c), "spitz")))
    for i in range(nx):
        for j in range(ny):
            a = i * (ny + 1) + j
            faces.append([a, a + 1, a + ny + 2, a + ny + 1])
    o = ja.mesh(parent, "Dach", verts, faces, SPEC["frame"])
    o.data.materials.append(ja.m_glass())
    return o


def body(flat):
    y0, y1 = -D / 2, D / 2
    inner = jt.outline(HW, jt.SUNK, LEG, RISE, "spitz")
    outer = jt.outline(A_OUT, jt.SUNK, LEG, B_OUT, "spitz")
    jt.ribbon(flat, "KroneVorn", inner, outer, y0, y0 + jt.RIM, SPEC["frame"])
    jt.plate(flat, "Rueckseite", outer, y1 - 0.3, 0.3, SPEC["frame"])
    for side in (-1, 1):
        x = side * (HW + BAND / 2)
        ja.box(flat, "Wange%d" % side, (BAND, D, LEG - jt.SUNK), (x, 0, (LEG + jt.SUNK) / 2),
               SPEC["frame"], 0, 0)
        for k, z in enumerate((1.0, LEG - 0.5)):
            ja.box(flat, "Ring%d_%d" % (side, k), (BAND + 0.3, D + 0.3, 0.45), (x, 0, z),
                   jc.m_gold(), 0, 0.1)
    roof_grid(flat)
    jt.tube(flat, "Bogenrohr", [(x, y0 - 0.2, z) for x, z in jt.outline(
        HW + 0.45, -0.5, LEG, RISE + 0.45, "spitz")], 0.35, jc.m_gold())
    jt.tube(flat, "Bogenlicht", [(x, y0 - 0.25, z) for x, z in jt.outline(
        HW + BAND - 0.5, -0.5, LEG, B_OUT - 0.5, "spitz")], 0.14, jc.m_light(jc.AMBER, 3.2))
    a, b = A_OUT + 0.7, B_OUT + 0.7
    jt.tube(flat, "Krone", [(math.cos(t) * a, y0 - 0.2, LEG + b * jt.arch_f(abs(math.cos(t)),
                                                                            "spitz"))
                            for t in [math.radians(66 + 48 * i / 24) for i in range(25)]],
            0.16, SPEC["crest"])
    ja.rod(flat, "Spitze", (0, y0 - 0.2, LEG + B_OUT + 0.6), (0, y0 - 0.2, LEG + B_OUT + 2.2), 0.25,
           jc.m_gold())
    bubbles(flat)


def bubbles(flat):
    """Blasenröhren auf den breiten Wangen, vom Tisch bis zum Bogenansatz."""
    y = -D / 2 - 0.55
    for side in (-1, 1):
        for j in range(3):
            x = side * (HW + 0.9 + (BAND - 1.8) * j / 2)
            f = BUBBLE_FOOT
            if not GAME:
                dm.cyl(flat, "Rohr%d_%d" % (side, j), 0.34, LEG - 1.0 - f, (x, y, (LEG - 1.0 - f) / 2 + 0.3 + f),
                       ja.m_glass(), 24)
            for k, z in enumerate((0.15 + f, LEG - 0.55)):
                dm.cyl(flat, "Kappe%d_%d_%d" % (side, j, k), 0.42, 0.3, (x, y, z), jc.m_gold(), 24)
            beads = 0 if GAME else 10
            for b in range(beads):
                bpy.ops.mesh.primitive_ico_sphere_add(radius=0.17 + 0.05 * (b % 3), subdivisions=2,
                                                      location=(x, y, f + 1.2 + b * (LEG - 2.6 - f) / (beads - 1)))
                o = bpy.context.active_object
                o.name = "Perle%d_%d_%d" % (side, j, b)
                o.data.materials.append(ja.m_glow(jc.AMBER if (b + j) % 2 else ja.PINK, 3.0))
                o.parent = flat


def open_skylight(root):
    """Über der Apsis wird das Dach zu Glas, mit einem Goldring als Rand."""
    roof = bpy.data.objects["Dach"]
    for poly in roof.data.polygons:
        if in_apse(poly.center, -0.1):
            poly.material_index = 1
    pts = []
    for i in range(361):
        a = math.radians(45 - 180 + i)
        p = RING_AT + Vector((math.cos(a), math.sin(a))) * (APSE - 0.1)
        if (p - C).length >= RF + 0.6:
            pts.append((p.x, p.y, roof_z(p) + 0.12))
    jt.tube(root, "OberlichtRand", pts, 0.22, jc.m_gold())


# --- die Apsis -------------------------------------------------------------------------------
def apse(root):
    """Runde Wand eng um den Ring, bis unters Dach; Bernstein-Leisten und Rosette darin."""
    arc = []
    for i in range(361):
        a = math.radians(i)
        p = RING_AT + Vector((math.cos(a), math.sin(a))) * APSE
        if (p - C).length >= RF - 0.4:
            arc.append((a, p))
    # Der Bogen liegt um 45°: bei 0° beginnen hieße, ihn zu zerschneiden.
    arc.sort(key=lambda e: (e[0] - math.radians(45) + math.pi) % math.tau)
    verts, faces = [], []
    for a, p in arc:
        verts += [(p.x, p.y, -0.5), (p.x, p.y, roof_z(p) - 0.15)]
    for i in range(len(arc) - 1):
        faces.append([2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1])
    ja.mesh(root, "Apsis", verts, faces, jc.m_smoke())
    lamp = jc.m_light(jc.AMBER, 1.6)
    for k, (a, p) in enumerate(arc[6:-6:14]):
        if GAME and abs((math.degrees(a) - 45 + 180) % 360 - 180) > 90:
            continue  # die Endleisten steckten in der Krone
        q = RING_AT + (p - RING_AT) * ((APSE - 0.15) / APSE)
        top = roof_z(p) - 0.8
        jt.tube(root, "Leiste%d" % k, [(q.x, q.y, 0.6), (q.x, q.y, top)], 0.09, lamp)
    if not GAME:
        rosette(root)
    stage_floor(root)


def rosette(root):
    """Rosette hinten, über dem Ring."""
    back = RING_AT + DIR * (APSE - 0.25)
    rose = ja.empty(root, "Rosette", (back.x, back.y, LEG + 0.4), (math.pi / 2, 0, -math.pi / 4))
    dm.annulus(rose, "RosetteRing", 0, 0, 0, 2.6, 3.0, jc.m_light(jc.AMBER, 3.0))
    dm.annulus(rose, "RosetteInnen", 0, 0, 0, 0.7, 0.95, jc.m_light(jc.AMBER, 3.0))
    for k in range(12):
        a = math.tau * k / 12
        ja.rod(rose, "Speiche%d" % k, (math.cos(a) * 0.95, math.sin(a) * 0.95, 0),
               (math.cos(a) * 2.6, math.sin(a) * 2.6, 0), 0.06, jc.m_gold())
    for k in range(12):
        a = math.tau * (k + 0.5) / 12
        dm.cyl(rose, "Glas%d" % k, 0.45, 0.04, (math.cos(a) * 1.8, math.sin(a) * 1.8, 0),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 1.4), 24)


def stage_floor(root):
    """Bühnenboden: rund, über den Layout-Linien des Tischs."""
    dm.cyl(root, "Buehne", APSE, 0.14, (RING_AT.x, RING_AT.y, 0.07),
           led.mat("Buehne", (0.012, 0.01, 0.018), 0.3, 0.3, clearcoat=0.8), 128)
    dm.annulus(root, "BuehnenRand", RING_AT.x, RING_AT.y, 0.145, APSE - 0.3, APSE,
               jc.m_gold(), 128)


# --- die Tasten ------------------------------------------------------------------------------
def stage_keys(root, r0=APSE + 0.5, r1=APSE + 4.2, span=60.0):
    """Bühnenrand vor der Apsis: je Song eine Karte (zur Bühne hin) und davor ihre Taste."""
    z = 0.05
    mid = math.degrees(math.atan2(-1, -1))
    a0, a1 = mid - span, mid + span
    segs = 64
    verts, faces = [], []
    for i in range(segs + 1):
        a = math.radians(a0 + (a1 - a0) * i / segs)
        d = Vector((math.cos(a), math.sin(a)))
        for r, h in ((r0, z), (r1, z), (r1, z + 0.4), (r0, z + 0.4)):
            p = RING_AT + d * r
            verts.append((p.x, p.y, h))
    for i in range(segs):
        for k in range(4):
            a, b = i * 4 + k, i * 4 + (k + 1) % 4
            faces.append([a, b, b + 4, a + 4])
    faces += [[0, 1, 2, 3], [segs * 4 + 3, segs * 4 + 2, segs * 4 + 1, segs * 4]]
    ja.mesh(root, "TastenBogen", verts, faces, jc.m_table_lack())
    for r, name in ((r0 + 0.1, "SaumInnen"), (r1 - 0.1, "SaumAussen")):
        pts = []
        for i in range(segs + 1):
            a = math.radians(a0 + (a1 - a0) * i / segs)
            p = RING_AT + Vector((math.cos(a), math.sin(a))) * r
            pts.append((p.x, p.y, z + 0.45))
        jt.tube(root, name, pts, 0.1, jc.m_gold())
    n = SPEC["spokes"] - 1
    for k in range(n):
        a = math.radians(a0 + (a1 - a0) * (k + 0.5) / n)
        d = Vector((math.cos(a), math.sin(a)))
        playing = k == n // 2
        card_at = RING_AT + d * (r0 + 1.15)
        card = ja.empty(root, "Wahl%d" % k, (card_at.x, card_at.y, z + 0.41),
                        (0, 0, a - math.pi / 2))
        ja.box(card, "Titel%d" % k, (1.5, 1.2, 0.06), (0, 0, 0.03),
               ja.m_glow((0.95, 0.9, 0.8), 1.0 if playing else 0.45), 0.06, 0.0)
        ja.box(card, "Streifen%d" % k, (1.5, 0.24, 0.07), (0, -0.5, 0.035),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 3.0), 0.0, 0.0)
        key_at = RING_AT + d * (r1 - 0.95)
        dm.cyl(root, "TasteRand%d" % k, 0.58, 0.2, (key_at.x, key_at.y, z + 0.5), jc.m_gold(), 32)
        dm.cyl(root, "Taste%d" % k, 0.45, 0.26, (key_at.x, key_at.y, z + 0.56),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 4.2 if playing else 2.4), 32)


PLAY_Z = 6.2                                    # Höhe der laufenden Platte (wie in Runde 3)
DRUM_Z = 0.16                                   # die Trommel steht auf der Bühne


def drum(root, slots=None):
    """Die Trommel liegt auf dem Bühnenboden, die laufende Platte steht hoch auf ihrer Säule darin.
    slots = je Song ein voller Platz (das Spiel); ohne bleibt Platz 0 leer (die Sichtprobe)."""
    s, n = RING_S, slots or SPEC["spokes"]
    rc = 1.3
    facing = math.atan2(-1, -1)
    t = ja.empty(root, "Trommel", (RING_AT.x, RING_AT.y, DRUM_Z))
    t.scale = (s, s, s)
    dm.annulus(t, "Nabe", 0, 0, 0.0, 0.75, 0.95, SPEC["ring"])
    dm.annulus(t, "Felge", 0, 0, 0.0, rc + ja.R - 0.02, rc + ja.R + 0.08, SPEC["ring"])
    dm.annulus(t, "RingLicht", 0, 0, 0.005, rc + ja.R + 0.02, rc + ja.R + 0.07, SPEC["ring_glow"])
    for k in range(n):
        a = facing + math.tau * k / n
        ja.rod(t, "Strebe%d" % k, (math.cos(a) * 0.85, math.sin(a) * 0.85, 0.03),
               (math.cos(a) * (rc + ja.R), math.sin(a) * (rc + ja.R), 0.03), 0.035, SPEC["ring"])
    for k in range(0 if slots else 1, n):
        a = facing + math.tau * k / n
        ja.record(t, "Platte%d" % k, (math.cos(a) * rc, math.sin(a) * rc, 0.06 + ja.R),
                  (math.pi / 2, 0, a), k)
    # Der Spieler: Säule durch die Nabe, oben Teller, Platte und Tonarm.
    col_top = PLAY_Z - 0.4 * s
    dm.cyl(root, "Saeule", 0.55, col_top - DRUM_Z, (RING_AT.x, RING_AT.y, (col_top + DRUM_Z) / 2),
           jc.m_gold(), 48)
    for k, z in enumerate((DRUM_Z + 0.2, col_top - 0.25)):
        dm.cyl(root, "SaeulenRing%d" % k, 0.75, 0.22, (RING_AT.x, RING_AT.y, z), jc.m_gold(), 48)
    p = ja.empty(root, "Spieler", (RING_AT.x, RING_AT.y, col_top))
    p.scale = (s, s, s)
    dm.cyl(p, "Sockel", 0.66, 0.3, (0, 0, 0.15), ja.m_dark())
    dm.annulus(p, "TellerLicht", 0, 0, 0.31, 0.66, 0.7, ja.m_glow(ja.CYAN, 3.4))
    dm.cyl(p, "Teller", 0.64, 0.05, (0, 0, 0.325), ja.m_chrome())
    ja.record(p, "Laeuft", (0, 0, 0.365), (0, 0, 0), 0)
    out, side = Vector((1, 1)).normalized(), Vector((-1, 1)).normalized()
    pivot = out * 0.5 + side * 0.5
    ja.rod(p, "ArmLager", (pivot.x, pivot.y, 0.3), (pivot.x, pivot.y, 0.49), 0.06, jc.m_gold())
    tip = -out * 0.15 + side * 0.35
    ja.rod(p, "Tonarm", (pivot.x, pivot.y, 0.47), (tip.x, tip.y, 0.41), 0.014, ja.m_chrome())
    bpy.ops.object.light_add(type="AREA", location=(RING_AT.x, RING_AT.y, PLAY_Z + 10.0))
    lamp = bpy.context.active_object
    lamp.name = "Innenlicht"
    lamp.data.size = 10.0
    lamp.data.energy = 700
    lamp.parent = root


def build(root):
    jc.table(root, lambda p: p.x > -jt.RAD + 1e-3 and p.y > -jt.RAD + 1e-3)
    hint = bpy.data.objects.get("InhaltRand")
    if hint is not None:
        hint.scale.y = 30.0 / 60.0
        hint.location.y = -45.0
    flat = ja.empty(root, "Flach", (0, 0, 0))
    body(flat)
    jt.bend(flat, RF, D)
    # Oberlicht verworfen: von oben las es wie ein aufgeschnittener Deckel.
    apse(root)
    drum(root)
    stage_keys(root)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    cam, aim = jc.stage()
    bpy.ops.object.empty_add()
    root = bpy.context.active_object
    root.name = "kathedrale3"
    build(root)
    jc.shoot(cam, aim, out, "kathedrale3_spieler", (-61, -87, 61), (-6, -6, 8), 40)
    jc.shoot(cam, aim, out, "kathedrale3_nah", (-36, -44, 26), (-4, -4, 8), 35)
    jc.shoot(cam, aim, out, "kathedrale3_seite", (-58, -14, 22), (-6, -4, 7), 38)
    jc.shoot(cam, aim, out, "kathedrale3_oben", (-10, -40, 92), (-10, -8, 0), 45)
    print("ok")
