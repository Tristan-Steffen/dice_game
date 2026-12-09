# -*- coding: utf-8 -*-
"""Feinschliff für generierte Soundeffekte mit pedalboard: Take wählen, auf den Anschlag schneiden,
Kette (Kompressor, Sättigung, Glanz, kleiner Raum), optional ein Synth-Funkeln darüber, Lautheit angleichen.

Eingabe sind Takes wie von sfxgen.py (<stamm>_1.wav, <stamm>_2.wav ...); je Stamm entsteht EINE Datei.

    python tools/sfx_polish.py "E:/Generated Audio/Fumble/money/chip_gain_2026-12-08/raw" \\
        "E:/Generated Audio/Fumble/money/chip_gain_2026-12-08/final" --preset chip --keep 0.35 \\
        --sparkle 08_holo_credit,11_crystal_coin --tag game/chip_in
    python tools/sfx_polish.py <raw> <final> --preset bright --keep 0.5 --tune bb --tag game/chip_in
    python tools/sfx_polish.py <raw> <final> --preset body --keep 0.6 --tune bb --sub
"""
import argparse
import re
import struct
import sys
from pathlib import Path

import numpy as np
import pedalboard as pb
from pedalboard.io import AudioFile

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sfxgen  # noqa: E402

SR = 44100
PEAK = 0.5
# Geld-Tonart: B♭-Pentatonik wie die Auszahlungs-Kaskade.
BB5 = 932.33
F6 = 1396.91
BB1 = 58.27
BB2 = 116.54
# Unter diesem Anteil der Energie unter 250 Hz legt --sub einen gestimmten Bass darunter.
SUB_BELOW = 0.08
# Halbtöne über A der Tonleitern, auf die --tune stimmt (B♭-Dur-Pentatonik: B♭ C D F G).
SCALES = {"bb": [1, 3, 5, 8, 10]}

PRESETS = {
    # Kurze Treffer: tief entrümpeln, Anschlag zusammenhalten, etwas Glanz, kaum Raum.
    "chip": lambda: pb.Pedalboard([
        pb.HighpassFilter(110), pb.Compressor(threshold_db=-22, ratio=3.5, attack_ms=1.5, release_ms=70),
        pb.Distortion(drive_db=3.0), pb.HighShelfFilter(cutoff_frequency_hz=6000, gain_db=2.5),
        pb.Reverb(room_size=0.1, damping=0.7, wet_level=0.07, dry_level=1.0, width=0.5),
        pb.Limiter(threshold_db=-1.0)]),
    # Hell und makellos: Synth-Töne mit Luft obenrum, leichtem Chorus, kleinem Raum.
    "bright": lambda: pb.Pedalboard([
        pb.HighpassFilter(160), pb.Compressor(threshold_db=-20, ratio=2.5, attack_ms=3, release_ms=80),
        pb.HighShelfFilter(cutoff_frequency_hz=8000, gain_db=3.0), pb.Chorus(rate_hz=0.8, depth=0.15, mix=0.2),
        pb.Reverb(room_size=0.15, damping=0.5, wet_level=0.08, dry_level=1.0, width=0.7),
        pb.Limiter(threshold_db=-1.0)]),
    # Mit Körper: Bass bleibt (nur Rumpeln fällt), warme Tiefen, Glanz oben, kleiner Raum.
    "body": lambda: pb.Pedalboard([
        pb.HighpassFilter(32), pb.LowShelfFilter(cutoff_frequency_hz=180, gain_db=3.0),
        pb.Compressor(threshold_db=-20, ratio=2.5, attack_ms=6, release_ms=110),
        pb.Distortion(drive_db=2.0), pb.HighShelfFilter(cutoff_frequency_hz=8000, gain_db=1.5),
        pb.Chorus(rate_hz=0.7, depth=0.12, mix=0.15),
        pb.Reverb(room_size=0.16, damping=0.55, wet_level=0.08, dry_level=1.0, width=0.7),
        pb.Limiter(threshold_db=-1.0)]),
    # Weicher, wärmer: für Polster- und Papier-Klänge.
    "soft": lambda: pb.Pedalboard([
        pb.HighpassFilter(80), pb.Compressor(threshold_db=-24, ratio=2.5, attack_ms=4, release_ms=90),
        pb.LowShelfFilter(cutoff_frequency_hz=250, gain_db=1.5),
        pb.Reverb(room_size=0.14, damping=0.8, wet_level=0.08, dry_level=1.0, width=0.5),
        pb.Limiter(threshold_db=-1.0)]),
}


