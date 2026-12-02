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

## Eine der gültigen Lagen {face, cell, turns, faces} des Stempels dieser Karte.
func place_stamp(_sim, _index: int, placements: Array) -> Dictionary:
	return placements[0]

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

## Würfel-Paket: {Options-Index: Pool-Index}, leer = nichts nehmen.
func assign_dice(_sim, _choice: PackChoice) -> Dictionary:
	return {}

## Einbau des wartenden Moduls part_index: {"key", "slot"} oder {} = verwerfen/liegen lassen.
func install_module(_sim, _part_index: int) -> Dictionary:
	return {}

## Werkstatt: eine Scheibe kaufen?
func workshop_buy_slot(_sim) -> bool:
	return false

## Werkstatt: {"uids": Array[int], "die": Pool-Index} oder {} = nicht prägen.
func workshop_press(_sim) -> Dictionary:
	return {}

## Schwarzmarkt: {"action": "buy"|"reroll", "index": i} oder {} = fertig.
func secret_buys(_sim) -> Dictionary:
	return {}

## Zwang: Pool-Sitz für den wartenden Würfel pending_index.
func resolve_forced_die(sim, _pending_index: int) -> int:
	return free_seats(sim.run)[0]

# --- Legale Antworten (für alle Bots) -----------------------------------------

## Nehmen, was wertet; sonst alles neu werfen.
func take_or_reroll_all(sim) -> Dictionary:
	var engine: RoundEngine = sim.engine
	var best := engine.best_selection()
	if not best.is_empty():
		return {"action": "take", "slots": best}
	return {"action": "reroll", "slots": [] as Array[int]}

## Darf neu geworfen werden, und mit welchem Halt? Halten ist nur sinnvoll, solange
## mindestens ein liegender Würfel neu zieht.
static func can_reroll(engine: RoundEngine, keep: Array[int]) -> bool:
	if engine.remaining_in_pool() <= 0:
		return false
	for i in engine.visible_slots():
		if not keep.has(i) and i < engine.active.size():
			return true
	return false

## Pool-Sitze, die ein Tausch treffen darf (nicht im Labor).
static func free_seats(run: GameRun) -> Array[int]:
	var seats: Array[int] = []
	for i in run.owned_pool.size():
		if not run.die_in_labor(run.owned_pool[i]):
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

## Karten des Magazins, die eine Serie tragen können (keine Katalysatoren allein).
static func press_cards(run: GameRun) -> Array[Pack]:
	var out: Array[Pack] = []
	for pack in run.owned_packs:
		if pack != null and not pack.stamp_net.is_empty():
			out.append(pack)
	return out

## Grobe Kartenstärke aus dem Netz (nur Reihenfolge, keine Regel).
static func card_value(pack: Pack) -> float:
	if pack == null:
		return 0.0
	var total := 0.0
	for cell in pack.stamp_net:
		if not (cell is Dictionary):
			continue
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
			StampNet.KIND_COMPOUND:
				total += 8.0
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
