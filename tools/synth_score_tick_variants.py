# -*- coding: utf-8 -*-
"""30 Synth-Varianten für score/tick (Punkt-Tick der Wertung), Stil: High-End-Cyberpunk-Casino.

Jede Variante ist auf G gestimmt (das Spiel stimmt sie per pitch_scale die pentatonische LEITER hinauf).
Ausgabe: <out>/einzeln/<nn>_<name>.wav und <out>/leiter/<nn>_<name>_leiter.wav (ein Wertungs-Lauf
wie im Spiel: Abstand ~70 ms die Leiter hinauf, dann zwei Summen-Ticks eine Oktave höher).

    python tools/synth_score_tick_variants.py "E:/Generated Audio/Fumble/score/tick/synth_2026-12-08"
    python tools/synth_score_tick_variants.py "E:/Generated Audio/Fumble/score/tick/synth_fx_2026-12-08" --fx

--fx schickt jede Stimme durch ihre pedalboard-Kette (Kompressor, Sättigung, Modulation, kleiner Raum);
der Score-Bus des Spiels hat schon Hall - der Raum hier bleibt klein.
"""
import struct
import sys
from pathlib import Path

import numpy as np

try:
    import pedalboard as pb
except ImportError:
    pb = None

SR = 44100
G4 = 392.0
G5 = 783.99
LADDER = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
rng = np.random.default_rng(2612)


def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def env_ad(t, attack, decay):
    a = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    return a * np.exp(-np.maximum(t - attack, 0.0) / decay)


def saw(phase):
    return 2.0 * (phase % 1.0) - 1.0


def square(phase, pw=0.5):
    return np.where((phase % 1.0) < pw, 1.0, -1.0)


def tri(phase):
    return 2.0 * np.abs(saw(phase)) - 1.0


def ph(t, f):
    if np.ndim(f) == 0:
        return f * t
    return np.cumsum(f) / SR


def svf(x, cutoff, res=0.5, mode="lp"):
    """Chamberlin-State-Variable-Filter, cutoff Skalar oder Array."""
    cut = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    q = 1.0 - res * 0.97
    low = band = 0.0
    out = np.empty_like(x)
    for i in range(len(x)):
        f = 2.0 * np.sin(np.pi * min(cut[i], SR * 0.22) / SR)
        low += f * band
        high = x[i] - low - q * band
        band += f * high
        out[i] = low if mode == "lp" else band if mode == "bp" else high
    return out


def echo(x, delay, fb, mix, n_tail=0.4):
    pad = np.zeros(int(n_tail * SR))
    y = np.concatenate([x, pad])
    d = int(delay * SR)
    out = y.copy()
    for i in range(d, len(y)):
        out[i] += fb * out[i - d]
    return y + mix * (out - y)


def chorus(x, depth=0.0025, rate=0.9, mix=0.5):
    n = np.arange(len(x))
    lag = (0.008 + depth * np.sin(2 * np.pi * rate * n / SR)) * SR
    idx = np.clip(n - lag, 0, len(x) - 1)
    wet = np.interp(idx, n, x)
    return (1 - mix) * x + mix * wet


def crush(x, bits=6, hold=4):
    held = np.repeat(x[::hold], hold)[: len(x)]
    steps = 2 ** (bits - 1)
    return np.round(held * steps) / steps


def fm(t, fc, ratio, index, idx_decay, car_env):
    mod = index * np.exp(-t / idx_decay) * np.sin(2 * np.pi * fc * ratio * t)
    return car_env * np.sin(2 * np.pi * fc * t + mod)


def click(t, decay=0.0015, color=6000):
    n = rng.standard_normal(len(t)) * np.exp(-t / decay)
    return svf(n, color, 0.2, "hp") * 0.6


# --- die 30 Stimmen ---------------------------------------------------------

def v01_glass_fm():
    t = t_axis(0.3)
    return fm(t, G5, 3.5, 2.2, 0.03, env_ad(t, 0.002, 0.08)) + 0.25 * fm(t, G5 * 2, 1.0, 1.0, 0.02, env_ad(t, 0.001, 0.04))


def v02_crystal_ping():
    t = t_axis(0.3)
    e = env_ad(t, 0.001, 0.07)
    s = sum(a * np.exp(-t / d) * np.sin(2 * np.pi * G5 * k * t) for k, a, d in [(1, 1.0, 0.07), (2, 0.4, 0.04), (3, 0.25, 0.025), (5, 0.12, 0.012)])
    return e * s


def v03_neon_pluck():
    t = t_axis(0.3)
    x = saw(ph(t, G4)) + saw(ph(t, G4 * 1.006))
    cut = 300 + 7000 * np.exp(-t / 0.035)
    return svf(x * 0.5, cut, 0.55) * env_ad(t, 0.002, 0.09)


