"""Fumble: ENTWURF - der Topf unter dem GLASBODEN der Grube, verfeinert (2026-12-17, docs/plan_apparate_und_topf.md).
Die Ware liegt auf einer Plattform dicht unter dem Glas; je voller, desto tiefer steht sie. Geteilte Plattform = Falltür.
Zustände: leer, erste, mitte, voll, auszahlen, fumble. Bilder durchsichtig, topf_glas_sheet.py setzt sie ins Spielbild.
Aufruf: blender -b -P tools/blender_topf_glasboden.py -- <ausgabe-ordner> [zustand,...]
"""
import bpy, math, os, random, sys
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_topf_variants as tv

W, D, G = 26.4, 13.2, -0.85          # Grubenboden, so tief versenkt wie im Spiel
MITTE = {"1": 11, "5": 5, "25": 2, "100": 1, "energie": 9, "muenze": 3, "riegel": 1, "riegel2": 1, "modul": 1}
# Zustand: Tiefe der Plattform unter dem Glas, Ware
STATES = {
    "leer": (1.7, {}),
    "erste": (1.8, {"1": 3}),
    "mitte": (2.2, MITTE),
    "voll": (5.4, {"1": 34, "5": 52, "25": 62, "100": 46, "energie": 34, "muenze": 13, "riegel": 4, "riegel2": 4, "modul": 7}),
    "auszahlen": (2.2, MITTE),
    "fumble": (2.2, MITTE),
}


def platform(z, open_deg=0.0, alarm=False):
    """Zwei Hälften mit Naht in der Mitte; am Rand angeschlagen, klappen sie nach unten weg."""
    plate = tv.mat("Platte", "#39435c", 0.35, 0.5, 0.05)
    line = tv.lamp("#ff4d5e", 2.2) if alarm else tv.mat("Naht", "#d9a441", 0.4, 0.4, 0.5)
    for s in (-1, 1):
        parts = [(tv.cube(W / 2 - 0.06, D, 0.3, -s * W / 4, 0, -0.15), plate),
                 (tv.cube(0.16, D - 0.4, 0.02, -s * (W / 2 - 0.2), 0, 0.011), line)]
        parts += [(tv.cube(W / 2 - 2.4, 0.07, 0.02, -s * W / 4, y, 0.011), tv.dark()) for y in (-D / 4, 0, D / 4)]
        parts += [(tv.cyl(0.22, 0.05, 0.02, 16, -s * x, y), tv.steel()) for x in (1.0, W / 2 - 1.1) for y in (-D / 2 + 1, D / 2 - 1)]
        tv.add("Klappe", tv.mesh_from("Klappe", parts), (s * W / 2, 0, z), (0, -s * math.radians(open_deg), 0))


def chamber(depth, alarm=False):
    hole = tv.rrect(W, D, 0.4)
    tv.loft("Tisch", [tv.at(hole, 0, 0, G), [(150 * math.cos(math.atan2(y, x)), 150 * math.sin(math.atan2(y, x)), G) for x, y in hole]], tv.holdout())
    tv.loft("Kammer", [tv.at(hole, 0, 0, G), tv.at(hole, 0, 0, G - depth)], tv.wall())
    col = "#ff4d5e" if alarm else "#ffd319"
    for k in range(int(depth / 1.3) + 1):
        inner = tv.rrect(W - 0.06, D - 0.06, 0.4)
        z = G - 0.5 - 1.3 * k
        if z > G - depth:
            tv.loft("Ring", [tv.at(inner, 0, 0, z), tv.at(inner, 0, 0, z - 0.09)], tv.lamp(col, 1.6 if alarm else 0.9))


def walls():
    for s in (-1, 1):
        tv.box("W", 0.4, D + 1, 40, s * (W / 2 + 0.2), 0, 8, tv.dark(), solid=True).hide_render = True
        tv.box("W", W + 1, 0.4, 40, 0, s * (D / 2 + 0.2), 8, tv.dark(), solid=True).hide_render = True


