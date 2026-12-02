"""Fumble: ENTWURF für das LABOR mit EIGENEM ARBEITSBEREICH je Station (2026-12-02).
Rechts die gemeinsame KONSOLE (Name, Rundenzähler, Wurfplatz des Glückswürfels, Status, START),
links der Arbeitsbereich, der mit der Station wechselt:
  seele  - zwei Würfel-Wiegen an einer Glasleitung, die Seele als Element-Kachel
  charm  - Doppel-Laufwerk: Original und Kopie, dazwischen die Projektor-Linse
  modul  - Programmierer: zwei Sockel unter einer Abtast-Brücke
  karten - Presse: sechs Schlitze mit stehenden, verriegelten Karten, Ausgabe = Ergebnis, Seiten-Auskunft
Gebaut in Welt-Einheiten (Grundriß 28 × 10,6), gerendert mal S.

Aufruf (kopflos):
  blender -b -P tools/blender_labor_bench_variants.py -- <ausgabe-ordner> [ansicht,...]
Ansichten: alle, zustaende, seele, charm, modul, karten.
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms
import blender_chip_screens as cs
import blender_luck_variants as lv
import blender_secret_shop_variants as ss
import blender_labor_variants as lab

led = dm.led
S = 0.12
W, H = 28.0, 10.6
DECK = 0.3
# Arbeitsbereich und Konsole (Mitte, Breite).
WORK_X, WORK_W = -4.3, 19.0
CON_X, CON_W = 9.75, 8.1
STATIONS = ("seele", "charm", "modul", "karten")


def job(station, phase, roll=0, passed=0, price=0, cards=4):
    return {"station": station, "phase": phase, "roll": roll, "passed": passed, "price": price, "cards": cards}


def share(st):
    """Fortschritt 0..1 des Auftrags."""
    if st["phase"] == "fertig":
        return 1.0
    if st["phase"] in ("bereit", "wurf"):
        return 0.0
    return lab.lit_of(st) / 6.0


def m_deck():
    return led.mat("LaborDeck", (0.014, 0.014, 0.02), 0.1, 0.32, clearcoat=0.6)


def m_dim(key):
    c = dm.col(key)
    return led.mat("Matt_" + key, (c[0] * 0.12, c[1] * 0.12, c[2] * 0.12), 0.0, 0.4, 0.12)


def lit(key, on, e=2.4):
    return dm.glow(key, e) if on else m_dim(key)


def window(r, name, x, y, w, h, z=DECK):
    """Ein Anzeige-Fenster: Stahlrahmen und Rauchglas, Oberkante z + 0,18."""
    led.rounded_box(r, name + "Rahmen", (w, h, 0.16), (x, y, z + 0.08), ss.m_steel(), 0.1, 0.03)
    cs.boxes(r, name + "Glas", [(x, y, z + 0.17, w - 0.3, h - 0.3, 0.02)], lv.m_glas())
    return z + 0.185


def xcyl(r, name, rad, length, loc, material, verts=32):
    """Ein Zylinder längs X."""
    o = dm.cyl(r, name, rad, length, loc, material, verts)
    o.rotation_euler = (0, math.pi * 0.5, 0)
    return o


def bar(r, name, x, y, w, part, key, n=10):
    """Ein Fortschritts-Balken aus n Segmenten in einem Fenster."""
    z = window(r, name, x, y, w, 0.8)
    step = (w - 0.5) / n
    on = int(round(part * n))
    for group, mat in (("An", dm.glow(key, 2.4)), ("Aus", m_dim(key))):
        items = [(x + (i - (n - 1) * 0.5) * step, y, z + 0.004, step - 0.08, 0.36, 0.012)
                 for i in range(n) if (i < on) == (group == "An")]
        if items:
            cs.boxes(r, name + group, items, mat)


def tile(r, tag, x, y, symbol, number, key, e=2.4, struck=False):
    """Eine ELEMENT-KACHEL: Kürzel groß, Ordnungszahl klein; struck streicht sie durch."""
    z = window(r, tag, x, y, 2.7, 2.7)
    cs.boxes(r, tag + "Saum", cs.ring_items(x, y, 2.3, 2.3, 2.16, 2.16, z + 0.004, 0.012), dm.glow(key, e))
    cs.text(r, symbol, x, y - 0.12, z + 0.006, 1.15, dm.glow(key, e), tag + "Kuerzel")
    if number:
        cs.text(r, number, x - 0.68, y + 0.78, z + 0.006, 0.32, dm.glow("etikett", 1.4), tag + "Ordnung")
    if struck:
        cs.strips(r, tag + "Strich", [[(x - 0.95, y - 0.95), (x + 0.95, y + 0.95)]], 0.12, z + 0.02, dm.glow("rot", 2.6))


def outline(r, name, x, y, w, h, material, z=DECK + 0.004, width=0.05):
    hx, hy = w * 0.5, h * 0.5
    cs.strips(r, name, [[(x - hx, y - hy), (x + hx, y - hy), (x + hx, y + hy), (x - hx, y + hy), (x - hx, y - hy)]],
              width, z, material)


# --- Die gemeinsame KONSOLE --------------------------------------------------------------------

def chassis(r):
    lab.corners_of(r, W, H)
    led.rounded_box(r, "Wanne", (WORK_W + 0.5, H - 0.5, DECK - 0.04), (WORK_X, 0, (DECK - 0.04) * 0.5), lv.m_gold(), 0.5, 0.05)
    led.rounded_box(r, "Deck", (WORK_W, H - 1.0, 0.04), (WORK_X, 0, DECK - 0.02), m_deck(), 0.3, 0.01)
    led.rounded_box(r, "Konsole", (CON_W, H - 0.5, DECK), (CON_X, 0, DECK * 0.5), ss.m_dark_steel(), 0.4, 0.05)
    # Der Bus zwischen Arbeitsbereich und Konsole.
    x0, x1 = WORK_X + WORK_W * 0.5 + 0.25, CON_X - CON_W * 0.5
    cs.boxes(r, "Bus", [((x0 + x1) * 0.5, y, 0.05, x1 - x0, 0.22, 0.1) for y in (-0.6, -0.2, 0.2, 0.6)], cs.m_gold())
    # Schrauben in den Ecken von Wanne und Konsole.
    spots = [(WORK_X + sx * (WORK_W * 0.5 - 0.45), sy * (H * 0.5 - 0.95)) for sx in (-1, 1) for sy in (-1, 1)]
    spots += [(CON_X + sx * (CON_W * 0.5 - 0.4), sy * (H * 0.5 - 0.65)) for sx in (-1, 1) for sy in (-1, 1)]
    for k, (x, y) in enumerate(spots):
        dm.cyl(r, "Schraube%d" % k, 0.16, 0.05, (x, y, DECK + 0.02), lab.m_brushed(), 16)


def counter(r, st, x, y):
    """Der RUNDENZÄHLER: sechs Felder, Gold = Wurf, Violett = vergangene Runde."""
    pitch, fw, fh = 1.22, 1.0, 1.0
    z = window(r, "Zaehler", x, y, pitch * 6 + 0.35, fh + 0.5)
    for i in range(6):
        mat = lab.lamp_mat(st, i) if i < lab.lit_of(st) else m_dim("energie")
        cs.boxes(r, "Feld%d" % i, [(x + (i - 2.5) * pitch, y, z + 0.004, fw, fh, 0.02)], mat)
    lv.silk(r, "RUNDEN", x - 3.05, y + 0.98, 0.26, DECK + 0.004)


def luck_pad(r, st, x, y):
    seat = dict(st)
    seat["phase"] = "laeuft" if st["phase"] == "wurf" else "bereit"
    lab.luck_seat(r, x, y, DECK, seat)
    lv.silk(r, "WURF", x, y - 1.85, 0.32, DECK + 0.004)


def status(r, st, x, y, w=4.1):
    led.rounded_box(r, "StatusChip", (w, 1.9, 0.3), (x, y, DECK + 0.15), lab.m_brushed(), 0.12, 0.04)
    cs.boxes(r, "StatusGlas", [(x, y, DECK + 0.31, w - 0.4, 1.5, 0.02)], lv.m_glas())
    done = st["phase"] == "fertig"
    cs.text(r, lab.status_text(st), x, y, DECK + 0.325, 0.66, dm.glow("gruen" if done else "energie", 2.6), "Status")


def console(r, st):
    lab.name_plate(r, CON_X, 4.1, DECK, st, CON_W - 0.6)
    counter(r, st, CON_X, 2.1)
    luck_pad(r, st, CON_X - 2.35, -0.55)
    status(r, st, CON_X + 1.75, -0.55)
    lab.start_key(r, CON_X, -3.75, DECK, st)
    lv.silk(r, "LABOR", CON_X + 2.9, 0.95, 0.4, DECK + 0.004)


# --- SEELEN-TRANSFER ---------------------------------------------------------------------------

def cradle(r, tag, x, y, key, on):
    """Eine WIEGE: Messing-Sockel, Leuchtboden mit Ring, vier Klauen."""
    dm.cyl(r, tag + "Sockel", 2.3, 0.16, (x, y, DECK + 0.08), lv.m_gold(), 64)
    dm.cyl(r, tag + "Stufe", 1.95, 0.12, (x, y, DECK + 0.22), lab.m_brushed(), 64)
    dm.annulus(r, tag + "Boden", x, y, DECK + 0.285, 0.0, 1.7, dm.glow(key, 0.5 if on else 0.08), 64)
    dm.annulus(r, tag + "Ring", x, y, DECK + 0.29, 1.3, 1.42, dm.glow(key, 2.4 if on else 0.3), 64)
    cs.boxes(r, tag + "Klauen", [(x + sx * 1.25, y + sy * 1.25, DECK + 0.6, 0.26, 0.26, 0.75)
                                 for sx in (-1, 1) for sy in (-1, 1)], ss.m_steel())
    cs.boxes(r, tag + "Greifer", [(x + sx * 1.1, y + sy * 1.1, DECK + 0.95, 0.4, 0.4, 0.1)
                                  for sx in (-1, 1) for sy in (-1, 1)], lv.m_gold())


def build_seele(r, st):
    xs, xt, y = WORK_X - 6.3, WORK_X + 6.3, -1.25
    busy, done = st["phase"] != "bereit", st["phase"] == "fertig"
    cradle(r, "Quelle", xs, y, "seele", busy)
    cradle(r, "Ziel", xt, y, "seele", done)
    if busy:
        ss.die(r, xs, y, DECK + 0.28)
        ss.die(r, xt, y, DECK + 0.28)
    lv.silk(r, "QUELLE", xs, y - 2.85, 0.42, DECK + 0.004)
    lv.silk(r, "ZIEL", xt, y - 2.85, 0.42, DECK + 0.004)
    # Die GLASLEITUNG: sechs Kammern, je vergangener Runde eine gefüllt; Messing-Rippen dazwischen.
    x0, x1, zt = xs + 2.45, xt - 2.45, DECK + 0.85
    for tag, x in (("L", x0), ("R", x1)):
        led.rounded_box(r, "Flansch" + tag, (0.55, 1.6, 1.4), (x, y, DECK + 0.7), lv.m_gold(), 0.1, 0.05)
    xcyl(r, "Leitung", 0.5, x1 - x0, ((x0 + x1) * 0.5, y, zt), lab.m_hood(), 48)
    seg = (x1 - x0 - 0.7) / 6.0
    filled = 6 if done else (lab.lit_of(st) if st["phase"] == "laeuft" else 0)
    for i in range(6):
        xcyl(r, "Kammer%d" % i, 0.28, seg - 0.26, (x0 + 0.35 + (i + 0.5) * seg, y, zt), lit("seele", i < filled), 24)
    for i in range(7):
        xcyl(r, "Rippe%d" % i, 0.56, 0.12, (x0 + 0.35 + i * seg, y, zt), lv.m_gold(), 32)
    cs.boxes(r, "Stuetzen", [(x0 + 0.35 + i * seg, y, DECK + 0.17, 0.2, 1.0, 0.34) for i in range(7)], ss.m_steel())
    if st["phase"] == "laeuft" and 0 < filled < 6:
        # Der Kopf der wandernden Seele.
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.36, location=(x0 + 0.35 + filled * seg, y, zt))
        head = bpy.context.active_object
        head.data.materials.append(dm.glow("etikett", 3.0))
        head.parent = r
    # Die Fließrichtung auf dem Deck.
    for k in range(3):
        ax = (x0 + x1) * 0.5 + (k - 1) * 2.4
        cs.strips(r, "Fluss%d" % k, [[(ax - 0.3, y - 1.0), (ax + 0.1, y - 1.3), (ax - 0.3, y - 1.6)]], 0.09, DECK + 0.006,
                  lit("seele", st["phase"] == "laeuft", 2.0))
    # Über jeder Wiege die SEELE ihres Würfels als Element-Kachel.
    ty = 2.95
    if busy:
        tile(r, "KachelQuelle", xs, ty, "Ar", "18", "seele")
        if done:
            tile(r, "KachelZiel", xt, ty, "Ar", "18", "seele")
        else:
            tile(r, "KachelZiel", xt, ty, "Kr", "36", "rot", 1.8, True)
    else:
        tile(r, "KachelQuelle", xs, ty, "?", "", "etikett", 0.7)
        tile(r, "KachelZiel", xt, ty, "?", "", "etikett", 0.7)
    for tag, x in (("Q", xs), ("Z", xt)):
        cs.strips(r, "KachelZug" + tag, [[(x, ty - 1.45), (x, y + 2.4)]], 0.09, DECK + 0.006, lit("seele", busy, 1.6))
    # Die AUSKUNFT in der Mitte: welche Seele, was sie tut, was das Ziel verliert.
    z = window(r, "Auskunft", WORK_X, ty + 0.1, 8.6, 3.0)
    if busy:
        cs.text(r, "ARGON", WORK_X - 1.9, ty + 0.95, z + 0.004, 0.6, dm.glow("seele", 2.4), "Name")
        cs.text(r, "SELTEN", WORK_X + 2.4, ty + 0.95, z + 0.004, 0.4, dm.glow("selten", 2.2), "Rang")
        cs.text(r, "JEDER WURF ZÄHLT DOPPELT", WORK_X, ty + 0.1, z + 0.004, 0.38, dm.glow("etikett", 1.4), "Wirkung")
        cs.text(r, "ZIEL ERHÄLT ARGON" if done else "ZIEL VERLIERT KRYPTON", WORK_X, ty - 0.8, z + 0.004, 0.4,
                dm.glow("gruen" if done else "rot", 2.0), "Folge")
    else:
        cs.text(r, "ZWEI WÜRFEL WÄHLEN", WORK_X, ty + 0.45, z + 0.004, 0.46, dm.glow("etikett", 0.9), "Leer")
        cs.text(r, "QUELLE MIT SEELE · ZIEL", WORK_X, ty - 0.4, z + 0.004, 0.34, dm.glow("etikett", 0.6), "Leer2")


# --- CHARM-KOPIERER ----------------------------------------------------------------------------

def drive(r, tag, x, title, key, glow_e, active):
    """Ein Laufwerk: die Diskette steckt mit dem Schieber-Ende in der Brücke."""
    yb = 2.0
    led.rounded_box(r, tag + "Bruecke", (7.3, 2.6, 1.1), (x, yb, DECK + 0.55), lv.m_lack(), 0.25, 0.08)
    cs.boxes(r, tag + "Platte", [(x, yb + 0.1, DECK + 1.11, 6.6, 1.9, 0.04)], ss.m_steel())
    cs.boxes(r, tag + "Schlitz", [(x, yb - 1.28, DECK + 0.32, 6.6, 0.1, 0.36)], lv.m_mulde())
    cs.boxes(r, tag + "Lippe", [(x, yb - 1.31, DECK + 0.56, 6.6, 0.04, 0.05)], dm.glow(key, glow_e))
    cs.boxes(r, tag + "Display", [(x - 0.75, yb + 0.1, DECK + 1.135, 4.4, 1.0, 0.02)], lv.m_glas())
    cs.text(r, title, x - 0.75, yb + 0.1, DECK + 1.15, 0.48, dm.glow(key, max(glow_e, 0.8)), tag + "Titel")
    # Rechts auf der Platte: Betriebs-Lampe und Auswurf-Taste.
    dm.annulus(r, tag + "Lampe", x + 2.05, yb + 0.35, DECK + 1.14, 0.0, 0.2, lit("gruen", active, 2.6), 24)
    led.rounded_box(r, tag + "Auswurf", (0.9, 0.42, 0.1), (x + 2.6, yb - 0.3, DECK + 1.17), lab.m_brushed(), 0.08, 0.02)
    cs.boxes(r, tag + "Schrauben", [(x + sx * 3.1, yb + 0.1 + sy * 0.75, DECK + 1.14, 0.14, 0.14, 0.03)
                                    for sx in (-1, 1) for sy in (-1, 1)], lab.m_brushed())
    cs.boxes(r, tag + "Bett", cs.ring_items(x, -1.6, 6.9, 5.6, 6.6, 5.3, DECK + 0.01, 0.02), dm.glow(key, glow_e * 0.5))


def blank_disk(r, x, y, z, written):
    led.rounded_box(r, "Leerdiskette", (6.39, 6.67, 0.23), (x, y, z + 0.115), ss.m_steel(), 0.3, 0.05)
    cs.boxes(r, "LeerEtikett", [(x, y - 1.0, z + 0.24, 5.4, 4.1, 0.03)], lv.m_glas())
    n = int(round(written * 6))
    # Das Etikett füllt sich Zeile um Zeile.
    cs.boxes(r, "LeerZeilen", [(x, y + 0.6 - i * 0.62, z + 0.26, 4.6, 0.3, 0.02) for i in range(6) if i < n] or
             [(x, y, z + 0.2, 0.01, 0.01, 0.01)], dm.glow("selten", 1.8))
    cs.boxes(r, "LeerRest", [(x, y + 0.6 - i * 0.62, z + 0.26, 4.6, 0.3, 0.02) for i in range(6) if i >= n] or
             [(x, y, z + 0.2, 0.01, 0.01, 0.01)], m_dim("etikett"))


def build_charm(r, st):
    xo, xk = WORK_X - 5.3, WORK_X + 5.3
    busy, running = st["phase"] != "bereit", st["phase"] == "laeuft"
    drive(r, "Orig", xo, "ORIGINAL", "selten", 2.0 if busy else 0.3, busy)
    drive(r, "Kopie", xk, "KOPIE", "selten", 2.0 if busy else 0.3, running)
    if busy:
        ss.disk(r, xo, -1.3, DECK, "selten")
        blank_disk(r, xk, -1.3, DECK, share(st))
    # Die LINSE zwischen beiden: sie projiziert, was gerade kopiert wird.
    x, y = WORK_X, -0.9
    led.rounded_box(r, "LinsenSockel", (2.7, 2.7, 0.5), (x, y, DECK + 0.25), lv.m_lack(), 0.4, 0.08)
    cs.boxes(r, "LinsenPlatte", [(x, y, DECK + 0.51, 2.2, 2.2, 0.03)], ss.m_steel())
    chrome = led.mat("Chrom", (0.85, 0.86, 0.9), 1.0, 0.12, 0.1)
    dm.annulus(r, "LinsenRing", x, y, DECK + 0.535, 0.72, 1.02, chrome, 64)
    dm.annulus(r, "Linse", x, y, DECK + 0.53, 0.0, 0.72, dm.glow("selten", 1.6 if busy else 0.1), 64)
    if busy:
        bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=0.68, radius2=1.2, depth=2.0, location=(x, y, DECK + 1.55))
        cone = bpy.context.active_object
        cone.data.materials.append(led.mat("Kegel", dm.col("selten"), 0.0, 0.3, 0.6, 0.07))
        cone.parent = r
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.62, location=(x, y, DECK + 2.25))
        holo = bpy.context.active_object
        holo.data.materials.append(dm.glow("selten", 2.2))
        holo.parent = r
        dm.annulus(r, "HoloRing", x, y, DECK + 2.25, 0.95, 1.03, dm.glow("etikett", 1.6), 48)
    # Datenzüge Original → Linse → Kopie, mit 45°-Ecken.
    for k, d in enumerate((-0.25, 0.0, 0.25)):
        on = dm.glow("selten", 2.0 if running else 0.3)
        cs.strips(r, "ZugL%d" % k, [[(xo + 3.5, y + d), (x - 1.4, y + d)]], 0.09, DECK + 0.006, on)
        cs.strips(r, "ZugR%d" % k, [[(x + 1.4, y + d), (xk - 3.5, y + d)]], 0.09, DECK + 0.006, on)
    # Der Fortschritt der Kopie unter der Linse.
    bar(r, "Fortschritt", x, -3.55, 3.1, share(st), "selten", 6)
    lv.silk(r, "KOPIE", x, -4.3, 0.26, DECK + 0.004)
    # Der Name des Charms samt Seltenheit, darunter die Projektor-Lampe.
    z = window(r, "CharmName", WORK_X, 4.2, 10.6, 1.1)
    if busy:
        cs.text(r, "> GLEICHRICHTER", WORK_X - 1.6, 4.2, z + 0.004, 0.5, dm.glow("selten", 2.2), "CharmText")
        cs.text(r, "SELTEN", WORK_X + 3.4, 4.2, z + 0.004, 0.36, dm.glow("selten", 1.6), "CharmRang")
        cs.boxes(r, "CharmLeds", [(WORK_X + 4.55 + k * 0.22, 4.2, z + 0.004, 0.14, 0.4, 0.012) for k in range(2)],
                 dm.glow("selten", 2.6))
    else:
        cs.text(r, "CHARM WÄHLEN", WORK_X, 4.2, z + 0.004, 0.5, dm.glow("etikett", 0.8), "CharmText")
    free = st["phase"] != "fertig"
    dm.annulus(r, "FreiFassung", WORK_X, 2.75, DECK + 0.006, 0.3, 0.42, ss.m_steel(), 32)
    dm.annulus(r, "FreiLampe", WORK_X, 2.75, DECK + 0.01, 0.0, 0.3, dm.glow("gruen" if free else "bernstein", 2.6), 32)
    lv.silk(r, "PROJEKTOR", WORK_X, 2.05, 0.27, DECK + 0.004)
    lv.silk(r, "FREI" if free else "FEHLT", WORK_X, 1.6, 0.27, DECK + 0.004)


# --- MODUL-KOPIERER ----------------------------------------------------------------------------

def zif(r, tag, x, y, title):
    led.rounded_box(r, tag + "Sockel", (4.4, 3.6, 0.35), (x, y, DECK + 0.175), cs.m_epoxy(), 0.2, 0.04)
    cs.boxes(r, tag + "Kontakte", [(x - 1.75 + j * 0.5, y + s * 1.5, DECK + 0.36, 0.26, 0.3, 0.03)
                                   for s in (-1, 1) for j in range(8)], cs.m_gold())
    cs.boxes(r, tag + "Beine", [(x - 1.75 + j * 0.5, y + s * 1.95, DECK + 0.06, 0.2, 0.4, 0.1)
                                for s in (-1, 1) for j in range(8)], cs.m_steel())
    # Der Hebel des Nullkraft-Sockels.
    cs.boxes(r, tag + "Hebel", [(x + 2.45, y + 0.6, DECK + 0.45, 0.16, 2.4, 0.16)], ss.m_steel())
    dm.cyl(r, tag + "Knauf", 0.22, 0.3, (x + 2.45, y + 1.8, DECK + 0.5), lv.m_gold(), 24)
    lv.silk(r, title, x, y - 2.6, 0.4, DECK + 0.004)


def blank_module(r, x, y, z, written):
    """Der Rohblock der Kopie: er bekommt Licht, Röhre und Seltenheit, je weiter die Abtastung ist."""
    led.rounded_box(r, "RohBlock", (2.3, 1.68, 1.32), (x, y, z + 0.66),
                    led.mat("RohSchale", (0.16, 0.17, 0.2), 0.3, 0.45), 0.14, 0.06)
    cs.boxes(r, "RohBein", [(x + 1.4, y, z + 0.3, 0.5, 0.34, 0.6)], cs.m_steel())
    cs.boxes(r, "RohStrich", [(x - 0.8 + 0.8 * max(written, 0.02), y - 0.72, z + 1.33, 1.6 * max(written, 0.02), 0.1, 0.02)],
             dm.glow("bernstein", 2.0))
    if written >= 0.5:
        dm.cyl(r, "RohRoehre", 0.5, 0.5, (x - 0.25, y, z + 1.5), lv.m_glas(), 40)
        dm.cyl(r, "RohGluehen", 0.26, 0.52, (x - 0.25, y, z + 1.5), dm.glow("bernstein", 2.4 if written >= 1.0 else 0.8), 32)
    if written >= 1.0:
        cs.boxes(r, "RohSchulter", [(x + 0.95, y + 0.5, z + 1.33, 0.22, 0.22, 0.02)], dm.glow("selten", 2.6))


def build_modul(r, st):
    xo, xk, y = WORK_X - 4.6, WORK_X + 4.6, -1.0
    busy, running = st["phase"] != "bereit", st["phase"] == "laeuft"
    led.rounded_box(r, "Platine", (17.6, 6.6, 0.1), (WORK_X, y, DECK + 0.05), lv.m_pcb(), 0.3, 0.02)
    zb = DECK + 0.1
    # Bestückungsdruck und Kleinteile der Platine.
    for tag, x in (("O", xo), ("K", xk)):
        outline(r, "Druck" + tag, x, y, 5.6, 4.6, lv.m_silk(), zb + 0.004)
    cs.boxes(r, "Kleinteile", [(WORK_X - 8.1 + k * 0.42, y + 2.2, zb + 0.06, 0.26, 0.16, 0.12) for k in range(6)] +
             [(WORK_X + 6.1 + k * 0.42, y - 2.2, zb + 0.06, 0.26, 0.16, 0.12) for k in range(5)], cs.m_ceramic())
    cs.boxes(r, "Pruefpunkte", [(WORK_X - 1.2 + k * 0.6, y + 2.2, zb + 0.01, 0.3, 0.3, 0.02) for k in range(5)], cs.m_gold())
    zif(r, "Orig", xo, y, "ORIGINAL")
    zif(r, "Kopie", xk, y, "KOPIE")
    if busy:
        ss.module(r, xo, y, zb + 0.25)
        blank_module(r, xk, y, zb + 0.25, share(st))
    # Die ABTAST-BRÜCKE fährt auf zwei Schienen vom Original zur Kopie.
    for s in (-1, 1):
        cs.boxes(r, "Schiene%d" % s, [(WORK_X, y + s * 2.9, zb + 0.15, 16.6, 0.3, 0.3)], ss.m_steel())
        cs.boxes(r, "Anschlag%d" % s, [(WORK_X + e * 8.4, y + s * 2.9, zb + 0.25, 0.3, 0.5, 0.5) for e in (-1, 1)], lv.m_gold())
    bx = xo + (xk - xo) * share(st) if busy else xo - 3.0
    hz = zb + 2.35
    cs.boxes(r, "BrueckenFuesse", [(bx, y + s * 2.9, zb + 1.3, 0.9, 0.5, 2.0) for s in (-1, 1)], lv.m_lack())
    led.rounded_box(r, "Bruecke", (1.1, 6.6, 0.4), (bx, y, hz), lv.m_lack(), 0.1, 0.05)
    # Sechs Lampen auf der Brücke zählen die Abtastung mit.
    lit_n = 6 if st["phase"] == "fertig" else (lab.lit_of(st) if running else 0)
    for i in range(6):
        cs.boxes(r, "BrueckenLampe%d" % i, [(bx, y + 2.0 - i * 0.8, hz + 0.21, 0.4, 0.5, 0.02)], lit("bernstein", i < lit_n))
    cs.boxes(r, "Tastkopf", [(bx, y, hz - 0.35, 0.7, 2.2, 0.3)], ss.m_steel())
    for i in range(5):
        dm.cyl(r, "Nadel%d" % i, 0.04, 0.5, (bx, y - 0.8 + i * 0.4, hz - 0.75), cs.m_gold(), 8)
    if running:
        cs.boxes(r, "Tastlicht", [(bx, y, zb + 0.02, 0.12, 4.6, 0.02)], dm.glow("bernstein", 2.6))
    # Der Flachband-Bus zwischen den Sockeln.
    cs.boxes(r, "Flachband", [(WORK_X, y - 0.9 + k * 0.3, zb + 0.02, xk - xo - 4.8, 0.14, 0.03) for k in range(7)],
             lit("bernstein", running, 1.8))
    # Anzeige: Name, Seltenheit, Herkunft und wohin die Kopie geht.
    z = window(r, "ModulName", WORK_X - 5.0, 3.95, 7.0, 1.3)
    if busy:
        cs.text(r, "RELAIS", WORK_X - 6.6, 3.95, z + 0.004, 0.56, dm.glow("bernstein", 2.0), "ModulText")
        cs.text(r, "SELTEN", WORK_X - 3.6, 3.95, z + 0.004, 0.36, dm.glow("selten", 2.0), "ModulRang")
        cs.boxes(r, "Seltenheit", [(WORK_X - 2.05, 3.95, z + 0.004, 0.3, 0.5, 0.02)], dm.glow("selten", 2.6))
    else:
        cs.text(r, "MODUL WÄHLEN", WORK_X - 5.0, 3.95, z + 0.004, 0.5, dm.glow("etikett", 0.8), "ModulText")
    z = window(r, "Herkunft", WORK_X + 4.4, 3.95, 9.6, 1.3)
    cs.text(r, "AUS: DRILLING · PLATZ 2" if busy else "", WORK_X + 4.4, 3.95, z + 0.004, 0.44,
            dm.glow("etikett", 1.3), "HerkunftText")
    lv.silk(r, "KOPIE GEHT IN DEN EINBAU", WORK_X + 4.4, 2.95, 0.3, DECK + 0.004)


# --- KARTEN-PRESSE -----------------------------------------------------------------------------

SORTS = ("zahl", "zahl", "material", "rune", "zahl", "material")
RESULT = ("4x+9", "+3", "x2", "", "+7", "+2")


def card(r, tag, x, y, z, key, e=1.0, values=False, hot=-1):
    """Eine Karte flach auf z; values schreibt das Ergebnis in die Zellen, hot säumt eine golden."""
    led.rounded_box(r, tag + "Karte", (5.18, 3.46, 0.11), (x, y, z + 0.055),
                    led.mat("Platine_" + key, (0.02, 0.05, 0.07) if key == "stahlblau" else (0.012, 0.012, 0.016), 0.0, 0.5),
                    0.2, 0.02)
    cell = 0.78
    for i, (row, col) in enumerate(dm.CROSS):
        cx, cy = x - 0.5 + (col - 1.5) * cell, y + (1 - row) * cell
        cs.boxes(r, "%sZelle%d" % (tag, i),
                 cs.ring_items(cx, cy, cell - 0.08, cell - 0.08, cell - 0.22, cell - 0.22, z + 0.12, 0.02),
                 dm.glow("gold", 2.6) if i == hot else dm.glow(key, 2.0 * e))
        if values and RESULT[i]:
            cs.text(r, RESULT[i], cx, cy, z + 0.125, 0.2 if len(RESULT[i]) > 2 else 0.3, dm.glow("etikett", 2.2 * e),
                    "%sWert%d" % (tag, i))
    cs.boxes(r, tag + "Rand", cs.ring_items(x, y, 5.1, 3.38, 4.98, 3.26, z + 0.115, 0.01), dm.glow(key, 1.2 * e))


def tray(r, tag, x, y, key, e):
    led.rounded_box(r, tag + "Schale", (5.9, 4.2, 0.2), (x, y, DECK + 0.1), ss.m_steel(), 0.25, 0.04)
    cs.boxes(r, tag + "Boden", [(x, y, DECK + 0.205, 5.4, 3.7, 0.02)], lv.m_mulde())
    cs.boxes(r, tag + "Saum", cs.ring_items(x, y, 5.5, 3.8, 5.36, 3.66, DECK + 0.21, 0.012), dm.glow(key, e))


LEAN = math.radians(62.0)
SLOT_PITCH = 1.15


def standing_card(r, tag, x, y, z, key):
    """Eine Karte, die mit ihrer Langseite im Schlitz steht und nach hinten lehnt."""
    c = cs.root(tag)
    c.parent = r
    card(c, tag, 0.0, 1.73, 0.0, key)
    c.location = (x, y, z)
    c.rotation_euler = (LEAN, 0, 0)


def info_area(r, x, y, st):
    """Die SEITEN-AUSKUNFT: was die überfahrene Seite der fertigen Karte trägt."""
    z = window(r, "Info", x, y, 8.8, 3.4)
    lv.silk(r, "SEITEN-AUSKUNFT", x - 2.6, y + 1.98, 0.3, DECK + 0.004)
    if st["phase"] == "bereit":
        cs.text(r, "2 BIS 6 KARTEN EINLEGEN", x, y, z + 0.004, 0.44, dm.glow("etikett", 0.8), "InfoLeer")
        return
    cs.text(r, "SEITE 1", x - 2.9, y + 1.0, z + 0.004, 0.5, dm.glow("gold", 2.0), "InfoSeite")
    cs.text(r, "4x+9", x + 1.9, y + 1.0, z + 0.004, 0.66, dm.glow("stahlblau", 2.4), "InfoWert")
    cs.boxes(r, "InfoLinie", [(x, y + 0.52, z + 0.004, 8.0, 0.04, 0.012)], m_dim("etikett"))
    rows = (("x4", "MULTIPLIKATOR", "faktor"), ("+9", "AUGEN", "zahl"), ("RUBIN", "VEREDELT", "material"))
    for k, (value, word, key) in enumerate(rows):
        ry = y + 0.05 - k * 0.66
        cs.boxes(r, "InfoMarke%d" % k, [(x - 3.85, ry, z + 0.004, 0.14, 0.5, 0.012)], dm.glow(key, 2.4))
        cs.text(r, value, x - 2.7, ry, z + 0.004, 0.42, dm.glow(key, 2.2), "InfoZahl%d" % k)
        cs.text(r, word, x + 1.2, ry, z + 0.004, 0.36, dm.glow("etikett", 1.2), "InfoWort%d" % k)


def build_karten(r, st):
    xr, xo, yo = WORK_X - 5.0, WORK_X + 5.2, -2.0
    busy = st["phase"] != "bereit"
    n = st["cards"]
    pressed = n if st["phase"] == "fertig" else (int(round(n * share(st))) if st["phase"] == "laeuft" else 0)
    left = n - pressed if busy else 0
    y0 = -3.2
    # Das SCHLITZ-MAGAZIN: sechs Schlitze hintereinander, je Schlitz zwei Riegel mit Sorten-Lampe.
    led.rounded_box(r, "Magazin", (7.2, 7.3, 0.4), (xr, y0 + SLOT_PITCH * 2.5 + 0.2, DECK + 0.2), ss.m_dark_steel(), 0.3, 0.05)
    zs = DECK + 0.4
    for i in range(6):
        y = y0 + i * SLOT_PITCH
        held = i < left
        cs.boxes(r, "Schlitz%d" % i, [(xr, y, zs + 0.005, 5.5, 0.26, 0.02)], lv.m_mulde())
        cs.boxes(r, "SchlitzLicht%d" % i, [(xr, y - 0.2, zs + 0.006, 5.5, 0.05, 0.02)], lit(SORTS[i], held, 2.0))
        cs.boxes(r, "Riegel%d" % i, [(xr + s * 3.05, y + 0.25, zs + 0.5, 0.42, 0.5, 1.0) for s in (-1, 1)], lab.m_brushed())
        cs.boxes(r, "RiegelLampe%d" % i, [(xr + s * 3.05, y + 0.25, zs + 1.01, 0.26, 0.3, 0.02) for s in (-1, 1)],
                 lit(SORTS[i], held, 2.6))
        lv.silk(r, str(i + 1), xr - 3.85, y, 0.3, DECK + 0.004)
        if held:
            standing_card(r, "Steh%d" % i, xr, y, zs, SORTS[i])
            # Die Klammer greift über die Kartenkante: sie ist verriegelt.
            cs.boxes(r, "Klammer%d" % i, [(xr + s * 2.72, y + 0.45, zs + 0.75, 0.3, 0.16, 0.16) for s in (-1, 1)], lv.m_gold())
    # Die Sperrschienen fassen alle Riegel zu EINEM Käfig.
    cs.boxes(r, "Sperrschienen", [(xr + s * 3.38, y0 + SLOT_PITCH * 2.5 + 0.25, zs + 0.3, 0.14, 6.6, 0.14) for s in (-1, 1)],
             lv.m_gold())
    zc = window(r, "Zahl", xr + 1.9, y0 - 1.15, 2.4, 0.8)
    cs.text(r, "%d/6" % (n if busy else 0), xr + 1.9, y0 - 1.15, zc + 0.004, 0.44, dm.glow("energie", 2.4), "ZahlText")
    lv.silk(r, "KARTEN", xr - 1.2, y0 - 1.15, 0.36, DECK + 0.004)
    # Der PRESSKANAL vom Magazin zur Ausgabe: er leuchtet, solange gepreßt wird.
    x0, x1 = xr + 3.6, xo - 2.95
    led.rounded_box(r, "Kanal", (x1 - x0, 1.5, 0.3), ((x0 + x1) * 0.5, yo, DECK + 0.15), lab.m_brushed(), 0.1, 0.04)
    cs.boxes(r, "KanalLicht", [((x0 + x1) * 0.5, yo + d, DECK + 0.305, x1 - x0 - 0.3, 0.12, 0.02) for d in (-0.4, 0.0, 0.4)],
             lit("stahlblau", st["phase"] == "laeuft", 2.4))
    cs.strips(r, "KanalPfeil", [[(x1 - 0.9, yo + 0.5), (x1 - 0.4, yo), (x1 - 0.9, yo - 0.5)]], 0.1, DECK + 0.33,
              lit("stahlblau", st["phase"] != "bereit", 2.0))
    # AUSGABE = ERGEBNIS: im Lauf steht dort das Netz der kommenden Karte als Licht, fertig liegt sie da.
    done = st["phase"] == "fertig"
    tray(r, "Ausgabe", xo, yo, "stahlblau", 2.2 if done else 0.5)
    # Vier Winkel rahmen die Ausgabe als Anzeige.
    k = 0.7
    cs.strips(r, "AusgabeWinkel", [[(xo + sx * 3.25, yo + sy * (2.4 - k)), (xo + sx * 3.25, yo + sy * 2.4),
                                    (xo + sx * (3.25 - k), yo + sy * 2.4)] for sx in (-1, 1) for sy in (-1, 1)],
              0.07, DECK + 0.006, lit("stahlblau", busy, 1.8))
    if busy:
        card(r, "Fertig", xo, yo, DECK + 0.21, "stahlblau", 1.0 if done else 0.35, True, 0)
    lv.silk(r, "AUSGABE", xo, yo - 2.0, 0.3, DECK + 0.004)
    info_area(r, WORK_X + 4.4, 2.55, st)


WORK = {"seele": build_seele, "charm": build_charm, "modul": build_modul, "karten": build_karten}


def build(r, st):
    chassis(r)
    console(r, st)
    WORK[st["station"]](r, st)


def station(st, x=0.0, y=0.0, scale=S):
    r = cs.root("Labor_" + st["station"])
    build(r, st)
    r.location = (x, y, 0.001)
    r.scale = (scale, scale, scale)
    return r


def stage():
    cam, aim = lv.stage()
    lab.brighten()
    return cam, aim


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    only = argv[1].split(",") if len(argv) > 1 else []
    for name in ("alle", "zustaende") + STATIONS:
        if only and name not in only:
            continue
        cam, aim = stage()
        path = os.path.join(out, name + ".png")
        if name == "alle":
            k = 0.075
            for i, key in enumerate(STATIONS):
                x, y = (i % 2 - 0.5) * 2.5, (0.5 - i // 2) * 1.75
                station(job(key, "laeuft", 2, 1, 1), x, y, k)
                ms.label(lab.NAMES[key] + " · läuft", x, y - 0.82, 0.075)
            lv.shoot(cam, aim, path, (0, -0.1, 0), (0, -2.2, 8.0), 50)
        elif name == "zustaende":
            k = 0.058
            for i, key in enumerate(STATIONS):
                y = (1.5 - i) * 1.02
                for j, st in enumerate((job(key, "bereit", 0, 0, 2), job(key, "laeuft", 2, 2, 1), job(key, "fertig", 2, 4, 1))):
                    station(st, (j - 1) * 2.0 + 0.3, y, k)
            for j, title in enumerate(("bereit", "läuft", "fertig")):
                ms.label(title, (j - 1) * 2.0 + 0.3, 2.22, 0.08)
            lv.shoot(cam, aim, path, (0, -0.05, 0), (0, -2.4, 9.6), 50)
        else:
            station(job(name, "laeuft", 2, 1, 1))
            lv.shoot(cam, aim, path, (0, -0.05, 0), (0, -2.4, 6.4), 50)
    print("ok")