def v04_tron_square():
    t = t_axis(0.22)
    pw = 0.5 - 0.35 * np.exp(-t / 0.04)
    x = square(ph(t, G5), pw) * 0.5
    return svf(x, 5000, 0.2) * env_ad(t, 0.001, 0.05)


def v05_chip_blip():
    t = t_axis(0.12)
    f = np.where(t < 0.025, G5 * 2, G5)
    return crush(square(ph(t, f)) * 0.45, 5, 2) * env_ad(t, 0.0005, 0.04)


def v06_vapor_ep():
    t = t_axis(0.45)
    x = fm(t, G4, 1.0, 1.6, 0.06, env_ad(t, 0.002, 0.18)) + 0.3 * fm(t, G4, 14.0, 0.6, 0.01, env_ad(t, 0.001, 0.02))
    return chorus(x, 0.003, 0.7, 0.5)


def v07_fm_marimba():
    t = t_axis(0.25)
    return fm(t, G5, 4.0, 3.0, 0.008, env_ad(t, 0.001, 0.06))


def v08_holo_shimmer():
    t = t_axis(0.35)
    e = env_ad(t, 0.004, 0.1)
    x = sum(np.sin(2 * np.pi * G5 * m * t) for m in (1.0, 1.004, 0.996)) / 3
    sh = 0.35 * np.sin(2 * np.pi * G5 * 4 * t) * np.exp(-t / 0.03) * (0.5 + 0.5 * np.sin(2 * np.pi * 38 * t))
    return echo(e * (x + sh), 0.045, 0.35, 0.35, 0.15)


def v09_data_click():
    t = t_axis(0.12)
    return click(t, 0.001, 7000) + 0.7 * np.sin(2 * np.pi * G5 * 2 * t) * env_ad(t, 0.0005, 0.018)


def v10_coin_up():
    t = t_axis(0.2)
    f = np.where(t < 0.03, G5, G5 * 2 ** (5 / 12))
    return svf(square(ph(t, f)) * 0.4, 6000, 0.1) * env_ad(t, 0.0005, 0.07)


def v11_slot_ding():
    t = t_axis(0.4)
    return fm(t, G5, 2.0, 2.5, 0.05, env_ad(t, 0.001, 0.13)) + 0.3 * np.sin(2 * np.pi * G5 * 3 * t) * env_ad(t, 0.001, 0.03)


def v12_808_tick():
    t = t_axis(0.2)
    f = G4 * (1 + 1.0 * np.exp(-t / 0.008))
    return np.sin(2 * np.pi * ph(t, f)) * env_ad(t, 0.0005, 0.07) + 0.5 * click(t, 0.0008, 8000)


def v13_acid_pluck():
    t = t_axis(0.25)
    cut = 400 + 5000 * np.exp(-t / 0.025)
    return svf(saw(ph(t, G4)) * 0.6, cut, 0.88) * env_ad(t, 0.001, 0.08)


def v14_fm_vibes():
    t = t_axis(0.5)
    trem = 1 - 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * 6 * t))
    return fm(t, G5, 4.0, 1.2, 0.01, env_ad(t, 0.002, 0.2)) * trem


def v15_bitcrush_ping():
    t = t_axis(0.2)
    return crush(np.sin(2 * np.pi * G5 * t) * env_ad(t, 0.001, 0.06), 4, 3)


def v16_supersaw_stab():
    t = t_axis(0.22)
    x = sum(saw(ph(t, G4 * d) + rng.random()) for d in (0.988, 0.995, 1.0, 1.005, 1.012, 2.0)) / 6
    return chorus(svf(x, 2500 + 4000 * np.exp(-t / 0.03), 0.3), 0.002, 1.1, 0.4) * env_ad(t, 0.002, 0.06)


def v17_tuned_hat():
    t = t_axis(0.15)
    n = rng.standard_normal(len(t))
    return (svf(n, G5 * 4, 0.95, "bp") * 0.8 + 0.4 * np.sin(2 * np.pi * G5 * 2 * t)) * env_ad(t, 0.0005, 0.025)


def v18_laser_zip():
    t = t_axis(0.15)
    f = G5 * (1 + 3 * np.exp(-t / 0.012))
    return np.sin(2 * np.pi * ph(t, f)) * env_ad(t, 0.0005, 0.045)


def v19_reverse_swell():
    t = t_axis(0.12)
    e = np.where(t < 0.04, (t / 0.04) ** 2, np.exp(-(t - 0.04) / 0.012))
    return (np.sin(2 * np.pi * G5 * t) + 0.3 * np.sin(2 * np.pi * G5 * 2 * t)) * e


