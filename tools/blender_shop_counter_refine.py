"""Fumble: ENTWURF Runde 2 - die THEKE (Fassung A) verfeinert (2026-12-08).
Drei Bilder: offen (zwischen den Runden), runde (Rolltore zu) und gemischt (ein Charm
verkauft, eine Bahn im Nachschub, ein Schubfach verkauft und eingefahren).
Gegen Runde 1: niedrige Thekenleiste (verdeckt keine Preise), größere Schilder, Display mit
Auskunft links und Nachschub-Taste rechts, Schubfächer mit Stahlrahmen und Lichtlippe,
Blitz statt „E“, Kontaktleiste der Hub-Ader.
Aufruf: blender -b -P tools/blender_shop_counter_refine.py -- <ausgabe-ordner>
"""
import bpy, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_shop_counter_variants as cv

sv, cs, hr, mech, dm, led, box = cv.sv, cv.cs, cv.hr, cv.mech, cv.dm, cv.led, cv.box
W, MONEY, ENERGY, PALE = cv.W, cv.MONEY, cv.ENERGY, cv.PALE
AMBER, GREY, CYAN = "#ff9d3c", "#8a90a8", "#7fd8ff"
NOSE = 1.0
TRAY = 9.2
WALL_Y = -4.8            # Front der Thekenleiste: dort tauchen die Schubfächer ein
RARITY = ["#7fd8ff", "#b68cff", "#ffd319"]


def bolt(r, x, y, z, s, material):
    """Energie-Blitz als flaches Zeichen, Höhe s."""
    pts = [(0.15, 0.5), (-0.3, -0.06), (-0.03, -0.06), (-0.15, -0.5), (0.3, 0.08), (0.03, 0.08)]
    cv.quad(r, "Blitz", [(x + a * s, y + b * s, z) for a, b in pts], material)


def plate(r, x, y, w, d, z, label, value, coin, state):
    cs.boxes(r, "Nase", [(x, y, z + 0.14, w, d, 0.28)], cs.m_steel())
    cs.boxes(r, "Schild", [(x, y, z + 0.285, w - 0.24, d - 0.2, 0.01)], sv.m_dark())
    top = sv.flat(z + 0.295)
    sv.text(r, label, top, x - w * 0.5 + 0.4, y, 0.56, sv.glow(PALE, 1.6), "LEFT")
    word = {"shut": ("ZU", AMBER), "sold": ("VERKAUFT", GREY), "busy": ("NACHSCHUB", CYAN)}.get(state)
    if word:
        sv.text(r, word[0], top, x + w * 0.5 - 0.4, y, 0.56, sv.glow(word[1], 2.0), "RIGHT")
    elif coin == ENERGY:
        sv.text(r, value, top, x + w * 0.5 - 0.95, y, 0.68, sv.glow(ENERGY, 4.5), "RIGHT")
        bolt(r, x + w * 0.5 - 0.6, y, z + 0.3, 0.62, sv.glow(ENERGY, 4.5))
    else:
        sv.text(r, "$" + value, top, x + w * 0.5 - 0.4, y, 0.68, sv.glow(MONEY, 4.5), "RIGHT")


def bay(r, x, y0, w, d, tint, state, label, price, lamp=None):
    """Wanne mit Schild davor und eigenem Rolltor; gibt die Bodenmitte zurück."""
    cy = y0 + NOSE + d * 0.5
    lit = state == "offer"
    sv.ring(r, "Kragen", x, cy, 0.0, (w, d), (w - 0.6, d - 0.6), 0.18, hr.m_satin())
    sv.ring(r, "Fase", x, cy, 0.18, (w - 0.5, d - 0.5), (w - 0.6, d - 0.6), 0.03, cs.m_steel())
    cs.boxes(r, "Bett", [(x, cy, 0.03, w - 0.6, d - 0.6, 0.06)], mech.m_bed())
    cs.boxes(r, "Bodenlicht", [(x, cy - d * 0.5 + 0.42, 0.07, w - 1.4, 0.07, 0.02)],
             sv.glow(tint, 2.8 if lit else 0.35))
    plate(r, x, y0 + NOSE * 0.5, w, NOSE - 0.1, 0.0, label, price, MONEY, state)
    if lamp:
        dm.cyl(r, "Seltenheit", 0.17, 0.05, (x, y0 + NOSE * 0.5, 0.3), sv.glow(lamp, 3.5 if lit else 0.3), 24)
    cv.gate(r, x, cy, w, d, 0.0, {"offer": 0.0, "busy": 0.55}.get(state, 1.0), tint)
    return (x, cy, 0.06)


