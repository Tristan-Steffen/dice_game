#!/usr/bin/env python3
"""Balance-Simulator: Bericht aus runs_*.jsonl als EINE HTML-Datei (nur Standardbibliothek).

Aufruf:
  python tools/sim/report.py RUNS.jsonl [RUNS2.jsonl ...] [--catalog catalog.json] [--out report.html]
"""
import argparse
import html
import json
import math
import os
import statistics
from collections import Counter, defaultdict

MIN_N = 15  # darunter gilt eine Zahl als unzuverlässig
KIND_ORDER = ["charm", "soul", "module", "clause", "card", "card_pack", "dice_pack",
              "module_pack", "secret", "boss_soul", "deal_tier", "forced_die", "press", "drum_slot"]
KIND_TITLES = {
    "charm": "Charms", "soul": "Souls (dice-pack options)", "module": "Modules",
    "clause": "Deal clauses", "card": "Cards (by type:size)", "card_pack": "Card packs",
    "dice_pack": "Dice packs", "module_pack": "Module packs", "secret": "Black market offers",
    "boss_soul": "Boss-deal souls", "deal_tier": "Deal tier (0 Standard, 1 Risk, 2 Gag, 3 Boss)",
    "forced_die": "Forced dice (soul)", "press": "Workshop presses (cards per press)",
    "drum_slot": "Drum slots bought",
}
SHARE_KINDS = {"charm", "module", "soul"}  # Arten, die in score_share eine Quelle haben
LANDMARKS = [(3, 6), (6, 12)]  # (bis Runde L genommen, überlebt bis Runde C)


