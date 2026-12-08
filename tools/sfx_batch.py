# -*- coding: utf-8 -*-
"""Stapel-Lauf für die ungestimmten Spiel-Klänge über tools/sfxgen.py (ElevenLabs).

Je Platz N Varianten nach GEN_DIR/<lauf>/<ordner>/<name>/ (roh und geschnitten);
die beste geschnittene Variante wird nach assets/sfx/<ordner>/<name>.wav kopiert.
Gestimmte Plätze (payout_*, case/die, score/climb) fehlen hier mit Absicht: sie bleiben Synth.

    python tools/sfx_batch.py --dry-run
    python tools/sfx_batch.py --only ui_click,ui_hover
    python tools/sfx_batch.py                 # alles, was noch keine Datei hat
    python tools/sfx_batch.py --pick ui_click=2   # andere Variante einsetzen, ohne neu zu erzeugen
"""
import argparse
import os
import struct
import sys
import time
import urllib.error
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sfxgen  # noqa: E402

REPO = Path(__file__).resolve().parent.parent
ASSETS = REPO / "assets" / "sfx"
RUN = "batch_2026-12-04"
VARIANTS = 2
PEAK = 0.5
WORKERS = 3

# (Ordner, Name, erzeugte Sekunden, behaltene Sekunden, Prompt)
SLOTS = [
    ("game", "ui_click", 0.5, 0.08, "A single tiny soft UI button click, one short glassy tap, very brief."),
    ("game", "ui_hover", 0.5, 0.06, "A single extremely subtle soft high tick, a feather-light touch on glass, very quiet and very short."),
    ("game", "ui_denied", 0.5, 0.3, "A short muted low double bump for a denied action, soft dull error thud, not harsh, no buzzer."),
    ("game", "round_start", 1.2, 1.2, "A short rising airy power-up swell with a soft glassy shimmer, a gaming table powering on, no melody."),
    ("game", "round_commit", 0.5, 0.25, "A firm mechanical double latch click, a precise metal lock engaging."),
    ("game", "dice_throw", 0.5, 0.45, "A quick soft air whoosh of a hand throwing dice, a short swish, no impact."),
    ("game", "dice_take", 0.6, 0.5, "A quick soft upward scooping swish with a light glassy sparkle, dice being collected."),
    ("game", "dice_swallow", 0.5, 0.3, "A short deep soft thump with a brief downward suction, a small object sinking into a padded hatch."),
    ("game", "round_fumble", 1.0, 0.8, "A short downward electric power-down zap, a descending synthetic fizzle, a failure sting, no melody."),
    ("game", "round_won", 1.5, 1.5, "A bright short success shimmer, a rising glassy sparkle sweep ending in a soft warm impact, no melody."),
    ("game", "game_over", 2.5, 2.2, "A slow deep power-down, a machine shutting off, a low descending hum fading into a soft dull thud."),
    ("game", "chip_out", 0.5, 0.12, "A single casino clay chip clack, one chip sliding away and tapping another, short and dry."),
    ("game", "payout_sell", 0.5, 0.2, "A short mechanical cash register key click-clack, a crisp metal lever, no bell."),
    ("game", "energy_gain", 0.5, 0.3, "A quick rising electric charge blip, a small bright spark zipping upward."),
    ("game", "energy_spend", 0.5, 0.3, "A quick falling electric discharge blip, a small spark zipping downward and fading."),
    ("game", "shop_buy", 0.6, 0.5, "A short satisfying purchase confirmation, a soft glassy double tick with a tiny coin-like click, no melody."),
    ("game", "shop_refund", 0.6, 0.5, "A short soft reversed swish with a gentle falling glassy tick, an item being returned."),
    ("game", "shop_flip", 0.5, 0.4, "A quick mechanical flap shuffle, a row of small panels flipping over with a soft rising swish."),
    ("game", "pack_burst", 0.7, 0.6, "A small cardboard and foil package bursting open with a crisp pop and a short scatter of debris."),
    ("game", "bag_tear", 0.8, 0.7, "An antistatic foil bag being torn open, a crinkly plastic rip."),
    ("game", "pack_pick", 0.5, 0.15, "A single soft selection tick with a tiny glassy click, short."),
    ("game", "pack_confirm", 0.7, 0.6, "A short confident confirmation, a soft low thump followed by a bright glassy shimmer, no melody."),
    ("game", "pack_reshuffle", 0.6, 0.5, "Plastic cards being quickly riffled and shuffled, a short swishing flutter."),
    ("game", "card_lift", 0.5, 0.2, "A thin plastic card being picked up from a tray, a light slide and lift, short."),
    ("game", "card_drop", 0.5, 0.2, "A thin plastic cartridge card dropped flat into a slot, a soft click-clack."),
    ("game", "shelf_snap", 0.5, 0.08, "A single tiny mechanical detent tick, one notch of a scroll wheel, very short."),
    ("game", "bench_target", 0.5, 0.3, "A soft low magnetic lock-on blip, an object selected and held by an energy field."),
    ("game", "bench_press", 0.7, 0.6, "A heavy stamping press slamming down, a deep mechanical thunk with a short hydraulic hiss."),
    ("game", "slice_lock", 0.5, 0.2, "A solid metal bolt locking into place, a heavy double clack."),
    ("game", "light_pass", 0.5, 0.35, "A short electric current zip passing through a connector, a soft buzzing pulse."),
    ("game", "light_strike", 0.6, 0.5, "A sharp electric spark strike, a bright crackling zap hitting metal, short."),
    ("game", "card_burnout", 0.5, 0.35, "A small fuse burning out, a brief sizzle and fizzle fading away."),
    ("game", "raster_toggle", 0.5, 0.12, "A single rocker switch being flipped, a crisp plastic toggle click."),
    ("game", "pool_swap", 0.5, 0.3, "Two small objects swapping places with a quick soft double whoosh and a click."),
    ("game", "pool_latch", 0.5, 0.12, "Small spring contacts snapping shut around an object, a tight quick metallic snap."),
    ("game", "pool_release", 0.5, 0.1, "Small spring contacts releasing, a soft quick metallic unclick."),
    ("game", "bet_place", 0.5, 0.2, "A small stack of casino chips placed on felt, a soft clicky stack tap."),
    ("game", "bet_win", 1.0, 0.9, "A short bright winning sparkle, a quick glassy glitter burst with a soft pop, no melody."),
    ("game", "bet_lose", 0.7, 0.5, "A soft dull low thud with a short downward sigh of air, a lost bet, muted."),
    ("game", "part_install", 0.5, 0.3, "An electronic chip module pushed into a socket, a firm plastic click as it seats."),
    ("game", "part_move", 0.5, 0.2, "A small electronic component pulled out of a socket, a short plastic unplug click."),
    ("game", "juke_arm", 0.5, 0.3, "A turntable tonearm cue lever lifting the stylus, a soft damped mechanical click with a tiny hydraulic sigh."),
    ("game", "juke_spindown", 1.2, 1.1, "A small turntable motor and platter winding down to a stop, a soft descending electric whir."),
    ("game", "juke_spinup", 0.8, 0.6, "A small turntable motor and platter spinning up to speed, a short soft rising electric whir."),
    ("game", "juke_crane", 0.6, 0.5, "A small precise servo motor moving a robotic gantry carriage along a rail, a smooth short mechanical whir."),
    ("game", "juke_grip", 0.5, 0.15, "Small rubber-padded metal gripper jaws clamping onto the edge of a vinyl record, a tight soft mechanical clack."),
    ("game", "juke_release", 0.5, 0.12, "Small metal gripper jaws opening and letting go, a soft quick mechanical unclick."),
    ("game", "juke_drum", 0.8, 0.6, "A jukebox record carousel rotating, a smooth mechanical rumble with a few soft ratchet clicks, ending in a gentle stop."),
    ("game", "juke_slot", 0.5, 0.3, "A vinyl record sliding into a slotted rack, a soft papery slide ending in a light plastic tap."),
    ("game", "juke_place", 0.5, 0.25, "A vinyl record being set down flat onto a turntable platter mat, a soft muffled plastic pat."),
    ("game", "juke_needle", 1.0, 0.8, "A record player needle dropping onto vinyl, a soft thump followed by a short warm vinyl crackle, no music."),
    ("case", "open", 0.8, 0.7, "A small package bursting apart in a bright flash, a punchy pop with a rising airy swish and sparkling debris."),
    ("case", "climax", 1.0, 0.9, "A bright triumphant burst, a deep soft impact with a wide sparkling glassy flash, no melody."),
    ("case", "shut", 0.5, 0.3, "A short soft heavy thud, a die landing and settling on felt, dull and round."),
    ("case", "rattle", 2.0, 1.3, "A continuous tense suspense build that lasts the whole time, small clicks getting steadily faster and denser over a rising low hum."),
    ("case", "tick", 0.5, 0.06, "A single small die tapping a hard surface, one tiny bright tick."),
]


