extends "res://tools/sim/sim_bot.gd"
## GIERIG: nimmt, was die erwartete Punktzahl am meisten hebt. Hand per Stichprobe
## (K Würfe: jetzt nehmen gegen beste Auswahl halten und neu werfen), Käufe per
## Vorher/Nachher-Vergleich von estimate() - ohne Kopie des Laufs (siehe Plan).

## Stichproben je Hand-Entscheid.
const K := 24
## Stichproben-Hände je Schätzung; feste Saat = gemeinsame Zufallszahlen für Vorher/Nachher.
const M := 16
const ESTIMATE_SEED := 7177
## Ein Kauf muß die Schätzung mindestens so weit heben.
const MIN_GAIN := 0.5

## Wie oft jede Kombination genommen wurde (Ziel für Module).
var combo_takes := {}
## Laden-Seite, auf der kein Charm lohnte, samt Dock-Größe - dort nicht neu schätzen.
var _no_charm_spread: Object = null
var _no_charm_dock := -1

func _init() -> void:
	bot_name = "gierig"

func begin_run(_sim) -> void:
	combo_takes = {}
	_no_charm_spread = null

func note_take(key: String) -> void:
	combo_takes[key] = int(combo_takes.get(key, 0)) + 1

# --- Deal ------------------------------------------------------------------------

## Der niedrigste Blind danach; bei Gleichstand die ranghöhere Stempel-Stufe.
func pick_deal(_sim, state: Dictionary) -> int:
	var best := 0
	var best_key := INF
	for card: Dictionary in state["cards"]:
		var key := float(card.get("blind_after", 0)) - 0.001 * float(card.get("tier", 0))
		if key < best_key:
			best_key = key
			best = int(card["index"])
	return best

## Leiterbahn: der niedrigste Blind danach, bei Gleichstand die höhere Bahn.
func pick_path(_sim, state: Dictionary) -> int:
	var best := -1
	var best_key := INF
	for node: Dictionary in state["rows"][int(state["row"])]:
		if String(node.get("state", "")) != GameRun.PATH_REACHABLE:
			continue
		var key := float(node.get("blind_after", 0)) - 0.001 * float(node.get("lane", 0))
		if key < best_key:
			best_key = key
			best = int(node["lane"])
	return best

## Löten: die Schaltung der höchsten Klasse, bei Gleichstand die spätere Reihe.
func pick_solder(sim) -> int:
	var best := -1
	var best_klass := -1
	for row: int in sim.run.solder_candidates():
		var c := Circuit.by_id(sim.run.akt_circuits[row])
		var klass := c.klass if c != null else 0
		if klass >= best_klass:
			best_klass = klass
			best = row
	return best

# --- Hand ------------------------------------------------------------------------

func after_throw(sim) -> Dictionary:
	var engine: RoundEngine = sim.engine
	var best := engine.best_selection()
	if best.is_empty():
		return take_or_reroll_all(sim)
	var now := float(quick(engine, best).get("total", 0))
	if not can_reroll(engine, best):
		return {"action": "take", "slots": best}
	if sample_reroll(engine, best) > now:
		return {"action": "reroll", "slots": best}
	return {"action": "take", "slots": best}

## Mittlere Punkte eines Neuwurfs mit Halt keep: die nicht gehaltenen Würfel rollen neu;
## ohne höheren Rang und ohne mehr Punkte ist es ein Fumble (0). Die Maschine
## bleibt danach unverändert; der Zufall läuft über den globalen Generator mit fester
## Zahl an Aufrufen.
func sample_reroll(engine: RoundEngine, keep: Array[int]) -> float:
	var saved_defs := engine.slot_defs.duplicate()
	var saved_active := engine.active.duplicate()
	var saved_faces := engine.faces.duplicate()
	var saved_values := engine.values.duplicate()
	var saved_lying := engine.lying.duplicate()
	var old := quick(engine, engine.visible_slots())
	var old_rank := DiceScoring.hand_rank(String(old.get("key", "")))
	var old_total := int(old.get("total", 0))
	var thrown: Array[int] = []
	for i in RoundEngine.SLOT_COUNT:
		if saved_lying[i] and not keep.has(i) and i < saved_active.size():
			thrown.append(i)
	var total := 0.0
	for _k in K:
		for i in thrown:
			var def: DieDefinition = saved_defs[i]
			engine.faces[i] = randi() % def.faces.size()
			engine.values[i] = def.faces[engine.faces[i]]
		var result := quick(engine, engine.visible_slots())
		if DiceScoring.hand_rank(String(result.get("key", ""))) < old_rank 				or int(result.get("total", 0)) > old_total:
			total += float(result.get("total", 0))
	engine.slot_defs.assign(saved_defs)
	engine.active.assign(saved_active)
	engine.faces.assign(saved_faces)
	engine.values.assign(saved_values)
	engine.lying.assign(saved_lying)
	return total / K

