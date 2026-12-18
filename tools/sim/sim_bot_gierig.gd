extends "res://tools/sim/sim_bot.gd"
## GIERIG: nimmt, was die erwartete Punktzahl am meisten hebt. Hand per Stichprobe (K Würfe:
## jetzt nehmen gegen beste Auswahl halten und neu werfen, ein Fumble kostet zusätzlich halbe
## Rundenpunkte und den Topf), Käufe per Vorher/Nachher-Vergleich von estimate() - ohne Kopie
## des Laufs (siehe Plan).
##
## Politik (--policy key=wert,...):
##   take=always|never|factor|crystals (Vorgabe always: gemessen am besten), take_at=<Faktor bzw. Kristalle>,
##   keep_from=<Bosse, bis dahin immer nehmen>
##   postpone=never|once|smart, post_margin=<typische Runde ÷ Boss-Ziel, unter dem smart aufschiebt>,
##   post_hard=<Konditionen, die smart immer aufschiebt, mit / getrennt>, post_max=<Aufschübe je Etappe>
##   risk=<Gewicht der Fumble-Kosten>, pot_scale=<Topf-Dollar, die einen Blind an Punkten wiegen>
##   patches=1|0, exp=<Vorzugsreihe der Expansions, mit / getrennt>, k=<Stichproben je Neuwurf>

## Stichproben-Hände je Schätzung; feste Saat = gemeinsame Zufallszahlen für Vorher/Nachher.
const M := 12
const ESTIMATE_SEED := 7177
## Ein Kauf muß die Schätzung mindestens so weit heben.
const MIN_GAIN := 0.5
const LAY_TRIES := 24
const EXP_ORDER := "overflow/hot_swap/prognose/rollback/shader/bootloader/runtime/recursion/backup"
const FIRMWARE_ORDER: Array[String] = [Patch.UNDO, Patch.FORK, Patch.CONTINUOUS, Patch.GLOBAL_ILLUMINATION,
	Patch.AUTOPILOT, Patch.BROADCAST, Patch.PLUG_AND_PLAY, Patch.BINARY_TREE, Patch.WRAPAROUND,
	Patch.ABSOLUTE, Patch.INSTALLER, Patch.LOOP_COUNTER, Patch.SUSTAINED_LOAD, Patch.MONOCHROME,
	Patch.COLD_STORAGE, Patch.ENSEMBLE, Patch.LIVE_SYSTEM]
const STATION_ORDER: Array[String] = [Station.CHARGER, Station.COPIER, Station.FUSER, Station.CONVERTER,
	Station.MILL, Station.SOULFORGE, Station.RESHAPER, Station.SHREDDER, Station.DISCHARGER]

## Wie oft jede Kombination genommen wurde (Ziel für Module, Ansage).
var combo_takes := {}
## Laden-Seite, auf der kein Charm lohnte, samt Dock-Größe - dort nicht neu schätzen.
var _no_charm_spread: Object = null
var _no_charm_dock := -1

func _init() -> void:
	bot_name = "gierig"

func begin_run(_sim) -> void:
	combo_takes = {}
	_no_charm_spread = null

func note_take(key: String, _total: int) -> void:
	combo_takes[key] = int(combo_takes.get(key, 0)) + 1

# --- Boss, Ansage, Expansions ---------------------------------------------------------

## never: immer annehmen. once: je Etappe genau einmal aufschieben. smart: aufschieben, wenn die
## Kondition als hart gilt oder die typische Runde das Boss-Ziel nicht erreicht, den nächsten Blind aber
## deutlich (höchstens post_max-mal).
func decide_boss(sim) -> bool:
	var run: GameRun = sim.run
	match p_str("postpone", "never"):
		"once":
			return run.postponed >= 1
		"smart":
			if run.postponed >= int(p_float("post_max", 1)):
				return true
			if Array(p_str("post_hard", "all_in").split("/")).has(String(run.boss_offer.get("clause", ""))):
				return false
			var typical := run.typical_score()
			var goal := float(run.boss_offer.get("goal", 0))
			var next_blind := run.blind_value * (1.0 + GameRun.blind_growth(run.leg_round + 1))
			return typical >= goal * p_float("post_margin", 1.2) or typical < next_blind * 1.5
	return true

