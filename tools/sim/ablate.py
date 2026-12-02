#!/usr/bin/env python3
"""Ablation: dieselben Seeds wie ein Grundlauf, je Sperre noch einmal mit --ban gespielt.

Wiederaufnehmbar: jeder Aufruf spielt nur fehlende Seeds (sim_main --resume) und hört nach
--budget Sekunden am Ende eines Häppchens auf. --jobs Godot-Prozesse laufen nebeneinander
(gemessen auf 4 Kernen: 4 Prozesse = rund 3-facher Durchsatz, Zeilen je Seed bytegleich).

Beispiel:
  python tools/sim/ablate.py --baseline ".../runs_gierig.jsonl" --bot gierig \
      --ids charm:horseshoe,module:relay --seeds 1-20 --out ".../ablation" --chunk 6 --budget 120
  python tools/sim/ablate.py ... --summary-only   # nur auswerten
"""
import argparse
import json
import math
import os
import re
import subprocess
import threading
from concurrent.futures import ThreadPoolExecutor
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import report  # noqa: E402

GODOT = "E:/Godot/Godot_v4.7-stable_win64_console.exe"
PER_RUN_LIMIT = 60  # Sekunden je Lauf als Netz für den Prozess-Timeout
IGNORED_KEYS = {"banned", "ban_hits", "ban_leaks"}


def parse_seeds(text):
    seeds = []
    for part in text.split(","):
        if "-" in part:
            a, b = part.split("-")
            seeds.extend(range(int(a), int(b) + 1))
        elif part.strip():
            seeds.append(int(part))
    return sorted(set(seeds))


def read_lines(path):
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def ban_file(out_dir, ban):
    return os.path.join(out_dir, "runs_ban_" + re.sub(r"[^A-Za-z0-9_.-]+", "_", ban) + ".jsonl")


def done_seeds(path, bot, ban):
    want = [ban] if ban else []
    return {int(l["seed"]) for l in read_lines(path)
            if l.get("bot") == bot and l.get("banned") == want}


def chunks(missing, size):
    """Zusammenhängende Seed-Bereiche, höchstens size lang."""
    out, run = [], []
    for s in missing:
        if run and (s != run[-1] + 1 or len(run) >= size):
            out.append(run)
            run = []
        run.append(s)
    if run:
        out.append(run)
    return out


WRITE_LOCK = threading.Lock()


def play(ban, bot, seeds, out_path, max_rounds):
    """Spielt einen Seed-Block in eine eigene Teil-Datei und hängt sie dann an out_path."""
    part = f"{out_path}.{seeds[0]}.part"
    if os.path.exists(part):
        os.remove(part)
    cmd = [GODOT, "--headless", "--path", REPO, "--quit-after", "100000",
           "--script", "res://tools/sim/sim_main.gd", "--",
           "--runs", str(len(seeds)), "--seed", str(seeds[0]), "--bot", bot,
           "--max-rounds", str(max_rounds), "--out", part]
    if ban:
        cmd += ["--ban", ban]
    started = time.time()
    proc = subprocess.run(cmd, cwd=REPO, capture_output=True, text=True, encoding="utf-8",
                          errors="replace", timeout=PER_RUN_LIMIT * len(seeds) + 30)
    tail = [l for l in proc.stdout.splitlines() if l.startswith(("sim:", "FEHLER"))]
    print(f"  {ban} seeds {seeds[0]}-{seeds[-1]}: {time.time() - started:.0f} s "
          f"exit {proc.returncode} {' | '.join(tail)}", flush=True)
    if proc.returncode != 0:
        print(proc.stderr[-2000:], file=sys.stderr)
    if os.path.exists(part):
        with WRITE_LOCK, open(part, encoding="utf-8") as src, open(out_path, "a", encoding="utf-8") as dst:
            dst.write(src.read())
        os.remove(part)
    return proc.returncode == 0


def play_all(tasks, bot, max_rounds, jobs, budget):
    """tasks = [(ban, block, path)]; liefert die Zahl der Seeds, die das Budget übrig ließ."""
    started = time.time()
    left = 0
    failed = False

    def work(task):
        nonlocal left, failed
        ban, block, path = task
        if failed or time.time() - started > budget:
            left += len(block)
        elif not play(ban, bot, block, path, max_rounds):
            failed = True

    with ThreadPoolExecutor(max_workers=max(1, jobs)) as pool:
        list(pool.map(work, tasks))
    if failed:
        sys.exit(1)
    return left


def strip(line):
    return json.dumps({k: v for k, v in line.items() if k not in IGNORED_KEYS}, sort_keys=True)


def aliases(kind, id_):
    """Spiegel von SimBan.aliases: dieselbe Sache unter anderer Art."""
    out = [f"{kind}:{id_}"]
    if kind in ("boss_soul", "forced_die"):
        out.append("soul:" + id_)
    elif kind == "secret":
        head, _, rest = id_.partition(":")
        if rest and head == "charm":
            out.append("charm:" + rest)
        elif rest and head == "die":
            out.append("soul:" + rest)
        elif rest and head == "part":
            out.append("module:" + rest)
        elif id_ not in ("projector", "powerbank"):
            out.append("card:" + id_)
    return out


def offered_ever(line, ban):
    return any(ban in aliases(e["kind"], str(e["id"]))
               for lst in ("offered", "taken") for e in line.get(lst, []))


