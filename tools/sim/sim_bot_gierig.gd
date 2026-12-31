extends "res://tools/sim/sim_bot.gd"
## GIERIG: nimmt, was die erwartete Punktzahl am meisten hebt. Hand per Stichprobe (K Würfe:
## jetzt nehmen gegen beste Auswahl halten und neu werfen; ein Fumble kostet die Hand und Stücke
## der Beute), Käufe per Vorher/Nachher-Vergleich von estimate() - ohne Kopie des Laufs.
## Etappe: an die Seiten geht, was das Ziel der Mitte nicht gefährdet.
##
## Politik (--policy key=wert,...):
##   extra=<so viele Durchgänge der Mitte über das Ziel, dann wird beendet>
##   reserve=<Hände bis zum Ziel, als Vielfaches der Schätzung>
##   risk=<Gewicht der Fumble-Kosten>, pot_scale=<Beute-Dollar, die einen Balken an Punkten wiegen>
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
	Patch.COLD_STORAGE, Patch.ENSEMBLE]
## Wie oft jede Kombination genommen wurde (Ziel für Module, Ansage).
var combo_takes := {}
## Werte der Hände dieser Etappe (für die Reserve).
var _stage_totals: Array[float] = []
var _totals_stage := -1
## Laden-Seite, auf der kein Charm lohnte, samt Dock-Größe - dort nicht neu schätzen.
var _no_charm_spread: Object = null
var _no_charm_dock := -1

func _init() -> void:
	bot_name = "gierig"

func begin_run(_sim) -> void:
	combo_takes = {}
	_stage_totals = []
	_totals_stage = -1
	_no_charm_spread = null

func note_take(key: String, total: float) -> void:
	combo_takes[key] = int(combo_takes.get(key, 0)) + 1
	_stage_totals.append(total)

# --- Block, Balken, Regel, Ende ------------------------------------------------------------

## Bis zum Ziel der stärkste Block, danach der mit den meisten Einsätzen.
func pick_block(sim) -> int:
	var run: GameRun = sim.run
	if _totals_stage != run.stage_number:
		_totals_stage = run.stage_number
		_stage_totals = []
	var open := open_blocks(run)
	var best := open[0]
	var top := -INF
	for k in open:
		var worth := _block_worth(run, k)
		if run.stage.secured():
			worth += 1000.0 * run.uses_left(k)
		if worth > top:
			top = worth
			best = k
	return best

## Reichen die Hände bis zum Ziel nach dieser nicht sicher, zählt nur die Mitte; sonst der Balken mit dem
## größten Fortschritt in Abschnitten.
func pick_bar(sim, slots: Array[int]) -> int:
	var engine: RoundEngine = sim.engine
	var stage := engine.run.stage
	var best := Stage.CENTER
	var top := -INF
	for i in Stage.BAR_COUNT:
		if i != Stage.CENTER and _hands_to_goal(engine.run) - 1 < _hands_needed(engine.run):
			continue
		var receipt := stage.preview(i, float(quick(engine, slots, i).get("total", 0.0)))
		var score := float(receipt["loot_count"]) * 0.5
		for part: Dictionary in receipt["steps"]:
			var share := (float(part["to"]) - float(part["from"])) / float(part["goal"])
			score += share * (int(part["parts"]) if i == Stage.CENTER else p_float("side", 2.0))
		if score > top:
			top = score
			best = i
	return best

func _hands_to_goal(run: GameRun) -> int:
	var hands := run.hands_left()
	if not run.stage.goal_stage:
		hands += (Stage.STAGES_PER_GOAL - run.stage.number % Stage.STAGES_PER_GOAL) * run.hands_per_stage()
	return hands

## Hände bis zum Ziel nach dem Schnitt der Etappe (0 = erreicht).
func _hands_needed(run: GameRun) -> int:
	var typical := 0.0
	for total in _stage_totals:
		typical += total
	typical = maxf(1.0, typical / maxi(1, _stage_totals.size()))
	return ceili(minf(run.stage.points_needed() / typical * p_float("reserve", 1.3), 1.0e6))

func wants_finish(sim) -> bool:
	var stage := (sim.run as GameRun).stage
	return stage.goal_stage and stage.level() >= stage.target + int(p_float("extra", 2))

## Im Vorsprung die Essenz, sonst der Projektor; im Rückstand der Nachlaß gegen das Entbehrlichste: ein leerer
## Projektor, der schwächste Block, der billigste Charm. IM PLAN tauscht er nicht.
func pick_offer(sim) -> Dictionary:
	var run: GameRun = sim.run
	var cards := {}
	for i in (run.offer["cards"] as Array).size():
		cards[run.offer["cards"][i]["id"]] = i
	match String(run.offer["kind"]):
		RunOffer.AHEAD:
			var essence := int(cards.get(RunOffer.ESSENCE, -1))
			if essence >= 0 and (String(run.offer["cards"][essence]["essence"]) != "" or not cards.has(RunOffer.PROJECTOR)):
				return {"index": essence}
			if cards.has(RunOffer.PROJECTOR):
				return {"index": cards[RunOffer.PROJECTOR]}
		RunOffer.BEHIND:
			var sells := RunOffer.needs_charm(run, RunOffer.RELIEF_PROJECTOR)
			if cards.has(RunOffer.RELIEF_PROJECTOR) and not sells:
				return {"index": cards[RunOffer.RELIEF_PROJECTOR]}
			if cards.has(RunOffer.RELIEF_BLOCK):
				return {"index": cards[RunOffer.RELIEF_BLOCK], "block": _weakest_block(run)}
			if cards.has(RunOffer.RELIEF_PROJECTOR):
				return {"index": cards[RunOffer.RELIEF_PROJECTOR], "charm": _cheapest_charm(run)}
	return {}

