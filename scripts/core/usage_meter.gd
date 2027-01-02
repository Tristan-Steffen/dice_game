class_name UsageMeter
extends RefCounted
## Was jedes Ding in diesem Lauf beitrug: je gewerteter Hand sein Anteil an ihren Punkten (docs/plan_aufwertungskarten_prestige.md, 4.3).

## ItemPath-Schlüssel -> {hands (gewertete Hände, in denen es wirkte), share (Summe der Anteile, je Hand 0 bis 1)}.
var entries: Dictionary = {}
## Alles, was der Lauf je besaß (Schlüssel -> true); ein NEULING kommt nicht daraus.
var seen: Dictionary = {}

func note(key: String, share: float) -> void:
	var entry: Dictionary = entries.get_or_add(key, {"hands": 0, "share": 0.0})
	entry["hands"] += 1
	entry["share"] += clampf(share, 0.0, 1.0)

## Übernimmt eine beiseite gemessene Hand (GameRun.measure_hand mit into).
func absorb(other: UsageMeter) -> void:
	for key: String in other.entries:
		var entry: Dictionary = entries.get_or_add(key, {"hands": 0, "share": 0.0})
		entry["hands"] += int(other.entries[key]["hands"])
		entry["share"] += float(other.entries[key]["share"])

func see(key: String) -> void:
	seen[key] = true

## Mißt eine gewertete Hand: für jedes Ding wird dieselbe Kombination ohne alle seine Exemplare noch einmal gewertet, sein Anteil
## ist 1 − ohne / mit. Nur Dinge mit einem offenen Weg, denn nur sie liegen je auf einer Karte. Ändert nur entries.
func measure(key: String, values: Array[int], charm_ids: Array[String], materials: Array[String], combo_parts: Dictionary,
		ctx: Dictionary, total: float) -> void:
	if total <= 0.0 or not is_finite(total):
		return
	var paths := DiceScoring.paths_in(ctx)
	var score := func(thing: String, ids: Array[String], parts: Dictionary, given: Dictionary) -> void:
		note(thing, 1.0 - DiceScoring.score_category(key, values, ids, false, materials, parts, given) / total)
	for id in _open(charm_ids, ItemPath.CHARM, paths):
		var ids: Array[String] = charm_ids.filter(func(other: String) -> bool: return other != id)
		score.call(ItemPath.charm(id), ids, combo_parts, ctx)
	var lit := ComboPartEffects.lit_sockets(combo_parts, DiceScoring.light_start(ctx, key), paths)
	for id in _open(lit.map(func(part: ComboPart) -> String: return part.id if part != null else ""), ItemPath.PART, paths):
		var parts := {}
		for row: int in combo_parts:
			parts[row] = combo_parts[row].map(func(part: ComboPart) -> ComboPart: return null if part == null or part.id == id else part)
		score.call(ItemPath.part(id), charm_ids, parts, ctx)
	var essences := DiceScoring.essences_in(ctx)
	var scored: Array[int] = DiceScoring.hand_shape(key, values, charm_ids, ctx)["scored"]
	for id in _open(scored.map(func(slot: int) -> String: return EssenceEffects.essence_at(essences, slot)), ItemPath.ESSENCE, paths):
		var given := ctx.duplicate()
		given[DiceScoring.CTX_ESSENCES] = {}
		for slot: int in essences:
			if EssenceEffects.essence_at(essences, slot) != id:
				given[DiceScoring.CTX_ESSENCES][slot] = essences[slot]
		score.call(ItemPath.essence(id), charm_ids, combo_parts, given)

## Jede id einmal, wenn ihr Weg noch einen Schritt hat.
static func _open(ids: Array, kind: String, paths: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		var key := kind + ":" + id
		if not out.has(id) and ItemPath.has(key) and not ItemPath.mastered(paths, key):
			out.append(id)
	return out