def summarise(baseline_path, bot, ids, seeds, out_dir):
    base = {int(l["seed"]): l for l in read_lines(baseline_path)
            if l.get("bot") == bot and not l.get("banned") and int(l["seed"]) in seeds}
    rows = []
    for ban in ids:
        banned = {int(l["seed"]): l for l in read_lines(ban_file(out_dir, ban))
                  if l.get("bot") == bot and l.get("banned") == [ban]}
        pairs = [(base[s], banned[s]) for s in seeds if s in base and s in banned]
        if not pairs:
            continue
        deltas = [b["reached_round"] - a["reached_round"] for a, b in pairs]
        n = len(pairs)
        sd = math.sqrt(sum((d - sum(deltas) / n) ** 2 for d in deltas) / (n - 1)) if n > 1 else 0.0
        unhit = [(a, b) for a, b in pairs if not offered_ever(a, ban)]
        row = {
            "ban": ban, "bot": bot, "n": n,
            "seeds": [int(a["seed"]) for a, _ in pairs],
            "base_mean": sum(a["reached_round"] for a, _ in pairs) / n,
            "ban_mean": sum(b["reached_round"] for _, b in pairs) / n,
            "delta": sum(deltas) / n, "sd": sd, "ci95": 1.96 * sd / math.sqrt(n) if n > 1 else 0.0,
            "deltas": deltas,
            "base_s6": sum(a["reached_round"] >= 6 for a, _ in pairs) / n,
            "ban_s6": sum(b["reached_round"] >= 6 for _, b in pairs) / n,
            "base_s12": sum(a["reached_round"] >= 12 for a, _ in pairs) / n,
            "ban_s12": sum(b["reached_round"] >= 12 for _, b in pairs) / n,
            "changed": sum(strip(a) != strip(b) for a, b in pairs),
            "unhit": len(unhit),
            "unhit_identical": sum(strip(a) == strip(b) for a, b in unhit),
            "ban_hits": sum(sum((b.get("ban_hits") or {}).values()) for _, b in pairs),
            "ban_leaks": sum(len(b.get("ban_leaks") or []) for _, b in pairs),
            "errors": sum(b.get("ended") == "error" for _, b in pairs),
        }
        rows.append(row)
    with open(os.path.join(out_dir, "ablation.jsonl"), "w", encoding="utf-8") as f:
        for row in rows:
            f.write(json.dumps(row) + "\n")
    block = report.ablation_block(os.path.join(out_dir, "ablation.jsonl"))
    extra = "".join(
        f"<tr><td><code>{report.esc(r['ban'])}</code></td><td>{r['unhit']}</td><td>{r['unhit_identical']}</td>"
        f"<td>{r['ban_hits']}</td><td>{r['ban_leaks']}</td><td>{r['errors']}</td>"
        f"<td>{' '.join(f'{d:+d}' for d in r['deltas'])}</td></tr>" for r in rows)
    page = (f"<!doctype html><html lang='en'><head><meta charset='utf-8'><title>Ablation</title>"
            f"<meta name='viewport' content='width=device-width,initial-scale=1'>"
            f"<style>{report.CSS}</style></head><body><h1>Ablation — {report.esc(bot)}</h1>"
            f"<p>Baseline: <code>{report.esc(baseline_path)}</code></p>{block}"
            "<h3>Checks</h3><p>‘unhit’ = seeds where the baseline never offered the banned thing; "
            "those runs must be identical to the baseline.</p><table class='sortable'><thead><tr><th>Ban</th>"
            "<th>unhit seeds</th><th>identical</th><th>ban hits</th><th>leaks</th><th>errors</th>"
            f"<th>Δ per seed</th></tr></thead><tbody>{extra}</tbody></table>"
            f"<script>{report.JS}</script></body></html>")
    with open(os.path.join(out_dir, "ablation.html"), "w", encoding="utf-8") as f:
        f.write(page)
    return rows


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--baseline", required=True, help="runs_<bot>.jsonl without bans")
    ap.add_argument("--bot", required=True)
    ap.add_argument("--ids", help="kind:id[,kind:id...]")
    ap.add_argument("--ids-file", help="one kind:id per line")
    ap.add_argument("--seeds", required=True, help="e.g. 1-20 or 1,5,9")
    ap.add_argument("--out", required=True, help="output folder")
    ap.add_argument("--chunk", type=int, default=6, help="runs per Godot call")
    ap.add_argument("--budget", type=float, default=120, help="stop after this many seconds (checked between chunks)")
    ap.add_argument("--jobs", type=int, default=3, help="Godot processes side by side")
    ap.add_argument("--max-rounds", type=int, default=30)
    ap.add_argument("--summary-only", action="store_true")
    args = ap.parse_args()
    ids = [x.strip() for x in (args.ids or "").split(",") if x.strip()]
    if args.ids_file:
        with open(args.ids_file, encoding="utf-8") as f:
            ids += [l.strip() for l in f if l.strip() and not l.startswith("#")]
    seeds = parse_seeds(args.seeds)
    os.makedirs(args.out, exist_ok=True)
    left = 0
    if not args.summary_only:
        tasks = []
        for ban in ids:
            path = ban_file(args.out, ban)
            done = done_seeds(path, args.bot, ban)
            missing = [s for s in seeds if s not in done]
            tasks += [(ban, block, path) for block in chunks(missing, args.chunk)]
        left = play_all(tasks, args.bot, args.max_rounds, args.jobs, args.budget)
    rows = summarise(args.baseline, args.bot, ids, seeds, args.out)
    for r in rows:
        print(f"{r['ban']}: n={r['n']} base {r['base_mean']:.2f} ban {r['ban_mean']:.2f} "
              f"delta {r['delta']:+.2f} ± {r['ci95']:.2f}  R6 {r['base_s6']:.0%}->{r['ban_s6']:.0%} "
              f"R12 {r['base_s12']:.0%}->{r['ban_s12']:.0%}  changed {r['changed']}  "
              f"unhit identical {r['unhit_identical']}/{r['unhit']}  leaks {r['ban_leaks']}")
    print("LEFT", left, "seeds still to play - call again" if left else "(complete)")


if __name__ == "__main__":
    main()