## Wie RoundEngine.preview, aber nur Schlüssel und Summe (ohne Zerlegung).
func quick(engine: RoundEngine, slots: Array[int]) -> Dictionary:
	var saved := engine.selected.duplicate()
	for i in RoundEngine.SLOT_COUNT:
		engine.selected[i] = engine.lying[i] and slots.has(i)
	var out := {}
	var hand_slots := engine._hand_slots()
	if not hand_slots.is_empty():
		var run := engine.run
		var ids := run.charm_ids()
		var materials := engine.rolled_materials()
		var sel_values: Array[int] = []
		var sel_materials: Array[String] = []
		for s in hand_slots:
			sel_values.append(engine.values[s])
			sel_materials.append(materials[s])
		var ctx := engine.score_ctx_for(hand_slots)
		var hand := DiceScoring.best_hand(sel_values, ids, engine.hands_taken == 0, sel_materials, run.scoring_parts(), ctx)
		out = {"key": String(hand["key"]), "total": int(hand["score"])}
	engine.selected.assign(saved)
	return out

# --- Schätzung ---------------------------------------------------------------------

## Mittel der besten Hand über M Stichproben-Würfe aus dem Vorrat, mit den Charms und
## Modulen von jetzt. Eigener Generator, fester Seed: rührt den Lauf-Zufall nicht an.
func estimate(run: GameRun) -> float:
	var pool := run.owned_pool
	if pool.is_empty():
		return 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = ESTIMATE_SEED
	var engine := RoundEngine.new(run)
	engine.round_pool = pool  # sonst gälte der Stapel als leer (CTX_POOL_EMPTY)
	var hand := mini(RoundEngine.HAND_SIZE, pool.size())
	var total := 0.0
	for _m in M:
		var order: Array[int] = []
		for i in pool.size():
			order.append(i)
		for k in hand:
			var j := k + rng.randi_range(0, pool.size() - 1 - k)
			var swap := order[k]
			order[k] = order[j]
			order[j] = swap
		var defs: Array[DieDefinition] = []
		for k in hand:
			defs.append(pool[order[k]])
		engine.active = defs
		engine.slot_defs = defs.duplicate()
		while engine.slot_defs.size() < RoundEngine.SLOT_COUNT:
			engine.slot_defs.append(DieDefinition.standard())
		for i in RoundEngine.SLOT_COUNT:
			if i < hand:
				var def := engine.slot_defs[i]
				engine.faces[i] = rng.randi_range(0, def.faces.size() - 1)
				engine.values[i] = def.faces[engine.faces[i]]
				engine.lying[i] = true
			else:
				engine.faces[i] = -1
				engine.values[i] = 0
				engine.lying[i] = false
		total += float(quick(engine, engine.visible_slots()).get("total", 0))
	return total / M

## Schätzung mit einem Charm mehr im Dock (vorübergehend, danach wie zuvor).
func estimate_with_charm(run: GameRun, charm: Charm) -> float:
	run.owned_charms.append(charm)
	var value := estimate(run)
	run.owned_charms.remove_at(run.owned_charms.size() - 1)
	return value

# --- Laden -----------------------------------------------------------------------

## Erst der Charm mit dem größten Gewinn, dann Pakete, das billigste zuerst.
func shop_buys(sim, spread) -> Dictionary:
	var run: GameRun = sim.run
	var legal := legal_shop_buys(run, spread)
	if legal.is_empty():
		return {}
	var base := -1.0
	var best := {}
	var best_gain := MIN_GAIN
	var skip_charms: bool = _no_charm_spread == spread and _no_charm_dock == run.owned_charms.size()
	for option: Dictionary in legal:
		if option["type"] != "charm" or skip_charms:
			continue
		if base < 0.0:
			base = estimate(run)
		var gain := estimate_with_charm(run, spread.charm_options[option["index"]]) - base
		if gain > best_gain:
			best_gain = gain
			best = option
	if not best.is_empty():
		return best
	_no_charm_spread = spread
	_no_charm_dock = run.owned_charms.size()
	var cheapest := {}
	var cheapest_price := 1 << 30
	for option: Dictionary in legal:
		if option["type"] != "pack":
			continue
		var price := ShopStock.pack_price(run, spread.packs[option["index"]])
		if price < cheapest_price:
			cheapest_price = price
			cheapest = option
	return cheapest