def read(path: Path) -> np.ndarray:
    with AudioFile(str(path)).resampled_to(SR) as f:
        x = f.read(f.frames)
    return x.mean(axis=0)


def onset(x: np.ndarray) -> int:
    """Erster Punkt über 3 % der Spitze, 3 ms davor - Stille am Anfang fällt weg."""
    hit = np.nonzero(np.abs(x) > np.abs(x).max() * 0.03)[0]
    return max(int(hit[0]) - int(0.003 * SR), 0) if len(hit) else 0


def punch(x: np.ndarray, keep: float) -> float:
    """Anteil der Energie in den ersten 40 % der Länge: höher = knapper, sauberer Treffer."""
    y = x[onset(x):][: int(keep * SR)]
    e = y ** 2
    return float(e[: max(1, int(len(e) * 0.4))].sum() / (e.sum() + 1e-12))


def tonality(x: np.ndarray) -> tuple:
    """(Grundfrequenz der stärksten Spitze, Deutlichkeit) der ersten 150 ms nach dem Anschlag."""
    y = x[onset(x):][: int(0.15 * SR)]
    if len(y) < 1024:
        return 0.0, 0.0
    spec = np.abs(np.fft.rfft(y * np.hanning(len(y)), 1 << 16))
    freqs = np.fft.rfftfreq(1 << 16, 1 / SR)
    band = (freqs > 150) & (freqs < 5000)
    k = np.argmax(np.where(band, spec, 0))
    return float(freqs[k]), float(spec[k] / (np.median(spec[band]) + 1e-12))


def retune(x: np.ndarray, scale: str) -> tuple:
    """Verschiebt den ganzen Klang, bis seine stärkste Spitze auf dem nächsten Ton der Leiter liegt."""
    freq, clarity = tonality(x)
    if freq <= 0 or clarity < 20:
        return x, 0.0
    semis = 12 * np.log2(freq / 440.0)
    targets = [o * 12 + n for o in range(-4, 5) for n in SCALES[scale]]
    shift = min(targets, key=lambda t: abs(t - semis)) - semis
    if abs(shift) < 0.05:
        return x, 0.0
    y = pb.PitchShift(semitones=float(shift))(x.astype(np.float32)[None, :], SR)[0].astype(float)
    return y, float(shift)


def cut(x: np.ndarray, keep: float) -> np.ndarray:
    y = x[onset(x):][: int(keep * SR)].copy()
    fade = int(len(y) * 0.45)
    y[-fade:] *= np.linspace(1.0, 0.0, fade) ** 2
    y[: int(0.001 * SR)] *= np.linspace(0.0, 1.0, int(0.001 * SR))
    return y


def sparkle(n: int) -> np.ndarray:
    """Leises Funkeln aus B♭5 und F6, setzt 12 ms nach dem Anschlag ein."""
    t = np.arange(n) / SR
    st = int(0.012 * SR)
    tt = np.maximum(t - st / SR, 0.0)
    env = (t >= st / SR) * np.exp(-tt / 0.07) * np.clip(tt / 0.002, 0, 1)
    return env * (np.sin(2 * np.pi * BB5 * tt) + 0.6 * np.sin(2 * np.pi * F6 * tt)
                  + 0.2 * np.sin(2 * np.pi * BB5 * 3 * tt) * np.exp(-tt / 0.02))


def low_share(x: np.ndarray) -> float:
    """Anteil der Energie zwischen 35 und 250 Hz in den ersten 300 ms; darunter ist es Rumpeln, kein Bass."""
    y = x[onset(x):][: int(0.3 * SR)]
    spec = np.abs(np.fft.rfft(y)) ** 2
    freqs = np.fft.rfftfreq(len(y), 1 / SR)
    audible = freqs >= 35
    return float(spec[audible & (freqs < 250)].sum() / (spec[audible].sum() + 1e-12))


def sub_layer(n: int) -> np.ndarray:
    """Gestimmter Körper auf B♭2 mit B♭1 darunter: kurzer Tonhöhen-Fall als Stoß, dann rund ausklingend."""
    t = np.arange(n) / SR
    freq = BB2 * (1 + 0.5 * np.exp(-t / 0.015))
    phase = 2 * np.pi * np.cumsum(freq) / SR
    env = np.clip(t / 0.004, 0, 1) * np.exp(-t / 0.16)
    body = np.sin(phase) + 0.5 * np.sin(phase / 2) + 0.15 * np.sin(2 * phase)
    return np.tanh(1.4 * body * env) / np.tanh(1.4)


