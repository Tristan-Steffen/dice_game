extends RefCounted
## Basis der Simulator-Bots: je Frage des Laufs EINE Methode. Die Basis antwortet
## überall mit "nichts" (bzw. dem ersten legalen Zug, wo eine Antwort Pflicht ist).
## Eigener Zufall läuft über den globalen Generator - ein Lauf bleibt so je Seed gleich.

var bot_name := "basis"

## Wird zu Laufbeginn gerufen (Zustand je Lauf zurücksetzen).
func begin_run(_sim) -> void:
	pass

## Index der Deal-Karte in run.route_offers.
func pick_deal(_sim, _state: Dictionary) -> int:
	return 0

## Leiterbahn: eine erreichbare Bahn der laufenden Reihe (state = run.path_view_state()).
func pick_path(_sim, state: Dictionary) -> int:
	var lanes := reachable_lanes(state)
	return lanes[randi() % lanes.size()] if not lanes.is_empty() else -1

## Nach der Boss-Runde: die Akt-Reihe, deren Schaltung gelötet wird (-1 = keine).
func pick_solder(sim) -> int:
	var rows: Array[int] = sim.run.solder_candidates()
	return rows[randi() % rows.size()] if not rows.is_empty() else -1

## Die erreichbaren Knoten der laufenden Reihe als Bahnen.
static func reachable_lanes(state: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var rows: Array = state.get("rows", [])
	var row := int(state.get("row", -1))
	if row < 0 or row >= rows.size():
		return out
	for node: Dictionary in rows[row]:
		if String(node.get("state", "")) == GameRun.PATH_REACHABLE:
			out.append(int(node["lane"]))
	return out

## Nach jedem Wurf: {"action": "take"|"reroll"|"bank", "slots": Array[int]}.
## take: slots = gewertete Auswahl; reroll: slots = gehaltene Würfel.
func after_throw(sim) -> Dictionary:
	return take_or_reroll_all(sim)

## Nächster Laden-Kauf {"type": "charm"|"pack", "index": i} oder {} = fertig.
func shop_buys(_sim, _spread) -> Dictionary:
	return {}

## Gewählte Optionen eines Karten-Pakets (höchstens choice.picks).
func pick_cards(_sim, _choice: PackChoice) -> Array:
	return []

## Einbau des wartenden Moduls part_index: {"key", "slot"} oder {} = verwerfen/liegen lassen.
func install_module(_sim, _part_index: int) -> Dictionary:
	return {}

## Werkstatt: {"plan": Array (GameRun.press_cards), "row": Block} oder {} = nicht prägen.
func workshop_press(_sim) -> Dictionary:
	return {}

## Schwarzmarkt: {"action": "buy"|"reroll", "index": i} oder {} = fertig.
func secret_buys(_sim) -> Dictionary:
	return {}

# --- Legale Antworten (für alle Bots) -----------------------------------------

## Nehmen, was wertet; sonst alles neu werfen.
func take_or_reroll_all(sim) -> Dictionary:
	var engine: RoundEngine = sim.engine
	var best := engine.best_selection()
	if not best.is_empty():
		return {"action": "take", "slots": best}
	return {"action": "reroll", "slots": [] as Array[int]}

## Darf neu geworfen werden? Nur solange mindestens ein liegender Würfel neu rollt.
static func can_reroll(engine: RoundEngine, keep: Array[int]) -> bool:
	for i in engine.visible_slots():
		if not keep.has(i) and i < engine.active.size():
			return true
	return false

## Pool-Sitze, die eine Seelen-Karte treffen darf.
static func free_seats(run: GameRun) -> Array[int]:
	var seats: Array[int] = []
	for i in run.owned_pool.size():
		seats.append(i)
	return seats

## Kaufbare Laden-Plätze: {"type", "index"} je bezahlbarem, unverkauftem Angebot.
static func legal_shop_buys(run: GameRun, spread) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in spread.charm_options.size():
		if spread.charm_bought[i] or run.charms_full():
			continue
		if run.money >= ShopStock.charm_price(run, spread.charm_options[i]):
			out.append({"type": "charm", "index": i})
	for i in spread.packs.size():
		if spread.pack_bought[i] or spread.packs[i] == null:
			continue
		if run.money >= ShopStock.pack_price(run, spread.packs[i]):
			out.append({"type": "pack", "index": i})
	return out

## Kaufbare und neu würfelbare Schwarzmarkt-Plätze.
static func legal_secret_actions(run: GameRun) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in run.secret_stock.size():
		var offer: Dictionary = run.secret_stock[i]
		if not bool(offer[GameRun.OFFER_SOLD]) and secret_buyable(run, offer):
			out.append({"action": "buy", "index": i})
		if run.energy >= run.secret_reroll_cost():
			out.append({"action": "reroll", "index": i})
	return out

## Spiegel der Sperren von buy_secret_offer (vor dem Zahlen geprüft).
static func secret_buyable(run: GameRun, offer: Dictionary) -> bool:
	if run.energy < run.secret_offer_price(offer):
		return false
	match offer[GameRun.OFFER_KIND]:
		GameRun.KIND_CHARM:
			return not run.charms_full()
		GameRun.KIND_PART:
			return run.parts_room()
		GameRun.KIND_PROJECTOR:
			return run.projectors < GameRun.MAX_PROJECTORS
		GameRun.KIND_POWERBANK:
			return run.powerbank_price() >= 0
	return true

## Karten des Magazins mit Stempel und Ladung (Katalysator und Blaupause legt kein Bot).
static func press_cards(run: GameRun) -> Array[Pack]:
	var out: Array[Pack] = []
	for pack in run.owned_packs:
		if pack != null and pack.stamp != null and pack.charges > 0:
			out.append(pack)
	return out

## Seelen-Karten des Magazins, die seltenste zuerst.
static func soul_cards(run: GameRun) -> Array[Pack]:
	var out: Array[Pack] = []
	for pack in run.owned_packs:
		if pack != null and pack.targets_die():
			out.append(pack)
	out.sort_custom(func(a: Pack, b: Pack) -> bool: return a.essence_rarity() > b.essence_rarity())
	return out

## Der schwächste Würfel des Blocks ohne Seele (sonst mit der seltensten-schwächsten), -1 = keiner.
static func soul_target(run: GameRun, row: int, card: Pack) -> int:
	var best := -1
	var best_key := INF
	for die in range(row * GameRun.BLOCK_SIZE, mini((row + 1) * GameRun.BLOCK_SIZE, run.owned_pool.size())):
		var def := run.owned_pool[die]
		var old := Essence.by_id(def.essence_id)
		if old != null and int(old.rarity) >= card.essence_rarity():
			continue
		var key := die_score(def) + (100.0 * (1 + int(old.rarity)) if old != null else 0.0)
		if key < best_key:
			best_key = key
			best = die
	return best

## Grobe Kartenstärke aus dem Stempel (nur Reihenfolge, keine Regel).
static func card_value(pack: Pack) -> float:
	if pack == null or pack.stamp == null:
		return 0.0
	var total := 0.0
	for i in pack.stamp.size():
		var cell := pack.stamp.cell_at(i)
		match StampNet.kind_of(cell):
			StampNet.KIND_VALUE:
				total += float(cell.get("value", 0))
			StampNet.KIND_FACTOR:
				total += 3.0 * float(cell.get("value", 0))
			StampNet.KIND_MATERIAL:
				total += 6.0
			StampNet.KIND_RUNE:
				total += 5.0
			StampNet.KIND_DOPE:
				total += 4.0
			StampNet.KIND_OPERATOR:
				total += 6.0
			StampNet.KIND_POINTER:
				total += 3.0
	return total

## Augensumme einer Würfel-Liste (die Messung der genauen Lage).
static func eye_sum(dice: Array) -> int:
	var total := 0
	for def: DieDefinition in dice:
		for v in def.faces:
			total += int(v)
	return total

## Grobe Würfelstärke (Seitenwahl beim Tausch, keine Regel).
static func die_score(def: DieDefinition) -> float:
	if def == null:
		return 0.0
	var total := 0.0
	for v in def.faces:
		total += float(v)
	total /= maxf(1.0, float(def.faces.size()))
	for m in def.materials:
		if m != "":
			total += 3.0
	for r in def.runes:
		if r != "":
			total += 2.0
	if def.essence_id != "":
		total += 6.0
	return total

## Index des schwächsten freien Pool-Würfels (ohne die schon vergebenen Sitze).
static func weakest_seat(run: GameRun, taken_seats: Array) -> int:
	var best := -1
	var best_score := INF
	for i in free_seats(run):
		if taken_seats.has(i):
			continue
		var s := die_score(run.owned_pool[i])
		if s < best_score:
			best_score = s
			best = i
	return best
