"""Fumble: JUKEBOX A (KRONE) in der Ecke oben rechts des Tischs, drei Entwürfe (2026-12-04).
Die Wanne ist nachgebaut wie in TableBodyView (Profil am Innen-Umriß, Eckradius 17, Fassung NOIR).
  1 - DIAGONAL: die Jukebox steht schräg in der Ecke, die Reling stößt an ihre Wangen, Neon wie bisher
  2 - NOIR: dieselbe Lage, aber in der Fassung des Tischs (gesteppter Leder-Bogen, Messing, Bernstein)
  3 - RÜCKWAND: sie steht auf der hinteren Wand und schaut zum Spieler, das Wahl-Pult läuft um die Ecke

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_corner_variants.py -- <ausgabe-ordner>
Lokale Achsen: die innere Ecke ist (0, 0); X = Bild-rechts, Y = Bild-oben, Z = Höhe, Deck Z = 0.
Spiel: Welt-z = 77,17 + X, Welt-x = 26,8 + Y.
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_jukebox_arch_variants as ja

led, dm = ja.led, ja.dm
S = 4.0
RAD = 17.0
BACK_X = 26.8
CONTENT_X = -8.0  # rechter Rand des Inhalts (Welt-z 69,17)


def lin(c):
    return tuple(v ** 2.2 for v in c)


def m_table_lack():
    return led.mat("Tisch_Lack", lin((0.02, 0.02, 0.028)), 0.0, 0.08, clearcoat=1.0)


def m_gold():
    return led.mat("Tisch_Gold", lin((0.86, 0.64, 0.24)), 1.0, 0.25)


def m_deck():
    return led.mat("Tisch_Deck", lin((0.028, 0.111, 0.086)), 0.0, 0.55)


def m_dark():
    return led.mat("Tisch_Dunkel", lin((0.012, 0.012, 0.018)), 0.0, 0.8)


def textured(name, color, rough, scale, strength, turn=0.0):
    """Steppung bzw. Pyramiden: ein regelmäßiges Zellraster (Voronoi ohne Zufall) als Relief."""
    if name in led._mats:
        return led._mats[name]
    m = led.mat(name, color, 0.0, rough, clearcoat=0.3)
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = scale
    vor.inputs["Randomness"].default_value = 0.0
    turn_node = nt.nodes.new("ShaderNodeMapping")
    turn_node.inputs["Rotation"].default_value = (0.0, 0.0, turn)
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = strength
    nt.links.new(geo.outputs["Position"], turn_node.inputs["Vector"])
    nt.links.new(turn_node.outputs["Vector"], vor.inputs["Vector"])
    nt.links.new(vor.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


def m_leather():
    return textured("Tisch_Leder", lin((0.2, 0.06, 0.15)), 0.45, 0.55, 0.35, math.pi / 4)


def m_smoke():
    return textured("Tisch_Rauch", lin((0.075, 0.065, 0.095)), 0.3, 1.4, 0.5)


def m_light(c, e=3.0):
    return ja.m_glow(c, e)


LED = (0.12, 0.45, 0.55)
AMBER = (1.0, 0.66, 0.24)
VIOLET = (0.62, 0.3, 1.0)

# Das Profil der Wanne wie in TableBodyView._build_wall: (Versatz nach außen, Höhe), Material, gestaucht.
WALL = [
    ("LedLeiste", [0, 0, 0, 2.0, 0.3, 2.0], lambda: m_light(LED, 0.6), True, False),
    ("Pyramidenwand", [0.3, 2.0, 1.6, 8.6], m_smoke, True, False),
    ("Lichtlippe", [1.6, 8.6, 1.2, 8.9, 1.2, 9.3], lambda: m_light(AMBER, 3.0), True, False),
    ("Ablage", [1.2, 9.3, 1.2, 9.9, 5.6, 9.9], m_table_lack, True, True),
    ("Reling", [5.6, 9.9, 6.1, 11.5, 8.0, 12.2, 12.2, 12.2, 14.1, 11.3, 14.7, 9.4], m_leather, True,
     True),
    ("Keder", [14.7, 9.4, 15.1, 9.0, 14.7, 8.6], m_gold, True, True),
    ("Zarge", [14.7, 8.6, 14.2, -9.0], m_table_lack, True, False),
    ("Messingband", [14.2, -9.0, 14.5, -10.0, 14.0, -11.0], m_gold, False, False),
    ("Unterseite", [14.0, -11.0, 2.0, -12.0], m_dark, False, False),
]
SECTION = [(0, -12.0), (0, 0), (0, 2.0), (0.3, 2.0), (1.6, 8.6), (1.2, 8.9), (1.2, 9.9), (5.6, 9.9),
           (6.1, 11.5), (8.0, 12.2), (12.2, 12.2), (14.1, 11.3), (14.7, 9.4), (15.1, 9.0),
           (14.7, 8.6), (14.2, -9.0), (14.5, -10.0), (14.0, -11.0), (2.0, -12.0)]


def low(y):
    """Die Wand fällt zum Spieler hin ab (TableBodyView: smoothstep über Welt-x)."""
    x = BACK_X + y
    t = min(max((x + 37.1) / 46.7, 0.0), 1.0)
    return 0.5 + 0.5 * t * t * (3 - 2 * t)


def outline(run=55.0, step=1.0, arc_seg=36):
    """Innen-Umriß um die Ecke: hinten von links her, der Viertelbogen, rechts nach unten. (Punkt, Normale)"""
    pts = []
    x = -RAD - run
    while x < -RAD:
        pts.append((Vector((x, 0)), Vector((0, 1))))
        x += step
    for i in range(arc_seg + 1):
        a = math.pi / 2 - (math.pi / 2) * i / arc_seg
        n = Vector((math.cos(a), math.sin(a)))
        pts.append((Vector((-RAD, -RAD)) + n * RAD, n))
    y = -RAD - step
    while y > -RAD - run:
        pts.append((Vector((0, y)), Vector((1, 0))))
        y -= step
    return pts


def runs(pts, cut, deep=None):
    """Teilt den Umriß an den Punkten, die cut() wegnimmt; deep() prüft die Mitte der Reling."""
    out, cur = [], []
    for p in pts:
        if cut(p[0]) or (deep is not None and deep(p[0] + p[1] * 9.0)):
            if len(cur) > 1:
                out.append(cur)
            cur = []
        else:
            cur.append(p)
    if len(cur) > 1:
        out.append(cur)
    return out


def sweep(parent, name, run, profile, material, squash):
    pairs = [(profile[i], profile[i + 1]) for i in range(0, len(profile), 2)]
    verts, faces = [], []
    for p, n in run:
        f = low(p.y) if squash else 1.0
        for o, h in pairs:
            q = p + n * o
            verts.append((q.x, q.y, h * f if h > 0 else h))
    m = len(pairs)
    for i in range(len(run) - 1):
        for j in range(m - 1):
            a = i * m + j
            faces.append([a, a + 1, a + m + 1, a + m])
    return ja.mesh(parent, name, verts, faces, material)


def cap(parent, name, p, n, upper_only):
    f = low(p.y)
    sec = [(o, h) for o, h in SECTION if not upper_only or h >= 9.3]
    if upper_only:
        sec = [(1.2, 9.3)] + sec + [(14.7, 9.3)]
    verts = [((p + n * o).x, (p + n * o).y, h * f if h > 0 else h) for o, h in sec]
    return ja.mesh(parent, name, verts, [list(range(len(verts)))], m_table_lack(), False)


def table(root, cut, upper_cut=None, rail_cut=None, deep=None):
    """Die Wanne um die Ecke. cut nimmt die ganze Wand weg, upper_cut nur Ablage, Reling und Keder."""
    pts = outline()
    for name, prof, mat, squash, upper in WALL:
        c = (lambda p: cut(p) or (upper_cut is not None and upper_cut(p))) if upper else cut
        d = (lambda p: (deep is not None and deep(p)) or (upper_cut is not None and upper_cut(p)))             if upper else deep
        for k, run in enumerate(runs(pts, c, d)):
            sweep(root, "%s%d" % (name, k), run, prof, mat(), squash)
    for k, run in enumerate(runs(pts, cut, deep)):
        for end, (p, n) in enumerate((run[0], run[-1])):
            if cut(p - Vector((1, 0))) or cut(p + Vector((1, 0))) or cut(p - Vector((0, 1))) or \
                    cut(p + Vector((0, 1))):
                cap(root, "Stirn%d_%d" % (k, end), p, n, False)
    if upper_cut is not None:
        for k, run in enumerate(runs(pts, lambda p: cut(p) or upper_cut(p), upper_cut)):
            for end, (p, n) in enumerate((run[0], run[-1])):
                if upper_cut(p - Vector((1, 0))) or upper_cut(p + Vector((1, 0))):
                    cap(root, "StirnOben%d_%d" % (k, end), p, n, True)
    # Deck: die Anzeige, die goldene Layout-Linie, dazu der Rand des Inhalts (dünn, zur Orientierung)
    deck = [(p.x, p.y, 0.04) for p, n in pts]
    deck += [(-RAD - 55, -RAD - 55, 0.04)]
    ja.mesh(root, "Deck", deck, [list(range(len(deck)))], m_deck(), False)
    line = [(p - n * 1.5, p - n * 2.0) for p, n in pts]
    verts = [(a.x, a.y, 0.09) for a, b in line] + [(b.x, b.y, 0.09) for a, b in line]
    L = len(line)
    ja.mesh(root, "Layoutlinie", verts, [[i, i + 1, L + i + 1, L + i] for i in range(L - 1)],
            m_gold(), False)
    ja.box(root, "InhaltRand", (0.25, 60, 0.02), (CONTENT_X, -30, 0.06),
           m_light((0.3, 0.9, 0.6), 0.8))
    # Messingstange hinten, wie _build_back_rail
    xs = [x for x in range(-72, -16, 1) if rail_cut is None or not rail_cut(x)]
    segs, cur = [], [xs[0]]
    for a, b in zip(xs, xs[1:]):
        if b - a > 1:
            segs.append(cur)
            cur = []
        cur.append(b)
    segs.append(cur)
    for k, sg in enumerate(segs):
        if len(sg) < 2:
            continue
        ja.rod(root, "Stange%d" % k, (sg[0], 3.4, 10.7), (sg[-1], 3.4, 10.7), 0.45, m_gold())
        for j, x in enumerate(range(sg[0], sg[-1] + 1, 9)):
            ja.rod(root, "Stuetze%d_%d" % (k, j), (x, 3.4, 9.9), (x, 3.4, 10.7), 0.3, m_gold())


# --- die Jukebox ---------------------------------------------------------------------------
def cabinet(root, hw, top, depth, frame, outer, inner, crest, ring, outer_r=0.07):
    """ja.cabinet mit wählbarer Fassung (Rahmen, äußere und innere Röhre, Krone, Ringe)."""
    y0, y1 = -depth / 2, depth / 2
    band = 0.5
    for side in (-1, 1):
        x = side * (hw + band / 2)
        ja.box(root, "Wange%d" % side, (band, depth, top - ja.SUNK), (x, 0, (top + ja.SUNK) / 2),
               frame, 0.0, 0.04)
        for k, z in enumerate((0.3, top - 0.1)):
            ja.box(root, "Ring%d_%d" % (side, k), (band + 0.08, depth + 0.08, 0.12), (x, 0, z), ring,
                   0.0, 0.03)
    ja.arc_band(root, "KroneVorn", hw, hw + band, top, y0, y0 + 0.4, frame)
    ja.arc_band(root, "KroneHinten", hw, hw + band, top, y1 - 0.4, y1, frame)
    ja.arc_band(root, "Glasdach", hw + band - 0.06, hw + band - 0.03, top, y0 + 0.4, y1 - 0.4,
                ja.m_glass())
    ja.arch_plate(root, "Rueckwand", hw + band, ja.SUNK, top, y1, 0.08, ja.m_inside())
    ja.arch_plate(root, "Scheibe", hw, ja.SUNK, top, y0 + 0.05, 0.02, ja.m_glass())
    yf = y0 - 0.06
    ja.neon(root, "RoehreAussen", [(x, yf, z) for x, z in ja.arch_points(hw + band - 0.12, ja.SUNK,
                                                                         top)], outer_r, outer)
    ja.neon(root, "RoehreInnen", [(x, yf, z) for x, z in ja.arch_points(hw + 0.12, ja.SUNK, top)],
            0.06, inner)
    r = hw + band + 0.18
    ja.neon(root, "Krone", [(math.cos(a) * r, yf, top + math.sin(a) * r)
                            for a in [math.radians(65 + 50 * i / 16) for i in range(17)]], 0.05,
            crest)
    ja.rod(root, "Spitze", (0, yf, top + hw + band), (0, yf, top + hw + band + 0.35), 0.06, ring)


def mechanism(root):
    ja.spokes_vertical(root, 0, 0.15, 0.05, 0.75, 8, (0,))
    ja.record(root, "Gewaehlt", (0, -0.85, 2.2), (math.pi / 2, 0, 0), 0)
    ja.halo(root, "Halo", (0, -0.8, 2.2), (math.pi / 2, 0, 0), ja.GOLD)
    ja.rod(root, "Hubarm", (0, 0.15, 1.45), (0, -0.82, 2.2), 0.035, ja.m_chrome())


HW, TOP, DEPTH = 1.55, 1.6, 3.0
HALF_W = (HW + 0.5) * S
HALF_D = DEPTH / 2 * S


def jukebox(parent, loc, yaw, base_z, dress):
    root = ja.empty(parent, "Jukebox", (loc[0], loc[1], base_z), (0, 0, yaw))
    root.scale = (S, S, S)
    cabinet(root, HW, TOP, DEPTH, *dress)
    mechanism(root)
    return root


def footprint(loc, yaw, front=0.0, margin=0.3, half_w=None):
    """Grundriß der Jukebox (samt Pult nach vorn) als Test für den Umriß."""
    c, s = math.cos(yaw), math.sin(yaw)

    def inside(p):
        d = p - Vector(loc)
        u = d.x * c + d.y * s
        v = -d.x * s + d.y * c
        return abs(u) <= (HALF_W if half_w is None else half_w) + margin and -HALF_D - front - margin <= v <= HALF_D + margin
    return inside


NEON = (ja.m_lack(), ja.m_glow(ja.PINK, 4.0), ja.m_glow(ja.CYAN, 4.0), ja.m_glow(ja.GOLD, 4.0),
        ja.m_chrome())


def noir():
    return (m_leather(), m_gold(), m_light(AMBER, 3.6), m_light(AMBER, 3.6), m_gold(), 0.11)


def lacquer_brass():
    return (m_table_lack(), ja.m_glow(ja.PINK, 4.0), ja.m_glow(ja.CYAN, 4.0), m_gold(), m_gold())


# --- 1 · DIAGONAL / 2 · NOIR ---------------------------------------------------------------
DIAG_YAW = -math.pi / 4
_mid = Vector((-RAD, -RAD)) + Vector((1, 1)).normalized() * RAD
DIAG_LOC = tuple(_mid + Vector((1, 1)).normalized() * (HALF_D - 1.2))


def build_diagonal(root, dress):
    table(root, footprint(DIAG_LOC, DIAG_YAW, margin=-0.6),
          deep=footprint(DIAG_LOC, DIAG_YAW, margin=0.0, half_w=HW * S))
    jb = jukebox(root, DIAG_LOC, DIAG_YAW, 0.0, dress)
    ja.menu(jb, -DEPTH / 2 - 0.45, 2 * HW + 0.6)


def build_1(root):
    build_diagonal(root, NEON)


def build_2(root):
    build_diagonal(root, noir())


# --- 3 · RÜCKWAND --------------------------------------------------------------------------
BACK_LOC = (-RAD - HALF_W - 1.5, HALF_D + 2.0)


def curved_menu(root, n=8):
    """Das Wahl-Pult liegt als Bogen auf der Ablage der Eckrundung: je Song eine Karte und eine Taste."""
    c = Vector((-RAD, -RAD))
    r0, r1 = RAD + 1.3, RAD + 5.5
    z = 9.9 * low(-RAD) + 0.01
    segs = 40
    verts, faces = [], []
    for i in range(segs + 1):
        a = math.radians(85 - 80 * i / segs)
        for r in (r0, r1):
            verts.append((c.x + math.cos(a) * r, c.y + math.sin(a) * r, z))
    for i in range(segs):
        faces.append([2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2])
    ja.mesh(root, "PultBogen", verts, faces, ja.m_dark(), False)
    ja.neon(root, "PultSaumInnen", [(c.x + math.cos(math.radians(85 - 80 * i / segs)) * r0,
                                     c.y + math.sin(math.radians(85 - 80 * i / segs)) * r0, z + 0.1)
                                    for i in range(segs + 1)], 0.1, ja.m_glow(ja.CYAN, 3.0))
    for k in range(n):
        a = math.radians(80 - 70 * k / (n - 1))
        d = Vector((math.cos(a), math.sin(a)))
        card = ja.empty(root, "Wahl%d" % k, (c.x + d.x * (r0 + r1) / 2, c.y + d.y * (r0 + r1) / 2, z),
                        (0, 0, a - math.pi / 2))
        ja.box(card, "Titel%d" % k, (2.4, 1.6, 0.08), (0, 0.8, 0.05),
               ja.m_glow((0.95, 0.9, 0.8), 0.9), 0.08, 0.0)
        ja.box(card, "Streifen%d" % k, (2.4, 0.3, 0.09), (0, 1.45, 0.06),
               ja.m_glow(ja.SONGS[k], 3.0), 0.0, 0.0)
        dm.cyl(card, "Taste%d" % k, 0.45, 0.2, (0, -0.9, 0.1), ja.m_glow(ja.SONGS[k], 2.6), 24)


def build_3(root):
    upper = footprint(BACK_LOC, 0.0)
    table(root, lambda p: False, upper, lambda x: abs(x - BACK_LOC[0]) <= HALF_W + 0.5)
    jukebox(root, BACK_LOC, 0.0, 9.9 * low(0.0), lacquer_brass())
    curved_menu(root)


VARIANTS = [("1_diagonal", build_1, (-9.0, -9.0, 7.0)), ("2_noir", build_2, (-9.0, -9.0, 7.0)),
            ("3_rueckwand", build_3, (-16.0, -4.0, 12.0))]


def stage():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x, s.render.resolution_y = 1600, 1000
    s.eevee.taa_render_samples = 48
    s.eevee.use_bloom = True
    s.eevee.bloom_threshold = 1.0
    s.eevee.bloom_intensity = 0.06
    s.eevee.use_ssr = True
    s.view_settings.view_transform = "Filmic"
    s.view_settings.look = "Medium High Contrast"
    w = s.world or bpy.data.worlds.new("Welt")
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.004, 0.003, 0.007, 1)
    for name, loc, size, power in (("Oben", (-25, -25, 70), 90, 120000),
                                   ("Spieler", (-40, -90, 40), 60, 60000)):
        bpy.ops.object.light_add(type="AREA", location=loc)
        l = bpy.context.active_object
        l.name = name
        l.data.size = size
        l.data.energy = power
        l.rotation_euler = (Vector((-10, -10, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.ops.mesh.primitive_plane_add(size=600, location=(0, 0, -40))
    bpy.context.active_object.data.materials.append(
        led.mat("Teppich", lin((0.075, 0.025, 0.08)), 0.0, 0.9))
    bpy.ops.object.camera_add()
    cam = bpy.context.active_object
    s.camera = cam
    bpy.ops.object.empty_add()
    aim = bpy.context.active_object
    t = cam.constraints.new("TRACK_TO")
    t.target = aim
    t.track_axis = "TRACK_NEGATIVE_Z"
    t.up_axis = "UP_Y"
    return cam, aim


def shoot(cam, aim, out, name, loc, target, lens):
    cam.location = loc
    aim.location = target
    cam.data.lens = lens
    cam.data.clip_end = 1000
    bpy.context.scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("gerendert", name)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    for key, fn, (ax, ay, az) in VARIANTS:
        cam, aim = stage()
        bpy.ops.object.empty_add()
        root = bpy.context.active_object
        root.name = key
        fn(root)
        shoot(cam, aim, out, "ecke_%s_spieler" % key, (ax - 30, ay - 62, 46), (ax, ay, az), 40)
        shoot(cam, aim, out, "ecke_%s_nah" % key, (ax - 16, ay - 30, 22), (ax, ay, az), 40)
        shoot(cam, aim, out, "ecke_%s_oben" % key, (ax - 6, ay - 34, 88), (ax - 6, ay - 4, 0), 45)
    print("ok")
