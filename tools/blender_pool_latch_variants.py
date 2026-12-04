"""Fumble: ENTWÜRFE für den RIEGEL des Vorrats und für das VORRATS-FELD als Ganzes (2026-12-03).
Riegel (je Sitz, wie der Würfel in seiner Fassung einrastet):
  r1 - KLAUEN: vier Backen fahren aus dem Kragen an die Würfelseiten, ihre Spitzen leuchten
  r2 - BÜGEL: ein Drahtbügel klappt über die vordere Oberkante und hält den Würfel nieder
  r3 - ECKSPANNER: vier Winkel gleiten diagonal an die senkrechten Würfelkanten
  r4 - KONTAKTLEISTE: Federkontakte schießen aus einer Epoxid-Wand an die Seiten, der Spalt leuchtet
  r5 - KNIEHEBEL: ein Spannhebel neben dem Sitz senkt seinen Druckteller auf die Oberseite
Feld (das ganze Loch samt Fassung, Riegel r1 als Platzhalter):
  f1 - PRÄZISIONSRAHMEN: ein ruhiger Rahmen, Mündung als Lichtleiste mit Pfeilen, Zähler in der Ecke
  f2 - SPEICHERBANK: jede Reihe ein Modul in einem Sockel mit Auswerfern, oben der Bus
  f3 - WABENFELD: Stahlrippen zwischen den Mulden, der Mulden-Boden leuchtet, oben Spalten-Schleusen
Welt-Maße wie im Spiel: Loch 17,64 × 14,70, Teilung 2,94, Würfelkante 1,92.

Aufruf (kopflos):
  blender -b -P tools/blender_pool_latch_variants.py -- <ausgabe-ordner> [job,...]
Jobs: r1_nah, r1_spiel ... r5_*, f1_laden, f1_runde, f1_oben ... f3_*.
Achsen: X = Bild-rechts, Y = Bild-oben (Mündung), Z = Höhe, Tisch Z = 0.
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms
import blender_chip_screens as cs
import blender_luck_variants as lv
import blender_pool_variants as pv

led = dm.led
silk, seg_window = lv.silk, lv.seg_window
S = 0.12
P = 2.94
C, R = 6, 5
N = C * R
W, H = C * P, R * P
D = 1.92
HD = D * 0.5
dm.HEX["blau"] = "#3d7bff"
dm.HEX["violett"] = "#9a6bff"
dm.HEX["licht"] = "#ffd36a"
dm.HEX["rot"] = "#ff4d5e"

LADEN = {"name": "LADEN · Sitz 9 auf dem Podest, 16 im Labor, 4 Ersatz-Entwurf, 23 angeheftet",
         "flags": {8: "gewaehlt", 15: "labor", 3: "ersatz", 22: "pin"}, "next": -1, "round": False, "left": 28}
RUNDE = {"name": "RUNDE · acht gezogen, Sitz 9 ist der nächste", "flags": {i: "leer" for i in range(8)},
         "next": 8, "round": True, "left": 22}
# Die Nahaufnahme: sechs Sitze, alle Zustände des Riegels.
NAH = {"name": "zu · nächster (gold) · gehoben (offen) / leer (offen) · zu · Ersatz (rot)",
       "flags": {2: "pin", 3: "leer", 5: "ersatz"}, "next": 1, "round": True, "left": 5}


def look(st, i):
    """Sitz i: (Würfel da, gehoben, Farbe, Energie)."""
    flag = st["flags"].get(i, "da")
    if flag == "leer":
        return False, False, "blau", 0.05
    if flag == "gewaehlt":
        return False, False, "licht", 1.6
    if flag == "labor":
        return False, False, "violett", 1.6
    if flag == "ersatz":
        return True, False, "rot", 2.4
    if flag == "pin":
        return True, True, "licht", 2.4
    if i == st["next"]:
        return True, False, "licht", 2.8
    return True, False, "blau", 1.5


def pivot(r, name, loc, rot):
    p = cs.root(name)
    p.parent = r
    p.location = loc
    p.rotation_euler = rot
    return p


def lit(key, e):
    return dm.glow(key, e) if e > 0.1 else lv.m_mulde()


def die(r, i, x, y, z, key=None, digit=None, dim=False):
    d = pv.die(r, i, x, y, z, dim=dim, key=key, digit=digit)
    d.rotation_euler = (0, 0, 0)
    d.scale = (D / pv.EDGE,) * 3
    return d


def bed(r, tag, x, y, t, key, e, half=0.99):
    cs.boxes(r, "Bett" + tag, [(x, y, t - 0.01, half * 2, half * 2, 0.02)],
             dm.glow(key, min(e, 2.4) * 0.14) if e > 0.1 else lv.m_mulde())


def collar(r, tag, x, y, t, key, e, out=1.25, inner=1.0, h=0.2, mat=None):
    cs.boxes(r, "Kragen" + tag, cs.ring_items(x, y, out * 2, out * 2, inner * 2, inner * 2, t + h * 0.5, h),
             mat or cs.m_steel())
    cs.boxes(r, "Kante" + tag, cs.ring_items(x, y, out * 2 - 0.08, out * 2 - 0.08, inner * 2 + 0.06,
                                             inner * 2 + 0.06, t + h + 0.006, 0.012), lit(key, e))


SIDES = [(1, 0), (-1, 0), (0, 1), (0, -1)]


# --- die fünf RIEGEL ---------------------------------------------------------------------------

def latch_r1(r, tag, x, y, t, shut, key, e):
    """KLAUEN: Backen in Schlitzen des Kragens, zu an der Würfelseite mit leuchtender Spitze."""
    bed(r, tag, x, y, t, key, e)
    collar(r, tag, x, y, t, key, e, 1.28, 1.0, 0.2)
    jaws, tips, slots = [], [], []
    for sx, sy in SIDES:
        along_x = sx != 0
        rad = HD + 0.01 + 0.07 if shut else 1.14
        top = t + (0.66 if shut else 0.22)
        cx, cy = x + sx * rad, y + sy * rad
        size = (0.14, 0.86) if along_x else (0.86, 0.14)
        jaws.append((cx, cy, top - 0.33, size[0], size[1], 0.66))
        tips.append((cx - sx * 0.02, cy - sy * 0.02, top + 0.012, size[0] * 0.6 if along_x else size[0],
                     size[1] if along_x else size[1] * 0.6, 0.024))
        slots.append((x + sx * 1.14, y + sy * 1.14, t + 0.203, 0.2 if along_x else 0.94, 0.94 if along_x else 0.2, 0.01))
    cs.boxes(r, "Schlitze" + tag, slots, lv.m_mulde())
    cs.boxes(r, "Backen" + tag, jaws, cs.m_steel())
    cs.boxes(r, "Spitzen" + tag, tips, lit(key, e * 1.2) if shut else lv.m_lack())


def latch_r2(r, tag, x, y, t, shut, key, e):
    """BÜGEL: Drahtbügel an zwei Scharnieren, zu liegt der Querstab vorn auf der Oberseite."""
    bed(r, tag, x, y, t, key, e)
    collar(r, tag, x, y, t, key, e, 1.12, 1.0, 0.16)
    hinge_z = t + 0.4
    rise, reach = D + 0.06 - 0.4, 0.55
    length = math.hypot(rise, reach)
    angle = math.atan2(reach, rise) if shut else -math.radians(52)
    cs.boxes(r, "Scharnier" + tag, [(x + s * 1.24, y, t + 0.25, 0.12, 0.42, 0.5) for s in (-1, 1)], lv.m_lack())
    cs.boxes(r, "Achse" + tag, [(x + s * 1.24, y, hinge_z, 0.16, 0.16, 0.16) for s in (-1, 1)], cs.m_gold())
    p = pivot(r, "Buegel" + tag, (x, y, hinge_z), (angle, 0, 0))
    cs.boxes(p, "Draht" + tag, [(s * 1.13, 0, length * 0.5, 0.08, 0.08, length) for s in (-1, 1)]
             + [(0, 0, length, 2.34, 0.12, 0.12)], cs.m_steel())
    cs.boxes(p, "Griff" + tag, [(0, 0, length + 0.066, 1.4, 0.07, 0.02)], lit(key, e * 1.2) if shut else lv.m_lack())


def latch_r3(r, tag, x, y, t, shut, key, e):
    """ECKSPANNER: vier Winkel, zu an den senkrechten Kanten, offen diagonal zurück und versenkt."""
    bed(r, tag, x, y, t, key, e)
    collar(r, tag, x, y, t, key, e, 1.4, 1.0, 0.18)
    arm, th, hgt = 0.62, 0.12, 0.78
    bodies, caps, pads = [], [], []
    for sx in (-1, 1):
        for sy in (-1, 1):
            off = 0.0 if shut else 0.24
            base = HD + 0.02 + off
            top = t + (hgt if shut else 0.26)
            ox, oy = x + sx * (base + th), y + sy * (base + th)
            a = (ox - sx * arm * 0.5, y + sy * (base + th * 0.5), arm, th)
            b = (x + sx * (base + th * 0.5), oy - sy * arm * 0.5, th, arm)
            for cx, cy, sx_, sy_ in (a, b):
                bodies.append((cx, cy, top - hgt * 0.5, sx_, sy_, hgt))
                caps.append((cx, cy, top + 0.012, sx_, sy_, 0.024))
            pads.append((x + sx * 1.2, y + sy * 1.2, t + 0.183, 0.36, 0.36, 0.01))
    cs.boxes(r, "Bahnen" + tag, pads, lv.m_mulde())
    cs.boxes(r, "Winkel" + tag, bodies, cs.m_steel())
    cs.boxes(r, "Kappen" + tag, caps, lit(key, e * 1.2) if shut else lv.m_lack())


def latch_r4(r, tag, x, y, t, shut, key, e):
    """KONTAKTLEISTE: Epoxid-Wand mit Federkontakten, zu überbrücken sie den Spalt, er leuchtet."""
    inner, out, h = 1.2, 1.38, 0.44
    bed(r, tag, x, y, t, key, e, inner)
    epoxy = led.mat("Wand", (0.016, 0.018, 0.022), 0.0, 0.4, clearcoat=0.4)
    cs.boxes(r, "Wand" + tag, cs.ring_items(x, y, out * 2, out * 2, inner * 2, inner * 2, t + h * 0.5, h), epoxy)
    cs.boxes(r, "WandRand" + tag, cs.ring_items(x, y, out * 2, out * 2, inner * 2, inner * 2, t + h + 0.01, 0.02),
             cs.m_gold())
    pins, tips, gaps, leds = [], [], [], []
    for sx, sy in SIDES:
        along_x = sx != 0
        for k in (-0.5, 0.0, 0.5):
            px, py = (x, y + k) if along_x else (x + k, y)
            near = HD + 0.005 if shut else inner - 0.05
            mid = (near + inner) * 0.5
            span = inner - near
            cx, cy = (x + sx * mid, py) if along_x else (px, y + sy * mid)
            pins.append((cx, cy, t + 0.26, span if along_x else 0.09, 0.09 if along_x else span, 0.09))
            tx, ty = (x + sx * (near + 0.02), py) if along_x else (px, y + sy * (near + 0.02))
            tips.append((tx, ty, t + 0.26, 0.05 if along_x else 0.12, 0.12 if along_x else 0.05, 0.12))
        gx, gy = (x + sx * (inner + HD) * 0.5, y) if along_x else (x, y + sy * (inner + HD) * 0.5)
        gaps.append((gx, gy, t + 0.004, (inner - HD) if along_x else 1.9, 1.9 if along_x else (inner - HD), 0.008))
        leds.append((x + sx * (out - 0.09), y + sy * (out - 0.09), t + h + 0.03, 0.1, 0.1, 0.03))
    cs.boxes(r, "Federn" + tag, pins, cs.m_steel())
    cs.boxes(r, "Kontakte" + tag, tips, lit(key, e * 1.2) if shut else cs.m_gold())
    cs.boxes(r, "Spalt" + tag, gaps, lit(key, e * 1.1) if shut else lv.m_mulde())
    cs.boxes(r, "Lampen" + tag, leds, lit(key, e) if shut else lv.m_lack())


def latch_r5(r, tag, x, y, t, shut, key, e):
    """KNIEHEBEL: Säule in der Lücke rechts, der Arm legt seinen Druckteller auf die Oberseite."""
    bed(r, tag, x, y, t, key, e)
    collar(r, tag, x, y, t, key, e, 1.12, 1.0, 0.16)
    px, py, pz = x + 1.3, y + 0.5, t + D + 0.36
    cs.boxes(r, "Saeule" + tag, [(px, py, (t + pz) * 0.5, 0.26, 0.46, pz - t)], lv.m_lack())
    cs.boxes(r, "Lager" + tag, [(px, py, pz, 0.32, 0.5, 0.2)], cs.m_steel())
    p = pivot(r, "Hebel" + tag, (px, py, pz), (0, 0 if shut else math.radians(90), 0))
    cs.boxes(p, "Arm" + tag, [(-0.62, 0, 0, 1.24, 0.18, 0.14), (-1.1, 0, -0.18, 0.1, 0.1, 0.24)], cs.m_steel())
    cs.boxes(p, "Teller" + tag, [(-1.1, 0, -0.33, 0.42, 0.42, 0.06)], lit(key, e * 0.9) if shut else lv.m_lack())
    cs.boxes(p, "Griff" + tag, [(0.42, 0, 0.1, 0.56, 0.16, 0.12)], lit(key, e * 1.2) if shut else lv.m_lack())


LATCHES = {"r1": ("R1 · KLAUEN", latch_r1), "r2": ("R2 · BÜGEL", latch_r2),
           "r3": ("R3 · ECKSPANNER", latch_r3), "r4": ("R4 · KONTAKTLEISTE", latch_r4),
           "r5": ("R5 · KNIEHEBEL", latch_r5)}


def seat_xy(i, cols=C, rows=R):
    return (i % cols - (cols - 1) * 0.5) * P, ((rows - 1) * 0.5 - i // cols) * P


def seats(r, st, latch, t, cols=C, rows=R):
    for i in range(cols * rows):
        x, y = seat_xy(i, cols, rows)
        has, lifted, key, e = look(st, i)
        latch(r, "%d" % i, x, y, t, has and not lifted, key, e)
        if has:
            die(r, i, x, y, t + HD + (D * 0.5 if lifted else 0.0), dim=st["flags"].get(i) == "ersatz")
        if st["flags"].get(i) == "ersatz" and st is not NAH:
            die(r, 100 + i, x, y, t + HD + 2.7, key="gold", digit=12)


def lamellae(r, rows, t, cols=C):
    plate = led.mat("Lamelle", (0.15, 0.16, 0.18), 1.0, 0.42)
    for row in range(rows):
        y = ((rows - 1) * 0.5 - row) * P
        led.rounded_box(r, "Lamelle%d" % row, (cols * P - 0.1, 2.8, t - 0.04), (0, y, (t - 0.04) * 0.5 + 0.02),
                        plate, 0.14, 0.04)


# --- Nahaufnahme und Spiel-Ansicht je Riegel ---------------------------------------------------

def build_latch_near(r, key):
    t = 0.3
    cs.boxes(r, "Wanne", [(0, 0, 0.02, 3 * P + 0.4, 2 * P + 0.4, 0.04)], lv.m_lack())
    lamellae(r, 2, t, 3)
    seats(r, NAH, LATCHES[key][1], t, 3, 2)


def build_latch_game(r, key, st):
    t = pv.frame2(r, st)
    seats(r, st, LATCHES[key][1], t)


# --- die drei FELDER ---------------------------------------------------------------------------

def chevron(r, name, x, y, z, size, mat):
    """Ein Pfeil nach Bild-oben aus zwei gedrehten Stäben."""
    for s in (-1, 1):
        p = pivot(r, "%s_%d" % (name, s), (x + s * size * 0.32, y, z), (0, 0, s * math.radians(-45)))
        cs.boxes(p, name + "Stab", [(0, 0, 0, size * 0.9, size * 0.2, 0.02)], mat)


def build_f1(r, st):
    """PRÄZISIONSRAHMEN: ein Rahmen aus Lack mit Stahl-Fase, Mündung als Lichtleiste mit Pfeilen."""
    hw, hh = W * 0.5, H * 0.5
    t = 0.26
    cs.boxes(r, "Wanne", [(0, 0, 0.02, W, H, 0.04)], lv.m_lack())
    cs.boxes(r, "Rahmen", cs.ring_items(0, -0.05, W + 0.9, H + 1.1, W, H, 0.12, 0.24), lv.m_lack())
    cs.boxes(r, "Fase", cs.ring_items(0, 0, W + 0.16, H + 0.16, W, H, 0.25, 0.04), cs.m_steel())
    live = st["round"]
    cs.boxes(r, "Leiste", [(0, hh + 0.36, 0.25, W - 4.4, 0.34, 0.04)], dm.glow("blau", 1.4 if live else 0.35))
    for c in range(C):
        x = (c - (C - 1) * 0.5) * P
        on = live and st["next"] >= 0 and st["next"] % C == c
        if abs(x) < hw - 2.4:
            chevron(r, "Pfeil%d" % c, x, hh + 0.36, 0.28, 0.42, dm.glow("licht", 2.8) if on else lv.m_lack())
    seg_window(r, "Zaehler", "%d" % st["left"], hw - 0.75, hh + 0.36, 0.3, "blau", z=0.24, pad=0.08)
    silk(r, "VORRAT", -hw + 1.1, hh + 0.36, 0.3, 0.245)
    for row in range(R):
        y = ((R - 1) * 0.5 - row) * P
        on = live and st["next"] >= 0 and st["next"] // C == row
        any_die = any(look(st, row * C + c)[0] for c in range(C))
        cs.boxes(r, "Reihe%d" % row, [(s * (hw + 0.23), y, 0.245, 0.14, 1.6, 0.02) for s in (-1, 1)],
                 dm.glow("licht", 2.8) if on else dm.glow("blau", 0.8 if any_die else 0.05))
    lamellae(r, R, t)
    seats(r, st, latch_r1, t)


def build_f2(r, st):
    """SPEICHERBANK: jede Reihe ein Modul im Sockel, Auswerfer an beiden Enden, oben der Bus."""
    hw, hh = W * 0.5, H * 0.5
    t = 0.42
    live = st["round"]
    cs.boxes(r, "Wanne", [(0, 0, 0.02, W, H, 0.04)], lv.m_lack())
    cs.boxes(r, "Rahmen", cs.ring_items(0, 0, W + 0.5, H + 0.5, W, H, 0.1, 0.2), cs.m_steel())
    board = led.mat("Modul", (0.02, 0.05, 0.04), 0.0, 0.45, clearcoat=0.5)
    sock = led.mat("Sockel", (0.03, 0.03, 0.035), 0.0, 0.5)
    for row in range(R):
        y = ((R - 1) * 0.5 - row) * P
        on = live and st["next"] >= 0 and st["next"] // C == row
        any_die = any(look(st, row * C + c)[0] for c in range(C))
        cs.boxes(r, "Sockel%d" % row, [(0, y, 0.12, W - 0.2, 2.82, 0.2)], sock)
        led.rounded_box(r, "Modul%d" % row, (W - 1.4, 2.6, 0.18), (0, y, t - 0.09), board, 0.1, 0.03)
        cs.boxes(r, "Finger%d" % row, [(0, y - 1.22, t - 0.05, W - 1.8, 0.12, 0.1)], cs.m_gold())
        key, e = ("licht", 2.8) if on else ("blau", 1.0 if any_die else 0.05)
        for s in (-1, 1):
            cs.boxes(r, "Auswerfer%d_%d" % (row, s), [(s * (hw - 0.36), y, 0.4, 0.4, 1.4, 0.56)], cs.m_steel())
            cs.boxes(r, "Lasche%d_%d" % (row, s), [(s * (hw - 0.36), y, 0.69, 0.3, 1.0, 0.03)], lit(key, e))
        silk(r, "DIMM%d" % (row + 1), -hw + 1.7, y + 1.18, 0.2, t + 0.002)
    by = hh + 0.5
    cs.boxes(r, "Bus", [(0, by, 0.2, W + 0.5, 0.8, 0.4)], sock)
    for c in range(C):
        x = (c - (C - 1) * 0.5) * P
        on = live and st["next"] >= 0 and st["next"] % C == c
        cs.boxes(r, "Pads%d" % c, [(x + k * 0.22, by, 0.405, 0.14, 0.5, 0.01) for k in range(-3, 4)],
                 dm.glow("licht", 2.8) if on else cs.m_gold())
    seg_window(r, "Zaehler", "%d" % st["left"], hw - 0.2, by, 0.34, "blau", z=0.4, pad=0.08)
    seats(r, st, latch_r1, t)


def build_f3(r, st):
    """WABENFELD: Stahlrippen zwischen den Mulden, der Boden leuchtet, oben die Spalten-Schleusen."""
    hw, hh = W * 0.5, H * 0.5
    t = 0.1
    live = st["round"]
    cs.boxes(r, "Wanne", [(0, 0, 0.02, W, H, 0.04)], lv.m_lack())
    rib_h, rib_w = 0.62, 0.22
    ribs = []
    for c in range(C + 1):
        ribs.append(((c - C * 0.5) * P, 0, rib_h * 0.5, rib_w, H, rib_h))
    for row in range(R + 1):
        ribs.append((0, (R * 0.5 - row) * P, rib_h * 0.5, W, rib_w, rib_h))
    cs.boxes(r, "Rippen", ribs, cs.m_steel())
    cs.boxes(r, "RippenLicht", [(x, y, rib_h + 0.006, max(sx - 0.14, 0.06), max(sy - 0.14, 0.06), 0.012)
                                for x, y, _z, sx, sy, _h in ribs], dm.glow("blau", 0.5))
    for i in range(N):
        x, y = seat_xy(i)
        has, lifted, key, e = look(st, i)
        cs.boxes(r, "Boden%d" % i, [(x, y, t - 0.01, P - rib_w - 0.04, P - rib_w - 0.04, 0.02)],
                 dm.glow(key, min(e, 2.4) * 0.3) if e > 0.1 else lv.m_mulde())
    by = hh + 0.5
    cs.boxes(r, "Kopf", [(0, by, 0.3, W + 0.5, 0.8, 0.6)], lv.m_lack())
    for c in range(C):
        x = (c - (C - 1) * 0.5) * P
        on = live and st["next"] >= 0 and st["next"] % C == c
        shift = 0.8 if on else 0.0
        cs.boxes(r, "Tor%d" % c, [(x + s * (0.62 + shift * 0.5), by - 0.42, 0.42, 1.2 - shift, 0.08, 0.5)
                                  for s in (-1, 1)], cs.m_steel())
        cs.boxes(r, "TorLicht%d" % c, [(x, by - 0.42, 0.06, 2.3, 0.06, 0.02)],
                 dm.glow("licht", 2.8) if on else lv.m_mulde())
    seg_window(r, "Zaehler", "%d" % st["left"], hw - 0.2, by + 0.05, 0.34, "blau", z=0.6, pad=0.08)
    silk(r, "VORRAT", -hw + 0.8, by + 0.05, 0.3, 0.602)
    seats(r, st, latch_r1, t)


FIELDS = {"f1": ("F1 · PRÄZISIONSRAHMEN", build_f1), "f2": ("F2 · SPEICHERBANK", build_f2),
          "f3": ("F3 · WABENFELD", build_f3)}


# --- Bühne -------------------------------------------------------------------------------------

def unit(name, build, x=0.0):
    r = cs.root(name)
    build(r)
    r.location = (x, 0, 0.001)
    r.scale = (S, S, S)
    return r


SPIEL = ((-0.05, 0.05, 0.05), (-0.05, -4.1, 2.9), 50)


def run(job, out):
    cam, aim = lv.stage()
    key, kind = job.split("_")
    path = os.path.join(out, job + ".png")
    if key in LATCHES:
        name = LATCHES[key][0]
        if kind == "nah":
            unit("Riegel_" + key, lambda r: build_latch_near(r, key))
            ms.label("%s  —  %s" % (name, NAH["name"]), 0, -0.62, 0.035)
            lv.shoot(cam, aim, path, (0, 0.03, 0.1), (0, -2.15, 1.9), 50)
        else:
            st = RUNDE if kind == "runde" else LADEN
            unit("Riegel_" + key, lambda r: build_latch_game(r, key, st))
            ms.label("%s  —  %s" % (name, st["name"]), 0, -1.32, 0.05)
            lv.shoot(cam, aim, path, *SPIEL)
    else:
        name, build = FIELDS[key]
        st = RUNDE if kind == "runde" else LADEN
        unit("Feld_" + key, lambda r: build(r, st))
        ms.label("%s  —  %s" % (name, st["name"]), 0, -1.32, 0.05)
        if kind == "oben":
            lv.shoot(cam, aim, path, (-0.1, 0.05, 0), (-0.1, 0.05, 8), ortho=2.6)
        else:
            lv.shoot(cam, aim, path, *SPIEL)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    jobs = ["%s_%s" % (k, v) for k in LATCHES for v in ("nah", "spiel")]
    jobs += ["%s_%s" % (k, v) for k in FIELDS for v in ("laden", "runde", "oben")]
    if len(argv) > 1:
        jobs = argv[1].split(",")
    for job in jobs:
        run(job, out)
    print("ok")
