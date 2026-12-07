"""Fumble: ENTWURF Runde 2 - der Paket-Platz als Fach mit FALT-HAUBE (2026-12-07).
Die Haube hat zwei Glieder: offen steht das hintere als Schild, das vordere liegt dahinter;
geschlossen decken beide das ganze Fach. Zustände: offen, zu teuer, verkauft, Tausch.

Aufruf (kopflos):
  blender -b -P tools/blender_shop_hood_refine.py -- <ausgabe-ordner>
"""
import bpy, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_place_variants as sv
import blender_card_box as box
import blender_chip_screens as cs

dm, led = sv.dm, sv.led
W, D = sv.W, sv.D
HINGE_Y = 2.78          # Scharnier hinten
L1 = L2 = 2.9           # Schild-Glied und Deck-Glied
OPEN = -98.0            # Schild steht 8° nach hinten
PACK_Y = -0.95
SILVER, GOLD = "#d8dde6", "#e8c25a"

# (Art, Farbe, Wort, Größe, Güte, Preis, Zustand)
OFFERS = [("module", "#4fd8e8", "Modul-Paket", 4, None, 18, "offen"),
          ("card", "#b68cff", "Sonder-Paket", 3, "Edel", 30, "offen"),
          ("dice", "#ffd319", "Runen-Würfelpaket", 2, None, 15, "verkauft"),
          ("card", "#50fa7b", "Zahlen-Paket", 4, None, 10, "offen"),
          ("module", "#4fd8e8", "Modul-Paket", 3, None, 10, "tausch"),
          ("card", "#ff79c6", "Material-Paket", 5, "Royal", 41, "teuer")]


def m_satin():
    return led.mat("LackSatin", (0.01, 0.01, 0.014), 0.0, 0.42, clearcoat=0.15)


def m_rubber():
    return led.mat("Gummimatte", (0.012, 0.013, 0.018), 0.0, 0.9)


def rod(parent, name, a, b, radius, material):
    a, b = Vector(a), Vector(b)
    o = dm.cyl(parent, name, radius, (b - a).length, (a + b) * 0.5, material, 16)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(b - a)
    return o


def frame_line(parent, name, cx, cy, z, sx, sy, w, material):
    cs.boxes(parent, name, [(cx, cy + sy * 0.5, z, sx, w, 0.008), (cx, cy - sy * 0.5, z, sx, w, 0.008),
                            (cx - sx * 0.5, cy, z, w, sy, 0.008), (cx + sx * 0.5, cy, z, w, sy, 0.008)],
             material)


def sash(parent, grade, inner):
    """Schärpe über der Ecke oben rechts, wie auf den Paketen: EDEL silbern, ROYAL golden mit Säumen."""
    royal = grade == "Royal"
    color = GOLD if royal else SILVER
    foil = led.mat("Folie_" + grade, led.lin(color), 1.0, 0.18, 0.0)
    a0, b0 = (W - 1.0) * 0.5, L1 - 0.2          # Ecke der Schirm-Fassung
    near, far = (0.55, 1.6) if royal else (0.65, 1.5)
    pts = [(a0 - far, b0), (a0 - near, b0), (a0, b0 - near), (a0, b0 - far)]
    box.decal(parent, "Schaerpe", inner, pts, foil)
    if royal:
        seam = led.mat("Saum", (0.02, 0.015, 0.01), 0.0, 0.5)
        for d0, d1 in ((near, near + 0.07), (far - 0.07, far)):
            box.decal(parent, "Saum", inner, [(a0 - d1, b0), (a0 - d0, b0), (a0, b0 - d0), (a0, b0 - d1)], seam)
    mid = (far + near) * 0.5 / 2.0
    s = 1 / math.sqrt(2)
    o, u, v, n = inner
    fr = (o + u * (a0 - mid) + v * (b0 - mid) + n * 0.004, (u - v) * s, (u + v) * s, n)
    fr = (fr[0], fr[1], fr[2], fr[1].cross(fr[2]))
    sv.text(parent, grade.upper(), fr, 0.0, 0.0, 0.36 if royal else 0.33,
            led.mat("FolieSchrift", (0.015, 0.015, 0.02), 0.0, 0.4))


