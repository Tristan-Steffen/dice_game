"""Fumble: ENTWURF - PAKET-ÖFFNUNG und THEKE mit den Stempeln des Federstift-Systems (2026-12-13).
  oeffnung  Hub-Seite: drei Buchten, jede eine Wanne 4 × 4 mit Stiftraster; die Stempel werden dort
            1 : 1 gefertigt und docken an. Bucht 1 gewählt, Bucht 3 noch in der Fertigung.
  theke     drei Pakete in ihren Wannen (Hülle gleich groß, Sichtfenster zeigt die vorderste Form als
            Druck, Schärpe nennt die Güte) und ein Schubfach mit Stiftraster 4 × 3 für einen Einzel-Stempel
Aufruf: blender -b -P tools/blender_stamp_shop_draft.py -- <ausgabe-ordner> [oeffnung,theke]
"""
import bpy, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_stamp_system_draft as sd

bv, sb = sd.bv, sd.sb
sv, cs, dm, led = sb.sv, sb.cs, sb.dm, sb.led
b, U, TINT, T = sb.b, sb.U, sb.TINT, sd.T
GOLD, PALE, MONEY, ENERGY = "#ffd319", "#c9d2ec", "#5dff9a", "#a66bff"
HAKEN = [(0, 0), (0, 1), (0, 2), (1, 2), (2, 2)]


def sled():
    return led.mat("Schlitten", (0.012, 0.013, 0.017), 0.0, 0.5)


def bay(r, cx, cy, cols, rows, sort, cells, charges, cap, built=None):
    """Eine Wanne mit Stiftraster und einem angedockten Stempel ab Zelle 0|0."""
    sd.tray(r, cx, cy, cols, rows, sled())
    x0, y0 = cx - cols * U * 0.5 + U * 0.5, cy + rows * U * 0.5 - U * 0.5
    done = cells if built is None else cells[:built]
    sd.pins(r, cx, cy, cols, rows, [(sort, done, 0, 0)], 1.8)
    for c in done:
        b(r, "Leuchtgrund", x0 + c[0] * U, y0 - c[1] * U, 0, U * 0.8, U * 0.8, 0.004, sv.glow(TINT[sort], 0.22))
    sd.stamp(r, sort, done, x0, y0, 0.006, charges, cap, "stored")
    if built is not None:
        # noch nicht gefertigte Zellen: nur der Umriß, darüber die Laserzeile
        bv.rim(r, cells[built:], x0, y0, U, U, 0.006, TINT[sort], 0.9, 0.03)
        b(r, "Laserzeile", cx, y0 - cells[built][1] * U + U * 0.2, T + 0.02, cols * U, 0.05, 0.012, sv.glow(TINT[sort], 6.0))


def key(r, x, y, w, word, tint):
    b(r, "Tastenfassung", x, y, 0, w + 0.3, 1.9, 0.1, cs.m_steel())
    b(r, "Taste", x, y, 0.1, w, 1.6, 0.14, sv.m_lack())
    sv.ring(r, "Tastenlicht", x, y, 0.24, (w, 1.6), (w - 0.12, 1.48), 0.012, sv.glow(tint, 3.0))
    sv.text(r, word, sv.flat(0.25), x, y, 0.8, sv.glow(tint, 3.2))