## Die Ansage mit dem größten erwarteten Faktor aus den bisher genommenen Kombinationen.
func pick_calls(_sim, need: int) -> Array:
	var total := 4.0
	for key in combo_takes:
		total += float(combo_takes[key])
	var keys: Array = ExpansionRig.CALL_FACTORS.keys()
	var ev := {}
	for key in keys:
		var p := (float(combo_takes.get(key, 0)) + _prior(key)) / total
		ev[key] = p * ExpansionRig.call_factor(key) if need > 1 \
			else p * ExpansionRig.call_factor(key) + (1.0 - p) * ExpansionRig.MISS_SHARE
	keys.sort_custom(func(a, b): return float(ev[a]) > float(ev[b]))
	return keys.slice(0, need)

## Grobe Häufigkeit ohne Erfahrung (je sechs Würfel).
static func _prior(key: String) -> float:
	match key:
		DiceScoring.TWO_KIND:
			return 1.0
		DiceScoring.TWO_PAIR, DiceScoring.THREE_KIND:
			return 0.8
		DiceScoring.FULL_HOUSE, DiceScoring.SMALL_STRAIGHT:
			return 0.5
	return 0.1

func pick_mono(_sim) -> String:
	var best := DiceScoring.FULL_HOUSE
	var most := -1
	for key in combo_takes:
		if ExpansionRig.CALL_FACTORS.has(key) and int(combo_takes[key]) > most:
			most = int(combo_takes[key])
			best = key
	return best

func pick_expansion(_sim, offers: Array[String]) -> String:
	for id in p_str("exp", EXP_ORDER).split("/", false):
		if offers.has(id):
			return id
	return offers[0]

func pick_firmware(_sim, offers: Array[Patch]) -> int:
	if not offers.is_empty() and not offers[0].is_firmware:
		# Patch-Wahl nach Boss 3: der seltenste.
		var best := 0
		for i in offers.size():
			if offers[i].rarity > offers[best].rarity:
				best = i
		return best
	for id in FIRMWARE_ORDER:
		for i in offers.size():
			if offers[i].id == id:
				return i
	return 0 if not offers.is_empty() else -1

func want_take_pot(sim) -> bool:
	return take_by_policy(sim, "always", 2.0)

func want_undo(sim, before: int) -> bool:
	var engine: RoundEngine = sim.engine
	var best := engine.best_selection()
	var now := int(quick(engine, best).get("total", 0)) if not best.is_empty() else 0
	return now < before

# --- Hand ------------------------------------------------------------------------

func after_throw(sim) -> Dictionary:
	var engine: RoundEngine = sim.engine
	var run: GameRun = sim.run
	var best := engine.best_selection()
	if best.is_empty():
		return take_or_reroll_all(sim)
	var now := float(quick(engine, best).get("total", 0))
	if not can_reroll(engine, best):
		return {"action": "take", "slots": best}
	var sample := sample_reroll(engine, best, int(p_float("k", 12)))
	var gain := float(sample.x) - now
	# Ein Fumble kostet außer der Hand halbe Rundenpunkte, Kristalle und Faktor.
	var points := run.round_points
	var lost := float(points - run.fumble_points(points))
	var pot_value := pot_dollars(run) * run.pot_loss() + 2.0 * float(run.rig.fumble_keep_loss(run.pot.keeps))
	var pot_cost := pot_value * float(run.effective_goal()) / maxf(1.0, p_float("pot_scale", 20.0))
	# In der Boss-Runde zählt nur der Sieg.
	if run.is_boss_round():
		pot_cost = 0.0
	var cost := float(sample.y) * p_float("risk", 1.0) * (lost + pot_cost)
	if gain > cost:
		return {"action": "reroll", "slots": best, "now": int(now)}
	return {"action": "take", "slots": best}

## Neuwurf mit Halt keep: x = mittlere Punkte (Fumble zählt 0), y = Fumble-Anteil. Die Maschine
## bleibt danach unverändert; der Zufall läuft über den globalen Generator mit fester Zahl an Aufrufen.
func sample_reroll(engine: RoundEngine, keep: Array[int], k: int) -> Vector2:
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
	var fails := 0
	for _k in k:
		for i in thrown:
			var def: DieDefinition = saved_defs[i]
			engine.faces[i] = randi() % def.faces.size()
			engine.values[i] = def.faces[engine.faces[i]]
		var result := quick(engine, engine.visible_slots())
		var total_new := int(result.get("total", 0))
		if total_new > 0 and (DiceScoring.hand_rank(String(result.get("key", ""))) < old_rank \
				or total_new > old_total):
			total += float(total_new)
		else:
			fails += 1
	engine.slot_defs.assign(saved_defs)
	engine.active.assign(saved_active)
	engine.faces.assign(saved_faces)
	engine.values.assign(saved_values)
	engine.lying.assign(saved_lying)
	return Vector2(total / k, float(fails) / k)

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

