"""Fumble: ein NEUER Datenträger für die MATERIAL-Karten statt der Kassette (2026-12-05).
  JETZT       - die Klavierlack-Kassette
  A · KRISTALL - Quarz-Speicherplatte: klarer Glasblock mit gefasten Ecken, im Inneren ein
                 gelasertes Punktgitter in Pink (5D-Speicher), ein feiner Innenrahmen, dunkler
                 Spiegelboden mit Roségold-Kante
  B · BARREN   - gegossener Roségold-Barren mit schrägen Flanken, Punzen und Prüfnummer,
                 das Netz in einer dunklen Email-Kartusche
Umriß, Netz-Feld und Dicke wie im Spiel (tools/blender_data_media_export.py).
Dazu je Variante die REIHE aller vier Träger (Lochkarte, Material, Runenstein, Service-Modul).

Aufruf: blender -b -P tools/blender_material_medium_variants.py -- <ausgabe-ordner>
"""
import bpy, math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_premium_media_variants as pm

em, led, dm = pm.em, pm.led, pm.dm
L, W, C, CT = em.L, em.W, em.C, pm.CT
PINK = pm.PINK
dm.HEX.setdefault("sonder", "#b39dff")
ROSE = pm.ROSE
mat = pm.mat
ASSET = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models",
                     "hardware")
CHAMFER = 0.1


def facet_outline(d=0.0, c=CHAMFER):
    hx, hy = L * 0.5 - d, W * 0.5 - d
    c = max(c - d * 0.4, 0.01)
    return [(-hx + c, -hy), (hx - c, -hy), (hx, -hy + c), (hx, hy - c), (hx - c, hy), (-hx + c, hy),
            (-hx, hy - c), (-hx, -hy + c)]


def frustum(name, pts_bottom, pts_top, z0, z1, material):
    """Ein Prisma mit kleinerer Oberseite (Barren-Flanken)."""
    n = len(pts_bottom)
    verts = [(x, y, z0) for x, y in pts_bottom] + [(x, y, z1) for x, y in pts_top]
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    faces += [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    return o


def glass(name, tint, alpha=0.22):
    m = mat(name, tint, 0.02, alpha=alpha, coat=1.0)
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["IOR"].default_value = 1.46
    p.inputs["Specular"].default_value = 0.9
    m.blend_method = "BLEND"
    m.use_backface_culling = True
    return m


# --- A · KRISTALL ---------------------------------------------------------------------------

def crystal():
    rose = mat("RoseKante", ROSE, 0.22, 0.1, metal=0.7)
    mirror = mat("Spiegel", (0.012, 0.01, 0.016), 0.05, coat=1.0, metal=0.4)
    em.quad_prism("Boden", facet_outline(0.002), 0.0, 0.006, mirror)
    edge = em.quad_prism("BodenKante", facet_outline(0.0), 0.0, 0.008, rose)
    led.cut(edge, em.quad_prism("SchnittBodenKante", facet_outline(0.012), -0.01, 0.02, rose))
    body = em.quad_prism("Kristall", facet_outline(0.004), 0.008, CT, glass("Quarz", (0.16, 0.13, 0.2), 0.32))
    pm.bevel(body, 0.012, 2)
    # Die polierte Facette fängt Licht: ein feiner Grat rings um die Oberkante.
    crest = em.quad_prism("Facette", facet_outline(0.006), CT - 0.002, CT + 0.0005,
                          mat("Facettenlicht", (1.0, 0.86, 0.94), 0.1, 0.35))
    led.cut(crest, em.quad_prism("SchnittFacette", facet_outline(0.016), 0.0, CT + 0.01, rose))
    # Gelasertes Punktgitter in drei Lagen, das Netz-Feld bleibt frei.
    rnd = random.Random(7)
    lit = [mat("Voxel%d" % k, PINK, 0.4, e) for k, e in enumerate((0.25, 0.45, 0.8))]
    for layer, z in enumerate((CT * 0.3, CT * 0.5, CT * 0.7)):
        for i in range(30):
            for j in range(20):
                x = -0.74 + i * 1.48 / 29 + (0.012 if layer == 1 else 0.0)
                y = -0.46 + j * 0.92 / 19 + (0.012 if layer == 2 else 0.0)
                if em.in_net(x, y, 0.03) or rnd.random() < 0.45:
                    continue
                em.box("Voxel_%d_%d_%d" % (layer, i, j), (0.009, 0.009, 0.004), (x, y, z), lit[layer])
    frame = em.quad_prism("Innenrahmen", facet_outline(0.05, 0.08), CT * 0.5, CT * 0.5 + 0.003,
                          mat("Rahmenlicht", PINK, 0.3, 0.6))
    led.cut(frame, em.quad_prism("SchnittRahmen", facet_outline(0.058, 0.075), 0.0, CT, rose))
    em.glyph("Gravur", "SiO2 · 5D", 0.5, -0.43, CT + 0.0012, 0.04, mat("GravurKristall", PINK, 0.4, 0.5))
    pm.tape_net(CT + 0.002)


# --- B · BARREN -----------------------------------------------------------------------------

def ingot():
    gold = pm.brushed("Rosegold", (1.0, 0.7, 0.58), 0.3, metal=0.6)
    top_in = 0.07
    frustum("Barren", facet_outline(0.002, 0.05), facet_outline(top_in, 0.05), 0.0, CT, gold)
    dark = mat("Email", (0.012, 0.008, 0.012), 0.3, coat=0.8)
    hall = mat("Punze", (0.14, 0.07, 0.06), 0.7, metal=0.3)
    z = CT
    # Punzen: Marke, Feingehalt, Prüfnummer, eingeschlagen in die Fläche.
    em.box("Kartusche", (0.42, 0.12, 0.003), (0.42, 0.36, z + 0.0005), dark, 0.02)
    em.glyph("Marke", "FUMBLE", 0.42, 0.355, z + 0.0022, 0.055, mat("MarkeRose", ROSE, 0.3, 0.3, metal=0.6))
    em.glyph("Feingehalt", "999,9", 0.42, -0.25, z + 0.001, 0.07, hall)
    em.glyph("Pruefnummer", "Nº 0417", 0.42, -0.37, z + 0.001, 0.045, hall)
    em.line("Prueflinie", z + 0.001, 0.2, -0.31, 0.64, -0.31, 0.006, mat("LinieBarren", PINK, 0.3, 0.8),
            0.0004)
    for k, (x, y) in enumerate(((0.69, 0.42), (0.69, -0.42), (-0.69, 0.42), (-0.69, -0.42))):
        dm.annulus(None, "Punzring%d" % k, x, y, z + 0.0008, 0.018, 0.026, hall, 24)
    pm.tape_net(z + 0.0035)


def lacquer():
    pm.cassette_lacquer()


VARIANTS = [("JETZT · KASSETTE", lacquer), ("A · KRISTALL", crystal), ("B · BARREN", ingot)]


# --- Die Reihe der vier Träger ---------------------------------------------------------------

def import_glb(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ASSET, name + ".glb"))
    for o in set(bpy.data.objects) - before:
        if o.type == "MESH":
            for m in o.data.materials:
                if m and m.name.split("_")[0].split(".")[0] in ("Kern", "Saum", "Druck"):
                    p = m.node_tree.nodes.get("Principled BSDF")
                    if p:
                        p.inputs["Emission"].default_value = p.inputs["Base Color"].default_value
                        p.inputs["Emission Strength"].default_value = 1.4