def drawer(r, x, kind, tint, label, price, out=1.0, state="offer"):
    """Schubfach: Schale vor der Thekenfront, eingefahren bleibt nur die Nase davor."""
    length = TRAY * out
    front = WALL_Y - length
    ny = front - NOSE * 0.5
    if length > 0.3:
        cy = WALL_Y - length * 0.5
        cs.boxes(r, "Schubboden", [(x, cy, 0.05, TRAY, length, 0.1)], mech.m_bed())
        cs.boxes(r, "Schubwand", [(x + s * (TRAY * 0.5 - 0.13), cy, 0.33, 0.26, length, 0.46) for s in (-1, 1)],
                 hr.m_satin())
        cs.boxes(r, "Schubrahmen", [(x + s * (TRAY * 0.5 - 0.13), cy, 0.575, 0.26, length, 0.03) for s in (-1, 1)],
                 cs.m_steel())
        cs.boxes(r, "Lichtlippe", [(x + s * (TRAY * 0.5 - 0.28), cy, 0.2, 0.03, length - 0.3, 0.05) for s in (-1, 1)]
                 + [(x, front + 0.03, 0.2, TRAY - 0.6, 0.03, 0.05)], sv.glow(ENERGY, 1.8))
        cs.boxes(r, "Raster", [(x + k * 1.45, cy, 0.105, 0.03, length - 0.1, 0.01) for k in range(-2, 3)],
                 led.mat("RasterDunkel", (0.06, 0.06, 0.08), 0.8, 0.4))
    cs.boxes(r, "Schubnase", [(x, ny, 0.36, TRAY, NOSE, 0.72)], sv.m_lack())
    cs.boxes(r, "Nasenkante", [(x, ny, 0.735, TRAY, NOSE, 0.03)], cs.m_steel())
    cs.boxes(r, "Nasenlicht", [(x, ny - NOSE * 0.5 - 0.005, 0.12, TRAY - 0.6, 0.03, 0.08)],
             sv.glow(ENERGY, 3.0 if state == "offer" else 0.5))
    cs.boxes(r, "Nasenschild", [(x - 0.75, ny, 0.752, TRAY - 2.0, NOSE - 0.22, 0.01)], sv.m_dark())
    top = sv.flat(0.762)
    sv.text(r, label, top, x - TRAY * 0.5 + 0.55, ny, 0.52, sv.glow(PALE, 1.6), "LEFT")
    if state == "sold":
        sv.text(r, "VERKAUFT", top, x + 2.9, ny, 0.52, sv.glow(GREY, 2.0), "RIGHT")
    else:
        sv.text(r, str(price), top, x + 2.3, ny, 0.66, sv.glow(ENERGY, 4.5), "RIGHT")
        bolt(r, x + 2.65, ny, 0.765, 0.6, sv.glow(ENERGY, 4.5))
    # Neuwurf-Taste: Ring mit dunklem Kern.
    dm.cyl(r, "Neuwurf", 0.34, 0.06, (x + TRAY * 0.5 - 0.7, ny, 0.78), sv.glow(ENERGY, 2.0), 32)
    dm.cyl(r, "NeuwurfKern", 0.2, 0.08, (x + TRAY * 0.5 - 0.7, ny, 0.78), sv.m_dark(), 32)
    if out > 0.9 and state == "offer":
        cv.secret_ware(r, kind, x, WALL_Y - TRAY * 0.5, 0.1, tint)


def housing(r, closed):
    """Gehäuse hinten: Display links, rechts die Nachschub-Taste und die Börse."""
    y0, y1, zf, zb = 10.8, 15.0, 0.55, 2.5
    cv.wedge(r, "Gehaeuse", 0, W, y0, y1, 0.0, zf, zb, sv.m_lack())
    cs.boxes(r, "Zierleiste", [(0, y0 - 0.01, zf - 0.04, W, 0.05, 0.08)], sv.glow(MONEY, 0.3 if closed else 1.8))
    ln = math.hypot(y1 - y0, zb - zf)
    fr = box.frame((0, y0, zf), (1, 0, 0), (0, (y1 - y0) / ln, (zb - zf) / ln))
    o, u, v, n = fr

    def panel(name, a0, a1, material):
        cv.quad(r, name, [tuple(o + u * a + v * b + n * 0.01) for a, b in
                          ((a0, 0.3), (a1, 0.3), (a1, ln - 0.3), (a0, ln - 0.3))], material)

    face = (o + n * 0.02, u, v, n)
    panel("Schirm", -W * 0.5 + 0.4, 7.0, sv.glow("#0d1124", 1.0))
    panel("Taste", 7.4, W * 0.5 - 0.4, sv.glow("#12241c" if not closed else "#16161c", 1.0))
    left = -W * 0.5 + 1.0
    if closed:
        sv.text(r, "RUNDE LÄUFT", face, left, ln - 1.15, 1.0, sv.glow(AMBER, 3.5), "LEFT")
        sv.text(r, "Das Regal öffnet nach dem Kassieren.", face, left, ln - 2.35, 0.66, sv.glow(PALE, 2.5), "LEFT")
        sv.text(r, "Unter der Theke wird weiter verkauft.", face, left, ln - 3.25, 0.66, sv.glow(ENERGY, 3.0), "LEFT")
        sv.text(r, "NACHSCHUB", face, 10.5, ln - 1.4, 0.8, sv.glow(GREY, 1.5))
        sv.text(r, "gesperrt", face, 10.5, ln - 2.7, 0.66, sv.glow(GREY, 1.5))
    else:
        sv.text(r, "MATERIAL-PAKET · EDEL", face, left, ln - 1.15, 1.0, sv.glow("#ff79c6", 3.5), "LEFT")
        sv.text(r, "3 Karten zur Auswahl · der Glückswürfel sagt, wie viele du nimmst.", face, left, ln - 2.35, 0.66,
                sv.glow(PALE, 2.5), "LEFT")
        sv.text(r, "Güte Edel: +6 Glück für den Inhalt", face, left, ln - 3.25, 0.66, sv.glow(PALE, 2.5), "LEFT")
        sv.text(r, "$24", face, 6.3, ln - 1.2, 1.2, sv.glow(MONEY, 4.5), "RIGHT")
        sv.text(r, "NACHSCHUB", face, 10.5, ln - 1.4, 0.8, sv.glow(MONEY, 3.5))
        sv.text(r, "$2", face, 10.5, ln - 2.8, 1.1, sv.glow(MONEY, 4.5))


