"""Fumble: drei ENTWÜRFE für den WÜRFEL-VORRAT als Bauteil der Platine (2026-12-03).
  a - SOCKELBANK: Stahlrahmen, je Sitz ein Sockel mit Emitter-Ring, Nummer und Statuslampe
  b - LADESTREIFEN: Schlitten aus Reihen-Lamellen auf zwei Schienen, vorn die Lichtschranken-Brücke
  c - KERNSPEICHER: Adressdrähte je Reihe und Spalte, der Würfel schwebt über der Kreuzung,
      darunter je Sitz ein Auskunfts-Fenster mit sechs Seiten-Lampen
Gebaut in Welt-Einheiten (Feld 15,6 × 13,0, Teilung 2,94, Würfelkante 1,7), gerendert mal S.
Die Mündung zur Warteschlange ist als OBERE Kante angenommen (Buch-Ordnung, Reihe 1 zuerst).

Aufruf (kopflos):
  blender -b -P tools/blender_pool_variants.py -- <ausgabe-ordner> [ansicht,...]
Ansichten: a_schraeg, a_oben, a_runde (ebenso b_, c_), vergleich, vergleich_runde.
Achsen: X = Bild-rechts, Y = Bild-oben, Z = Höhe, Tisch Z = 0.
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms
import blender_chip_screens as cs
import blender_luck_variants as lv

led = dm.led
discs, flat, silk, seg_window = lv.discs, lv.flat, lv.silk, lv.seg_window
S = 0.12
COLS, ROWS, P = 5, 4, 2.94
N = COLS * ROWS
W, H = 15.6, 13.0
EDGE, FLOAT = 1.7, 2.22
dm.HEX["cyan"] = "#35e0ff"
dm.HEX["licht"] = "#ffd36a"
dm.HEX["bernstein"] = "#ff6a1a"
dm.HEX["rot"] = "#ff4d5e"
dm.HEX["weiss"] = "#e8ecff"

DIGITS = [6, 3, 8, 1, 4, 2, 9, 5, 6, 1, 7, 3, 2, 8, 4, 6, 5, 1, 9, 3]
TINTS = ["weiss", "gold", "weiss", "material", "weiss", "zahl", "weiss", "rune", "kuehl", "weiss"]
FACES = ["weiss", "weiss", "gold", "material", "weiss", "rune", "zahl", "kuehl"]


def pool(name, flags, nxt, live):
    return {"name": name, "flags": flags, "next": nxt, "round": live,
            "left": N - sum(1 for v in flags.values() if v == "leer")}


LADEN = pool("LADEN · Sitz 8 gewählt (auf dem Podest), Sitz 13 im Labor, Sitz 4 Ersatz-Entwurf",
             {7: "gewaehlt", 12: "labor", 3: "ersatz"}, -1, False)
RUNDE = pool("RUNDE · sieben gezogen, Sitz 8 ist der nächste", {i: "leer" for i in range(7)}, 7, True)


def seat_xy(i):
    return (i % COLS - 2) * P, (1.5 - i // COLS) * P


def look(st, i):
    """Sitz i: (Würfel da, Ring-Farbe, Ring-Energie, Lampen-Farbe, Lampen-Energie)."""
    flag = st["flags"].get(i, "da")
    if flag == "leer":
        return False, "cyan", 0.04, "cyan", 0.03
    if flag == "gewaehlt":
        return False, "licht", 0.9, "licht", 2.8
    if flag == "labor":
        return False, "bernstein", 0.7, "bernstein", 2.6
    if flag == "ersatz":
        return True, "rot", 2.4, "rot", 2.8
    if flag == "pin":
        return True, "licht", 2.4, "licht", 2.8
    if i == st["next"]:
        return True, "licht", 2.8, "licht", 2.8
    return True, "cyan", 1.5, "cyan", 0.7


def die(parent, i, x, y, z, dim=False, key=None, digit=None, tilt=0.0):
    r = cs.root("Wuerfel%d" % i)
    r.parent = parent
    key = key or TINTS[i % len(TINTS)]
    c = dm.col(key)
    shade = 0.03 if dim else 0.1
    body = led.mat("Koerper_%s_%d" % (key, dim), (0.02 + c[0] * shade, 0.02 + c[1] * shade, 0.025 + c[2] * shade),
                   0.0, 0.22, clearcoat=0.9)
    led.rounded_box(r, "Koerper", (EDGE, EDGE, EDGE), (0, 0, 0), body, 0.2, 0.18)
    cs.text(r, str(digit if digit is not None else DIGITS[i % len(DIGITS)]), 0, 0, EDGE * 0.5 + 0.004, 0.95,
            dm.glow(key, 0.5 if dim else 2.4), "Ziffer")
    r.location = (x, y, z)
    r.rotation_euler = (tilt, 0, 0.0 if tilt else math.radians(((i * 37) % 11 - 5) * 1.6))
    return r


def place_dice(r, st, dy=0.0, base=0.0):
    z = base + (1.25 if st["round"] else FLOAT)
    for i in range(N):
        x, y = seat_xy(i)
        flag = st["flags"].get(i, "da")
        if look(st, i)[0]:
            die(r, i, x, y + dy, z, dim=flag == "ersatz")
        if flag == "ersatz":
            die(r, 100 + i, x, y + dy, z + 2.0, key="gold", digit=12)


def footer(r, st, title, y):
    silk(r, title, -W * 0.5 + 2.3, y, 0.5)
    seg_window(r, "Zaehler", "%d" % st["left"], W * 0.5 - 0.9, y, 0.6, "cyan", cs.m_steel())
    silk(r, "UNBENUTZT", W * 0.5 - 3.6, y, 0.4)


def bus(r, x, y, live, n=5):
    lines = [[(x, y + (k - (n - 1) * 0.5) * 0.24), (x - 3.2, y + (k - (n - 1) * 0.5) * 0.24)] for k in range(n)]
    cs.strips(r, "Bus", lines, 0.14, 0.006, lv.m_bahn())
    cs.strips(r, "BusLicht", lines, 0.045, 0.01, dm.glow("cyan", 2.2 if live else 0.2))
    silk(r, "WARTESCHLANGE", x - 1.7, y + 1.0, 0.34)


# --- A · SOCKELBANK ------------------------------------------------------------------------

def build_a(r, st):
    hw, hh = W * 0.5, H * 0.5
    cs.boxes(r, "Grund", [(0, 0, 0.03, W, H, 0.06)], lv.m_lack())
    cs.boxes(r, "Rahmen", cs.ring_items(0, 0, W + 1.3, H + 1.3, W, H, 0.2, 0.4), cs.m_steel())
    cs.boxes(r, "Muendung", [(0, hh + 0.33, 0.42, W - 0.6, 0.2, 0.05)], dm.glow("cyan", 2.2 if st["round"] else 0.4))
    screws = [flat(sx * (hw + 0.33), sy * (hh + 0.33), 0.402) for sx in (-1, 1) for sy in (-1, 1)]
    discs(r, "Schrauben", screws, 0.2, lv.m_lack())
    epoxy = led.mat("SockelEpoxid", (0.016, 0.018, 0.022), 0.0, 0.4, clearcoat=0.4)
    contacts = []
    for i in range(N):
        x, y = seat_xy(i)
        has, ring, e, lamp, le = look(st, i)
        led.rounded_box(r, "Sockel%d" % i, (2.56, 2.56, 0.3), (x, y, 0.21), epoxy, 0.22, 0.04)
        for k in range(6):
            o = (k - 2.5) * 0.3
            contacts += [flat(x + o, y + s * 1.1, 0.362) for s in (-1, 1)]
            contacts += [flat(x + s * 1.1, y + o, 0.362) for s in (-1, 1)]
        dm.cyl(r, "Kern%d" % i, 0.74, 0.02, (x, y, 0.362), lv.m_mulde(), 48)
        dm.annulus(r, "Ring%d" % i, x, y, 0.374, 0.74, 0.96, dm.glow(ring, e), 64)
        if has:
            dm.annulus(r, "Punkt%d" % i, x, y, 0.376, 0.0, 0.3, dm.glow(ring, e * 0.4), 32)
        cs.boxes(r, "Lampe%d" % i, [(x + 0.86, y - 0.86, 0.38, 0.3, 0.3, 0.05)], dm.glow(lamp, le))
        silk(r, "%d" % (i + 1), x - 0.84, y - 0.86, 0.32, 0.364)
    discs(r, "Kontakte", contacts, 0.055, cs.m_gold(), 10)
    if st["next"] >= 0:
        x, y = seat_xy(st["next"])
        cs.boxes(r, "Zeiger", [(-hw - 0.33, y, 0.42, 0.2, 1.7, 0.05), (x, hh + 0.33, 0.44, 1.7, 0.3, 0.06)],
                 dm.glow("licht", 2.8))
    bus(r, -hw - 0.65, hh + 0.33, st["round"])
    footer(r, st, "U12 VORRAT", -hh - 1.55)
    place_dice(r, st)


# --- B · LADESTREIFEN ----------------------------------------------------------------------

def build_b(r, st, lamps=False, tiles=False):
    hw, hh = W * 0.5, H * 0.5
    shift = 0
    while shift < ROWS and all(st["flags"].get(shift * COLS + c) == "leer" for c in range(COLS)):
        shift += 1
    dy = shift * P
    span, mid = H + 2.6, 1.3
    cs.boxes(r, "Wanne", [(0, mid, 0.02, W, span, 0.04)], lv.m_lack())
    cs.boxes(r, "Schienen", [(s * (hw + 0.42), mid, 0.26, 0.56, span, 0.52) for s in (-1, 1)], cs.m_steel())
    teeth = [(s * (hw + 0.05), mid - span * 0.5 + 0.3 + k * 0.49, 0.2, 0.18, 0.24, 0.4)
             for s in (-1, 1) for k in range(int(span / 0.49))]
    cs.boxes(r, "Zahnstange", teeth, lv.m_lack())
    plate = led.mat("Lamelle", (0.15, 0.16, 0.18), 1.0, 0.42)
    for row in range(-shift, ROWS):
        y = (1.5 - row) * P + dy - (shift * P if row < 0 else 0) * 0
        if row < 0:
            y = (1.5 - (ROWS + (-row - 1))) * P + dy
        if y > hh:
            continue
        real = 0 <= row < ROWS
        led.rounded_box(r, "Lamelle%d" % row, (W - 0.3, 2.6, 0.3), (0, y, 0.2), plate, 0.14, 0.05)
        cs.boxes(r, "Lippe%d" % row, [(0, y + s * 1.24, 0.37, W - 0.7, 0.1, 0.06) for s in (-1, 1)], cs.m_steel())
        any_die = False
        for c in range(COLS):
            i = row * COLS + c
            x = (c - 2) * P
            has, ring, e, lamp, le = look(st, i) if real else (False, "cyan", 0.04, "cyan", 0.03)
            any_die = any_die or has
            dm.cyl(r, "Napf%d_%d" % (row, c), 1.02, 0.1, (x, y, 0.38), lv.m_lack(), 64)
            dm.annulus(r, "Ring%d_%d" % (row, c), x, y, 0.434, 0.72, 0.92, dm.glow(ring, e), 64)
            if tiles:
                tx = x - 1.38
                tag = "%d_%d" % (row, c)
                led.rounded_box(r, "Kachel" + tag, (0.6, 0.95, 0.1), (tx, y, 0.39), lv.m_glas(), 0.08, 0.02)
                cs.boxes(r, "KachelRand" + tag, cs.ring_items(tx, y, 0.68, 1.03, 0.6, 0.95, 0.39, 0.1),
                         dm.glow(lamp, le))
                cs.boxes(r, "Steg" + tag, [(x - 1.0, y, 0.37, 0.12, 0.14, 0.04)], dm.glow(lamp, le))
                if real:
                    cs.text(r, "%d" % (i + 1), tx, y, 0.445, 0.36, dm.glow(lamp, max(le, 0.3)), "Nr" + tag)
            elif lamps:
                cs.boxes(r, "Lampe%d_%d" % (row, c), [(x + 1.2, y - 0.98, 0.37, 0.3, 0.3, 0.05)], dm.glow(lamp, le))
                if real:
                    silk(r, "%d" % (i + 1), x - 1.2, y - 0.98, 0.32, 0.354)
            else:
                cs.boxes(r, "Lampe%d_%d" % (row, c), [(x, y - 1.24, 0.41, 0.9, 0.11, 0.03)], dm.glow(lamp, le))
        active = real and st["next"] >= 0 and st["next"] // COLS == row
        cs.boxes(r, "Reihe%d" % row, [(s * (hw + 0.42), y, 0.54, 0.3, 1.5, 0.05) for s in (-1, 1)],
                 dm.glow("licht", 2.8) if active else dm.glow("cyan", 0.5 if any_die else 0.04))
    # die Brücke über der Mündung: je Spalte eine Gabel-Lichtschranke
    by = hh + 1.05
    bh = 0.56 if lamps else 0.84
    cs.boxes(r, "Bruecke", [(0, by, bh * 0.5, W + 1.7, 0.7, bh)], cs.m_steel())
    cs.boxes(r, "BrueckeLicht", [(0, by - 0.36, 0.5, W - 0.4, 0.02, 0.1)], dm.glow("cyan", 2.2 if st["round"] else 0.4))
    cs.boxes(r, "Gabeln", [((c - 2) * P + s * 1.05, by - 0.5, bh * 0.6, 0.2, 0.5, bh * 1.2) for c in range(COLS) for s in (-1, 1)],
             lv.m_lack())
    if st["next"] >= 0:
        x = (st["next"] % COLS - 2) * P
        cs.boxes(r, "Zeiger", [(x, by, bh + 0.02, 1.7, 0.4, 0.04)], dm.glow("licht", 2.8))
    if not tiles:
        seg_window(r, "Zaehler", "%d" % st["left"], hw - 0.6, by, 0.42, "cyan", z=bh, pad=0.12)
    silk(r, "MÜNDUNG", -hw + 1.6, by + 0.75, 0.36)
    bus(r, -hw - 0.9, by, st["round"])
    if tiles:
        footer(r, st, "U12 VORRAT", -hh - 1.0)
    else:
        silk(r, "U12 VORRAT", -hw + 2.3, -hh - 0.75, 0.5)
    place_dice(r, st, dy, 0.1)


def build_b2(r, st):
    build_b(r, st, True)


def build_b3(r, st):
    build_b(r, st, True, True)


# --- C · KERNSPEICHER ----------------------------------------------------------------------

def build_c(r, st):
    hw, hh = W * 0.5, H * 0.5
    cs.boxes(r, "Grund", [(0, 0, 0.02, W, H, 0.04)], lv.m_lack())
    cs.boxes(r, "Rahmen", cs.ring_items(0, 0, W + 0.36, H + 0.36, W, H, 0.08, 0.16), cs.m_gold())
    nxt = st["next"]
    ferrite = led.mat("Ferrit", (0.02, 0.02, 0.024), 0.3, 0.5)
    glass = lv.m_glas()
    for row in range(ROWS):
        y = (1.5 - row) * P + 0.3
        on = nxt >= 0 and nxt // COLS == row
        cs.boxes(r, "KlemmeX%d" % row, [(-hw - 0.55, y, 0.16, 0.7, 0.6, 0.32)], cs.m_gold())
        cs.strips(r, "DrahtX%d" % row, [[(-hw - 0.55, y), (hw - 0.2, y)]], 0.13 if on else 0.07, 0.27,
                  dm.glow("licht", 2.8) if on else cs.m_gold())
        silk(r, "%d" % (row + 1), -hw - 1.3, y, 0.42)
    for c in range(COLS):
        x = (c - 2) * P
        on = nxt >= 0 and nxt % COLS == c
        cs.boxes(r, "KlemmeY%d" % c, [(x, hh + 0.55, 0.16, 0.6, 0.7, 0.32)], cs.m_gold())
        cs.strips(r, "DrahtY%d" % c, [[(x, hh + 0.55), (x, -hh + 0.2)]], 0.13 if on else 0.07, 0.3,
                  dm.glow("licht", 2.8) if on else cs.m_gold())
        silk(r, "ABCDE"[c], x, hh + 1.3, 0.42)
    lit, dark = {}, []
    for i in range(N):
        x, y0 = seat_xy(i)
        y = y0 + 0.3
        has, ring, e, lamp, le = look(st, i)
        dm.annulus(r, "Kern%d" % i, x, y, 0.33, 0.62, 1.0, ferrite, 64)
        dm.annulus(r, "Ring%d" % i, x, y, 0.335, 0.4, 0.6, dm.glow(ring, e), 64)
        ty = y0 - 1.02
        led.rounded_box(r, "Fenster%d" % i, (2.5, 0.62, 0.12), (x, ty, 0.08), glass, 0.08, 0.02)
        cs.boxes(r, "FensterRand%d" % i, cs.ring_items(x, ty, 2.6, 0.72, 2.5, 0.62, 0.1, 0.1),
                 dm.glow(lamp, le) if (not has or lamp != "cyan") else cs.m_steel())
        for k in range(6):
            item = (x + (k - 2.5) * 0.37, ty, 0.145, 0.27, 0.38, 0.02)
            if has:
                lit.setdefault(FACES[(i * 3 + k * 5) % len(FACES)], []).append(item)
            else:
                dark.append(item)
    for key, items in lit.items():
        cs.boxes(r, "Seiten_" + key, items, dm.glow(key, 2.2))
    if dark:
        cs.boxes(r, "SeitenAus", dark, lv.m_mulde())
    bus(r, -hw - 0.9, hh + 0.55, st["round"], 4)
    footer(r, st, "U12 VORRAT", -hh - 1.2)
    place_dice(r, st, 0.3)


# --- Runde 4 · die Würfel SITZEN (echtes Raster 5 Reihen × 6 Spalten, Loch 17,64 × 14,70) ----

C2, R2 = 6, 5
N2 = C2 * R2
W2, H2 = C2 * P, R2 * P
SIT = 1.63
LADEN2 = {"name": "LADEN · Sitz 9 auf dem Podest, 16 im Labor, 4 Ersatz-Entwurf, 23 angeheftet",
          "flags": {8: "gewaehlt", 15: "labor", 3: "ersatz", 22: "pin"}, "next": -1, "round": False, "left": 28}
RUNDE2 = {"name": "RUNDE · acht gezogen, Sitz 9 ist der nächste", "flags": {i: "leer" for i in range(8)},
          "next": 8, "round": True, "left": 22}


def seat2(i):
    return (i % C2 - (C2 - 1) * 0.5) * P, ((R2 - 1) * 0.5 - i // C2) * P


def frame2(r, st):
    """Fassung wie im Spiel gemessen: schmale Schienen, Brücke mit Zähler, Spalten-Lampe und Zeiger."""
    hw, hh = W2 * 0.5, H2 * 0.5
    cs.boxes(r, "Wanne", [(0, 0, 0.02, W2, H2, 0.04)], lv.m_lack())
    cs.boxes(r, "Schienen", [(s * (hw + 0.22), 0.45, 0.15, 0.26, H2 + 0.9, 0.3) for s in (-1, 1)], cs.m_steel())
    by = hh + 0.53
    cs.boxes(r, "Bruecke", [(0, by, 0.21, W2 + 0.8, 0.82, 0.42)], cs.m_steel())
    cs.boxes(r, "BrueckeLicht", [(0, hh + 0.05, 0.03, W2, 0.05, 0.02)], dm.glow("cyan", 2.2 if st["round"] else 0.4))
    if st["next"] >= 0:
        cs.boxes(r, "Zeiger", [(seat2(st["next"])[0], by - 0.3, 0.44, 1.6, 0.16, 0.04)], dm.glow("licht", 2.8))
    seg_window(r, "Zaehler", "%d" % st["left"], hw - 0.6, by + 0.08, 0.36, "cyan", z=0.42, pad=0.1)
    silk(r, "UNBENUTZT", hw - 3.0, by + 0.08, 0.26, 0.424)
    silk(r, "VORRAT", -hw + 1.3, by + 0.08, 0.34, 0.424)
    plate = led.mat("Lamelle", (0.15, 0.16, 0.18), 1.0, 0.42)
    for row in range(R2):
        y = ((R2 - 1) * 0.5 - row) * P
        led.rounded_box(r, "Lamelle%d" % row, (W2 - 0.1, 2.8, 0.26), (0, y, 0.17), plate, 0.14, 0.05)
        cs.boxes(r, "Lippe%d" % row, [(0, y + s * 1.34, 0.33, W2 - 0.3, 0.08, 0.06) for s in (-1, 1)], cs.m_steel())
    return 0.3


def tile2(r, i, x, y, top, lamp, le, wide=0.86, high=1.1):
    """Die Sitz-Kachel in der Lücke links vom Würfel: sitzend bleibt die Lücke 1,31 breit."""
    tx = x - P * 0.5
    tag = "%d" % i
    led.rounded_box(r, "Kachel" + tag, (wide, high, 0.1), (tx, y, top + 0.05), lv.m_glas(), 0.1, 0.02)
    cs.boxes(r, "KachelRand" + tag, cs.ring_items(tx, y, wide + 0.1, high + 0.1, wide, high, top + 0.05, 0.1),
             dm.glow(lamp, le))
    cs.text(r, "%d" % (i + 1), tx, y, top + 0.105, 0.5, dm.glow(lamp, max(le, 0.3)), "Nr" + tag)


def seated(r, st, top, tilt=0.0, lift=0.0):
    hf = SIT * 0.5
    rise = hf * (math.cos(tilt) + abs(math.sin(tilt)))
    for i in range(N2):
        x, y = seat2(i)
        flag = st["flags"].get(i, "da")
        if look(st, i)[0]:
            d = die(r, i, x, y, top + lift + rise + (0.9 if flag == "pin" else 0.0), dim=flag == "ersatz", tilt=tilt)
            d.scale = (SIT / EDGE,) * 3
        if flag == "ersatz":
            d = die(r, 100 + i, x, y, top + lift + rise + 2.2, key="gold", digit=12, tilt=tilt)
            d.scale = (SIT / EDGE,) * 3


def build_d(r, st):
    """FASSUNG: der Würfel sitzt in einem leuchtenden Kragen, der seinen Fuß umfaßt."""
    top = frame2(r, st)
    for i in range(N2):
        x, y = seat2(i)
        has, ring, e, lamp, le = look(st, i)
        cs.boxes(r, "Bett%d" % i, [(x, y, top + 0.01, 1.9, 1.9, 0.02)], lv.m_mulde())
        cs.boxes(r, "Kragen%d" % i, cs.ring_items(x, y, 2.16, 2.16, 1.8, 1.8, top + 0.11, 0.22), cs.m_steel())
        cs.boxes(r, "KragenLicht%d" % i, cs.ring_items(x, y, 2.04, 2.04, 1.86, 1.86, top + 0.23, 0.02),
                 dm.glow(ring, e))
        tile2(r, i, x, y, top, lamp, le, 0.6, 1.0)
    seated(r, st, top)


def build_d2(r, st):
    """FASSUNG, Runde 2: flacherer Kragen, breitere Lichtkante, schwacher Lichtgrund im Bett."""
    top = frame2(r, st)
    for i in range(N2):
        x, y = seat2(i)
        has, ring, e, lamp, le = look(st, i)
        cs.boxes(r, "Bett%d" % i, [(x, y, top + 0.01, 1.84, 1.84, 0.02)],
                 dm.glow(ring, min(e, 2.4) * 0.14) if e > 0.1 else lv.m_mulde())
        cs.boxes(r, "Kragen%d" % i, cs.ring_items(x, y, 2.1, 2.1, 1.84, 1.84, top + 0.07, 0.14), cs.m_steel())
        cs.boxes(r, "KragenLicht%d" % i, cs.ring_items(x, y, 2.06, 2.06, 1.84, 1.84, top + 0.15, 0.02),
                 dm.glow(ring, e))
        tile2(r, i, x, y, top, lamp, le, 0.6, 1.0)
    seated(r, st, top)


def build_e(r, st):
    """LICHTSOCKEL: der Würfel steht auf einer Glasplatte, die in der Zustandsfarbe von unten leuchtet."""
    top = frame2(r, st)
    for i in range(N2):
        x, y = seat2(i)
        has, ring, e, lamp, le = look(st, i)
        led.rounded_box(r, "Sockel%d" % i, (2.0, 2.0, 0.28), (x, y, top + 0.14),
                        dm.glow(ring, e * 0.55 if has else e * 0.8), 0.16, 0.05)
        cs.boxes(r, "SockelFuss%d" % i, cs.ring_items(x, y, 2.12, 2.12, 2.0, 2.0, top + 0.05, 0.1), lv.m_lack())
        tile2(r, i, x, y, top, lamp, le, 0.62, 1.0)
    seated(r, st, top, lift=0.28)


def build_f(r, st):
    """KEIL: der Würfel lehnt 22° zum Betrachter auf einem Keil, vor ihm ein Lichtbalken in der Rinne."""
    top = frame2(r, st)
    tilt = math.radians(22)
    for i in range(N2):
        x, y = seat2(i)
        has, ring, e, lamp, le = look(st, i)
        cs.boxes(r, "Keil%d" % i, [(x, y + 0.5, top + 0.17, 1.8, 0.7, 0.34), (x, y + 0.05, top + 0.08, 1.8, 0.5, 0.16)],
                 lv.m_lack())
        cs.boxes(r, "Anschlag%d" % i, [(x, y - 0.98, top + 0.14, 1.9, 0.16, 0.28)], cs.m_steel())
        cs.boxes(r, "Balken%d" % i, [(x, y - 1.14, top + 0.2, 1.7, 0.1, 0.2)], dm.glow(ring, e))
        tile2(r, i, x, y, top, lamp, le, 0.6, 1.0)
    seated(r, st, top, tilt, 0.12)


VARIANTS = {"a": ("A · SOCKELBANK", build_a), "b": ("B · LADESTREIFEN", build_b),
            "c": ("C · KERNSPEICHER", build_c),
            "b2": ("B2 · LADESTREIFEN mit Sitz-Lampen", build_b2),
            "b3": ("B3 · LADESTREIFEN mit Sitz-Kacheln und Zähler", build_b3),
            "d": ("D · FASSUNG", build_d), "e": ("E · LICHTSOCKEL", build_e), "f": ("F · KEIL", build_f),
            "d2": ("D2 · FASSUNG mit Lichtgrund", build_d2)}


# --- Bühne und Ansichten -------------------------------------------------------------------

def unit(key, st, x=0.0):
    r = cs.root("Vorrat_" + key)
    VARIANTS[key][1](r, st)
    r.location = (x, 0, 0.001)
    r.scale = (S, S, S)
    return r


def view(key, kind, out):
    cam, aim = lv.stage()
    sat = key[0] in "def"
    st = (RUNDE2 if sat else RUNDE) if kind in ("runde", "flachrunde") else (LADEN2 if sat else LADEN)
    unit(key, st)
    ms.label("%s  —  %s" % (VARIANTS[key][0], st["name"]), 0, -1.32, 0.05)
    path = os.path.join(out, "%s_%s.png" % (key, kind))
    if kind in ("flach", "flachrunde"):
        # nahe an der Spielkamera: flacher Blick von vorn
        lv.shoot(cam, aim, path, (-0.05, 0.05, 0.05), (-0.05, -4.1, 2.9), 50)
    elif kind == "oben":
        lv.shoot(cam, aim, path, (-0.1, 0.02, 0), (-0.1, 0.02, 8), ortho=3.5)
    else:
        lv.shoot(cam, aim, path, (-0.08, -0.12, 0.1), (-0.08, -3.0, 4.1), 50)


def view_vergleich(out, st, name, keys="abc"):
    cam, aim = lv.stage()
    for i, key in enumerate(keys):
        x = (i - 1) * 2.75
        unit(key, st, x)
        ms.label(VARIANTS[key][0], x, -1.4, 0.1)
    lv.shoot(cam, aim, os.path.join(out, name + ".png"), (-0.1, -0.15, 0), (-0.1, -7.6, 11.6), 50)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    only = argv[1].split(",") if len(argv) > 1 else []
    jobs = ["%s_%s" % (k, v) for k in VARIANTS for v in ("schraeg", "oben", "runde")]
    jobs += ["%s_%s" % (k, v) for k in ("d", "e", "f", "d2") for v in ("flach", "flachrunde")]
    jobs += ["vergleich", "vergleich_runde", "sitzend", "sitzend_runde"]
    for job in jobs:
        if only and not any(job == o or job.startswith(o + "_") for o in only):
            continue
        if job.startswith("sitzend"):
            view_vergleich(out, RUNDE2 if job.endswith("runde") else LADEN2, job, "def")
        elif job.startswith("vergleich"):
            view_vergleich(out, RUNDE if job.endswith("runde") else LADEN, job)
        else:
            key, kind = job.split("_")
            view(key, kind, out)
    print("ok")