def place_hood(r, o, t=0.0):
    """t = 0 offen, 1 geschlossen."""
    tint, state = o[1], o[6]
    lit = state != "verkauft"
    # Wanne: der Boden liegt im Schacht, geschlossen liegt die Haube bündig über dem Tisch.
    floor = -0.95
    sv.ring(r, "Wanne", 0, 0, floor, (W, D), (W - 0.36, D - 0.36), 0.34 - floor, m_satin())
    cs.boxes(r, "Boden", [(0, 0, floor - 0.05, W, D, 0.1)], m_satin())
    sv.ring(r, "Kante", 0, 0, 0.34, (W, D), (W - 0.36, D - 0.36), 0.03, cs.m_steel())
    sv.ring(r, "Rahmen", 0, PACK_Y, floor, (6.0, 4.3), (5.7, 4.0), 0.06, cs.m_steel())
    cs.boxes(r, "Matte", [(0, PACK_Y, floor + 0.005, 5.7, 4.0, 0.01)], m_rubber())
    cs.boxes(r, "Schlitz", [(x * 0.42, 1.95, floor + 0.01, 0.2, 0.62, 0.01) for x in range(-6, 7)], sv.m_dark())
    cs.boxes(r, "Nase", [(0, -D * 0.5 + 0.06, 0.2, W - 0.5, 0.1, 0.22)], cs.m_steel())
    cs.boxes(r, "Lichtkante", [(-0.5, -D * 0.5 + 0.005, 0.2, W - 2.2, 0.03, 0.07)],
             sv.glow(tint, 3.0) if lit else sv.m_dark())
    lamp = {"offen": sv.glow("#5dff9a", 4.0), "teuer": sv.glow("#ff4d5e", 4.0)}.get(state, sv.m_dark())
    dm.cyl(r, "LampeFassung", 0.2, 0.05, (W * 0.5 - 0.75, -D * 0.5 + 0.02, 0.2), cs.m_steel(), 24) \
        .rotation_euler = (math.radians(90), 0, 0)
    dm.cyl(r, "Lampe", 0.14, 0.07, (W * 0.5 - 0.75, -D * 0.5 + 0.0, 0.2), lamp, 24) \
        .rotation_euler = (math.radians(90), 0, 0)
    if state != "verkauft":
        sv.pack(r, o, 0, PACK_Y, floor + 0.01)

    # Haube: hinteres Glied B (Schild), vorderes Glied F (Deckel), Gelenk an B's freier Kante.
    hz = 0.46
    cs.boxes(r, "Lager", [(s * (W * 0.5 - 0.2), HINGE_Y, hz * 0.5 + 0.1, 0.3, 0.4, hz + 0.2) for s in (-1, 1)],
             cs.m_steel())
    bar = dm.cyl(r, "Scharnier", 0.14, W - 0.7, (0, HINGE_Y, hz), cs.m_steel(), 24)
    bar.rotation_euler = (0, math.radians(90), 0)
    b = cs.root("Schild")
    b.parent = r
    led.rounded_box(b, "Glied", (W - 0.5, L1, 0.12), (0, -L1 * 0.5, 0.06), sv.m_lack(), 0.12, 0.03)
    cs.boxes(b, "Schirm", [(0, -L1 * 0.5, -0.004, W - 0.9, L1 - 0.3, 0.01)],
             sv.glow("#0d1124", 1.0 if lit else 0.15))
    inner = box.frame((0, 0, -0.012), (1, 0, 0), (0, -1, 0))
    if lit:
        frame_line(b, "Fassung", 0, -L1 * 0.5, -0.012, W - 1.0, L1 - 0.4, 0.035, sv.glow(tint, 2.5))
        price_mat = sv.glow(sv.MONEY, 4.5) if state != "teuer" else sv.glow("#3a5a48", 1.0)
        sv.text(b, sv.word_of(o), inner, -3.0, L1 - 0.85, 1.05, sv.glow(tint, 5.0), "LEFT")
        sv.text(b, "%der Paket" % o[3], inner, -3.0, 0.62, 0.48, sv.glow("#c9d2ec", 2.2), "LEFT")
        sv.text(b, "$%d" % o[5], inner, 3.0, 0.72, 0.95, price_mat, "RIGHT")
        if o[4]:
            sash(b, o[4], inner)
    hinge2 = dm.cyl(b, "Gelenk", 0.08, W - 0.9, (0, -L1, 0.12), cs.m_steel(), 16)
    hinge2.rotation_euler = (0, math.radians(90), 0)
    f = cs.root("Deckel")
    f.parent = b
    led.rounded_box(f, "Glied", (W - 0.5, L2, 0.12), (0, -L2 * 0.5, -0.06), sv.m_lack(), 0.12, 0.03)
    cs.boxes(f, "Griff", [(x * 0.3, -L2 + 0.25, 0.005, 0.12, 0.3, 0.02) for x in range(-5, 6)], cs.m_steel())
    cs.boxes(f, "Lippe", [(0, -L2 + 0.03, -0.06, W - 0.9, 0.04, 0.05)],
             sv.glow(tint, 2.0) if lit else sv.m_dark())
    if state == "verkauft":
        top = box.frame((0, -L2 * 0.55, 0.004), (1, 0, 0), (0, 1, 0))
        sv.text(f, "VERKAUFT", top, 0.0, 0.0, 0.6, sv.glow("#8a90a8", 0.8))
    f.location = (0, -L1, 0.12)
    f.rotation_euler = (math.radians(-180.0 * (1.0 - t)), 0, 0)
    b.location = (0, HINGE_Y, hz)
    ang = math.radians(OPEN * (1.0 - t))
    b.rotation_euler = (ang, 0, 0)
    # Gasfedern von der Fachwand an die Schild-Mitte.
    if t < 0.95:
        for s in (-1, 1):
            k = 1.5
            tip = Vector((s * (W * 0.5 - 0.15), HINGE_Y - math.cos(ang) * k, hz - math.sin(ang) * k))
            rod(r, "Feder", (s * (W * 0.5 - 0.15), 0.6, -0.4), tip, 0.05, cs.m_steel())