def simple_net(z, sort):
    lit = mat("NetzLicht_" + sort, dm.col(sort), 0.4, 1.2)
    ground = mat("NetzGrund_" + sort, (0.01, 0.01, 0.012), 0.5)
    for k, (x, y) in enumerate(em.CELLS):
        em.box("NetzRand%s%d" % (sort, k), (C * 0.92, C * 0.92, 0.002), (x, y, z), lit, C * 0.06)
        em.box("NetzZelle%s%d" % (sort, k), (C * 0.8, C * 0.8, 0.002), (x, y, z + 0.0012), ground, C * 0.05)


def punch():
    import_glb("data_punch_card")
    pm.punch_net(0.041 + 0.002)


def rune():
    import_glb("data_rune_stone")
    simple_net(0.131 + 0.002, "rune")


def module():
    import_glb("data_service_module")
    simple_net(0.076 + 0.002, "sonder")


def place(fn, x, y):
    before = set(bpy.data.objects)
    fn()
    for o in set(bpy.data.objects) - before:
        if o.name.startswith("Schnitt"):
            o.hide_render = True
        if o.parent is None:
            o.location.x += x
            o.location.y += y


def stage(width, height):
    cam, aim = dm.empty_stage()
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.eevee.taa_render_samples = 64
    scene.eevee.use_ssr = True
    scene.eevee.use_ssr_refraction = True
    return cam, aim


def shoot(cam, aim, out, name, target, eye, lens=None, ortho=None):
    aim.location = target
    cam.location = eye
    if ortho:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    else:
        cam.data.type = "PERSP"
        cam.data.lens = lens
    bpy.context.scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("gerendert", name)


def run(job, out):
    if job in ("vergleich_schraeg", "vergleich_oben"):
        cam, aim = stage(1800, 800)
        ink = mat("Titel", (0.8, 0.8, 0.8), 0.6, 0.6)
        for k, (title, fn) in enumerate(VARIANTS):
            x = (k - 1) * 1.95
            place(fn, x, 0.0)
            em.glyph("Titel%d" % k, title, x, -0.68, 0.002, 0.075, ink)
        if job == "vergleich_oben":
            shoot(cam, aim, out, job, (0, -0.08, 0), (0, -0.08, 12), ortho=6.0)
        else:
            shoot(cam, aim, out, job, (0, -0.15, 0), (0.2, -4.4, 3.0), lens=38)
        return
    if job.startswith("nah_"):
        cam, aim = stage(1600, 1000)
        fn = crystal if job == "nah_kristall" else ingot
        place(fn, 0, 0)
        shoot(cam, aim, out, job, (0.1, 0.0, 0.03), (0.9, -1.5, 1.1), lens=50)
        return
    # reihe_kristall / reihe_barren: alle vier Träger nebeneinander.
    cam, aim = stage(1800, 700)
    mid = crystal if job == "reihe_kristall" else ingot
    for k, fn in enumerate((punch, mid, rune, module)):
        place(fn, (k - 1.5) * 1.8, 0.0)
    shoot(cam, aim, out, job, (0, -0.05, 0), (0, -4.6, 5.0), lens=34)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    jobs = ["vergleich_schraeg", "vergleich_oben", "nah_kristall", "nah_barren", "reihe_kristall",
            "reihe_barren"]
    if len(argv) > 1:
        jobs = argv[1].split(",")
    for job in jobs:
        run(job, out)
    print("ok")