def scene_oeffnung(r):
    b(r, "Seite", 0, 0.6, -0.02, 28.0, 25.0, 0.03, sv.m_screen())
    sv.ring(r, "Seitenrand", 0, 0.6, 0.0, (28.0, 25.0), (27.8, 24.8), 0.03, cs.m_steel())
    top = sv.flat(0.02)
    sv.text(r, "RUNEN-PAKET · ROYAL", top, -13.0, 11.6, 1.1, sv.glow(PALE, 2.2), align="LEFT")
    sv.text(r, "WÄHLE 1 VON 3", top, 13.0, 11.6, 1.0, sv.glow(GOLD, 3.0), align="RIGHT")
    options = [(sb.RING4, 1, 1, None, "RING 4 × 4 · 12 ZELLEN", "1 LADUNG"),
               (sb.X3, 2, 2, None, "KREUZSTICH 3 × 3 · 5 ZELLEN", "2 LADUNGEN"),
               (HAKEN, 3, 3, 3, "HAKEN · 5 ZELLEN", "WIRD GEFERTIGT")]
    for k, (cells, charges, cap, built, name, sub) in enumerate(options):
        x = (k - 1) * 9.1
        bay(r, x, 5.2, 4, 4, "rune", cells, charges, cap, built)
        if k == 0:
            sv.ring(r, "Wahl", x, 5.2, T, (4 * U + 1.0, 4 * U + 1.0), (4 * U + 0.8, 4 * U + 0.8), 0.03, sv.glow(GOLD, 4.0))
        sv.text(r, name, top, x, -0.2, 0.62, sv.glow(PALE if k else GOLD, 2.2))
        sv.text(r, sub, top, x, -1.2, 0.5, sv.glow(TINT["rune"], 1.8))
    b(r, "Auskunft", -4.7, -7.4, 0, 17.6, 4.6, 0.06, led.mat("Auskunft", led.lin("#1d2244"), 0.0, 0.5, 0.25))
    sv.ring(r, "Auskunftrand", -4.7, -7.4, 0.06, (17.6, 4.6), (17.45, 4.45), 0.012, sv.glow("#4fd8e8", 1.8))
    info = sv.flat(0.07)
    sv.text(r, "RING 4 × 4", info, -12.9, -6.1, 0.95, sv.glow(PALE, 2.4), align="LEFT")
    sv.text(r, "12 ZELLEN UM EIN FREIES FELD VON 2 × 2", info, -12.9, -7.4, 0.58, sv.glow(PALE, 1.6), align="LEFT")
    sv.text(r, "ECHO · SCHILD · ERNTE   —   IM LAGER: RUNE 2", info, -12.9, -8.6, 0.5, sv.glow(TINT["rune"], 1.6), align="LEFT")
    key(r, 9.3, -6.2, 8.4, "NEHMEN", GOLD)
    key(r, 9.3, -8.6, 8.4, "NEU MISCHEN · 1 ENERGIE", ENERGY)
    return [((0.0, 0.4, 0.0), (0.0, -12.0, 42.0), 38, "oeffnung_tisch"), ((-9.1, 3.6, 0.2), (-13.0, -8.0, 9.5), 50, "oeffnung_nah"),
            ((7.6, 4.6, 0.2), (4.6, -6.5, 8.0), 50, "oeffnung_fertigung")]