def read_wav(blob: bytes):
    """PCM-WAV (auch EXTENSIBLE) als float-Array [Frames, Kanäle] samt Rate."""
    if blob[:4] != b"RIFF" or blob[8:12] != b"WAVE":
        raise ValueError("kein WAV")
    pos, fmt, data = 12, None, None
    while pos + 8 <= len(blob):
        tag, size = blob[pos:pos + 4], struct.unpack("<I", blob[pos + 4:pos + 8])[0]
        body = blob[pos + 8:pos + 8 + size]
        if tag == b"fmt ":
            fmt = struct.unpack("<HHIIHH", body[:16])
        elif tag == b"data":
            data = body
        pos += 8 + size + (size & 1)
    if fmt is None or data is None:
        raise ValueError("WAV ohne fmt/data")
    code, channels, rate, _, _, bits = fmt
    if bits == 16:
        x = np.frombuffer(data[:len(data) // 2 * 2], dtype="<i2").astype(np.float64) / 32768.0
    elif bits == 24:
        raw = np.frombuffer(data[:len(data) // 3 * 3], dtype=np.uint8).reshape(-1, 3)
        x = ((raw[:, 0].astype(np.int32) | (raw[:, 1].astype(np.int32) << 8)
              | (raw[:, 2].astype(np.int8).astype(np.int32) << 16)) / 8388608.0)
    elif bits == 32 and code == 3:
        x = np.frombuffer(data[:len(data) // 4 * 4], dtype="<f4").astype(np.float64)
    elif bits == 32:
        x = np.frombuffer(data[:len(data) // 4 * 4], dtype="<i4").astype(np.float64) / 2147483648.0
    else:
        raise ValueError("Bit-Tiefe %d" % bits)
    return x[:len(x) // channels * channels].reshape(-1, channels), rate


def write_wav(path: Path, x: np.ndarray, rate: int) -> None:
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2").tobytes()
    channels = x.shape[1]
    head = struct.pack("<4sI4s4sIHHIIHH4sI", b"RIFF", 36 + len(pcm), b"WAVE", b"fmt ", 16, 1,
                       channels, rate, rate * channels * 2, channels * 2, 16, b"data", len(pcm))
    path.write_bytes(head + pcm)


def trim(x: np.ndarray, rate: int, keep: float):
    """Sofortiger Einsatz, auf keep Sekunden gekürzt, ausgeblendet, auf PEAK normalisiert.
    Zweiter Wert: Anteil der Energie, der im behaltenen Fenster liegt."""
    env = np.abs(x).max(axis=1)
    peak = env.max()
    if peak <= 1e-5:
        return None, 0.0
    start = max(int(np.argmax(env > peak * 0.03)) - int(0.002 * rate), 0)
    x = x[start:]
    total = float((x ** 2).sum())
    x = x[:max(int(keep * rate), 1)]
    share = float((x ** 2).sum()) / total if total > 0.0 else 0.0
    env = np.abs(x).max(axis=1)
    loud = np.nonzero(env > env.max() * 0.01)[0]
    x = x[:min(loud[-1] + int(0.01 * rate), len(x))].copy()
    fade_in = min(int(0.001 * rate), len(x))
    fade_out = min(max(int(min(0.03, keep * 0.3) * rate), 1), len(x))
    x[:fade_in] *= np.linspace(0.0, 1.0, fade_in)[:, None]
    x[-fade_out:] *= np.linspace(1.0, 0.0, fade_out)[:, None]
    return x * (PEAK / np.abs(x).max()), share


def generate(slot, key: str, style: str, run_dir: Path):
    folder, name, seconds, keep, motif = slot
    out_dir = run_dir / folder / name
    out_dir.mkdir(parents=True, exist_ok=True)
    prompt = "%s %s" % (style, motif)
    (out_dir / "prompt.txt").write_text(prompt + "\n", encoding="utf-8")
    body = {"text": prompt, "model_id": sfxgen.DEFAULT_MODEL, "prompt_influence": 0.55,
            "loop": False, "duration_seconds": seconds}
    takes = []
    for index in range(1, VARIANTS + 1):
        raw = out_dir / ("raw_%d.wav" % index)
        if not raw.exists():
            for attempt in range(4):
                try:
                    raw.write_bytes(sfxgen._request(key, body, sfxgen.DEFAULT_FORMAT))
                    break
                except urllib.error.HTTPError as err:
                    detail = err.read().decode("utf-8", "replace")[:300]
                    if err.code == 429 or err.code >= 500:
                        time.sleep(4 * (attempt + 1))
                        continue
                    return name, "API-Fehler %d: %s" % (err.code, detail), 0
                except (urllib.error.URLError, TimeoutError) as err:
                    time.sleep(4 * (attempt + 1))
                    last = str(err)
            else:
                return name, "kein Ergebnis nach 4 Versuchen", len(takes)
        takes.append(raw)
    return name, None, len(takes)


def cut_and_pick(slot, run_dir: Path, forced: int):
    folder, name, _, keep, _ = slot
    out_dir = run_dir / folder / name
    best = None
    for raw in sorted(out_dir.glob("raw_*.wav")):
        index = int(raw.stem.split("_")[1])
        try:
            x, rate = read_wav(raw.read_bytes())
        except ValueError as err:
            print("# %s: %s" % (raw, err), file=sys.stderr)
            continue
        cut, share = trim(x, rate, keep)
        if cut is None:
            continue
        write_wav(out_dir / ("cut_%d.wav" % index), cut, rate)
        score = 2.0 if index == forced else share
        if best is None or score > best[0]:
            best = (score, index, cut, rate, share)
    if best is None:
        return None
    target = ASSETS / folder / (name + ".wav")
    target.parent.mkdir(parents=True, exist_ok=True)
    write_wav(target, best[2], best[3])
    return best[1], len(best[2]) / best[3], best[4]


def main() -> None:
    ap = argparse.ArgumentParser(description="Stapel-Lauf der Spiel-Klänge")
    ap.add_argument("--only", help="Namen, kommagetrennt")
    ap.add_argument("--redo", action="store_true", help="auch Plätze, die schon eine Datei haben")
    ap.add_argument("--pick", help="name=variante[,name=variante]: nur neu einsetzen")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    run_dir = sfxgen.GEN_DIR / RUN
    picks = dict((p.split("=")[0], int(p.split("=")[1])) for p in args.pick.split(",")) if args.pick else {}
    only = set(args.only.split(",")) if args.only else set(picks) or None
    slots = [s for s in SLOTS if (only is None or s[1] in only)
             and (args.redo or only is not None or not (ASSETS / s[0] / (s[1] + ".wav")).exists())]

    if not picks:
        missing = sum(1 for s in slots for i in range(1, VARIANTS + 1)
                      if not (run_dir / s[0] / s[1] / ("raw_%d.wav" % i)).exists())
        cost = missing * sfxgen.CREDITS_AUTO
        state = sfxgen._load_state()
        print("# %d Plätze, %d neue Erzeugungen, geschätzt %d Credits (heute schon %d)"
              % (len(slots), missing, cost, sfxgen._spent_today(state)), file=sys.stderr)
        if args.dry_run:
            for s in slots:
                print("%s/%s  %.1fs -> %.2fs" % (s[0], s[1], s[2], s[3]))
            return
        if sfxgen._spent_today(state) + cost > sfxgen.MAX_CREDITS_PER_DAY:
            sys.exit("Tagesbudget in sfxgen.py reicht nicht.")
        key = os.environ.get("ELEVENLABS_API_KEY")
        if missing and not key:
            sys.exit("ELEVENLABS_API_KEY ist nicht gesetzt.")
        style = sfxgen._style_text("sfx")
        sfxgen._book(state, cost)
        # Jeder Lauf-Ordner trägt gleich den Platz, für den er erzeugt wird (Filter der Klang-Tafel).
        for folder, name, *_ in slots:
            sfxgen.tag_folder("%s/%s/%s" % (RUN, folder, name), "%s/%s" % (folder, name))
        with ThreadPoolExecutor(WORKERS) as pool:
            for name, error, count in pool.map(lambda s: generate(s, key, style, run_dir), slots):
                if error:
                    print("! %s: %s" % (name, error), file=sys.stderr)

    for slot in slots:
        result = cut_and_pick(slot, run_dir, picks.get(slot[1], 0))
        if result is None:
            print("! %s/%s: nichts eingesetzt" % (slot[0], slot[1]))
        else:
            print("%s/%s  Variante %d  %.3fs  Energie im Fenster %.0f%%"
                  % (slot[0], slot[1], result[0], result[1], result[2] * 100.0))


if __name__ == "__main__":
    main()