def load_runs(paths):
    runs = []
    for path in paths:
        with open(path, encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line:
                    runs.append(json.loads(line))
    return runs


def group_key(run):
    banned = run.get("banned") or []
    return run["bot"] + (" | ban " + ", ".join(banned) if banned else "")


def mean(xs):
    return sum(xs) / len(xs) if xs else None


def se_diff(a, b):
    if len(a) < 2 or len(b) < 2:
        return None
    return math.sqrt(statistics.variance(a) / len(a) + statistics.variance(b) / len(b))


def analyse(runs, catalog):
    """Kennzahlen je Art und Id für eine Gruppe von Läufen."""
    n = len(runs)
    offer_runs = defaultdict(set)
    offer_events = Counter()
    take_events = Counter()
    first_take = defaultdict(dict)  # key -> {run index: früheste Runde}
    for i, run in enumerate(runs):
        for e in run.get("offered", []):
            key = (e["kind"], str(e["id"]))
            offer_runs[key].add(i)
            offer_events[key] += 1
        for e in run.get("taken", []):
            key = (e["kind"], str(e["id"]))
            take_events[key] += 1
            prev = first_take[key].get(i)
            if prev is None or e["round"] < prev:
                first_take[key][i] = e["round"]
    reached = [int(r.get("reached_round", 0)) for r in runs]

    # Anteil je Lauf, dann gemittelt: ein Ausreißer-Lauf (Glas-Krits) frißt sonst die Summe.
    share = defaultdict(lambda: {"base": 0.0, "mult": 0.0})
    counted = {"base": 0, "mult": 0}
    for run in runs:
        src = run.get("score_share") or {}
        for part in ("base", "mult"):
            total = sum(float(v.get(part, 0)) for v in src.values())
            if total <= 0:
                continue
            counted[part] += 1
            for k, v in src.items():
                share[k][part] += float(v.get(part, 0)) / total
    for v in share.values():
        for part in ("base", "mult"):
            v[part] = v[part] / counted[part] if counted[part] else 0.0

    keys = set(offer_events) | set(take_events)
    for kind, ids in (catalog or {}).items():
        for id_ in ids:
            keys.add((kind, id_))
    rows = defaultdict(list)
    for key in keys:
        kind, id_ = key
        took = first_take.get(key, {})
        with_ = [reached[i] for i in took]
        without = [reached[i] for i in range(n) if i not in took]
        row = {
            "id": id_,
            "name": (catalog or {}).get(kind, {}).get(id_, ""),
            "offer_runs": len(offer_runs.get(key, ())),
            "offer_rate": len(offer_runs.get(key, ())) / n if n else 0,
            "offers": offer_events.get(key, 0),
            "takes": take_events.get(key, 0),
            "pick_rate": (take_events[key] / offer_events[key]) if offer_events.get(key) else None,
            "n_with": len(with_), "n_without": len(without),
            "reach_with": mean(with_), "reach_without": mean(without),
        }
        row["diff"] = (row["reach_with"] - row["reach_without"]) \
            if with_ and without else None
        se = se_diff(with_, without)
        row["sig"] = bool(row["diff"] is not None and se and abs(row["diff"]) > 2 * se
                          and min(len(with_), len(without)) >= MIN_N)
        for land, cut in LANDMARKS:
            alive = [i for i in range(n) if reached[i] >= land - 1]  # Runde L gespielt
            w = [i for i in alive if took.get(i, 99) <= land]
            wo = [i for i in alive if took.get(i, 99) > land]
            row[f"s{cut}_w"] = mean([1.0 if reached[i] >= cut else 0.0 for i in w])
            row[f"s{cut}_wo"] = mean([1.0 if reached[i] >= cut else 0.0 for i in wo])
            row[f"s{cut}_nw"] = len(w)
            row[f"s{cut}_nwo"] = len(wo)
        if kind in SHARE_KINDS:
            src = share.get(f"{kind}:{id_}")
            row["share_base"] = src["base"] if src else 0.0
            row["share_mult"] = src["mult"] if src else 0.0
        rows[kind].append(row)
    sources = sorted(((k, v["base"], v["mult"]) for k, v in share.items()),
                     key=lambda t: -t[1] - t[2])
    return rows, sources


def round_curve(runs):
    """Je Runde: mittlere Punkte und mittlerer Blind der Läufe, die sie gespielt haben."""
    pts, blind = defaultdict(list), defaultdict(list)
    for run in runs:
        for r in run.get("rounds", []):
            pts[r["round"]].append(float(r["points"]))
            blind[r["round"]].append(float(r["blind"]))
    return [(k, statistics.median(pts[k]), statistics.median(blind[k]), len(pts[k]))
            for k in sorted(pts)]


# --- HTML --------------------------------------------------------------------------

def esc(x):
    return html.escape(str(x))


def fmt(v, kind="num", n=None):
    if v is None:
        return '<td class="na" data-v="">–</td>'
    cls = ' class="low"' if n is not None and n < MIN_N else ""
    if kind == "pct":
        text = f"{v * 100:.0f}%"
    elif kind == "pct1":
        text = f"{v * 100:.1f}%"
    elif kind == "int":
        text = f"{v:d}"
    elif kind == "diff":
        text = f"{v:+.1f}"
    else:
        text = f"{v:.1f}"
    nsfx = f' <span class="n">n={n}</span>' if n is not None else ""
    return f'<td{cls} data-v="{v}">{text}{nsfx}</td>'


def table(kind, rows, n_runs):
    has_share = kind in SHARE_KINDS
    head = ["Id", "Offered in runs", "Offers", "Taken", "Pick rate", "Reach with",
            "Reach without", "Δ reach", "Took by R3 → reached R6", "Not by R3 → R6",
            "Took by R6 → reached R12", "Not by R6 → R12"]
    if has_share:
        head += ["% of base", "% of mult"]
    out = [f'<table class="sortable"><thead><tr>'
           + "".join(f"<th>{esc(h)}</th>" for h in head) + "</tr></thead><tbody>"]
    rows = sorted(rows, key=lambda r: (-r["takes"], -r["offers"], r["id"]))
    for r in rows:
        flag = ""
        if r["offers"] == 0 and r["takes"] == 0:
            flag = ' class="never"'
        elif r["sig"]:
            flag = ' class="sig-up"' if r["diff"] > 0 else ' class="sig-down"'
        name = f'<br><span class="nm">{esc(r["name"])}</span>' if r["name"] else ""
        cells = [f'<td data-v="{esc(r["id"])}"><code>{esc(r["id"])}</code>{name}</td>',
                 fmt(r["offer_rate"], "pct", r["offer_runs"]).replace(' class="low"', ""),
                 fmt(r["offers"], "int"), fmt(r["takes"], "int"),
                 fmt(r["pick_rate"], "pct", r["offers"]),
                 fmt(r["reach_with"], "num", r["n_with"]),
                 fmt(r["reach_without"], "num", r["n_without"]),
                 fmt(r["diff"], "diff", min(r["n_with"], r["n_without"]))]
        for cut in (6, 12):
            cells.append(fmt(r[f"s{cut}_w"], "pct", r[f"s{cut}_nw"]))
            cells.append(fmt(r[f"s{cut}_wo"], "pct", r[f"s{cut}_nwo"]))
        if has_share:
            cells.append(fmt(r["share_base"], "pct1"))
            cells.append(fmt(r["share_mult"], "pct1"))
        out.append(f"<tr{flag}>" + "".join(cells) + "</tr>")
    out.append("</tbody></table>")
    return "\n".join(out)


def curve_svg(curve):
    if not curve:
        return ""
    w, h, pad = 640, 240, 40
    vals = [max(1.0, v) for _, p, b, _ in curve for v in (p, b)]
    lo, hi = math.log10(min(vals)), math.log10(max(vals))
    hi = hi if hi > lo else lo + 1
    xmax = max(k for k, *_ in curve)

    def xy(k, v):
        x = pad + (k - 1) / max(1, xmax - 1) * (w - 2 * pad)
        y = h - pad - (math.log10(max(1.0, v)) - lo) / (hi - lo) * (h - 2 * pad)
        return f"{x:.1f},{y:.1f}"

    pts = " ".join(xy(k, p) for k, p, _, _ in curve)
    bl = " ".join(xy(k, b) for k, _, b, _ in curve)
    ticks = []
    for e in range(int(math.floor(lo)), int(math.ceil(hi)) + 1):
        y = h - pad - (e - lo) / (hi - lo) * (h - 2 * pad)
        if pad - 5 <= y <= h - pad + 5:
            ticks.append(f'<line x1="{pad}" x2="{w - pad}" y1="{y:.1f}" y2="{y:.1f}" class="grid"/>'
                         f'<text x="{pad - 4}" y="{y + 4:.1f}" text-anchor="end">1e{e}</text>')
    xt = "".join(f'<text x="{xy(k, 10 ** lo).split(",")[0]}" y="{h - pad + 16}" '
                 f'text-anchor="middle">{k}</text>' for k, *_ in curve if k == 1 or k % 6 == 0)
    return (f'<svg viewBox="0 0 {w} {h}" class="curve" role="img">'
            + "".join(ticks) + xt
            + f'<polyline points="{bl}" class="blind"/><polyline points="{pts}" class="pts"/>'
            + f'<text x="{w - pad}" y="{pad - 12}" text-anchor="end">'
              f'<tspan class="lg-pts">■ median round points</tspan>  '
              f'<tspan class="lg-blind">■ median blind</tspan></text></svg>')


def lists_block(rows_by_kind):
    out = []
    never, untaken, ranked, landmark = [], [], [], []
    for kind in KIND_ORDER:
        for r in rows_by_kind.get(kind, []):
            label = f"{kind}:{r['id']}"
            if r["offers"] == 0 and r["takes"] == 0:
                never.append(label)
            elif r["offers"] > 0 and r["takes"] == 0:
                untaken.append(f"{label} ({r['offers']}×)")
            if r["diff"] is not None and min(r["n_with"], r["n_without"]) >= MIN_N \
                    and kind not in ("deal_tier", "press", "drum_slot"):
                ranked.append((r["diff"], label, r["n_with"], r["n_without"], r["sig"]))
            if r["s12_w"] is not None and r["s12_wo"] is not None                     and min(r["s12_nw"], r["s12_nwo"]) >= MIN_N                     and kind not in ("deal_tier", "press", "drum_slot"):
                landmark.append((r["s12_w"] - r["s12_wo"], label, r["s12_nw"], r["s12_nwo"]))
    ranked.sort(reverse=True)
    landmark.sort(reverse=True)

    def rank_list(items):
        return "<ol>" + "".join(
            f"<li><code>{esc(l)}</code> {d:+.1f} rounds <span class='n'>(n={a} vs {b})</span>"
            + (" <b>≥2 SE</b>" if s else "") + "</li>" for d, l, a, b, s in items) + "</ol>"

    out.append(f"<details><summary>Never offered ({len(never)})</summary><p>"
               + ", ".join(f"<code>{esc(x)}</code>" for x in never) + "</p></details>")
    out.append(f"<details><summary>Offered but never taken ({len(untaken)})</summary><p>"
               + ", ".join(f"<code>{esc(x)}</code>" for x in untaken) + "</p></details>")
    def land_list(items):
        return "<ol>" + "".join(
            f"<li><code>{esc(l)}</code> {d * 100:+.0f} pts <span class='n'>(n={a} vs {b})</span></li>"
            for d, l, a, b in items) + "</ol>"

    out.append(f'<div class="cols"><div><h4>Landmark top 10: took by R6 → cleared R12, '
               f'difference in percentage points (n ≥ {MIN_N} both sides)</h4>'
               + land_list(landmark[:10]) + "</div><div><h4>Landmark bottom 10</h4>"
               + land_list(list(reversed(landmark[-10:]))) + "</div></div>")
    out.append(f'<div class="cols"><div><h4>Raw top 10 by reach difference — survivorship-biased '
               f'(n ≥ {MIN_N} both sides)</h4>'
               + rank_list(ranked[:10]) + "</div><div><h4>Raw bottom 10</h4>"
               + rank_list(list(reversed(ranked[-10:]))) + "</div></div>")
    return "\n".join(out)


def summary_block(name, runs):
    reached = [int(r.get("reached_round", 0)) for r in runs]
    ends = Counter(r.get("ended", "?") for r in runs)
    errs = [r for r in runs if r.get("ended") == "error"]
    leaks = sum(len(r.get("ban_leaks") or []) for r in runs)
    seeds = sorted(int(r["seed"]) for r in runs)
    dist = Counter(reached)
    bars = "".join(
        f'<div class="bar" title="round {k}: {dist.get(k, 0)} runs" '
        f'style="height:{100 * dist.get(k, 0) / max(dist.values()):.0f}%"></div>'
        for k in range(0, max(reached) + 1))
    err_txt = "".join(f"<li>seed {e['seed']}: {esc(e.get('reason', ''))}</li>" for e in errs[:10])
    return (f'<div class="card"><h3>{esc(name)}</h3><dl>'
            f"<dt>Runs</dt><dd>{len(runs)} (seeds {seeds[0]}–{seeds[-1]})</dd>"
            f"<dt>Reached round</dt><dd>mean {mean(reached):.1f} · median "
            f"{statistics.median(reached):g} · max {max(reached)}</dd>"
            f"<dt>Ended</dt><dd>" + ", ".join(f"{esc(k)} {v}" for k, v in ends.items()) + "</dd>"
            f"<dt>Errors</dt><dd>{len(errs)}</dd>"
            + (f"<dt>Ban leaks</dt><dd>{leaks}</dd>" if any(r.get("banned") for r in runs) else "")
            + f'</dl><div class="hist">{bars}</div><div class="histlbl">reached round 0 → '
              f"{max(reached)}</div>" + (f"<ul>{err_txt}</ul>" if errs else "") + "</div>")


HOWTO = f"""
<div class="howto"><h2>How to read this</h2><ul>
<li><b>Offer rate</b> = share of runs in which the thing lay out at least once. <b>Pick rate</b> =
taken ÷ offered, counted per offer event. Kinds without an offer event (forced dice, presses,
drum slots) have no pick rate.</li>
<li><b>Reach with / without</b> = mean last cleared round of the runs that took it at any time vs.
the runs that never did. This is <b>correlation, not cause</b>, and it is biased by survivorship:
a run that lives longer sees more shops and owns more, and things that only lie out late
(rare charms, boss souls) look strong simply because only long runs meet them.</li>
<li>The <b>landmark columns</b> soften that: among runs that played round 3 (resp. 6), those that took
the thing <i>by</i> that round vs. those that had not — and how many of each went on to clear
round 6 (resp. 12).</li>
<li><b>% of base / mult</b> = the thing's share of the additive base points resp. mult a run scored
(from <code>score_share</code>), averaged over runs (each run weighs the same — pooled sums were
dominated by a single run with glass crits). Crits count with the mult they add on top of the
running mult. Charms that pay money, energy or luck score 0 here.</li>
<li>Every figure carries its <b>n</b>. Grey = n &lt; {MIN_N}: do not read anything into it. Green/red rows:
the reach difference exceeds 2 standard errors with n ≥ {MIN_N} on both sides (still correlation).</li>
<li><b>Ablation</b> (same seeds, the thing removed from every pool) is the referee for anything
that looks striking here.</li>
</ul><h3>Known bot quirks</h3><ul>
<li><b>gierig</b> (greedy) values only the <i>immediate</i> hand score (an estimate of the best hand
from sample throws with the current charms and modules). Economy charms (money, energy, luck,
late or conditional hands) are worth 0 to it and therefore look unused or weak.</li>
<li><b>gierig</b> always signs the deal with the lowest blind, so it lands on Gag (Knebel) deals and
their malus clauses far more than a human would; clause figures say more about the bot than about the clause.</li>
<li><b>gierig</b> never banks voluntarily, buys packs cheapest first while money lasts and plugs modules
into its most-taken combination.</li>
<li><b>zufall</b> (random) answers every question uniformly among the legal answers; it dies early
(median round ~2), so its reach figures have little spread — use it for offer rates and crash finding.</li>
</ul></div>
"""

CSS = """
:root{--bg:#fbfaf7;--fg:#1d1d1f;--mut:#777;--line:#ddd;--up:#e3f5e1;--down:#fbe3e1;--card:#fff;--acc:#2b6cb0}
@media (prefers-color-scheme:dark){:root{--bg:#16171a;--fg:#e8e8ea;--mut:#999;--line:#333;--up:#1e3a24;--down:#3f1f22;--card:#1e1f23;--acc:#7fb2ff}}
body{background:var(--bg);color:var(--fg);font:14px/1.45 system-ui,sans-serif;margin:0;padding:16px 24px;max-width:1500px}
h1{margin:.2em 0}h2{margin-top:1.6em;border-bottom:1px solid var(--line)}
.cards{display:flex;flex-wrap:wrap;gap:12px}.card{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:8px 14px;min-width:300px}
dl{display:grid;grid-template-columns:auto 1fr;gap:2px 12px;margin:0}dt{color:var(--mut)}
.hist{display:flex;align-items:flex-end;height:60px;gap:1px;margin-top:8px}.bar{flex:1;background:var(--acc);min-height:1px}
.histlbl{font-size:11px;color:var(--mut)}
.howto{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:4px 16px;margin:16px 0}
table{border-collapse:collapse;width:100%;margin:6px 0 18px;font-size:12.5px}
th,td{border-bottom:1px solid var(--line);padding:3px 6px;text-align:right;vertical-align:top}
th{position:sticky;top:0;background:var(--bg);cursor:pointer;text-align:right}
td:first-child,th:first-child{text-align:left}
td.low{color:var(--mut);opacity:.55}td.na{color:var(--mut)}
.n{font-size:10px;color:var(--mut)}.nm{font-size:11px;color:var(--mut)}
tr.never td{color:var(--mut)}tr.sig-up{background:var(--up)}tr.sig-down{background:var(--down)}
.cols{display:flex;gap:24px;flex-wrap:wrap}.cols>div{flex:1;min-width:320px}
.curve{width:100%;max-width:700px}.curve text{font-size:10px;fill:var(--mut)}
.curve .grid{stroke:var(--line)}.curve polyline{fill:none;stroke-width:2}
.curve .pts{stroke:var(--acc)}.curve .blind{stroke:#d9822b;stroke-dasharray:4 3}
.lg-pts{fill:var(--acc)}.lg-blind{fill:#d9822b}
nav a{margin-right:10px}details{margin:6px 0}code{font-size:12px}
"""

JS = """
document.querySelectorAll('table.sortable th').forEach((th,col)=>th.addEventListener('click',()=>{
 const tb=th.closest('table').tBodies[0],rows=[...tb.rows],asc=th.dataset.asc!=='1';th.dataset.asc=asc?'1':'0';
 rows.sort((a,b)=>{const x=a.cells[col].dataset.v,y=b.cells[col].dataset.v,nx=parseFloat(x),ny=parseFloat(y);
  if(x===''&&y!=='')return 1;if(y===''&&x!=='')return -1;
  const r=(!isNaN(nx)&&!isNaN(ny))?nx-ny:String(x).localeCompare(String(y));return asc?r:-r;});
 rows.forEach(r=>tb.appendChild(r));}));
"""


def ablation_block(path):
    if not path or not os.path.exists(path):
        return ""
    with open(path, encoding="utf-8") as f:
        data = [json.loads(line) for line in f if line.strip()]
    rows = "".join(
        f"<tr><td><code>{esc(d['ban'])}</code></td><td>{d['n']}</td><td>{d['changed']}</td>"
        f"<td>{d['base_mean']:.2f}</td><td>{d['ban_mean']:.2f}</td><td>{d['delta']:+.2f} ± {d['ci95']:.2f}</td>"
        f"<td>{d['base_s6'] * 100:.0f}% → {d['ban_s6'] * 100:.0f}%</td>"
        f"<td>{d['base_s12'] * 100:.0f}% → {d['ban_s12'] * 100:.0f}%</td></tr>"
        for d in data)
    return ("<h2 id='ablation'>Ablation</h2><p>Same seeds, the thing removed from every pool; paired "
            "difference banned − baseline of the reached round (± 95% interval, normal approx.). "
            "‘changed’ = seeds whose run differs from the baseline at all.</p>"
            "<table class='sortable'><thead><tr><th>Ban</th><th>n</th><th>changed</th><th>Baseline mean</th>"
            "<th>Banned mean</th><th>Δ reach</th><th>Reached R6</th><th>Reached R12</th></tr></thead>"
            f"<tbody>{rows}</tbody></table>")


def build(paths, catalog_path, out_path, ablation_path):
    runs = load_runs(paths)
    catalog = None
    if catalog_path and os.path.exists(catalog_path):
        with open(catalog_path, encoding="utf-8") as f:
            catalog = json.load(f)
    groups = defaultdict(list)
    for run in runs:
        groups[group_key(run)].append(run)
    names = sorted(groups)
    parts = [f"<!doctype html><html lang='en'><head><meta charset='utf-8'>"
             f"<meta name='viewport' content='width=device-width,initial-scale=1'>"
             f"<title>Balance Report</title><style>{CSS}</style></head><body>"
             f"<h1>Fumble balance simulator</h1><p class='nm'>{len(runs)} runs from "
             + ", ".join(esc(os.path.basename(p)) for p in paths)
             + (f" · catalog {esc(os.path.basename(catalog_path))}" if catalog else " · no catalog (never-offered lists are incomplete)")
             + "</p><nav>" + "".join(f"<a href='#g{i}'>{esc(n)}</a>" for i, n in enumerate(names))
             + ("<a href='#ablation'>ablation</a>" if ablation_path and os.path.exists(ablation_path) else "")
             + "</nav><div class='cards'>"
             + "".join(summary_block(n, groups[n]) for n in names) + "</div>" + HOWTO]
    for gi, name in enumerate(names):
        g = groups[name]
        rows, sources = analyse(g, catalog)
        parts.append(f"<h2 id='g{gi}'>{esc(name)} — {len(g)} runs</h2>")
        parts.append("<h3>Round points vs. blind</h3>" + curve_svg(round_curve(g)))
        parts.append("<h3>Lists</h3>" + lists_block(rows))
        for kind in KIND_ORDER + sorted(set(rows) - set(KIND_ORDER)):
            if kind not in rows:
                continue
            parts.append(f"<details {'open' if kind in ('charm', 'module', 'soul') else ''}>"
                         f"<summary><b>{esc(KIND_TITLES.get(kind, kind))}</b> "
                         f"({len(rows[kind])})</summary>" + table(kind, rows[kind], len(g)) + "</details>")
        src_rows = "".join(f"<tr><td><code>{esc(k)}</code></td><td data-v='{b}'>{b * 100:.1f}%</td>"
                           f"<td data-v='{m}'>{m * 100:.1f}%</td></tr>" for k, b, m in sources)
        parts.append("<details><summary><b>All score sources</b></summary><table class='sortable'>"
                     "<thead><tr><th>Source</th><th>% of base</th><th>% of mult</th></tr></thead>"
                     f"<tbody>{src_rows}</tbody></table></details>")
    parts.append(ablation_block(ablation_path))
    parts.append(f"<script>{JS}</script></body></html>")
    with open(out_path, "w", encoding="utf-8") as f:
        f.write("\n".join(parts))
    return out_path


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("runs", nargs="+")
    ap.add_argument("--catalog", help="catalog.json (default: next to the first input)")
    ap.add_argument("--out", help="report.html (default: next to the first input)")
    ap.add_argument("--ablation", help="ablation/ablation.jsonl (default: next to the first input)")
    args = ap.parse_args()
    base = os.path.dirname(os.path.abspath(args.runs[0]))
    out = build(args.runs, args.catalog or os.path.join(base, "catalog.json"),
                args.out or os.path.join(base, "report.html"),
                args.ablation or os.path.join(base, "ablation", "ablation.jsonl"))
    print("report ->", out)


if __name__ == "__main__":
    main()