def v20_grain_sparkle():
    t = t_axis(0.25)
    x = np.zeros_like(t)
    for k, mult in enumerate((1, 2, 3, 4, 2, 6)):
        st = k * 0.009
        tt = np.maximum(t - st, 0)
        x += (t >= st) * np.sin(2 * np.pi * G5 * mult * tt) * np.exp(-tt / 0.02) / (1 + 0.3 * k)
    return x * 0.6


def v21_chrome_tine():
    t = t_axis(0.35)
    return fm(t, G5, 14.0, 1.4, 0.006, env_ad(t, 0.001, 0.12)) + 0.5 * np.sin(2 * np.pi * G5 * t) * env_ad(t, 0.001, 0.12)


def v22_house_organ():
    t = t_axis(0.18)
    x = sum(a * np.sin(2 * np.pi * G4 * k * t) for k, a in ((1, 1), (2, 0.8), (3, 0.6), (4, 0.4), (6, 0.25)))
    return x * env_ad(t, 0.003, 0.05) * 0.4 + 0.3 * click(t, 0.001, 3000)


def v23_dub_chord():
    t = t_axis(0.25)
    x = sum(saw(ph(t, G4 * r)) for r in (1.0, 1.5, 2.0)) / 3
    y = svf(x, 900 + 1500 * np.exp(-t / 0.02), 0.5) * env_ad(t, 0.002, 0.05)
    return echo(y, 0.11, 0.45, 0.5, 0.45)


def v24_vocoder_blip():
    t = t_axis(0.18)
    x = saw(ph(t, G4)) * 0.5
    y = svf(x, 800, 0.85, "bp") + svf(x, 1200 * np.exp(-t / 0.05) + 900, 0.85, "bp")
    return y * env_ad(t, 0.003, 0.05)


def v25_ice_pulse():
    t = t_axis(0.18)
    x = svf(square(ph(t, G5), 0.2) * 0.4, 1500, 0.1, "hp") * env_ad(t, 0.0005, 0.03)
    return echo(x, 0.06, 0.3, 0.45, 0.2)


def v26_arcade_octave():
    t = t_axis(0.16)
    f = np.where(t < 0.02, G5, G5 * 2)
    return crush(tri(ph(t, f)), 6, 2) * env_ad(t, 0.0005, 0.05)


def v27_synthwave_bell():
    t = t_axis(0.45)
    x = saw(ph(t, G5)) * 0.4 + square(ph(t, G5 * 1.003)) * 0.3
    y = svf(x, 1500 + 6000 * np.exp(-t / 0.02), 0.4) * env_ad(t, 0.001, 0.12)
    y += 0.3 * np.sin(2 * np.pi * G5 * 2 * t) * env_ad(t, 0.001, 0.05)
    return chorus(y, 0.003, 0.8, 0.5)


def v28_minimal_rim():
    t = t_axis(0.12)
    body = np.sin(2 * np.pi * G5 * t) * env_ad(t, 0.0005, 0.02)
    return body + svf(rng.standard_normal(len(t)) * np.exp(-t / 0.004), G5 * 3, 0.8, "bp") * 0.5


def v29_lobby_chime():
    t = t_axis(0.55)
    return (tri(ph(t, G5)) * 0.5 + 0.5 * np.sin(2 * np.pi * G5 * 2 * t) * np.exp(-t / 0.08)) * env_ad(t, 0.004, 0.2)


def v30_glitch_stutter():
    t = t_axis(0.16)
    x = np.zeros_like(t)
    for k, st in enumerate((0.0, 0.016, 0.032)):
        tt = t - st
        m = (tt >= 0) & (tt < 0.012)
        x += m * square(G5 * np.maximum(tt, 0), 0.3) * 0.4 * (0.6 ** k)
    tail = np.sin(2 * np.pi * G5 * 2 * t) * env_ad(np.maximum(t - 0.045, 0), 0.0005, 0.03) * (t >= 0.045)
    return svf(x, 7000, 0.1) + 0.5 * tail


# --- pedalboard-Ketten (nur mit --fx) ---------------------------------------

def _room(size=0.12, wet=0.12):
    return pb.Reverb(room_size=size, damping=0.6, wet_level=wet, dry_level=1.0, width=0.6)


def _glue(drive=0.0):
    chain = [pb.Compressor(threshold_db=-18, ratio=3.0, attack_ms=1.0, release_ms=60)]
    if drive:
        chain.append(pb.Distortion(drive_db=drive))
    return chain