def build(poses):
    for i, (x, y) in enumerate(sv.spots()):
        o = OFFERS[i]
        t, z = poses.get(i, (1.0 if o[6] == "verkauft" else 0.0, 0.0))
        r = cs.root("Platz")
        place_hood(r, o, t)
        r.location = (x, y, z)


def render_all():
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    cam, aim, scene = sv.setup()
    sv.deck(sv.spots())
    build({4: (0.55, 0.0)})
    sv.shoot(cam, aim, scene, (0, 0.4, 0.4), (0, -21.5, 37.0), 50, os.path.join(out, "haube2_raster.png"))
    for i, name in ((1, "edel"), (5, "royal_teuer"), (2, "verkauft")):
        x, y = sv.spots()[i]
        sv.shoot(cam, aim, scene, (x, y + 0.6, 1.1), (x, y - 8.6, 13.0), 50,
                 os.path.join(out, "haube2_nah_%s.png" % name))
    # Tausch-Folge am Platz 4: offen, faltet, zu, sinkt, neu steigt.
    seq = [(0.0, 0.0), (0.5, 0.0), (1.0, 0.0), (1.0, -1.6), (0.35, 0.0)]
    for k, pose in enumerate(seq):
        doomed = set()
        for ob in bpy.data.objects:
            if ob.name.startswith("Platz"):
                doomed.add(ob)
                doomed.update(ob.children_recursive)
        for ob in doomed:
            bpy.data.objects.remove(ob, do_unlink=True)
        if k == 4:
            OFFERS[4] = ("card", "#ff79c6", "Material-Paket", 3, None, 22, "offen")
        build({4: pose})
        x, y = sv.spots()[4]
        sv.shoot(cam, aim, scene, (x, y + 1.0, 0.8), (x, y - 11.5, 15.5), 50,
                 os.path.join(out, "haube2_tausch_%d.png" % k))


if __name__ == "__main__":
    render_all()
    print("ok")