def fall(objs, frames):
    """Zweiter Lauf: der Boden ist weg, die Ware fällt ein Stück."""
    bpy.ops.object.select_all(action="DESELECT")
    rnd = random.Random(2)
    for o in objs:
        bpy.context.view_layer.objects.active = o
        bpy.ops.rigidbody.object_add(type="ACTIVE")
        o.rigid_body.collision_shape = "CONVEX_HULL"
    sc = bpy.context.scene
    sc.rigidbody_world.point_cache.frame_end = frames
    for f in range(1, frames + 1):
        sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    still = [o.evaluated_get(dg).matrix_world.copy() for o in objs]
    for o in objs:
        o.select_set(True)
    bpy.ops.rigidbody.objects_remove()
    for o, m in zip(objs, still):
        spin = Matrix.Rotation(rnd.uniform(-0.9, 0.9), 4, "X") @ Matrix.Rotation(rnd.uniform(-0.9, 0.9), 4, "Y")
        o.matrix_world = Matrix.Translation(m.to_translation() + tv.Vector((0, 0, rnd.uniform(-1.6, 0.4)))) @ spin @ m.to_quaternion().to_matrix().to_4x4()


def build(state):
    depth, load = STATES[state]
    floor = G - depth
    wide = (10.6, -4.4, 3.6) if state == "voll" else (4.6, -3.0, 1.2) if len(load) > 2 else (3.0, -2.2, 0.6)   # wenig Ware liegt als Haufen unter der freien Mitte
    objs = []
    if load:
        walls()
        solid = tv.box("Boden", W, D, 0.4, 0, 0, floor - 0.2, tv.dark(), solid=True)
        solid.hide_render = True
        step = 0.07 if state == "voll" else 0.16
        objs = tv.drop(load, lambda i, r, n: (r.uniform(-wide[0], wide[0]) * (0.82 if n.startswith("riegel") else 1), r.uniform(wide[1], wide[2]), floor + 1.0 + i * step),
                       200, 11)
    if state == "fumble":
        fall(objs, 13)
        chamber(11.0, True)
        platform(floor, 68.0, True)
    elif state == "auszahlen":
        rise = depth + 0.55
        for o in objs:
            o.location.z += rise
        chamber(depth)
        platform(floor + rise)
        edge, pane = tv.lamp("#8fe9ff", 1.8), tv.mat("Scheibe", "#9fd8ff", 0, 0.05, 0.25, 0.3)
        for s in (-1, 1):
            x = s * (W / 2 - 0.55)
            tv.box("Scheibe", 1.1, D - 0.1, 0.12, x, 0, G + 0.62, pane)
            tv.box("Scheibenkante", 0.1, D - 0.1, 0.16, x - s * 0.55, 0, G + 0.62, edge)
    else:
        chamber(depth)
        platform(floor)


def render(state, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    tv.MATS.clear()
    tv.MESHES.clear()
    tv.FONT = bpy.data.fonts.load(tv.FONT_PATH)
    sc = bpy.context.scene
    sc.render.engine, sc.render.film_transparent = "BLENDER_EEVEE", True
    sc.view_settings.view_transform = "Standard"
    e = sc.eevee
    e.taa_render_samples, e.use_gtao, e.gtao_distance, e.gtao_factor = 48, True, 2.0, 1.4
    e.use_bloom, e.bloom_intensity, e.bloom_threshold = True, 0.03, 1.2
    bpy.ops.rigidbody.world_add()
    sc.gravity = (0, 0, -30)
    tv.lights()
    build(state)
    cam = bpy.data.objects.new("K", bpy.data.cameras.new("K"))
    bpy.context.collection.objects.link(cam)
    sc.camera = cam
    cam.data.sensor_fit, cam.data.clip_end = "VERTICAL", 400
    cam.data.angle = math.radians(75)
    pos, pitch = tv.VIEWS["grube"]
    cam.location, cam.rotation_euler = pos, (math.radians(pitch), 0, 0)
    sc.render.resolution_x, sc.render.resolution_y = 3000, 1688
    sc.render.filepath = os.path.join(out, "glas_%s.png" % state)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    for key in STATES:
        if not tv.ONLY or key in tv.ONLY:
            render(key, tv.OUT)
    print("ok")