static func _weakest_block(run: GameRun) -> int:
	var best := -1
	var low := INF
	for k in run.playing_blocks():
		var worth := _block_worth(run, k)
		if worth < low:
			low = worth
			best = k
	return best

static func _block_worth(run: GameRun, k: int) -> float:
	var worth := 0.0
	for def in run.block_dice(k):
		worth += die_score(def)
	return worth

static func _cheapest_charm(run: GameRun) -> int:
	var best := 0
	for i in run.owned_charms.size():
		if run.charm_sell_value(i) < run.charm_sell_value(best):
			best = i
	return best

## Die Ansage mit dem größten erwarteten Faktor aus den bisher genommenen Kombinationen.
func pick_calls(_sim, need: int) -> Array:
	var total := 4.0
	for key in combo_takes:
		total += float(combo_takes[key])
	var keys: Array = ExpansionRig.CALLABLE.duplicate()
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
		if ExpansionRig.CALLABLE.has(key) and int(combo_takes[key]) > most:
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
		# Patch-Wahl: der seltenste.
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

func want_undo(sim, before: float) -> bool:
	var engine: RoundEngine = sim.engine
	var best := engine.best_selection()
	var now := float(quick(engine, best).get("total", 0.0)) if not best.is_empty() else 0.0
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
	# Ein Fumble kostet außer der Hand Beute; vor dem Ziel ist sie nichts wert.
	var pot_cost := fumble_dollars(run) * float(run.stage.bars[Stage.CENTER]["goal"]) / maxf(1.0, p_float("pot_scale", 20.0))
	if not run.stage.secured():
		pot_cost = 0.0
	var cost := float(sample.y) * p_float("risk", 1.0) * pot_cost
	if gain > cost:
		return {"action": "reroll", "slots": best, "now": now}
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
	var old_total := float(old.get("total", 0.0))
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
		var total_new := float(result.get("total", 0.0))
		if total_new > 0.0 and (DiceScoring.hand_rank(String(result.get("key", ""))) < old_rank \
				or total_new > old_total):
			total += total_new
		else:
			fails += 1
	engine.slot_defs.assign(saved_defs)
	engine.active.assign(saved_active)
	engine.faces.assign(saved_faces)
	engine.values.assign(saved_values)
	engine.lying.assign(saved_lying)
	return Vector2(total / k, float(fails) / k)

## Wie RoundEngine.preview, aber nur Schlüssel und Summe (ohne Zerlegung); bar wie dort.
func quick(engine: RoundEngine, slots: Array[int], bar := -1) -> Dictionary:
	var saved := engine.selected.duplicate()
	for i in RoundEngine.SLOT_COUNT:
		engine.selected[i] = engine.lying[i] and slots.has(i)
	var out := {}
	var hand_slots := engine._hand_slots()
	var run := engine.run
	if bar >= 0 and not run.stage.broken(bar, run.hand_facts(engine._scoring_slots().size())).is_empty():
		hand_slots = [] as Array[int]
	if not hand_slots.is_empty():
		var ids := run.charm_ids()
		var materials := engine.rolled_materials()
		var sel_values: Array[int] = []
		var sel_materials: Array[String] = []
		for s in hand_slots:
			sel_values.append(engine.values[s])
			sel_materials.append(materials[s])
		var ctx := engine.score_ctx_for(hand_slots)
		ctx.merge(run.bar_score_ctx(bar), true)
		var hand := DiceScoring.best_hand(sel_values, ids, run.first_hand(bar), sel_materials, run.scoring_parts(), ctx)
		out = {"key": String(hand["key"]), "total": float(hand["score"])}
	engine.selected.assign(saved)
	return out

# --- Schätzung ---------------------------------------------------------------------

## Mittel der besten Hand über M Stichproben-Würfe, reihum aus den Blöcken, mit den Charms und
## Modulen von jetzt. Eigener Generator, fester Seed: rührt den Lauf-Zufall nicht an.
func estimate(run: GameRun) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = ESTIMATE_SEED
	var engine := RoundEngine.new(run)
	var total := 0.0
	var blocks := run.playing_blocks()
	for m in M:
		var defs := run.block_dice(blocks[m % blocks.size()])
		engine.active = defs
		engine.slot_defs = defs.duplicate()
		engine._pad_slots()
		for i in RoundEngine.SLOT_COUNT:
			engine.lying[i] = i < defs.size()
			engine.faces[i] = rng.randi_range(0, defs[i].faces.size() - 1) if i < defs.size() else -1
			engine.values[i] = defs[i].faces[engine.faces[i]] if i < defs.size() else 0
		total += float(quick(engine, engine.visible_slots()).get("total", 0.0))
	return total / M

