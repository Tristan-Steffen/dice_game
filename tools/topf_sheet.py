"""Fumble: setzt die Bilder aus blender_topf_variants.py in echte Spielbilder und baut je Entwurf ein Blatt.
Aufruf: python tools/topf_sheet.py <ordner> [name,...]
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

D = sys.argv[1]
ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else []
FONT = os.path.join(os.path.dirname(__file__), "..", "assets", "fonts", "BarlowCondensed-Bold.ttf")
NAMES = ["becken", "turm", "schieber", "rinne", "glasboden"]


def pic(n):
    return Image.open(os.path.join(D, n + ".png")).convert("RGBA")


def under_glass(base, raw):
    """Glasboden: die Ware liegt UNTER Würfeln und Knöpfen; nur der dunkelblaue Grubenboden läßt sie durch."""
    b = np.asarray(base.convert("RGB")).astype(float)
    r = np.asarray(raw).astype(float)
    floor = np.array([24.0, 24.0, 62.0])
    far = np.linalg.norm(b - floor, axis=2)
    keep = np.clip((far - 14) / 26, 0, 1)
    solid = Image.fromarray((keep * 255).astype("uint8"))
    solid = solid.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    keep = np.asarray(solid).astype(float)[..., None] / 255
    a = r[..., 3:] / 255 * (1 - keep)
    ware = r[..., :3] * 0.62 + floor * 0.34
    out = b * (1 - a) + ware * a
    return Image.fromarray(np.clip(out, 0, 255).astype("uint8")).convert("RGBA")


def compose(name, view):
    base, raw = pic("basis_" + view), pic("roh_%s_%s" % (name, view))
    if name == "glasboden":
        return under_glass(base, raw)
    sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
    sh.putalpha(raw.getchannel("A").filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * 0.75)))
    base.alpha_composite(sh, (0, 4))
    base.alpha_composite(raw)
    return base


def near(name):
    raw = pic("roh_%s_nah" % name)
    bg = Image.new("RGBA", raw.size, (4, 26, 20, 255))
    sh = Image.new("RGBA", raw.size, (0, 0, 0, 0))
    sh.putalpha(raw.getchannel("A").filter(ImageFilter.GaussianBlur(18)).point(lambda v: int(v * 0.8)))
    bg.alpha_composite(sh, (0, 8))
    bg.alpha_composite(raw)
    return bg


for n in NAMES:
    if ONLY and n not in ONLY:
        continue
    pit, over, close = compose(n, "grube"), compose(n, "uebersicht"), near(n)
    big, small = (over, pit) if n == "becken" else (pit, over)
    sheet = Image.new("RGBA", (1500, 844 + 12 + 418), (0, 0, 0, 255))
    sheet.paste(big, (0, 0))
    sheet.paste(close.resize((744, 418), Image.LANCZOS), (0, 856))
    sheet.paste(small.resize((744, 418), Image.LANCZOS), (756, 856))
    sheet.convert("RGB").save(os.path.join(D, "topf_%d_%s.png" % (NAMES.index(n) + 1, n)))
