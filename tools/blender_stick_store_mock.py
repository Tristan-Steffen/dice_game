"""Fumble: ENTWURF - das LAGER der Riegel (2026-12-14), 40 Riegel in vier Sorten.
  a_bank      SPEICHERBANK: 4 × 10 schräge Schlitze, je Schlitz ein Fenster (Form, Wert), der Riegel steckt
              bis auf sein Ende im Tisch
  b_regal     SCHRÄGREGAL: die Riegel stehen auf der Langkante und lehnen zurück, der obere Rand ist beschriftet
  c_karussell UMLAUF je Sorte: drei Riegel liegen flach im Fenster, der Rest rollt nach
  d_flach     flache Wanne, zwei Reihen zu zwanzig
Aufruf: blender -b -P tools/blender_stick_store_mock.py -- <ausgabe-ordner> [a,b,c,d]
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_stick_slot_mock as sm

sb, sv, cs, dm, led = sm.sb, sm.sv, sm.cs, sm.dm, sm.led
b, TINT = sm.b, sm.TINT
W, L, T = sm.W, sm.L, sm.T

SORTS = ["zahl", "material", "rune", "sonder"]
NAMES = {"zahl": "ZAHL", "material": "MATERIAL", "rune": "RUNEN", "sonder": "SONDER"}
SHAPES = [sb.PUNKT, sb.PAAR, sb.LINIE3, sb.WINKEL, sm.T4, sm.QUADRAT, sm.STUFE, sb.KREUZ, sm.BARREN, sb.RING3]
CHARGES = [(1, 1), (2, 2), (1, 2), (3, 3), (2, 3), (1, 1), (2, 2), (1, 3), (1, 1), (2, 2)]


def items(sort):
    k = SORTS.index(sort)
    return [(sort, SHAPES[(i * 3 + k) % len(SHAPES)], CHARGES[(i + k * 2) % len(CHARGES)]) for i in range(10)]


def child(parent, name, loc=(0, 0, 0), rot=(0, 0, 0)):
    o = cs.root(name)
    o.parent = parent
    o.location = loc
    o.rotation_euler = rot
    return o


def lamps(l, charges, cap, x, y, along_x=True):
    for k in range(cap):
        off = (k - (cap - 1) * 0.5) * 0.3
        dm.cyl(l, "Ladung", 0.09, 0.03, (x + off, y, 0.015) if along_x else (x, y + off, 0.015),
               sv.glow("#ffffff", 5.0) if k < charges else sv.m_dark(), 20)


def fresh_deck(old):
    if old is not None:
        for ob in [old] + list(old.children_recursive):
            bpy.data.objects.remove(ob, do_unlink=True)
    for ob in [o for o in bpy.data.objects if o.name.startswith("Lagerszene")]:
        for kid in list(ob.children_recursive) + [ob]:
            bpy.data.objects.remove(kid, do_unlink=True)
    deck = sv.deck([])
    bpy.data.objects["Seite"].data.materials[0] = sv.m_pcb()
    return deck


def pit(r, cx, cy, w, d, deep):
    cutter = led.rounded_box(r, "Loch", (w, d, deep * 2), (cx, cy, 0.0), sv.m_pit(), 0.0, 0.0)
    led.cut(bpy.data.objects["Seite"], cutter)
    b(r, "Boden", cx, cy, -deep - 0.04, w, d, 0.04, sv.m_lack())
    sv.ring(r, "Wand", cx, cy, -deep, (w, d), (w - 0.08, d - 0.08), deep, sv.m_pit())
    sv.ring(r, "Kante", cx, cy, -0.02, (w + 0.24, d + 0.24), (w, d), 0.04, cs.m_steel())


# --- A · SPEICHERBANK ----------------------------------------------------------------------------

def stub(r, item, x, y, z, out):
    """Das Ende eines schräg steckenden Riegels; out = so viel schaut heraus."""
    sort, cells, (charges, cap) = item
    s = child(r, "Riegelende", (x, y, z), (math.radians(60), 0, 0))
    b(s, "Platine", 0, (out - 0.8) * 0.5, 0, W, out + 0.8, 0.07, cs.m_board())
    b(s, "Deckel", 0, (out - 0.9) * 0.5, 0.07, W - 0.12, out + 0.7, T - 0.07, sb.m_body(sort))
    b(s, "Lichtkante", 0, out - 0.03, 0.07, W - 0.1, 0.06, T - 0.05, sv.glow(TINT[sort], 2.6))
    l = child(s, "Anzeige", (0, 0, T))
    lamps(l, charges, cap, 0, out - 0.36)
    if out > 2.0:
        sb.mark(l, sort, 0, 0, out - 1.15, 0.012, 0.8, 3.5)
        b(l, "Schirm", 0, out - 2.5, 0, 1.44, 1.3, 0.008, sv.m_screen())
        sm.mini(l, sort, cells, 0, out - 2.5, 0.3)


def window(r, item, x, y, z):
    sort, cells, _c = item
    b(r, "Fenster", x, y, z, 2.1, 0.96, 0.01, sv.m_screen())
    sv.ring(r, "Fensterrand", x, y, z + 0.01, (2.14, 1.0), (2.1, 0.96), 0.006, cs.m_steel())
    w = child(r, "Fensterbild", (0, 0, z + 0.012))
    sm.mini(w, sort, cells, x - 0.5, y, 0.2)
    sb.mark(w, sort, 0, x + 0.5, y, 0.004, 0.7, 3.5)


def scene_bank(r):
    px, py, top = 2.3, 1.85, 0.15
    wide, deep = px * 10 + 1.6, py * 4 + 0.5
    b(r, "Pult", 0.4, 0, 0, wide, deep, top, sv.m_lack())
    sv.ring(r, "Pultkante", 0.4, 0, top, (wide, deep), (wide - 0.1, deep - 0.1), 0.03, cs.m_steel())
    for j, sort in enumerate(SORTS):
        y0 = deep * 0.5 - 0.3 - (j + 1) * py     # Vorderkante der Reihe
        b(r, "Reihenlicht", 0.4, y0 + 0.03, top, wide - 0.5, 0.04, 0.02, sv.glow(TINT[sort], 2.0))
        sv.text(r, NAMES[sort], sv.flat(top + 0.004), -wide * 0.5 + 1.1, y0 + 0.5, 0.34, sv.glow(TINT[sort], 2.0))
        for k, item in enumerate(items(sort)):
            x = (k - 4.5) * px + 1.0
            empty = (j, k) in ((1, 7), (3, 8), (3, 9))
            ys = y0 + 1.3
            b(r, "Maul", x, ys + 0.12, top, W + 0.14, 0.42, 0.012, sv.m_dark())
            sv.ring(r, "Maulrand", x, ys + 0.12, top, (W + 0.22, 0.5), (W + 0.14, 0.42), 0.02, cs.m_steel())
            if empty:
                b(r, "Fenster", x, y0 + 0.62, top, 2.1, 0.96, 0.01, sv.m_screen())
                continue
            window(r, item, x, y0 + 0.62, top)
            stub(r, item, x, ys, top, 2.7 if (j, k) == (2, 4) else 0.7)
    return [((0.4, 0.0, 0.0), (0.4, -13.5, 44.0), 38, "tisch"), ((-4.0, -1.0, 0.3), (-9.5, -11.5, 8.0), 50, "nah")]


# --- B · SCHRÄGREGAL -----------------------------------------------------------------------------

LEAN = math.radians(35)


def edge_stick(r, item, x, y, lift=0.0):
    """Riegel auf der Langkante, zurückgelehnt; der obere Rand trägt Form, Wert und Ladungen."""
    sort, cells, (charges, cap) = item
    s = child(r, "Riegel", (x, y + lift * math.cos(LEAN), 0.06 + lift * math.sin(LEAN)), (LEAN, 0, 0))
    b(s, "Platine", 0, W * 0.5, 0, L, W, 0.07, cs.m_board())
    b(s, "Deckel", 0, W * 0.5 + 0.03, 0.07, L - 0.12, W - 0.18, T - 0.07, sb.m_body(sort))
    b(s, "Lichtkante", 0, W - 0.03, 0.07, L - 0.1, 0.06, T - 0.05, sv.glow(TINT[sort], 2.6))
    l = child(s, "Anzeige", (0, 0, T))
    b(l, "Schirm", -1.5, W - 0.48, 0, 0.74, 0.74, 0.008, sv.m_screen())
    sm.mini(l, sort, cells, -1.5, W - 0.48, 0.17)
    sb.mark(l, sort, 0, -0.1, W - 0.48, 0.012, 0.62, 3.5)
    lamps(l, charges, cap, 1.55, W - 0.48)


def scene_regal(r):
    pitch, lane = 0.82, L + 0.6
    deep = 9 * pitch + 2.2
    for j, sort in enumerate(SORTS):
        x = (j - 1.5) * lane
        y0 = -deep * 0.5 + 0.5
        b(r, "Bett", x, 0, 0, L + 0.3, deep, 0.06, sv.m_lack())
        sv.ring(r, "Bettkante", x, 0, 0.06, (L + 0.3, deep), (L + 0.2, deep - 0.1), 0.02, cs.m_steel())
        b(r, "Leiste", x, -deep * 0.5 - 0.45, 0, L + 0.3, 0.7, 0.1, sv.m_lack())
        b(r, "Leistenlicht", x, -deep * 0.5 - 0.12, 0.1, L + 0.1, 0.04, 0.02, sv.glow(TINT[sort], 2.2))
        sv.text(r, "%s 10" % NAMES[sort], sv.flat(0.104), x, -deep * 0.5 - 0.58, 0.4, sv.glow(TINT[sort], 2.4))
        for k, item in enumerate(items(sort)):
            y = y0 + k * pitch
            b(r, "Kamm", x, y - 0.06, 0.06, L + 0.1, 0.05, 0.1, cs.m_steel())
            edge_stick(r, item, x, y, 1.3 if (j, k) == (1, 5) else 0.0)
    return [((0.0, -0.3, 0.0), (0.0, -13.5, 44.0), 38, "tisch"), ((-3.0, -1.5, 0.5), (-8.5, -11.5, 8.0), 50, "nah")]


# --- C · KARUSSELL -------------------------------------------------------------------------------

def scene_karussell(r):
    lane, row = L + 1.3, W + 0.22
    deep = row * 3 + 2.6
    for j, sort in enumerate(SORTS):
        x = (j - 1.5) * lane
        pit(r, x, 0, L + 0.5, deep, 2.4)
        b(r, "Schachtlicht", x, deep * 0.5 - 0.06, -0.5, L + 0.1, 0.03, 0.04, sv.glow(TINT[sort], 1.6))
        stock = items(sort)
        for k in (-1, 0, 1):
            y = -k * row
            b(r, "Lamelle", x, y, -0.2, L + 0.3, row - 0.06, 0.1, sv.m_lack())
            b(r, "Rippe", x, y - row * 0.5 + 0.06, -0.1, L + 0.3, 0.05, 0.08, sv.glow(TINT[sort], 1.2))
            sort_, cells, (charges, cap) = stock[k + 3]
            sm.stick(r, sort_, cells, charges, cap, (x - L * 0.5, y, -0.1), math.pi * 0.5)
        # die kippenden Lamellen an beiden Enden
        for side, idx in ((1, 1), (-1, 5)):
            p = child(r, "Kipplamelle", (x, side * row * 1.5, -0.1), (-side * math.radians(58), 0, 0))
            b(p, "Lamelle", 0, side * row * 0.5, -0.1, L + 0.3, row - 0.06, 0.1, sv.m_lack())
            sort_, cells, (charges, cap) = stock[idx]
            sm.stick(p, sort_, cells, charges, cap, (-L * 0.5, side * row * 0.5, 0.0), math.pi * 0.5)
        # Rollschiene und Leiste
        gx = x + L * 0.5 + 0.5
        b(r, "Nut", gx, 0, 0, 0.14, deep - 0.4, 0.03, sv.m_dark())
        b(r, "Schieber", gx, deep * 0.12, 0.03, 0.2, (deep - 0.4) * 0.3, 0.05, sv.glow(TINT[sort], 2.4))
        b(r, "Leiste", x, -deep * 0.5 - 0.5, 0, L + 0.5, 0.7, 0.1, sv.m_lack())
        b(r, "Leistenlicht", x, -deep * 0.5 - 0.17, 0.1, L + 0.3, 0.04, 0.02, sv.glow(TINT[sort], 2.2))
        sv.text(r, "%s 3–5 / 10" % NAMES[sort], sv.flat(0.104), x, -deep * 0.5 - 0.63, 0.4, sv.glow(TINT[sort], 2.4))
    return [((0.0, -0.3, 0.0), (0.0, -13.5, 44.0), 38, "tisch"), ((-3.5, -1.0, 0.0), (-9.5, -11.5, 8.5), 50, "nah")]


# --- D · FLACH -----------------------------------------------------------------------------------

def scene_flach(r):
    pitch, row = 2.05, L + 0.35
    wide, deep, sink = pitch * 20 + 0.4, row * 2 + 0.3, 0.6
    pit(r, 0, 0, wide, deep, sink)
    b(r, "Lagerlicht", 0, deep * 0.5 - 0.06, -0.3, wide - 0.4, 0.03, 0.04, sv.glow("#4fd8e8", 1.6))
    stock = [items(s) for s in SORTS]
    for half in range(2):
        y = (0.5 - half) * row
        for k in range(20):
            x = (k - 9.5) * pitch
            sort_, cells, (charges, cap) = stock[half * 2 + k // 10][k % 10]
            b(r, "Bett", x, y, -sink, W + 0.12, L + 0.2, 0.04, led.mat("Lagerbett", (0.02, 0.022, 0.03), 0.0, 0.4))
            if k < 19:
                b(r, "Rippe", x + pitch * 0.5, y, -sink, 0.05, L + 0.2, 0.16, cs.m_steel())
            sm.stick(r, sort_, cells, charges, cap, (x, y + L * 0.5, -sink + 0.04))
    return [((0.0, -0.3, 0.0), (0.0, -13.5, 44.0), 38, "tisch"), ((-6.0, -1.0, 0.0), (-11.5, -11.5, 8.5), 50, "nah")]


SCENES = {"a_bank": scene_bank, "b_regal": scene_regal, "c_karussell": scene_karussell, "d_flach": scene_flach}


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    argv = sys.argv[sys.argv.index("--") + 1:]
    only = argv[1].split(",") if len(argv) > 1 else ["a", "b", "c", "d"]
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    bpy.ops.object.light_add(type="AREA", location=(0, 0, 9.0))
    bpy.context.active_object.data.energy = 2200.0
    bpy.context.active_object.data.size = 30.0
    deck = None
    for name, fn in SCENES.items():
        if name[0] not in only:
            continue
        deck = fresh_deck(deck)
        for target, eye, lens, shot in fn(cs.root("Lagerszene")):
            sv.shoot(cam, aim, scene, target, eye, lens, os.path.join(out, "%s_%s.png" % (name, shot)))
    print("ok")