## Schätzung mit einem Charm mehr im Dock (vorübergehend, danach wie zuvor).
func estimate_with_charm(run: GameRun, charm: Charm) -> float:
	if charm.way != "":
		# Ein Ausbau ersetzt seinen Charm, er kommt nicht dazu.
		var slot := run.way_target(charm)
		var old := run.owned_charms[slot]
		run.owned_charms[slot] = charm
		var upgraded := estimate(run)
		run.owned_charms[slot] = old
		return upgraded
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

## Auf einen Zwilling, sonst in die Reihe der meistgenommenen Kombination mit freiem Platz; sonst
## verwerfen bzw. liegen lassen.
func install_module(sim, part_index: int) -> Dictionary:
	var run: GameRun = sim.run
	var twins := run.merge_targets(run.pending_parts[part_index])
	if not twins.is_empty():
		return {"row": twins[0].x, "slot": twins[0].y}
	var keys: Array = DiceScoring.HAND_PRIORITY.duplicate()
	keys.sort_custom(func(a, b): return int(combo_takes.get(a, 0)) > int(combo_takes.get(b, 0)))
	for key in keys:
		var row := ComboRows.row_of(String(key))
		var slot := run.first_free_socket(row)
		if slot >= 0:
			return {"row": row, "slot": slot}
	return {}

static func _option_value(card: Pack) -> float:
	if card != null and card.targets_die():
		return 10.0 * (1 + card.essence_rarity())
	return card_value(card)

# --- Werkstatt ---------------------------------------------------------------------

## Bis zu vier der stärksten Karten GENAU: je Karte die Lage mit der größten Augensumme beider
## Bank-Blöcke nach press_preview. Eine Seelen-Karte geht zuerst auf den schwächsten Würfel ohne
## bessere Seele eines Bank-Blocks.
func workshop_press(sim) -> Dictionary:
	var run: GameRun = sim.run
	var cards := press_cards(run)
	var souls := soul_cards(run)
	if not souls.is_empty():
		for row in run.bench_blocks():
			var die := soul_target(run, row, souls[0])
			if die >= 0:
				var plan: Array = [{"slice": 0, "uid": souls[0].pack_uid,
					"mode": GameRun.PRESS_PRECISE, "die": die}]
				cards.sort_custom(func(a, b): return card_value(a) > card_value(b))
				for pack in cards.slice(0, GameRun.PRESS_SLICES - 1):
					var pick := _best_lay(run, plan, pack)
					if not pick.is_empty():
						plan.append(pick["entry"])
				return {"plan": plan}
	if cards.is_empty():
		return {}
	cards.sort_custom(func(a, b): return card_value(a) > card_value(b))
	cards = cards.slice(0, GameRun.PRESS_SLICES)
	var plan: Array = []
	for pack in cards:
		var pick := _best_lay(run, plan, pack)
		if not pick.is_empty():
			plan.append(pick["entry"])
	return {"plan": plan} if not plan.is_empty() else {}

## Die Augensumme aller Bretter einer Vorschau.
static func _boards_sum(preview: Dictionary) -> int:
	var sum := 0
	for dice: Array in preview["boards"]:
		sum += eye_sum(dice)
	return sum

## Die genaue Lage einer Karte mit der größten Augensumme ({entry, sum} oder {}); höchstens
## LAY_TRIES Lagen in festem Schritt, sonst frißt die Suche die Laufzeit.
static func _best_lay(run: GameRun, plan: Array, pack: Pack) -> Dictionary:
	var best := {}
	var top := -1
	var lages := pack.stamp.board_placements()
	var stride := maxi(1, ceili(float(lages.size()) / LAY_TRIES))
	for li in range(0, lages.size(), stride):
		var lage: Dictionary = lages[li]
		var entry := {"slice": plan.size(), "uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"col": lage["col"], "row": lage["row"], "cell": lage["cell"], "turns": lage["turns"]}
		if not run.press_fits(plan, pack.pack_uid, lage["col"], lage["row"], lage["cell"], lage["turns"]):
			continue
		var sum := _boards_sum(run.press_preview(plan + [entry]))
		if sum > top:
			top = sum
			best = {"entry": entry, "sum": sum}
	return best

# --- Schwarzmarkt -----------------------------------------------------------------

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
				if not run.secret_part_blocked(offer):
					return {"action": "buy", "index": i}
			GameRun.KIND_POWERBANK:
				bank = i
			GameRun.KIND_ENGRAVING:
				if run.energy >= run.energy_cap():
					return {"action": "buy", "index": i}
	if bank >= 0 and run.energy >= run.energy_cap() and run.storage_rows < 2:
		return {"action": "buy", "index": bank}
	return {}
