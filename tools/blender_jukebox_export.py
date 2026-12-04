"""Fumble: exportiert die KATHEDRALE (Runde 4, Trommel am Boden) als glb für das Spiel.
Ohne Tisch; Ursprung = die scharfe Innenecke der Wanne, X = Bild-rechts, Y = Bild-oben.
Die festen Teile verschmelzen je Material; beweglich bleiben `Trommel` (mit `Platte<k>`),
`Spieler` (mit `Laeuft`), je Song `Taste<k>`/`TasteRand<k>` und die Karte `Wahl<k>`.

Aufruf (kopflos):
  blender -b -P tools/blender_jukebox_export.py -- <scratch-ordner> assets/models/hardware/jukebox.glb
"""
import bpy, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_jukebox_kathedrale3 as k3

jt, ja = k3.jt, k3.ja
## So viele Tasten liegen am Bühnenrand; je Taste ein Platz in der Trommel.
SONG_SLOTS = 13


def owner(o):
    """Der Knoten, unter dem ein Netz verschmilzt; None = es bleibt allein (die Tasten)."""
    names = []
    p = o
    while p is not None and p.name != "kathedrale":
        names.append(p.name)
        p = p.parent
    for name in names:
        if name.startswith("Platte") and "_" not in name:
            return bpy.data.objects[name]
    for wanted in ("Laeuft", "Trommel", "Spieler"):
        if wanted in names:
            return bpy.data.objects[wanted]
    top = names[-1] if names else o.name
    if top.startswith("Taste") and not top.startswith("TasteRand"):
        return None
    if top.startswith("Wahl"):
        return bpy.data.objects[top]
    return bpy.data.objects["kathedrale"]


def main():
    # Das erste Argument ist ein Ordner: blender_card_cassette_led legt ihn beim Import an.
    out = sys.argv[sys.argv.index("--") + 2]
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    bpy.ops.object.empty_add()
    root = bpy.context.active_object
    root.name = "kathedrale"
    flat = ja.empty(root, "Flach", (0, 0, 0))
    k3.body(flat)
    jt.bend(flat, k3.RF, k3.D)
    k3.apse(root)
    k3.drum(root, slots=SONG_SLOTS)
    k3.stage_keys(root)
    # Den Tonarm baut das Spiel selbst: er hebt ab und schwenkt beim Plattenwechsel.
    for o in list(bpy.data.objects):
        if o.type == "LIGHT" or o.name == "Tonarm":
            bpy.data.objects.remove(o)
    # Kurven und Modifikatoren werden Netze.
    for o in [o for o in bpy.data.objects if o.type in ("CURVE", "MESH")]:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.convert(target="MESH")
    # Je Besitzer und Material EIN Netz.
    groups = {}
    for o in bpy.data.objects:
        if o.type != "MESH" or not o.data.materials:
            continue
        host = owner(o)
        if host is not None:
            groups.setdefault((host.name, o.data.materials[0].name), []).append(o)
    for (host_name, name), objs in groups.items():
        host = bpy.data.objects[host_name]
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        merged = bpy.context.active_object
        merged.name = "%s_%s" % (host_name if host_name != "kathedrale" else "Fest", name)
        mw = merged.matrix_world.copy()
        merged.parent = host
        merged.matrix_world = mw
    for _ in range(4):
        for o in [o for o in bpy.data.objects if o.type == "EMPTY" and not o.children]:
            bpy.data.objects.remove(o)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True,
                              export_lights=False, export_cameras=False)
    print("ok", len(bpy.data.objects))


main()