## Die stärksten Karten nach Stempel (Seelen nach Seltenheit), so viele wie erlaubt.
func pick_cards(_sim, choice: PackChoice) -> Array:
	var order: Array = range(choice.options.size())
	order.sort_custom(func(a, b): return _option_value(choice.options[a]) > _option_value(choice.options[b]))
	return order.slice(0, choice.picks)

## In die meistgenommene Kombination mit freiem Platz; sonst verwerfen bzw. liegen lassen.
func install_module(sim, _part_index: int) -> Dictionary:
	var run: GameRun = sim.run
	var keys: Array = DiceScoring.HAND_PRIORITY.duplicate()
	keys.sort_custom(func(a, b): return int(combo_takes.get(a, 0)) > int(combo_takes.get(b, 0)))
	for key in keys:
		var sockets := run.parts_of(String(key))
		for slot in sockets.size():
			if sockets[slot] == null:
				return {"key": String(key), "slot": slot}
	return {}

static func _option_value(card: Pack) -> float:
	if card != null and card.targets_die():
		return 10.0 * (1 + card.essence_rarity())
	return card_value(card)

# --- Werkstatt ---------------------------------------------------------------------

## Bis zu drei der stärksten Karten GENAU: je Karte die Lage (Würfel × Stempel-Lage) mit der
## größten Augensumme des Blocks nach press_preview; der Block mit dem größten Zuwachs prägt.
## Eine Seelen-Karte geht zuerst auf den schwächsten Würfel ohne bessere Seele dieses Blocks.
func workshop_press(sim) -> Dictionary:
	var run: GameRun = sim.run
	var cards := press_cards(run)
	var souls := soul_cards(run)
	if not souls.is_empty():
		for row in run.block_count():
			var die := soul_target(run, row, souls[0])
			if die >= 0:
				var plan: Array = [{"slice": 0, "uid": souls[0].pack_uid,
					"mode": GameRun.PRESS_PRECISE, "die": die}]
				cards.sort_custom(func(a, b): return card_value(a) > card_value(b))
				for pack in cards.slice(0, GameRun.PRESS_SLICES - 1):
					var pick := _best_lay(run, plan, row, pack)
					if not pick.is_empty():
						plan.append(pick["entry"])
				return {"plan": plan, "row": row}
	if cards.is_empty():
		return {}
	cards.sort_custom(func(a, b): return card_value(a) > card_value(b))
	cards = cards.slice(0, GameRun.PRESS_SLICES)
	var best := {}
	var best_gain := 0
	for row in run.block_count():
		var base := eye_sum(run.block_dice(row))
		var plan: Array = []
		var sum := base
		for pack in cards:
			var pick := _best_lay(run, plan, row, pack)
			if pick.is_empty():
				continue
			plan.append(pick["entry"])
			sum = int(pick["sum"])
		if not plan.is_empty() and sum - base > best_gain:
			best_gain = sum - base
			best = {"plan": plan, "row": row}
	return best

## Die genaue Lage einer Karte mit der größten Augensumme ({entry, sum} oder {}).
static func _best_lay(run: GameRun, plan: Array, row: int, pack: Pack) -> Dictionary:
	var best := {}
	var top := -1
	for lage: Dictionary in pack.stamp.board_placements():
		var entry := {"slice": plan.size(), "uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"col": lage["col"], "row": lage["row"], "cell": lage["cell"], "turns": lage["turns"]}
		if not run.press_fits(plan, row, pack.pack_uid, lage["col"], lage["row"], lage["cell"], lage["turns"]):
			continue
		var sum := eye_sum(run.press_preview(plan + [entry], row)["dice"])
		if sum > top:
			top = sum
			best = {"entry": entry, "sum": sum}
	return best

# --- Schwarzmarkt --------------------------------------------------------------------

## Charm mit Gewinn, ein Projektor bei vollem Dock, das Seelen-Paket, solange ein Würfel
## ohne Seele ist; kein Neuwurf.
func secret_buys(sim) -> Dictionary:
	var run: GameRun = sim.run
	var base := -1.0
	for i in run.secret_stock.size():
		var offer: Dictionary = run.secret_stock[i]
		if bool(offer[GameRun.OFFER_SOLD]) or not secret_buyable(run, offer):
			continue
		match offer[GameRun.OFFER_KIND]:
			GameRun.KIND_PROJECTOR:
				if run.charms_full():
					return {"action": "buy", "index": i}
			GameRun.KIND_CHARM:
				if base < 0.0:
					base = estimate(run)
				if estimate_with_charm(run, offer[GameRun.OFFER_ITEM]) - base > MIN_GAIN:
					return {"action": "buy", "index": i}
			GameRun.KIND_SOUL_PACK:
				if not run.owned_pool.all(func(d): return d.essence_id != ""):
					return {"action": "buy", "index": i}
	return {}

