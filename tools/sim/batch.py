#!/usr/bin/env python3
"""Grundläufe häppchenweise über den Godot-Wrapper, wiederaufnehmbar.

Beispiel:
  python tools/sim/batch.py --bot gierig --seeds 1-100 --out ".../runs_gierig.jsonl" \
      --policy postpone=once,cash=always --force-expansion backup --chunk 30 --budget 900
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
    ap.add_argument("--jobs", type=int, default=1)
    ap.add_argument("--chunk", type=int, default=30, help="runs per Godot call (keep a call under ~4 minutes)")
    ap.add_argument("--budget", type=float, default=1e9, help="stop starting new chunks after this many seconds")
    ap.add_argument("--max-rounds", type=int, default=40)
    ap.add_argument("--policy", default="", help="k=v,k=v (bot policy)")
    ap.add_argument("--grant", default="")
    ap.add_argument("--grant-cycle", default="")
    ap.add_argument("--grant-patches", default="")
    ap.add_argument("--force-expansion", default="")
    ap.add_argument("--tag", default="")
    args = ap.parse_args()
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    policy = dict(kv.split("=", 1) for kv in args.policy.split(",") if "=" in kv)
    options = {}
    if args.grant:
        options["grant"] = args.grant.split("/")
    for key in ("grant_cycle", "grant_patches", "force_expansion", "tag"):
        if getattr(args, key):
            options[key] = getattr(args, key)
    done = ablate.done_seeds(args.out, args.bot, "", (policy, options))
    missing = [s for s in ablate.parse_seeds(args.seeds) if s not in done]
    tasks = [("", block, args.out) for block in ablate.chunks(missing, args.chunk)]
    left = ablate.play_all(tasks, args.bot, args.max_rounds, args.jobs, args.budget,
                           ablate.sim_args(policy, options))
    print("LEFT", left, "seeds still to play - call again" if left else "(complete)")


if __name__ == "__main__":
    main()
