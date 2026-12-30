class_name RunChoices
## Würfelt die WAHLEN nach einem Lauf, bucht nichts (docs/plan_aufwertungskarten_prestige.md, 1.2 und 1.3).

## Jede dieser Marken bringt dem Lauf eine Wahl, sobald die Mitte ihr Level erreicht. Ungemessen.
const MARKS: Array[int] = [10, 30, 60]
## Die Wahl, die der allererste Lauf auch ohne eine Marke bekommt.
const FIRST_RUN := 0
const CARDS := 3
## In so vielen gewerteten Händen muß ein Ding gewirkt haben.
const USE_HANDS := 3
## Art eines NEULINGS. Ungemessen.
const KIND_WEIGHTS := {ItemPath.CHARM: 0.5, ItemPath.PART: 0.25, ItemPath.ESSENCE: 0.25}

const CARRIER := "carrier"
const HELPER := "helper"
const NEWCOMER := "newcomer"

## Die Marken, die ein Lauf erreicht hat: je Eintrag eine Wahl.
static func earned(level: int, first_run := false) -> Array[int]:
	var out: Array[int] = []
	for mark in MARKS:
		if level >= mark:
			out.append(mark)
	if out.is_empty() and first_run:
		out.append(FIRST_RUN)
	return out

## Je Wahl {cards: [{key, role, hands, share (Schnitt je Hand), from, to (Schritte)}], done (gewählte Karte, -1 = offen),
## spare (die Karten nach NEU MISCHEN, leer = es gibt nichts Neues)}. taken: Schlüssel, die schon anderswo ausliegen.
static func roll(run: GameRun, paths: Dictionary, choices: int, rng: RandomNumberGenerator, taken: Array[String] = []) -> Array[Dictionary]:
	var used := _used(run.usage, paths, taken)
	var fresh := _fresh(run.usage, paths, taken)
	var odds := run.shop_odds()
	var out: Array[Dictionary] = []
	for cards in _deal(choices, used, fresh, odds, rng):
		if not cards.is_empty():
			out.append({"cards": cards, "done": -1, "spare": []})
	# Gemischt wird nur einmal je Lauf: der Ersatz zweier Wahlen darf sich gleichen.
	for choice in out:
		var spare: Array = _deal(1, used.duplicate(), fresh.duplicate(), odds, rng)[0]
		if not spare.is_empty():
			choice["spare"] = spare + (choice["cards"] as Array).slice(0, CARDS - spare.size())
	return out

## Verteilt die Karten auf count Wahlen und nimmt sie dabei aus used und fresh.
static func _deal(count_of: int, used: Array[Dictionary], fresh: Array[Dictionary], odds: Dictionary, rng: RandomNumberGenerator) -> Array[Array]:
	var out: Array[Array] = []
	for i in count_of:
		out.append([])
	# Der stärkste TRÄGER liegt in der letzten Wahl.
	for i in range(count_of - 1, -1, -1):
		if not used.is_empty() and float(used[0]["share"]) > 0.0:
			out[i].append(_card(used.pop_front(), CARRIER))
	for cards in out:
		if not used.is_empty():
			cards.append(_card(used.pop_at(rng.randi_range(0, used.size() - 1)), HELPER))
	# Reihum, damit ein kleiner Rest keine Wahl leer läßt.
	for slot in CARDS:
		for cards in out:
			if cards.size() > slot:
				continue
			if not fresh.is_empty():
				cards.append(_card(_pick_fresh(fresh, odds, rng), NEWCOMER))
			elif not used.is_empty():
				cards.append(_card(used.pop_at(rng.randi_range(0, used.size() - 1)), HELPER))
	return out

static func _card(entry: Dictionary, role: String) -> Dictionary:
	return {"key": entry["key"], "role": role, "hands": entry["hands"], "share": entry["share"], "from": entry["from"],
		"to": ItemPath.next_step(entry["key"], entry["from"])}

## Was in diesem Lauf wirkte und noch einen Schritt vor sich hat, das Stärkste (Summe der Anteile) zuerst.
static func _used(usage: UsageMeter, paths: Dictionary, taken: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in usage.entries:
		var entry: Dictionary = usage.entries[key]
		var hands := int(entry["hands"])
		var step := ItemPath.step_in(paths, key)
		if hands >= USE_HANDS and step < ItemPath.last(key) and not taken.has(key):
			out.append({"key": key, "hands": hands, "share": float(entry["share"]) / hands, "from": step, "sum": float(entry["share"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["sum"] > b["sum"] if a["sum"] != b["sum"] else a["key"] < b["key"])
	return out

## Was im Lauf nicht vorkam, noch nie ausgebaut wurde und außerhalb des Schwarzmarkts zu haben ist.
static func _fresh(usage: UsageMeter, paths: Dictionary, taken: Array[String]) -> Array[Dictionary]:
	var tiers := {}
	for charm in Charm.all():
		tiers[ItemPath.charm(charm.id)] = Pack.RARITY_KEYS.find(charm.rarity)
	for part in ComboPart.pool(false):
		tiers[ItemPath.part(part.id)] = Pack.RARITY_KEYS.find(part.rarity)
	for essence in Essence.tradeable():
		tiers[ItemPath.essence(essence.id)] = int(essence.rarity)
	var out: Array[Dictionary] = []
	for key in ItemPath.keys():
		if tiers.has(key) and ItemPath.step_in(paths, key) == 0 and not (usage.seen.has(key) or usage.entries.has(key) or taken.has(key)):
			out.append({"key": key, "hands": 0, "share": 0.0, "from": 0, "tier": tiers[key]})
	return out

## Erst die Art, dann die Seltenheit, beide nur unter dem, was es noch gibt.
static func _pick_fresh(fresh: Array[Dictionary], odds: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var kinds := {}
	for entry in fresh:
		var kind := ItemPath.kind_of(entry["key"])
		kinds[kind] = KIND_WEIGHTS[kind]
	var kind: String = _weighted(kinds, rng)
	var tiers := {}
	for entry in fresh:
		if ItemPath.kind_of(entry["key"]) == kind:
			tiers[entry["tier"]] = float(odds.get(entry["tier"], 0.0))
	var tier: int = _weighted(tiers, rng)
	var fits := fresh.filter(func(entry: Dictionary) -> bool: return ItemPath.kind_of(entry["key"]) == kind and entry["tier"] == tier)
	var picked: Dictionary = fits[rng.randi_range(0, fits.size() - 1)]
	fresh.erase(picked)
	return picked

## Ein Schlüssel nach Gewicht (nicht leer).
static func _weighted(weights: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var total := 0.0
	for key: Variant in weights:
		total += float(weights[key])
	var at := rng.randf() * total
	for key: Variant in weights:
		at -= float(weights[key])
		if at < 0.0:
			return key
	return weights.keys().back()