def fx_chain(name):
    """Je Stilfamilie eine Kette; unbekannte Namen bekommen Kleber und Raum."""
    families = {
        "glass": (("glass_fm", "crystal_ping", "slot_ding", "fm_vibes", "chrome_tine", "lobby_chime"),
                  lambda: [pb.HighpassFilter(250)] + _glue() + [pb.Chorus(rate_hz=0.6, depth=0.15, mix=0.25),
                                                               _room(0.18, 0.16)]),
        "synthwave": (("neon_pluck", "tron_square", "vapor_ep", "supersaw_stab", "synthwave_bell"),
                      lambda: _glue(4.0) + [pb.Chorus(rate_hz=0.9, depth=0.3, mix=0.4),
                                            pb.Delay(delay_seconds=0.09, feedback=0.2, mix=0.15), _room(0.14, 0.1)]),
        "club": (("808_tick", "acid_pluck", "tuned_hat", "house_organ", "dub_chord", "minimal_rim"),
                 lambda: _glue(7.0) + [pb.LowShelfFilter(cutoff_frequency_hz=180, gain_db=2.0), _room(0.08, 0.08)]),
        "digital": (("holo_shimmer", "data_click", "grain_sparkle", "vocoder_blip", "ice_pulse", "reverse_swell"),
                    lambda: _glue() + [pb.Phaser(rate_hz=1.4, depth=0.5, mix=0.35), _room(0.2, 0.14)]),
        "arcade": (("chip_blip", "coin_up", "bitcrush_ping", "laser_zip", "arcade_octave", "glitch_stutter"),
                   lambda: _glue(3.0) + [pb.Bitcrush(bit_depth=10), pb.LowpassFilter(9000), _room(0.06, 0.06)]),
    }
    base = name.split("_", 1)[1]
    for members, build in families.values():
        if base in members:
            return pb.Pedalboard(build())
    return pb.Pedalboard(_glue() + [_room()])


def apply_fx(x, name):
    if pb is None:
        sys.exit("pedalboard fehlt: python -m pip install pedalboard")
    padded = np.concatenate([x, np.zeros(int(0.35 * SR))]).astype(np.float32)
    y = fx_chain(name)(padded, SR).astype(float)
    # Nachhall nur so lang, bis er unter -60 dB der Spitze fällt.
    level = np.abs(y) > np.max(np.abs(y)) * 1e-3
    end = min(len(y), (np.nonzero(level)[0][-1] + 1 if level.any() else len(y)) + int(0.01 * SR))
    return y[:end]


VOICES = [v for k, v in sorted(globals().items()) if k.startswith("v") and k[1:3].isdigit()]


# --- Ausgabe -----------------------------------------------------------------

def finish(x):
    x = np.asarray(x, dtype=float)
    fade = min(len(x), int(0.01 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)
    win = x[: int(0.08 * SR)]
    rms = np.sqrt(np.mean(win ** 2)) + 1e-9
    x *= 0.16 / rms
    peak = np.max(np.abs(x))
    if peak > 0.89:
        x *= 0.89 / peak
    return x


def pitched(x, ratio):
    n = int(len(x) / ratio)
    return np.interp(np.arange(n) * ratio, np.arange(len(x)), x)


def ladder_demo(x):
    gap = 0.07
    steps = [(s, 1.0) for s in LADDER[:9]] + [(LADDER[9] + 12, 0.8), (LADDER[10] + 12, 0.8)]
    out = np.zeros(int((gap * len(steps) + 1.0) * SR))
    for k, (semis, amp) in enumerate(steps):
        y = pitched(x, 2 ** (semis / 12)) * amp * 0.6
        st = int((k * gap + (0.12 if k >= 9 else 0.0)) * SR)
        out[st:st + len(y)] += y[: len(out) - st]
    peak = np.max(np.abs(out))
    return out * (0.89 / peak if peak > 0.89 else 1.0)


def write_wav(path, x):
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt ")
        f.write(struct.pack("<IHHIIHH", 16, 1, 1, SR, SR * 2, 2, 16))
        f.write(b"data" + struct.pack("<I", len(data)) + data)


def main():
    out = Path(sys.argv[1])
    use_fx = "--fx" in sys.argv[2:]
    (out / "einzeln").mkdir(parents=True, exist_ok=True)
    (out / "leiter").mkdir(parents=True, exist_ok=True)
    for voice in VOICES:
        name = voice.__name__[1:]
        x = voice()
        x = finish(apply_fx(finish(x), name) if use_fx else x)
        write_wav(out / "einzeln" / f"{name}.wav", x)
        write_wav(out / "leiter" / f"{name}_leiter.wav", ladder_demo(x))
        print(name, f"{len(x) / SR:.2f}s")
    print(len(VOICES), "Stimmen")


if __name__ == "__main__":
    main()