def polish(x: np.ndarray, preset: str, keep: float, shine: bool, scale: str = "", sub: bool = False) -> tuple:
    shift = 0.0
    if scale:
        x, shift = retune(x, scale)
    y = cut(x, keep)
    y = y / (np.abs(y).max() + 1e-12) * 0.7
    if shine:
        y = y + 0.18 * sparkle(len(y))
    if sub and low_share(y) < SUB_BELOW:
        y = y + 0.45 * sub_layer(len(y))
    tail = np.zeros(int(0.12 * SR))
    z = PRESETS[preset]()(np.concatenate([y, tail]).astype(np.float32)[None, :], SR)[0].astype(float)
    end = np.nonzero(np.abs(z) > np.abs(z).max() * 1e-3)[0]
    z = z[: (end[-1] + 1) if len(end) else len(z)]
    return z * (PEAK / (np.abs(z).max() + 1e-12)), shift


def write_wav(path: Path, x: np.ndarray) -> None:
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt ")
        f.write(struct.pack("<IHHIIHH", 16, 1, 1, SR, SR * 2, 2, 16))
        f.write(b"data" + struct.pack("<I", len(data)) + data)


def main() -> None:
    ap = argparse.ArgumentParser(description="Feinschliff generierter Soundeffekte")
    ap.add_argument("src", type=Path)
    ap.add_argument("dest", type=Path)
    ap.add_argument("--preset", default="chip", choices=sorted(PRESETS))
    ap.add_argument("--soft", default="", help="Stämme mit Preset soft, kommagetrennt")
    ap.add_argument("--keep", type=float, default=0.35, help="Länge ab dem Anschlag in Sekunden")
    ap.add_argument("--sparkle", default="", help="Stämme mit Synth-Funkeln, kommagetrennt")
    ap.add_argument("--tune", choices=sorted(SCALES), help="auf diese Tonleiter stimmen (deutlich tonale Klänge)")
    ap.add_argument("--sub", action="store_true",
                    help="gestimmten Bass (B♭) unter Klänge legen, die unten zu dünn sind")
    ap.add_argument("--tag", help="Platz-Tag für den Zielordner (Klang-Tafel), z. B. game/chip_in")
    args = ap.parse_args()

    soft, shine = set(filter(None, args.soft.split(","))), set(filter(None, args.sparkle.split(",")))
    takes = {}
    for path in sorted(args.src.iterdir()):
        if path.suffix.lower() in (".wav", ".mp3", ".ogg"):
            takes.setdefault(re.sub(r"_\d+$", "", path.stem), []).append(path)
    args.dest.mkdir(parents=True, exist_ok=True)
    for stem, paths in takes.items():
        # Knapper Anschlag zählt immer, beim Stimmen auch ein klar erkennbarer Ton.
        score = lambda p: punch(read(p), args.keep) + (0.4 * min(tonality(read(p))[1] / 80, 1) if args.tune else 0)
        best = max(paths, key=score)
        raw = read(best)
        out, shift = polish(raw, "soft" if stem in soft else args.preset, args.keep, stem in shine,
                            args.tune or "", args.sub)
        write_wav(args.dest / (stem + ".wav"), out)
        print("%-22s Take %s  %.2fs  Bass %2.0f%% -> %2.0f%%%s%s%s" % (
            stem, best.stem.rsplit("_", 1)[-1], len(out) / SR, 100 * low_share(raw), 100 * low_share(out),
            "  +Funkeln" if stem in shine else "", "  gestimmt %+.2f HT" % shift if shift else "",
            "  +Sub" if args.sub and low_share(cut(retune(raw, args.tune)[0] if args.tune else raw, args.keep)) < SUB_BELOW
            else ""))
    if args.tag:
        try:
            rel = args.dest.resolve().relative_to(sfxgen.GEN_DIR.resolve()).as_posix()
            sfxgen.tag_folder(rel, args.tag)
        except ValueError:
            print("! Zielordner liegt nicht unter %s - kein Tag" % sfxgen.GEN_DIR)


if __name__ == "__main__":
    main()
