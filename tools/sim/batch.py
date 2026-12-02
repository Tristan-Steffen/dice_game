#!/usr/bin/env python3
"""Grundläufe in mehreren Godot-Prozessen nebeneinander, wiederaufnehmbar.

Beispiel:
  python tools/sim/batch.py --bot gierig --seeds 201-1000 --out ".../runs_gierig.jsonl" --jobs 3
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ablate  # noqa: E402


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bot", required=True)
    ap.add_argument("--seeds", required=True, help="e.g. 1-200")
    ap.add_argument("--out", required=True, help="runs_<bot>.jsonl (appended)")
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--chunk", type=int, default=5)
    ap.add_argument("--budget", type=float, default=1e9, help="stop starting new chunks after this many seconds")
    ap.add_argument("--max-rounds", type=int, default=30)
    args = ap.parse_args()
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    done = ablate.done_seeds(args.out, args.bot, "")
    missing = [s for s in ablate.parse_seeds(args.seeds) if s not in done]
    tasks = [("", block, args.out) for block in ablate.chunks(missing, args.chunk)]
    left = ablate.play_all(tasks, args.bot, args.max_rounds, args.jobs, args.budget)
    print("LEFT", left, "seeds still to play - call again" if left else "(complete)")


if __name__ == "__main__":
    main()
