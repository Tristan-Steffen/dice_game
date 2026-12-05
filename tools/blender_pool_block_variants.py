"""Fumble: ENTWÜRFE für die BLOCK-SCHALEN des Vorrats (2026-12-05, Plan docs/plan_bloecke_neuwurf.md Welle 4).
Der Vorrat sind fünf Blöcke zu sechs; jede Reihe soll als eigene Schale lesen, die man aufnimmt
und an eine andere Stelle der Spielreihenfolge legt. Basis ist das Spiel: Rahmen F1, Riegel R4.
  s1 - GRIFFBÜGEL: Stahl-Lamellen, je Reihe links und rechts ein Bügelgriff auf dem Rahmen
  s2 - REITER: Lack-Schalen mit Messing-Lippen, links je Reihe ein Leuchtfenster mit der Blocknummer
  s3 - LICHTKANTE: Lack-Schalen mit durchgehender Lichtkante vorn, Rändelknöpfe als Griff
Zustände: laden (alle da), tausch (Schale 2 gehoben auf dem Weg zu Reihe 4), runde (Block 1 gespielt).

Aufruf (kopflos):
  blender -b -P tools/blender_pool_block_variants.py -- <ausgabe-ordner> [job,...]
Jobs: s1_laden, s1_tausch, s1_runde, s1_oben ... s3_*, vergleich.
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_data_media as dm
import blender_data_media_set as ms
import blender_chip_screens as cs
import blender_luck_variants as lv
import blender_pool_latch_variants as pl

led = dm.led
silk, seg_window = lv.silk, lv.seg_window
P, C, R, W, H, D, HD = pl.P, pl.C, pl.R, pl.W, pl.H, pl.D, pl.HD
T = 0.26

LADEN = {"name": "LADEN · fünf Blöcke, nichts gegriffen", "flags": {}, "next": -1, "round": False,
         "left": 30, "grab": -1, "over": -1}
TAUSCH = {"name": "TAUSCH · Block 2 gegriffen, über Reihe 4", "flags": {}, "next": -1, "round": False,
          "left": 30, "grab": 1, "over": 3}
RUNDE = {"name": "RUNDE · Block 1 gespielt, Block 2 liegt in der Grube, Block 3 ist der nächste",
         "flags": {i: "leer" for i in range(12)}, "next": 12, "round": True, "left": 18, "grab": -1, "over": -1}
STATES = {"laden": LADEN, "tausch": TAUSCH, "runde": RUNDE, "oben": TAUSCH}


def row_y(row):
    return ((R - 1) * 0.5 - row) * P


def row_look(st, row):
    """Reihe: (Farbe, Energie) ihrer Griff-Lampe."""
    if row == st["grab"]:
        return "licht", 2.8
    if row == st["over"]:
        return "licht", 1.6
    if st["round"] and st["next"] >= 0 and st["next"] // C == row:
        return "licht", 2.8
    if any(pl.look(st, row * C + c)[0] for c in range(C)):
        return "blau", 0.9
    return "blau", 0.05


def frame(r, st):
    hw, hh = W * 0.5, H * 0.5
    cs.boxes(r, "Wanne", [(0, 0, 0.02, W, H, 0.04)], lv.m_lack())
    cs.boxes(r, "Rahmen", cs.ring_items(0, -0.05, W + 0.9, H + 1.1, W, H, 0.12, 0.24), lv.m_lack())
    cs.boxes(r, "Fase", cs.ring_items(0, 0, W + 0.16, H + 0.16, W, H, 0.25, 0.04), cs.m_steel())
    live = st["round"]
    cs.boxes(r, "Leiste", [(0, hh + 0.36, 0.25, W - 4.4, 0.34, 0.04)], dm.glow("blau", 1.4 if live else 0.35))
    for c in range(C):
        x = (c - (C - 1) * 0.5) * P
        if abs(x) < hw - 2.4:
            pl.chevron(r, "Pfeil%d" % c, x, hh + 0.36, 0.28, 0.42, lv.m_lack())
    seg_window(r, "Zaehler", "%d" % st["left"], hw - 0.75, hh + 0.36, 0.3, "blau", z=0.24, pad=0.08)
    silk(r, "VORRAT", -hw + 1.1, hh + 0.36, 0.3, 0.245)


def tray(r, st, row, plate, extra=None):
    """Eine Schale: Lamelle samt sechs Sitzen; gegriffen schwebt sie auf halbem Weg zum Ziel."""
    y, z = row_y(row), 0.0
    if row == st["grab"]:
        y, z = (row_y(row) + row_y(st["over"])) * 0.5, HD + 0.6
    p = pl.pivot(r, "Schale%d" % row, (0, y, z), (0, 0, 0))
    led.rounded_box(p, "Lamelle%d" % row, (W - 0.1, 2.8, T - 0.04), (0, 0, (T - 0.04) * 0.5 + 0.02), plate, 0.14, 0.04)
    for c in range(C):
        i = row * C + c
        x = (c - (C - 1) * 0.5) * P
        has, lifted, key, e = pl.look(st, i)
        if row == st["grab"]:
            key, e = "licht", 2.4
        pl.latch_r4(p, "%d" % i, x, 0, T, has, key, e)
        if has:
            pl.die(p, i, x, 0, T + HD)
    if extra:
        extra(p, row)
    if row == st["grab"]:
        cs.boxes(r, "Schatten%d" % row, [(0, y, 0.045, W - 0.3, 2.6, 0.006)], dm.glow("licht", 0.25))
    return p


def m_plate_steel():
    return led.mat("Lamelle", (0.15, 0.16, 0.18), 1.0, 0.42)


def m_plate_lack():
    return led.mat("SchaleLack", (0.012, 0.013, 0.016), 0.0, 0.12, clearcoat=1.0)


def build_s1(r, st):
    """GRIFFBÜGEL: die Reihe bleibt Stahl, ihre Enden sind zwei Bügel auf dem Rahmen."""
    frame(r, st)
    hw = W * 0.5
    for row in range(R):
        key, e = row_look(st, row)
        y = row_y(row)
        lift = 0.22 if row == st["grab"] else 0.0
        for s in (-1, 1):
            x = s * (hw + 0.24)
            cs.boxes(r, "Sockel%d_%d" % (row, s), [(x, y + k * 0.82, 0.3 + lift * 0.5, 0.14, 0.14, 0.14 + lift)
                                                  for k in (-1, 1)], cs.m_steel())
            cs.boxes(r, "Buegel%d_%d" % (row, s), [(x, y, 0.41 + lift, 0.16, 1.8, 0.1)], cs.m_steel())
            cs.boxes(r, "Lampe%d_%d" % (row, s), [(x, y, 0.248, 0.1, 1.36, 0.016)], pl.lit(key, e))
        tray(r, st, row, m_plate_steel())
    cs.boxes(r, "Fugen", [(0, row_y(row) - P * 0.5, 0.05, W - 0.2, 0.03, 0.02) for row in range(R - 1)], cs.m_gold())


def build_s2(r, st):
    """REITER: Lack-Schalen mit Messing-Lippen, links die Blocknummer im Leuchtfenster."""
    frame(r, st)
    hw = W * 0.5

    def lips(p, row):
        cs.boxes(p, "Lippe%d" % row, [(0, s * 1.41, T + 0.03, W - 0.16, 0.05, 0.1) for s in (-1, 1)], cs.m_gold())

    for row in range(R):
        key, e = row_look(st, row)
        y = row_y(row)
        seg_window(r, "Reiter%d" % row, "%d" % (row + 1), -hw - 0.25, y, 0.34, key if e > 0.1 else "blau",
                   bezel=cs.m_steel(), z=0.2, pad=0.06)
        cs.boxes(r, "Lampe%d" % row, [(hw + 0.23, y, 0.248, 0.14, 1.6, 0.02)], pl.lit(key, e))
        tray(r, st, row, m_plate_lack(), lips)


def build_s3(r, st):
    """LICHTKANTE: Lack-Schalen, vorn eine Lichtkante im Zustand des Blocks, Rändelknöpfe als Griff."""
    frame(r, st)
    hw = W * 0.5

    def edge(p, row):
        key, e = row_look(st, row)
        cs.boxes(p, "Kante%d" % row, [(0, -1.42, T + 0.02, W - 0.3, 0.08, 0.1)], pl.lit(key, e * 1.2))
        cs.boxes(p, "Ruecken%d" % row, [(0, 1.42, T + 0.0, W - 0.3, 0.05, 0.06)], cs.m_steel())

    for row in range(R):
        key, e = row_look(st, row)
        y = row_y(row)
        up = 0.2 if row == st["grab"] else 0.0
        for s in (-1, 1):
            x = s * (hw + 0.24)
            cs.boxes(r, "Knopf%d_%d" % (row, s), [(x, y, 0.3 + up * 0.5, 0.2, 0.2, 0.12 + up)], cs.m_steel())
            lv.discs(r, "Kappe%d_%d" % (row, s), [lv.flat(x, y, 0.37 + up)], 0.19, cs.m_steel())
            lv.discs(r, "Auge%d_%d" % (row, s), [lv.flat(x, y, 0.375 + up)], 0.1, pl.lit(key, e))
        silk(r, "%d" % (row + 1), -hw - 0.24, y + 0.62, 0.3, 0.245)
        tray(r, st, row, m_plate_lack(), edge)


VARIANTS = {"s1": ("S1 · GRIFFBÜGEL", build_s1), "s2": ("S2 · REITER", build_s2),
            "s3": ("S3 · LICHTKANTE", build_s3)}


def run(job, out):
    cam, aim = lv.stage()
    path = os.path.join(out, job + ".png")
    if job == "vergleich":
        for i, key in enumerate(VARIANTS):
            x = (i - 1) * 2.75
            u = pl.unit("Feld_" + key, lambda r, k=key: VARIANTS[k][1](r, TAUSCH), x)
            ms.label(VARIANTS[key][0], x, -1.4, 0.1)
        lv.shoot(cam, aim, path, (-0.1, -0.15, 0), (-0.1, -7.6, 11.6), 50)
        return
    key, kind = job.split("_")
    st = STATES[kind]
    pl.unit("Feld_" + key, lambda r: VARIANTS[key][1](r, st))
    ms.label("%s  —  %s" % (VARIANTS[key][0], st["name"]), 0, -1.32, 0.05)
    if kind == "oben":
        lv.shoot(cam, aim, path, (-0.1, 0.05, 0), (-0.1, 0.05, 8), ortho=3.1)
    else:
        lv.shoot(cam, aim, path, *pl.SPIEL)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
    out = argv[0]
    os.makedirs(out, exist_ok=True)
    jobs = ["%s_%s" % (k, v) for k in VARIANTS for v in ("laden", "tausch", "runde", "oben")] + ["vergleich"]
    if len(argv) > 1:
        jobs = argv[1].split(",")
    for job in jobs:
        run(job, out)
    print("ok")
