"""Fumble: ENTWURF Runde 3 - der Paket-Platz als GERÄT mit klarer Mechanik (2026-12-07).
Drei Fassungen, je eine Folge aus der steilen Hub-Kamera:
  A rolltor    festes Gerät: Kopfteil mit schrägem Schirm, ein Rolltor fährt über die
               Wanne, darunter wird nachgefüllt (Hubboden), kein Loch im Tisch
  B schublade  festes Gerät: die Wanne ist eine Schublade, sie fährt unter das Kopfteil
               ein und mit neuer Ware wieder aus
  C aufzug     das ganze Gerät sinkt senkrecht in einen passgenauen Schacht, eine Iris
               schließt den Tisch, das neue steigt
Aufruf: blender -b -P tools/blender_shop_place_mech.py -- <ausgabe-ordner> [a,b,c]
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_place_variants as sv
import blender_shop_hood_refine as hr
import blender_card_box as box
import blender_chip_screens as cs

dm, led = sv.dm, sv.led
W = 7.4                  # Breite (Bild-rechts)
BAY_D = 4.5              # Wanne (Bild-oben)
HEAD_D = 2.1             # Kopfteil dahinter
D = BAY_D + HEAD_D
BAY_Y = -D * 0.5 + BAY_D * 0.5          # Mitte der Wanne
HEAD_Y = D * 0.5 - HEAD_D * 0.5
WELL = 1.4               # Tiefe der Wanne unter dem Tisch
SLOPE = 30.0             # Schirm-Neigung über der Waagerechten
HEAD_FRONT = 0.42        # Front des Kopfteils: darunter der Schlitz
HEAD_H = HEAD_FRONT + HEAD_D * math.tan(math.radians(SLOPE))
SPOTS = [((c - 1) * 9.1, (0.5 - r) * 7.6) for r in range(2) for c in range(3)]
OFFERS = hr.OFFERS
NEXT = ("card", "#ff79c6", "Material-Paket", 3, "Royal", 41, "offen")


def m_brass():
    return sv.m_brass()


def m_bed():
    return led.mat("Maschinenbett", (0.03, 0.034, 0.05), 0.6, 0.4)


def m_slat():
    return led.mat("Lamelle", (0.18, 0.19, 0.22), 1.0, 0.32)


def tub(r, tint, lit=True):
    """Die Wanne: Lack-Kragen mit Messingkante über dem Tisch, Wände bis zum Hubboden."""
    sv.ring(r, "Kragen", 0, BAY_Y, 0.0, (W, BAY_D), (W - 0.7, BAY_D - 0.7), 0.16, hr.m_satin())
    sv.ring(r, "Messing", 0, BAY_Y, 0.16, (W - 0.62, BAY_D - 0.62), (W - 0.7, BAY_D - 0.7), 0.03, m_brass())
    sv.ring(r, "Wand", 0, BAY_Y, -WELL, (W - 0.7, BAY_D - 0.7), (W - 0.86, BAY_D - 0.86), WELL, m_bed())
    # Führungsschienen der Hubplatte an beiden Seitenwänden.
    cs.boxes(r, "Schiene", [(s * (W * 0.5 - 0.47), BAY_Y, -WELL * 0.5, 0.06, 0.3, WELL) for s in (-1, 1)],
             cs.m_steel())
    # Nase mit Lichtkante und Zustandslampe.
    cs.boxes(r, "Nase", [(0, -D * 0.5 + 0.08, 0.1, W - 0.4, 0.16, 0.2)], cs.m_steel())
    cs.boxes(r, "Lichtkante", [(-0.6, -D * 0.5, 0.1, W - 2.4, 0.03, 0.07)],
             sv.glow(tint, 3.0) if lit else sv.m_dark())
    dm.cyl(r, "Lampe", 0.13, 0.06, (W * 0.5 - 0.8, -D * 0.5 - 0.01, 0.1),
           sv.glow("#5dff9a", 4.0) if lit else sv.m_dark(), 24).rotation_euler = (math.radians(90), 0, 0)


def lift_floor(r, o, z, show_pack=True):
    """Der Hubboden in der Wanne, darauf das Paket."""
    led.rounded_box(r, "Hubboden", (W - 0.9, BAY_D - 0.9, 0.12), (0, BAY_Y, z - 0.06), hr.m_rubber(), 0.1, 0.02)
    if show_pack:
        sv.pack(r, o, 0, BAY_Y, z)


def screen(r, o, origin_y, base_z, depth, mode="offer"):
    """Der schräge Schirm des Kopfteils: Fläche von der Vorderkante nach hinten oben."""
    tint = o[1]
    slope = math.radians(SLOPE)
    length = depth / math.cos(slope)
    fr = box.frame((0, origin_y, base_z), (1, 0, 0), (0, math.cos(slope), math.sin(slope)))
    o_, u, v, n = fr
    mid = o_ + v * (length * 0.5)
    glass = led.rounded_box(r, "Schirm", (W - 0.6, length - 0.2, 0.02), (0, 0, 0), sv.glow("#0d1124", 1.0), 0.05, 0.0)
    glass.rotation_euler = (slope, 0, 0)
    glass.location = mid + n * 0.005
    face = (o_ + n * 0.02, u, v, n)
    if mode == "offer":
        sv.text(r, sv.word_of(o), face, -W * 0.5 + 0.55, length - 0.62, 0.78, sv.glow(tint, 5.0), "LEFT")
        sv.text(r, "%der Paket" % o[3], face, -W * 0.5 + 0.55, 0.42, 0.36, sv.glow("#c9d2ec", 2.2), "LEFT")
        sv.text(r, "$%d" % o[5], face, W * 0.5 - 0.55, 0.52, 0.72, sv.glow(sv.MONEY, 4.5), "RIGHT")
    elif mode == "busy":
        sv.text(r, "NACHSCHUB", face, 0, length * 0.55, 0.6, sv.glow("#7fd8ff", 2.5))
    elif mode == "sold":
        sv.text(r, "VERKAUFT", face, 0, length * 0.5, 0.6, sv.glow("#8a90a8", 1.2))


def head(r, o, mode="offer", slot=True):
    """Kopfteil hinten: Lack-Körper, vorn die Front mit Schlitz, oben der schräge Schirm."""
    y0 = D * 0.5 - HEAD_D
    rise = HEAD_D * math.tan(math.radians(SLOPE))
    front_h = HEAD_H - rise
    # Körper als Keil: Front niedrig, hinten hoch.
    verts = [(-W * 0.5, y0, 0), (W * 0.5, y0, 0), (W * 0.5, D * 0.5, 0), (-W * 0.5, D * 0.5, 0),
             (-W * 0.5, y0, front_h), (W * 0.5, y0, front_h), (W * 0.5, D * 0.5, HEAD_H), (-W * 0.5, D * 0.5, HEAD_H)]
    faces = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    mesh = bpy.data.meshes.new("Kopf")
    mesh.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new("Kopf", mesh)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(sv.m_lack())
    ob.parent = r
    cs.boxes(r, "Kopfkante", [(0, y0 - 0.01, front_h - 0.03, W, 0.04, 0.06)], m_brass())
    if slot:
        cs.boxes(r, "Schlitz", [(0, y0 - 0.005, 0.12, W - 0.9, 0.02, 0.16)], sv.m_dark())
    screen(r, o, y0, front_h + 0.01, HEAD_D, mode)
    return y0


def place_rolltor(r, o, shut=0.0, floor=0.0, mode="offer"):
    tub(r, o[1], mode == "offer")
    lift_floor(r, o, -0.02 - floor * (WELL - 0.2), mode != "sold" and floor < 0.95)
    y0 = head(r, o, mode)
    # Rolltor: Lamellen aus dem Schlitz über die Wanne, in den Schienen auf dem Kragen.
    reach = shut * (BAY_D - 0.35)
    n = int(reach / 0.32)
    cs.boxes(r, "Rolltor", [(0, y0 - 0.16 - k * 0.32, 0.24, W - 0.55, 0.29, 0.05) for k in range(n)], m_slat())
    cs.boxes(r, "Torschiene", [(s * (W * 0.5 - 0.22), BAY_Y, 0.2, 0.14, BAY_D - 0.2, 0.06) for s in (-1, 1)],
             cs.m_steel())
    if n:
        cs.boxes(r, "Torgriff", [(0, y0 - 0.16 - (n - 1) * 0.32 - 0.15, 0.27, W - 1.2, 0.06, 0.06)],
                 sv.glow(o[1], 2.0))


def place_schublade(r, o, out=1.0, mode="offer"):
    # Bett: die Wanne ist leer, nur Schienen und Boden; die Schublade fährt darin.
    sv.ring(r, "Kragen", 0, BAY_Y, 0.0, (W, BAY_D), (W - 0.5, BAY_D - 0.5), 0.12, hr.m_satin())
    cs.boxes(r, "Bett", [(0, BAY_Y, -0.6, W - 0.5, BAY_D - 0.5, 0.05)], m_bed())
    cs.boxes(r, "Laufschiene", [(s * (W * 0.5 - 0.6), BAY_Y + 0.3, -0.55, 0.12, BAY_D + 0.4, 0.06) for s in (-1, 1)],
             cs.m_steel())
    y0 = head(r, o, mode)
    # Die Schublade: Kasten mit Nase, gleitet nach hinten unter das Kopfteil.
    sh = BAY_D * (1.0 - out)
    dr = cs.root("Schublade")
    dr.parent = r
    sv.ring(dr, "Kasten", 0, 0, -0.52, (W - 0.6, BAY_D - 0.6), (W - 0.9, BAY_D - 0.9), 0.62, hr.m_satin())
    cs.boxes(dr, "Boden", [(0, 0, -0.5, W - 0.9, BAY_D - 0.9, 0.04)], hr.m_rubber())
    cs.boxes(dr, "Nase", [(0, -(BAY_D - 0.6) * 0.5 - 0.1, 0.0, W - 0.6, 0.22, 0.36)], cs.m_steel())
    cs.boxes(dr, "Griff", [(0, -(BAY_D - 0.6) * 0.5 - 0.23, 0.04, W - 2.6, 0.05, 0.08)],
             sv.glow(o[1], 2.4) if mode == "offer" else sv.m_dark())
    if mode != "sold" and out > 0.0:
        sv.pack(dr, o, 0, 0, -0.47)
    dr.location = (0, BAY_Y + sh, -0.2 * (1.0 - out))
    # Die Lampe sitzt fest an der Kragenfront.
    dm.cyl(r, "Lampe", 0.13, 0.06, (W * 0.5 - 0.6, -D * 0.5 - 0.01, 0.06),
           sv.glow("#5dff9a", 4.0) if mode == "offer" else sv.m_dark(), 24).rotation_euler = (math.radians(90), 0, 0)


def place_aufzug(r, o, mode="offer"):
    tub(r, o[1], mode == "offer")
    lift_floor(r, o, -0.02, mode != "sold")
    head(r, o, mode, slot=False)
    # Sockel unter dem Gerät: die Hubplatte, die mitfährt.
    cs.boxes(r, "Hubsockel", [(0, 0, -WELL - 0.3, W, D, 0.6)], m_bed())


def shaft(x, y, iris):
    """Passgenauer Schacht mit Lichtsaum; die Iris aus zwei Platten schließt bündig."""
    r = cs.root("Schacht")
    wall = 0.06
    cs.boxes(r, "Wand", cs.ring_items(0, 0, W + 0.12, D + 0.12, W, D, -4.0, 8.0), sv.m_pit())
    sv.ring(r, "Saum", 0, 0, -0.35, (W + 0.02, D + 0.02), (W - 0.05, D - 0.05), 0.04, sv.glow("#7fd8ff", 2.0))
    half = iris * W * 0.5
    if half > 0.01:
        for s in (-1, 1):
            cs.boxes(r, "Iris", [(s * (W * 0.5 - half * 0.5), 0, -0.04, half, D, 0.06)], sv.m_page())
            cs.boxes(r, "IrisKante", [(s * (W * 0.5 - half), 0, -0.01, 0.05, D, 0.02)], sv.glow("#7fd8ff", 2.5))
    r.location = (x, y, 0)


def build(name, k):
    """Bild k einer Folge: 0 Angebot, 1 schließt, 2 zu/unten, 3 neues Angebot."""
    for i, (x, y) in enumerate(SPOTS):
        o = OFFERS[i]
        o = (o[0], o[1], o[2], o[3], o[4], o[5], "offen")
        swap = i == 4
        cur = NEXT if (swap and k == 3) else o
        mode = "sold" if i == 2 else "offer"
        r = cs.root("Platz")
        z = 0.0
        if name == "a_rolltor":
            if swap:
                place_rolltor(r, cur, (0.0, 0.55, 1.0, 0.0)[k], (0.0, 0.0, 1.0, 0.0)[k],
                              ("offer", "offer", "busy", "offer")[k])
            else:
                place_rolltor(r, cur, 1.0 if mode == "sold" else 0.0, 0.0, mode)
        elif name == "b_schublade":
            if swap:
                place_schublade(r, cur, (1.0, 0.45, 0.0, 1.0)[k], ("offer", "offer", "busy", "offer")[k])
            else:
                place_schublade(r, cur, 0.0 if mode == "sold" else 1.0, mode)
        else:
            if swap:
                z = (0.0, -1.6, -4.5, 0.0)[k]
                shaft(x, y, (0.0, 0.0, 1.0, 0.0)[k] if k != 1 else 0.0)
            place_aufzug(r, cur, mode)
        r.location = (x, y, z)


def clear():
    doomed = set()
    for ob in bpy.data.objects:
        if ob.name.startswith(("Platz", "Schacht")):
            doomed.add(ob)
            doomed.update(ob.children_recursive)
    for ob in doomed:
        bpy.data.objects.remove(ob, do_unlink=True)


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else ["a", "b", "c"]
    names = [n for n in ("a_rolltor", "b_schublade", "c_aufzug") if n[0] in only]
    for name in names:
        cam, aim, scene = sv.setup()
        if name == "c_aufzug":
            sv.W, sv.D = W, D
            sv.deck(SPOTS)
        else:
            sv.W, sv.D = W - 0.7, BAY_D - 0.7
            sv.deck([(x, y + BAY_Y) for x, y in SPOTS])
        for k in range(4):
            clear()
            build(name, k)
            # Steile Hub-Kamera (etwa 70 Grad), Mitte der Fläche.
            sv.shoot(cam, aim, scene, (0, 0.2, 0.0), (0, -12.5, 34.0), 50,
                     os.path.join(out, "%s_raster_%d.png" % (name, k)))
            x, y = SPOTS[4]
            sv.shoot(cam, aim, scene, (x, y + 0.4, 0.0), (x, y - 5.0, 14.5), 50,
                     os.path.join(out, "%s_nah_%d.png" % (name, k)))
    print("ok")