## Erst der Charm mit dem größten Gewinn, dann der seltenste Patch, dann Pakete, das billigste zuerst.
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
	if p_str("patches", "1") == "1":
		var top := -1
		for option: Dictionary in legal:
			if option["type"] != "patch":
				continue
			var patch: Patch = spread.patches[option["index"]]
			var rank := 9 if patch.is_firmware and FIRMWARE_ORDER.slice(0, 12).has(patch.id) else patch.rarity
			if patch.is_firmware and rank != 9:
				continue
			if rank > top:
				top = rank
				best = option
		if not best.is_empty():
			return best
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

## Bis zu vier der stärksten Karten GENAU: je Karte die Lage (Würfel × Stempel-Lage) mit der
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
	for row in _weak_rows(run, 2):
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

## Die count Blöcke mit der kleinsten Augensumme (dort hebt ein Stempel am meisten; spart Rechenzeit).
static func _weak_rows(run: GameRun, count: int) -> Array:
	var rows: Array = range(run.block_count())
	rows.sort_custom(func(a, b): return eye_sum(run.block_dice(a)) < eye_sum(run.block_dice(b)))
	return rows.slice(0, count)

## Die genaue Lage einer Karte mit der größten Augensumme ({entry, sum} oder {}); höchstens
## LAY_TRIES Lagen in festem Schritt, sonst frißt die Suche die Laufzeit.
static func _best_lay(run: GameRun, plan: Array, row: int, pack: Pack) -> Dictionary:
	var best := {}
	var top := -1
	var lages := pack.stamp.board_placements()
	var stride := maxi(1, ceili(float(lages.size()) / LAY_TRIES))
	for li in range(0, lages.size(), stride):
		var lage: Dictionary = lages[li]
		var entry := {"slice": plan.size(), "uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"col": lage["col"], "row": lage["row"], "cell": lage["cell"], "turns": lage["turns"]}
		if not run.press_fits(plan, row, pack.pack_uid, lage["col"], lage["row"], lage["cell"], lage["turns"]):
			continue
		var sum := eye_sum(run.press_preview(plan + [entry], row)["dice"])
		if sum > top:
			top = sum
			best = {"entry": entry, "sum": sum}
	return best

# --- Schwarzmarkt und Münzen ----------------------------------------------------------

## Legendärer Charm, solange ein Projektor frei ist, sonst ein Projektor; ein Modul, das
## Seelen-Paket, solange ein Würfel ohne Seele ist; am vollen Speicher eine Sonder-Karte oder
## Powerbank; kein Neuwurf.
func secret_buys(sim) -> Dictionary:
	var run: GameRun = sim.run
	var bank := -1
	for i in run.secret_stock.size():
		var offer: Dictionary = run.secret_stock[i]
		if bool(offer[GameRun.OFFER_SOLD]) or not secret_buyable(run, offer):
			continue
		match offer[GameRun.OFFER_KIND]:
			GameRun.KIND_PROJECTOR:
				if run.charms_full():
					return {"action": "buy", "index": i}
			GameRun.KIND_CHARM:
				return {"action": "buy", "index": i}
			GameRun.KIND_SOUL_PACK:
				if not run.owned_pool.all(func(d): return d.essence_id != ""):
					return {"action": "buy", "index": i}
			GameRun.KIND_PART:
				if run.parts_room():
					return {"action": "buy", "index": i}
			GameRun.KIND_POWERBANK:
				bank = i
			GameRun.KIND_ENGRAVING:
				if run.energy >= run.energy_cap():
					return {"action": "buy", "index": i}
	if bank >= 0 and run.energy >= run.energy_cap() and run.storage_rows < 2:
		return {"action": "buy", "index": bank}
	return {}

func pick_station(_sim, offers: Array[String]) -> String:
	for id in STATION_ORDER:
		if offers.has(id):
			return id
	return offers[0]
