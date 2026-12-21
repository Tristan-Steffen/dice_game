# -*- coding: utf-8 -*-
"""Die nahtlose Basis-Textur des Würfelkörpers (dice_base.png): Kanten und blanke Seite.

Kachelbar per Konstruktion: Gauß-Weichzeichnung läuft über FFT (periodische Faltung).
Die Materialien zeichnet der Seiten-Shader selbst, sie haben keine Textur.
"""
import numpy as np
from PIL import Image
import os

S = 512
OUT = r"E:\Godot\die\assets\textures\dice"
rng = np.random.default_rng(7)


def fft_blur(img, sigma_x, sigma_y=None):
    """Periodische (= nahtlose) Gauß-Faltung. sigma_x wirkt horizontal."""
    if sigma_y is None:
        sigma_y = sigma_x
    fy = np.fft.fftfreq(S)[:, None]
    fx = np.fft.fftfreq(S)[None, :]
    g = np.exp(-2 * (np.pi ** 2) * ((sigma_x ** 2) * fx ** 2 + (sigma_y ** 2) * fy ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(img) * g))


def norm01(a):
    a = a - a.min()
    return a / max(a.ptp(), 1e-9)


def noise(sigma):
    """Weiches periodisches Rauschen 0..1."""
    return norm01(fft_blur(rng.standard_normal((S, S)), sigma))


# --- Basis: Elfenbein-Acryl mit feinen Sprenkeln --------------------------------
def tex_base():
    v = 0.965 + 0.02 * (noise(45) - 0.5)
    speck = np.zeros((S, S))
    idx = rng.integers(0, S, (1100, 2))
    speck[idx[:, 0], idx[:, 1]] = 1.0
    speck = norm01(fft_blur(speck, 1.1))
    v -= 0.07 * speck
    return v, (1.00, 0.99, 0.96)


def main():
    os.makedirs(OUT, exist_ok=True)
    v, hue = tex_base()
    v = np.clip(v, 0.0, 1.0)
    rgb = np.stack([v * hue[0], v * hue[1], v * hue[2]], axis=-1)
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(
        os.path.join(OUT, "dice_base.png"))
    print("ok dice_base")


if __name__ == "__main__":
    main()
