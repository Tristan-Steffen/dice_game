"""Fumble: die KATHEDRALE, zweite Runde (2026-12-04).
Kein Frontglas, der Hohlraum reicht nur 9 tief in die Wand (dahinter ist der Körper geschlossen),
der Ring ist größer und ragt auf seiner Säule aus dem Bogen über den Tisch, und die Song-Tasten
liegen im Kreis auf dem Boden, jede genau unter ihrer Platte.

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_kathedrale.py -- <ausgabe-ordner>
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_jukebox_corner_trio as jt

ja, jc, led, dm = jt.ja, jt.jc, jt.led, jt.dm
CENTER = jt.CENTER

SPEC = jt.spec(
    17.0, jt.WALL, 2.2, 16.0, 11.0, "spitz", frame=jc.m_leather(), ring=jc.m_gold(),
    crest=jc.m_light(jc.AMBER, 3.6), tubes=[(jc.m_gold(), 0.35)],
    ring_glow=jc.m_light(jc.AMBER, 3.0), spokes=14, ring_s=4.0, ring_z=5.0, ring_r=17.6,
    rings_z=(1.0, 8.0, 15.5), hollow=9.0, glass_front=False, open_ring=True)


def floor_buttons(root, sp, r0=7.4, r1=10.8, a0=13.0, a1=77.0):
    """Die Song-Wahl auf dem Tischboden: ein Leder-Bogen mit Goldsaum, je Song Karte und Taste."""
    z = 0.05
    segs = 48
    verts, faces = [], []
    for i in range(segs + 1):
        a = math.radians(a0 + (a1 - a0) * i / segs)
        d = Vector((math.cos(a), math.sin(a)))
        for r, h in ((r0, z), (r1, z), (r1, z + 0.35), (r0, z + 0.35)):
            p = CENTER + d * r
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
            p = CENTER + Vector((math.cos(a), math.sin(a))) * r
            pts.append((p.x, p.y, z + 0.4))
        ja.neon(root, name, pts, 0.09, jc.m_gold())
    n = sp["spokes"] - 1
    for k in range(n):
        a = math.radians(a1 - (a1 - a0) * (k + 0.5) / n)
        d = Vector((math.cos(a), math.sin(a)))
        card_at = CENTER + d * (r1 - 1.15)
        card = ja.empty(root, "Wahl%d" % k, (card_at.x, card_at.y, z + 0.36), (0, 0, a - math.pi / 2))
        ja.box(card, "Titel%d" % k, (1.45, 1.0, 0.06), (0, 0, 0.03),
               ja.m_glow((0.95, 0.9, 0.8), 0.9), 0.06, 0.0)
        ja.box(card, "Streifen%d" % k, (1.45, 0.22, 0.07), (0, 0.42, 0.035),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 3.0), 0.0, 0.0)
        key_at = CENTER + d * (r0 + 1.0)
        dm.cyl(root, "TasteRand%d" % k, 0.5, 0.2, (key_at.x, key_at.y, z + 0.45), jc.m_gold(), 32)
        dm.cyl(root, "Taste%d" % k, 0.38, 0.24, (key_at.x, key_at.y, z + 0.5),
               ja.m_glow(ja.SONGS[k % len(ja.SONGS)], 2.6), 32)


def floor_circle(root, sp):
    """Je Speiche eine Taste auf dem Boden darunter, dazu außen ihre Titelkarte; Speiche 0 läuft."""
    at = CENTER + Vector((1, 1)).normalized() * sp["ring_r"]
    s, n = sp["ring_s"], sp["spokes"]
    rc = 1.3 * s
    z = 0.05
    dm.annulus(root, "TastenKreisInnen", at.x, at.y, z, rc - 1.0, rc - 0.9, jc.m_gold())
    dm.annulus(root, "TastenKreisAussen", at.x, at.y, z, rc + 2.2, rc + 2.3, jc.m_gold())
    facing = math.atan2(-1, -1)
    for k in range(n):
        a = facing + math.tau * k / n
        d = Vector((math.cos(a), math.sin(a)))
        key_at = at + d * rc
        song = ja.SONGS[(k if k else 0) % len(ja.SONGS)]
        dm.cyl(root, "TasteRand%d" % k, 0.62, 0.22, (key_at.x, key_at.y, z + 0.11), jc.m_gold(), 32)
        dm.cyl(root, "Taste%d" % k, 0.48, 0.28, (key_at.x, key_at.y, z + 0.16),
               ja.m_glow(song, 4.0 if k == 0 else 2.4), 32)
        card_at = at + d * (rc + 1.45)
        card = ja.empty(root, "Wahl%d" % k, (card_at.x, card_at.y, z), (0, 0, a - math.pi / 2))
        ja.box(card, "Titel%d" % k, (1.5, 1.0, 0.06), (0, 0, 0.03),
               ja.m_glow((0.95, 0.9, 0.8), 1.4 if k == 0 else 0.8), 0.06, 0.0)
        ja.box(card, "Streifen%d" % k, (1.5, 0.22, 0.07), (0, 0.42, 0.035), ja.m_glow(song, 3.0),
               0.0, 0.0)


def build(root):
    jc.table(root, lambda p: p.x > -jt.RAD + 1e-3 and p.y > -jt.RAD + 1e-3)
    flat = ja.empty(root, "Flach", (0, 0, 0))
    jt.body(flat, SPEC)
    jt.bubble_tubes(flat, SPEC)
    jt.gothic_ribs(flat, SPEC)
    jt.bend(flat, SPEC["rf"], SPEC["d"])
    jt.ring(root, SPEC)
    floor_circle(root, SPEC)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    cam, aim = jc.stage()
    bpy.ops.object.empty_add()
    root = bpy.context.active_object
    root.name = "kathedrale"
    build(root)
    jc.shoot(cam, aim, out, "kathedrale2_spieler", (-61, -87, 61), (-6, -6, 9), 40)
    jc.shoot(cam, aim, out, "kathedrale2_nah", (-39, -47, 28), (-3, -3, 10), 35)
    jc.shoot(cam, aim, out, "kathedrale2_oben", (-10, -40, 92), (-10, -8, 0), 45)
    jc.shoot(cam, aim, out, "kathedrale2_seite", (-58, -14, 22), (-6, -4, 8), 38)
    print("ok")
