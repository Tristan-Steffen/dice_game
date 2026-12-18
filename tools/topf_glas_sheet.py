"""Fumble: setzt blender_topf_glasboden.py in echte Spielbilder (Würfel und Knöpfe bleiben obenauf), dazu die Anzeigen.
Aufruf: python tools/topf_glas_sheet.py <ordner>
"""
import os, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

D = sys.argv[1]
S = 2                                     # alles doppelt so fein, am Ende verkleinert
FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "fonts", "BarlowCondensed-Bold.ttf")
LZ = Image.LANCZOS
PIT = [(474, 325), (1026, 325), (1066, 628), (434, 628)]
GOLD, GREEN, VIOLET, ORANGE, PALE, RED, CYAN = "#ffd319", "#5dff9a", "#b98bff", "#ff9a3c", "#e8eef8", "#ff5566", "#8fe9ff"
WARE = {"$": GREEN, "energie": VIOLET, "muenze": ORANGE, "riegel": GOLD, "modul": CYAN}


def font(px):
    return ImageFont.truetype(FONT, int(px * S))


def icon(d, kind, x, y, h):
    """Kleines Zeichen der Ware, Mitte (x, y), Höhe h in Spielbild-Pixeln."""
    c, r = WARE[kind], h / 2
    b = lambda *a: [v * S for v in a]
    if kind == "energie":
        d.polygon(b(x + r * 0.35, y - r, x - r * 0.6, y + r * 0.15, x - r * 0.02, y + r * 0.15, x - r * 0.35, y + r, x + r * 0.6, y - r * 0.15, x + r * 0.02, y - r * 0.15), fill=c)
    elif kind == "muenze":
        d.polygon([v * S for k in range(6) for v in (x + r * np.cos(np.pi * k / 3), y + r * np.sin(np.pi * k / 3))], outline=c, width=2 * S)
        d.ellipse(b(x - r * 0.3, y - r * 0.3, x + r * 0.3, y + r * 0.3), fill=c)
    elif kind == "riegel":
        d.rounded_rectangle(b(x - r * 1.3, y - r * 0.6, x + r * 1.3, y + r * 0.6), 2 * S, outline=c, width=2 * S)
    elif kind == "modul":
        d.rectangle(b(x - r * 0.75, y - r * 0.75, x + r * 0.75, y + r * 0.75), outline=c, width=2 * S)


def put(d, x, y, body, px, col, anchor="lm"):
    d.text((x * S, y * S), body, font=font(px), fill=col, anchor=anchor, stroke_width=S, stroke_fill="#0b0b1e")
    return x + d.textlength(body, font=font(px)) / S


def readout(d, goods):
    """Was drin liegt: eine Zeile oben im Glas, rechts neben HAND."""
    x = 622
    for k, v in goods.items():
        if k == "$":
            x = put(d, x, 346, "$%s" % v, 24, GREEN) + 15
        else:
            icon(d, k, x + 8, 346, 17)
            x = put(d, x + 21, 346, str(v), 23, PALE) + 13


def streak(d, now, then=None, col=PALE, y=575):
    """Die Reihe, unten in der Mitte; then zeigt, was Auszahlen aus ihr macht."""
    body = "REIHE " + now
    px = 25 if then is None else 19
    w = d.textlength(body, font=font(px)) / S + (0 if then is None else 30 + d.textlength(then, font=font(px)) / S)
    d.rounded_rectangle([v * S for v in (750 - w / 2 - 12, y - px * 0.72, 750 + w / 2 + 12, y + px * 0.72)], 8 * S, fill="#0d0e24")
    x = put(d, 750 - w / 2, y, body, px, col)
    if then is not None:
        d.line([v * S for v in (x + 7, y, x + 21, y)], fill=RED, width=2 * S)
        d.polygon([v * S for v in (x + 24, y, x + 17, y - 5, x + 17, y + 5)], fill=RED)
        put(d, x + 30, y, then, px, RED)


def goal(d, body, share, level, reward):
    """Zielbalken: Nummer der Überladung, Punkte, nächste Ware."""
    d.polygon([v * S for v in (584, 220, 916, 220, 918, 256, 582, 256)], fill="#15133c")
    end = 587 + 326 * share
    d.polygon([v * S for v in (588, 224, end, 224, end, 252, 586, 252)], fill="#ffe60f" if level < 2 else "#ff9f1c")
    for k in range(5):
        x = 600 + 13 * k
        d.ellipse([v * S for v in (x - 4, 259, x + 4, 267)], fill=GOLD if k < level else "#2c2a55")
    put(d, 750, 238, body, 25, "white", "mm")
    if reward:
        kind, n = reward
        if kind != "$":
            icon(d, kind, 880, 238, 18)
        put(d, 892 if kind != "$" else 872, 238, n, 23, WARE[kind])


def pit_mask():
    m = Image.new("L", (1500 * S, 844 * S), 0)
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in PIT], fill=255)
    return m


