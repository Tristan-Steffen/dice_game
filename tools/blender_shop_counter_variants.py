"""Fumble: ENTWURF - der LADEN als EIN festes Bauteil samt Schwarzmarkt (2026-12-08).
Grundriß 28 × 30 Welt (Schwarzmarkt + altes Labor). Drei Fassungen, je offen (zwischen den
Runden) und mit geschlossenen Rolltoren (Runde läuft):
  a_theke     alles auf Tischhöhe: Gehäuse mit Display hinten, drei Charm-Wannen, vier
              Paket-Bahnen, vorn die Thekenleiste mit drei Energie-Schubfächern
  b_terrasse  zwei Stufen: Charms oben, Pakete darunter, je Stufe EIN breites Rolltor;
              die Schubfächer kommen unter der unteren Stufe hervor
  c_konsole   das Display liegt als Pult in der Mitte und trennt Geld (hinten) von
              Energie (vorn): Geheimfächer sind Wannen mit eigenem Tor, Pakete ganz vorn
Aufruf: blender -b -P tools/blender_shop_counter_variants.py -- <ausgabe-ordner> [a,b,c]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_place_variants as sv
import blender_shop_hood_refine as hr
import blender_shop_place_mech as mech
import blender_card_box as box
import blender_chip_screens as cs

dm, led = sv.dm, sv.led

W, D = 28.0, 30.0
MONEY = sv.MONEY
ENERGY = "#a66bff"
PALE = "#c9d2ec"
CHARM_X = [-9.4, 0.0, 9.4]
PACK_X = [(i - 1.5) * 6.9 for i in range(4)]
CHARMS = [("Magnet", "#7fd8ff", 6), ("Doppler", "#ffb347", 9), ("Anker", "#ff5fa2", 14)]
PACKS = [("card", "#50fa7b", "Zahlen-Paket", 4, None, 10), ("card", "#ff79c6", "Material-Paket", 3, "Edel", 24),
         ("dice", "#ffd319", "Runen-Würfelpaket", 3, None, 15), ("module", "#4fd8e8", "Modul-Paket", 4, None, 18)]
LANES = ["KARTEN", "KARTEN", "WÜRFEL", "MODULE"]
SECRETS = [("charm", "#ffd319", "LEGENDÄR", 4), ("card", "#b68cff", "SONDERKARTE", 3), ("die", "#ff79c6", "FUNDSTÜCK", 5)]


def quad(r, name, pts, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(pts, [], [list(range(len(pts)))])
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(material)
    ob.parent = r
    return ob


def wedge(r, name, x, w, y0, y1, z0, zf, zb, material):
    """Pult: Front bei y0 auf zf, Rücken bei y1 auf zb, Fuß auf z0."""
    a, b = x - w * 0.5, x + w * 0.5
    verts = [(a, y0, z0), (b, y0, z0), (b, y1, z0), (a, y1, z0), (a, y0, zf), (b, y0, zf), (b, y1, zb), (a, y1, zb)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(material)
    ob.parent = r
    return ob


def display(r, x, w, y0, y1, z0, zf, zb, lines):
    """Pult mit schrägem Schirm; lines = [(Text, Farbe, Größe, Seite)] von oben nach unten."""
    wedge(r, "Pult", x, w, y0, y1, z0, zf, zb, sv.m_lack())
    cs.boxes(r, "Pultkante", [(x, y0 - 0.01, zf - 0.03, w, 0.05, 0.06)], sv.m_brass())
    n = (0, -(zb - zf), y1 - y0)
    ln = math.sqrt(n[1] ** 2 + n[2] ** 2)
    v = ((y1 - y0) / ln, (zb - zf) / ln)
    length = ln
    fr = box.frame((x, y0, zf), (1, 0, 0), (0, v[0], v[1]))
    o, u, vv, nn = fr
    m = 0.35
    pts = [tuple(o + u * a + vv * b + nn * 0.01) for a, b in
           ((-w * 0.5 + m, m), (w * 0.5 - m, m), (w * 0.5 - m, length - m), (-w * 0.5 + m, length - m))]
    quad(r, "Schirm", pts, sv.glow("#0d1124", 1.0))
    face = (o + nn * 0.02, u, vv, nn)
    for k, (body, tint, size, side) in enumerate(lines):
        b = length - m - 0.25 - size * 0.5 - k * (length - 2 * m - 0.4) / max(1, len(lines))
        a = {"LEFT": -w * 0.5 + 0.9, "RIGHT": w * 0.5 - 0.9, "CENTER": 0.0}[side]
        sv.text(r, body, face, a, b, size, sv.glow(tint, 3.5), side)


def bay(r, x, y0, w, d, z, tint, shut, label, price, coin=MONEY, own_gate=True):
    """Wanne mit Nase davor (y0 = Vorderkante der Nase). Gibt die Mitte des Bodens zurück."""
    nose = 0.8
    cy = y0 + nose + d * 0.5
    sv.ring(r, "Kragen", x, cy, z, (w, d), (w - 0.6, d - 0.6), 0.18, hr.m_satin())
    sv.ring(r, "Messing", x, cy, z + 0.18, (w - 0.52, d - 0.52), (w - 0.6, d - 0.6), 0.03, sv.m_brass())
    cs.boxes(r, "Bett", [(x, cy, z + 0.03, w - 0.6, d - 0.6, 0.06)], mech.m_bed())
    cs.boxes(r, "Bodenlicht", [(x, cy - d * 0.5 + 0.42, z + 0.07, w - 1.4, 0.06, 0.02)],
             sv.glow(tint, 0.4 if shut > 0.5 else 2.5))
    cs.boxes(r, "Nase", [(x, y0 + nose * 0.5, z + 0.13, w, nose, 0.26)], cs.m_steel())
    cs.boxes(r, "Schild", [(x, y0 + nose * 0.5, z + 0.265, w - 0.3, nose - 0.16, 0.01)], sv.m_dark())
    top = (sv.flat(z + 0.275)[0], ) + tuple(sv.flat(z + 0.275)[1:])
    sv.text(r, label, top, x - w * 0.5 + 0.35, y0 + nose * 0.5, 0.42, sv.glow(PALE, 1.4), "LEFT")
    if shut > 0.5:
        sv.text(r, "ZU", top, x + w * 0.5 - 0.35, y0 + nose * 0.5, 0.46, sv.glow("#ff9d3c", 2.0), "RIGHT")
    else:
        sv.text(r, price, top, x + w * 0.5 - 0.35, y0 + nose * 0.5, 0.5, sv.glow(coin, 4.0), "RIGHT")
    if own_gate:
        gate(r, x, cy, w, d, z, shut, tint)
    return (x, cy, z + 0.06)


def gate(r, x, cy, w, d, z, shut, tint):
    """Rolltor: Lamellen von hinten nach vorn über die Wanne, Schienen auf dem Kragen."""
    cs.boxes(r, "Torschiene", [(x + s * (w * 0.5 - 0.2), cy, z + 0.21, 0.12, d - 0.1, 0.06) for s in (-1, 1)],
             cs.m_steel())
    cs.boxes(r, "Torkasten", [(x, cy + d * 0.5 - 0.2, z + 0.33, w - 0.2, 0.42, 0.3)], hr.m_satin())
    n = int(shut * (d - 0.7) / 0.32)
    if n == 0:
        return
    back = cy + d * 0.5 - 0.55
    cs.boxes(r, "Rolltor", [(x, back - k * 0.32, z + 0.26, w - 0.5, 0.29, 0.05) for k in range(n)], mech.m_slat())
    cs.boxes(r, "Torgriff", [(x, back - (n - 1) * 0.32 - 0.16, z + 0.29, w - 1.4, 0.06, 0.06)], sv.glow(tint, 1.6))


def charm(r, x, y, z, tint):
    """Platzhalter: tragbarer Projektor mit Diskette und Hologramm."""
    led.rounded_box(r, "Projektor", (4.6, 4.6, 0.5), (x, y, z + 0.25), sv.m_lack(), 0.3, 0.04)
    led.rounded_box(r, "Diskette", (3.0, 2.9, 0.12), (x, y - 0.3, z + 0.56),
                    led.mat("Disk_" + tint, tuple(c * 0.5 for c in led.lin(tint)), 0.2, 0.35, 0.6), 0.2, 0.02)
    dm.cyl(r, "Linse", 0.5, 0.08, (x, y + 1.5, z + 0.54), sv.glow(tint, 4.0), 32)
    dm.cyl(r, "Holo", 1.1, 1.3, (x, y + 0.2, z + 1.5),
           led.mat("Holo_" + tint, led.lin(tint), 0.0, 0.3, 2.2, 0.22), 6)


def secret_ware(r, kind, x, y, z, tint):
    if kind == "charm":
        charm(r, x, y, z, tint)
    elif kind == "card":
        led.rounded_box(r, "Karte", (5.2, 3.5, 0.13), (x, y, z + 0.065), sv.m_lack(), 0.15, 0.02)
        cells = [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2), (1, 3)]
        cs.boxes(r, "Netz", [(x + (c - 1) * 0.72, y + 1.08 - k * 0.72, z + 0.135, 0.6, 0.6, 0.01) for c, k in cells],
                 sv.glow(tint, 2.6))
    else:
        led.rounded_box(r, "Wuerfel", (1.6, 1.6, 1.6), (x, y, z + 0.8),
                        led.mat("W_" + tint, tuple(c * 0.6 for c in led.lin(tint)), 0.0, 0.3, 0.3, clearcoat=0.6),
                        0.0, 0.16)


def drawer(r, x, y_wall, z, kind, tint, label, price, hidden=0.0):
    """Schubfach, ganz ausgefahren: Schale 9.2 × 9.2 vor der Wand y_wall, Nase zum Spieler."""
    s = 9.2
    cy = y_wall - s * 0.5 + hidden
    cs.boxes(r, "Schubboden", [(x, cy, z + 0.05, s, s, 0.1)], mech.m_bed())
    sv.ring(r, "Schubwand", x, cy, z + 0.1, (s, s), (s - 0.5, s - 0.5), 0.45, hr.m_satin())
    cs.boxes(r, "Raster", [(x + k * 1.45, cy, z + 0.105, 0.03, s - 0.6, 0.01) for k in range(-2, 3)], cs.m_steel())
    ny = cy - s * 0.5 - 0.5
    cs.boxes(r, "Schubnase", [(x, ny, z + 0.4, s, 1.0, 0.8)], sv.m_lack())
    cs.boxes(r, "Nasenlicht", [(x, ny - 0.5, z + 0.12, s - 0.6, 0.03, 0.07)], sv.glow(ENERGY, 3.0))
    cs.boxes(r, "Nasenschild", [(x - 1.1, ny, z + 0.805, s - 2.9, 0.72, 0.01)], sv.m_dark())
    top = sv.flat(z + 0.815)
    sv.text(r, label, top, x - s * 0.5 + 0.5, ny, 0.4, sv.glow(PALE, 1.4), "LEFT")
    sv.text(r, "%d E" % price, top, x + 1.9, ny, 0.5, sv.glow(ENERGY, 4.5), "RIGHT")
    dm.cyl(r, "Neuwurf", 0.36, 0.08, (x + s * 0.5 - 1.0, ny, z + 0.83), sv.glow(ENERGY, 1.6), 32)
    dm.cyl(r, "NeuwurfKern", 0.2, 0.1, (x + s * 0.5 - 1.0, ny, z + 0.83), sv.m_dark(), 32)
    secret_ware(r, kind, x, cy, z + 0.1, tint)


def footprint(r):
    sv.ring(r, "Umriss", 0, 0, 0.0, (W + 0.5, D + 0.5), (W + 0.3, D + 0.3), 0.02, cs.m_steel())


def info_lines():
    return [("LADEN", MONEY, 0.9, "LEFT"), ("Material-Paket · 3 Karten · Edel        $24", PALE, 0.62, "LEFT")]


def closed_lines():
    return [("RUNDE LÄUFT", "#ff9d3c", 0.9, "LEFT"), ("Regal geschlossen · Schubfächer offen", PALE, 0.62, "LEFT")]


def wares(r, shut, charm_at, pack_at):
    if shut > 0.5:
        return
    for (x, y, z), (_, tint, _) in zip(charm_at, CHARMS):
        charm(r, x, y, z, tint)
    for (x, y, z), o in zip(pack_at, PACKS):
        sv.pack(r, o, x, y, z)


# --- A THEKE: alles auf Tischhöhe, je Platz eine eigene Wanne mit Tor ---------------------------

def build_theke(r, shut):
    footprint(r)
    display(r, 0, W, 10.7, 15.0, 0.0, 0.5, 2.3, closed_lines() if shut > 0.5 else info_lines())
    charm_at = [bay(r, x, 2.9, 8.8, 6.8, 0.0, CHARMS[i][1], shut, "CHARM", "$%d" % CHARMS[i][2])
                for i, x in enumerate(CHARM_X)]
    pack_at = [bay(r, x, -3.4, 6.5, 5.2, 0.0, PACKS[i][1], shut, LANES[i], "$%d" % PACKS[i][5])
               for i, x in enumerate(PACK_X)]
    wares(r, shut, charm_at, pack_at)
    # Thekenleiste: aus ihr fahren die Schubfächer zum Spieler.
    cs.boxes(r, "Theke", [(0, -4.2, 0.55, W, 1.2, 1.1)], sv.m_lack())
    cs.boxes(r, "Thekenkante", [(0, -4.2, 1.115, W, 1.2, 0.03)], sv.m_brass())
    cs.boxes(r, "Thekenlicht", [(0, -4.81, 0.98, W - 0.6, 0.03, 0.07)], sv.glow(ENERGY, 2.5))
    sv.text(r, "UNTER DER THEKE", sv.flat(1.14), 0, -4.2, 0.55, sv.glow(ENERGY, 2.5))
    for x, (kind, tint, label, price) in zip(CHARM_X, SECRETS):
        drawer(r, x, -4.8, 0.0, kind, tint, label, price)


# --- B TERRASSE: zwei Stufen, je Stufe EIN Tor, Schubfächer unter der unteren Stufe -------------

def build_terrasse(r, shut):
    footprint(r)
    z1, z2 = 1.1, 2.1
    cs.boxes(r, "Stufe1", [(0, -1.4, z1 * 0.5, W, 6.8, z1)], sv.m_lack())
    cs.boxes(r, "Stufe2", [(0, 6.2, z2 * 0.5, W, 8.4, z2)], sv.m_lack())
    cs.boxes(r, "Stufenkante", [(0, -4.79, z1 - 0.03, W, 0.04, 0.06), (0, 2.01, z2 - 0.03, W, 0.04, 0.06)],
             sv.m_brass())
    cs.boxes(r, "Stufenlicht", [(0, 1.98, z1 + 0.5, W - 1.0, 0.03, 0.08)], sv.glow(MONEY, 2.2))
    # Öffnungen der Schubfächer in der Front der unteren Stufe.
    cs.boxes(r, "Schubmaul", [(x, -4.81, 0.45, 9.3, 0.03, 0.8) for x in CHARM_X], sv.m_dark())
    display(r, 0, W, 10.4, 15.0, 0.0, z2 + 0.4, z2 + 2.2, closed_lines() if shut > 0.5 else info_lines())
    charm_at = [bay(r, x, 2.3, 8.8, 6.8, z2, CHARMS[i][1], shut, "CHARM", "$%d" % CHARMS[i][2], MONEY, False)
                for i, x in enumerate(CHARM_X)]
    pack_at = [bay(r, x, -4.6, 6.5, 5.2, z1, PACKS[i][1], shut, LANES[i], "$%d" % PACKS[i][5], MONEY, False)
               for i, x in enumerate(PACK_X)]
    gate(r, 0, 6.5, W - 0.3, 6.9, z2, shut, MONEY)
    gate(r, 0, -1.2, W - 0.3, 5.3, z1, shut, MONEY)
    wares(r, shut, charm_at, pack_at)
    for x, (kind, tint, label, price) in zip(CHARM_X, SECRETS):
        drawer(r, x, -4.8, 0.0, kind, tint, label, price)


# --- C KONSOLE: das Pult in der Mitte trennt Geld (hinten) von Energie (vorn) ------------------

def build_konsole(r, shut):
    footprint(r)
    cs.boxes(r, "Rueckleiste", [(0, 14.6, 0.35, W, 0.8, 0.7)], sv.m_lack())
    cs.boxes(r, "Rueckkante", [(0, 14.6, 0.715, W, 0.8, 0.03)], sv.m_brass())
    charm_at = [bay(r, x, 6.4, 8.8, 6.8, 0.0, CHARMS[i][1], shut, "CHARM", "$%d" % CHARMS[i][2])
                for i, x in enumerate(CHARM_X)]
    display(r, 0, W, 2.2, 6.0, 0.0, 0.35, 1.5, closed_lines() if shut > 0.5 else info_lines())
    cs.boxes(r, "Trennlicht", [(0, 2.15, 0.12, W - 0.6, 0.03, 0.07)], sv.glow(ENERGY, 2.5))
    # Geheimfächer: Wannen mit eigenem Tor, violett, immer offen.
    for x, (kind, tint, label, price) in zip(CHARM_X, SECRETS):
        at = bay(r, x, -7.6, 8.8, 8.6, 0.0, ENERGY, 0.0, label, "%d E" % price, ENERGY)
        secret_ware(r, kind, at[0], at[1], at[2], tint)
        dm.cyl(r, "Neuwurf", 0.3, 0.06, (x, -7.2, 0.28), sv.glow(ENERGY, 1.6), 32)
    pack_at = [bay(r, x, -14.9, 6.5, 5.2, 0.0, PACKS[i][1], shut, LANES[i], "$%d" % PACKS[i][5])
               for i, x in enumerate(PACK_X)]
    wares(r, shut, charm_at, pack_at)


BUILDERS = {"a_theke": build_theke, "b_terrasse": build_terrasse, "c_konsole": build_konsole}


def clear():
    doomed = set()
    for ob in bpy.data.objects:
        if ob.name.startswith("Laden"):
            doomed.add(ob)
            doomed.update(ob.children_recursive)
    for ob in doomed:
        bpy.data.objects.remove(ob, do_unlink=True)


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else ["a", "b", "c"]
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1500
    sv.deck([])
    for name, fn in BUILDERS.items():
        if name[0] not in only:
            continue
        for state, shut in (("offen", 0.0), ("runde", 1.0)):
            clear()
            fn(cs.root("Laden"), shut)
            sv.shoot(cam, aim, scene, (0, -0.8, 0.5), (0, -27.0, 54.0), 50,
                     os.path.join(out, "%s_%s.png" % (name, state)))
            if state == "offen":
                sv.shoot(cam, aim, scene, (-3.0, -5.0, 0.8), (-17.0, -34.0, 19.0), 50,
                         os.path.join(out, "%s_nah.png" % name))
    print("ok")