def pack(r, x, y, sort, grade, grade_tint, limit, price, cells):
    tint = TINT[sort]
    b(r, "Paketwanne", x, y, 0, 6.5, 4.6, 0.08, sv.m_dark())
    sv.ring(r, "Wannenrand", x, y, 0, (6.7, 4.8), (6.5, 4.6), 0.14, cs.m_steel())
    z = 0.08
    led.rounded_box(r, "Huelle", (5.8, 3.9, 0.5), (x, y, z + 0.25), sv.m_lack(), 0.25, 0.03, 6).parent = r
    top = z + 0.5
    b(r, "Lichtkante", x, y - 1.95, z + 0.2, 4.6, 0.03, 0.07, sv.glow(tint, 3.0))
    # Sichtfenster: die vorderste Form als leuchtender Druck unter Glas
    wx = x - 1.3
    sv.ring(r, "Fensterrahmen", wx, y, top, (3.0, 3.0), (2.8, 2.8), 0.03, cs.m_steel())
    b(r, "Fenstergrund", wx, y, top, 2.8, 2.8, 0.005, sv.m_dark())
    far = (max(c[0] for c in cells) + 1, max(c[1] for c in cells) + 1)
    step = 0.62
    for c in cells:
        b(r, "Druck", wx + (c[0] - (far[0] - 1) * 0.5) * step, y - (c[1] - (far[1] - 1) * 0.5) * step, top + 0.006,
          step - 0.08, step - 0.08, 0.006, sv.glow(tint, 2.4))
    b(r, "Fensterglas", wx, y, top + 0.02, 2.8, 2.8, 0.03, sv.m_glass(0.12))
    face = sv.flat(top + 0.004)
    sv.text(r, sd.NAMES[sort], face, x + 1.55, y + 1.05, 0.52, sv.glow(tint, 2.6))
    sv.text(r, limit, face, x + 1.55, y + 0.3, 0.4, sv.glow(PALE, 1.4))
    for k in range(3):
        dm.cyl(r, "Option", 0.11, 0.02, (x + 1.2 + k * 0.36, y - 0.4, top + 0.01), sv.glow(tint, 2.6), 20)
    b(r, "Schaerpe", x + 1.55, y - 1.2, top, 2.0, 0.6, 0.02, led.mat("Schaerpe_" + grade, led.lin(grade_tint), 1.0, 0.25))
    sv.text(r, grade, sv.flat(top + 0.024), x + 1.55, y - 1.2, 0.42, led.mat("Schaerpentext", (0.01, 0.01, 0.012), 0.0, 0.5))
    b(r, "Schild", x, y - 3.2, 0, 6.5, 1.0, 0.1, sv.m_lack())
    sv.text(r, price, sv.flat(0.105), x, y - 3.2, 0.62, sv.glow(MONEY, 2.8))


def scene_theke(r):
    pack(r, -7.2, 3.0, "zahl", "STANDARD", "#e4e5ea", "BIS 3 ZELLEN", "ZAHLEN  $9", sb.LINIE3)
    pack(r, 0.0, 3.0, "material", "EDEL", "#b9c0cc", "BIS 3 × 3", "MATERIAL  $15", sb.RING3)
    pack(r, 7.2, 3.0, "rune", "ROYAL", "#efc56f", "BIS 4 × 4", "RUNEN  $25", sb.RING4)
    # Schubfach unter der Theke: Stiftraster 4 × 3, ein Einzel-Stempel 1 : 1
    dy = -7.6
    b(r, "Thekenleiste", 0, -2.6, 0, 21.4, 1.0, 0.3, sv.m_lack())
    sv.text(r, "UNTER DER THEKE", sv.flat(0.305), 0, -2.6, 0.55, sv.glow(ENERGY, 2.4))
    bay(r, 0, dy, 4, 3, "rune", sb.X3, 1, 2)
    nose_y = dy - 3 * U * 0.5 - 1.1
    b(r, "Nase", 0, nose_y, 0, 4 * U + 1.0, 1.1, 0.34, sv.m_lack())
    b(r, "Nasenlicht", 0, nose_y - 0.56, 0.12, 4 * U, 0.03, 0.06, sv.glow(ENERGY, 3.0))
    sv.text(r, "KREUZSTICH 3 × 3  ·  4 ENERGIE", sv.flat(0.345), 0, nose_y, 0.56, sv.glow(ENERGY, 2.8))
    return [((0.0, -3.6, 0.0), (0.0, -16.0, 36.0), 38, "theke_tisch"), ((3.4, 2.4, 0.4), (0.6, -6.0, 6.5), 50, "theke_pakete"),
            ((0.0, -7.8, 0.2), (-4.0, -16.5, 7.5), 50, "theke_schubfach")]


SCENES = {"oeffnung": scene_oeffnung, "theke": scene_theke}

if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else list(SCENES)
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    for name, fn in SCENES.items():
        if name not in only:
            continue
        sd.clear()
        for target, eye, lens, shot in fn(cs.root("Stempelszene")):
            sv.shoot(cam, aim, scene, target, eye, lens, os.path.join(out, "%s.png" % shot))
    print("ok")