def scene(base, state, lit, alarm=False, above=False):
    b = Image.open(os.path.join(D, "basis_%s.png" % base)).convert("RGB").resize((1500 * S, 844 * S), LZ)
    r = np.asarray(Image.open(os.path.join(D, "glas_%s.png" % state)).convert("RGBA")).astype(float)
    a = np.asarray(b).astype(float)
    if above:   # der Rückblick-Knopf ist beim Auszahlen weg
        spare = Image.open(os.path.join(D, "basis_grube.png")).convert("RGB").resize(b.size, LZ)
        b.paste(spare.crop((905 * S, 320 * S, 1045 * S, 372 * S)), (905 * S, 320 * S))
        a = np.asarray(b).astype(float)
    inside = np.asarray(pit_mask()).astype(float)[..., None] / 255
    if alarm:   # das blaue Randlicht wird rot
        blue = np.clip((a[..., 2:3] - a[..., 0:1] - 45) / 60, 0, 1) * inside
        a = a * (1 - blue) + np.stack([a[..., 2] * 1.1, a[..., 0] * 0.35, a[..., 0] * 0.45], axis=2) * blue
    ref = np.asarray(b).astype(float)
    floor = np.array([21.0, 21.0, 56.0])
    far = np.linalg.norm(ref - floor, axis=2)
    keep = Image.fromarray((np.clip((far - 22) / 30, 0, 1) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
    # nur wirklich Stehendes (Würfel, Schrift, Knöpfe) wirft einen weichen Schatten auf die Ware
    things = Image.fromarray(((np.abs(ref - ref.mean(axis=2, keepdims=True)).max(axis=2) < 26) & (far > 45)).astype("uint8") * 255)
    halo = ImageChops.darker(things.filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(16)), pit_mask())
    shade = 1 - 0.75 * np.clip(np.asarray(halo).astype(float)[..., None] / 255 * 1.7, 0, 1)
    k = np.asarray(keep).astype(float)[..., None] / 255
    al = r[..., 3:] / 255
    if not above:
        al = al * (1 - k)
        ware = r[..., :3] * lit * shade + floor * (1 - lit) * 0.6
    else:
        ware = r[..., :3] * lit
    out = a * (1 - al) + ware * al
    if not above:   # zwei schräge Spiegelstreifen und die Naht der beiden Scheiben
        shine = Image.new("L", b.size, 0)
        s = ImageDraw.Draw(shine)
        for x, w in ((560, 70), (655, 22), (905, 46)):
            s.polygon([(x * S, 325 * S), ((x + w) * S, 325 * S), ((x + w - 170) * S, 628 * S), ((x - 170) * S, 628 * S)], fill=26)
        s.line([(750 * S, 325 * S), (750 * S, 628 * S)], fill=70, width=2)
        shine = ImageChops.darker(shine.filter(ImageFilter.GaussianBlur(1.5)), pit_mask())
        sh = np.asarray(shine).astype(float)[..., None] / 255 * (1 - k)
        out = out * (1 - sh) + np.array([190.0, 225, 255]) * sh
    return Image.fromarray(np.clip(out, 0, 255).astype("uint8"))


def button(im, body, col, x=750, y=575, w=124):
    glow = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.rounded_rectangle([v * S for v in (x - w / 2 - 2, y - 24, x + w / 2 + 2, y + 27)], 13 * S, fill=(5, 5, 20, 255))
    d.rounded_rectangle([v * S for v in (x - w / 2, y - 23, x + w / 2, y + 22)], 12 * S, fill=col, outline="#fff3b0", width=2 * S)
    d.text((x * S, y * S), body, font=font(25), fill="#1a1400", anchor="mm")
    return Image.alpha_composite(im.convert("RGBA"), glow).convert("RGB")


def save(im, name):
    im.resize((1500, 844), LZ).save(os.path.join(D, name + ".png"))
    return im.resize((1500, 844), LZ)


MITTE = {"$": "186", "energie": 9, "muenze": 3, "riegel": 2, "modul": 1}
shots = {}


def shot(key, name, base, lit, goods, bar, plate, pay=False, **kw):
    im = scene(base, key, lit, **kw)
    if pay:
        im = button(im, "Auszahlen", "#ffd319", y=566)
    d = ImageDraw.Draw(im)
    readout(d, goods)
    goal(d, *bar)
    plate(d)
    shots[key] = save(im, name)


shot("leer", "glas_1_leer", "leer_1300", 0.8, {"$": "0"}, ("69 / 225", 0.307, 0, ("$", "$3")), lambda d: streak(d, "×1", col="#8b8fb5"))
shot("erste", "glas_2_erste", "leer_1300", 0.95, {"$": "3"}, ("268 / 338", 0.38, 1, ("energie", "2")),
     lambda d: streak(d, "×1,2", "×1", y=608), True)
shot("mitte", "glas_3_spiel", "grube", 0.66, MITTE, ("402 / 563", 0.284, 2, ("muenze", "3")), lambda d: streak(d, "×2,4"))
shot("voll", "glas_4_voll", "grube", 0.5, {"$": "14.820", "energie": 61, "muenze": 22, "riegel": 14, "modul": 9},
     ("1.140 / 1.913", 0.142, 4, ("$", "$45")), lambda d: streak(d, "×3"))
shot("auszahlen", "glas_5_auszahlen", "leer_1300", 1.0, MITTE, ("402 / 563", 0.284, 2, ("muenze", "2")),
     lambda d: streak(d, "×2,4", "×1,6", y=608), above=True)
shot("fumble", "glas_6_fumble", "grube", 0.95, {"$": "0"}, ("338 / 563", 0.0, 2, None), lambda d: streak(d, "×1", col=RED), alarm=True)

crop = (380, 190, 1120, 640)
names = [("leer", "1  LEER"), ("erste", "2  ERSTE ÜBERLADUNG"), ("mitte", "3  IM SPIEL"), ("voll", "4  ÜBERVOLL"), ("auszahlen", "5  AUSZAHLEN"), ("fumble", "6  FUMBLE")]
sheet = Image.new("RGB", (740 * 2 + 12, (450 + 40) * 3), "#05070c")
sd = ImageDraw.Draw(sheet)
for i, (k, title) in enumerate(names):
    x, y = (i % 2) * 752, (i // 2) * 490
    sd.text((x + 10, y + 20), title, font=ImageFont.truetype(FONT, 26), fill="#e8eef8", anchor="lm")
    sheet.paste(shots[k].crop(crop), (x, y + 40))
sheet.save(os.path.join(D, "glas_uebersicht.png"))