def counter(r):
    """Thekenleiste: niedrig, dunkel, Stahlkante; aus ihrer Front fahren die Schubfächer."""
    cy = WALL_Y + 0.5
    cs.boxes(r, "Theke", [(0, cy, 0.31, W, 1.0, 0.62)], sv.m_lack())
    cs.boxes(r, "Thekenkante", [(0, cy, 0.635, W, 1.0, 0.03)], cs.m_steel())
    cs.boxes(r, "Thekenschild", [(-1.0, cy, 0.652, W - 3.0, 0.72, 0.01)], sv.m_dark())
    cs.boxes(r, "Thekenlicht", [(0, cy, 0.655, W - 3.6, 0.04, 0.012)], sv.m_dark())
    top = sv.flat(0.662)
    for x in cv.CHARM_X:
        sv.text(r, "UNTER DER THEKE", top, x - 0.5, cy, 0.5, sv.glow(ENERGY, 3.0))
    # Kontaktleiste der Hub-Ader rechts.
    cs.boxes(r, "Kontakt", [(W * 0.5 - 1.25 + k * 0.22, cy, 0.66, 0.12, 0.6, 0.02) for k in range(8)], cs.m_gold())


def build(r, mix):
    """mix: 'offen', 'runde' oder 'gemischt'."""
    closed = mix == "runde"
    cv.footprint(r)
    housing(r, closed)
    base = "shut" if closed else "offer"
    charm_state = [base, "sold" if mix == "gemischt" else base, base]
    pack_state = [base, base, "busy" if mix == "gemischt" else base, base]
    for i, x in enumerate(cv.CHARM_X):
        name, tint, price = cv.CHARMS[i]
        at = bay(r, x, 3.6, 8.8, 6.8, tint, charm_state[i], "CHARM", str(price), RARITY[i])
        if charm_state[i] == "offer":
            cv.charm(r, at[0], at[1], at[2], tint)
    for i, x in enumerate(cv.PACK_X):
        o = cv.PACKS[i]
        at = bay(r, x, -3.6, 6.5, 5.2, o[1], pack_state[i], cv.LANES[i], str(o[5]))
        if pack_state[i] == "offer":
            sv.pack(r, o, at[0], at[1], at[2])
    counter(r)
    for i, (x, (kind, tint, label, price)) in enumerate(zip(cv.CHARM_X, cv.SECRETS)):
        sold = mix == "gemischt" and i == 2
        drawer(r, x, kind, tint, label, price, 0.0 if sold else 1.0, "sold" if sold else "offer")


if __name__ == "__main__":
    out = sv.OUT
    os.makedirs(out, exist_ok=True)
    cam, aim, scene = sv.setup()
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1500
    sv.deck([])
    for mix in ("offen", "runde", "gemischt"):
        cv.clear()
        build(cs.root("Laden"), mix)
        sv.shoot(cam, aim, scene, (0, -0.8, 0.5), (0, -27.0, 54.0), 50, os.path.join(out, "theke_%s.png" % mix))
        if mix != "runde":
            sv.shoot(cam, aim, scene, (-3.0, -5.0, 0.8), (-17.0, -34.0, 19.0), 50,
                     os.path.join(out, "theke_%s_nah.png" % mix))
    print("ok")
