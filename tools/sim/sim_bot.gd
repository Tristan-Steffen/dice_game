extends RefCounted
## Basis der Simulator-Bots: je Frage des Laufs EINE Methode. Die Basis antwortet
## überall mit "nichts" (bzw. dem ersten legalen Zug, wo eine Antwort Pflicht ist).
## Eigener Zufall läuft über den globalen Generator - ein Lauf bleibt so je Seed gleich.

var bot_name := "basis"
## Politik-Parameter (--policy key=wert,...); jeder Bot liest nur seine.
var policy := {}

func set_policy(values: Dictionary) -> void:
	for key in values:
		policy[key] = values[key]

func p_str(key: String, fallback: String) -> String:
	return String(policy.get(key, fallback))

func p_float(key: String, fallback: float) -> float:
	return float(policy.get(key, fallback))

## Wird zu Laufbeginn gerufen (Zustand je Lauf zurücksetzen).
func begin_run(_sim) -> void:
	pass

## Nach jeder genommenen Hand, mit ihrem Wert.
func note_take(_key: String, _total: float) -> void:
	pass

## Der Block der nächsten Hand; Pflicht, er muß Einsätze haben.
func pick_block(sim) -> int:
	return open_blocks(sim.run)[0]

## Der Balken, der die Auswahl bekommt; Pflicht.
func pick_bar(_sim, _slots: Array[int]) -> int:
	return Stage.CENTER

## Die gesicherte Etappe jetzt beenden? Gefragt vor jeder weiteren Hand. Freie Etappen sammeln Level für das Ziel.
func wants_finish(sim) -> bool:
	return (sim.run as GameRun).stage.goal_stage

## Das offene Angebot run.offer: {"index", "charm", "block"} (die letzten beiden, wo die Karte sie verlangt) oder {} = ablehnen.
func pick_offer(_sim) -> Dictionary:
	return {}

## Prognose: need Kombinationen ansagen (1 oder 3).
func pick_calls(_sim, need: int) -> Array:
	return ExpansionRig.CALLABLE.slice(0, need)

## Monochrom: die EINE Kombination, die noch wächst.
func pick_mono(_sim) -> String:
	return DiceScoring.FULL_HOUSE

## Wahl einer Expansion (ids).
func pick_expansion(_sim, offers: Array[String]) -> String:
	return offers[0]

## Patch bzw. Firmware: Index in run.firmware_offers (-1 = keine).
func pick_firmware(_sim, offers: Array[Patch]) -> int:
	return 0 if not offers.is_empty() else -1

## Grober Dollarwert der Stücke, die der nächste Fumble zerstört (Ladenpreis, Schnitt der Beute).
static func fumble_dollars(run: GameRun) -> float:
	if run.pot.loot.is_empty() or run.fumble_shield() != "":
		return 0.0
	var worth := 0.0
	for item in run.pot.loot:
		worth += PotPrize.shop_price(item)
	return worth / run.pot.loot.size() * int(run.next_fumble_cost()["items"])

## Nach einem gelungenen Neuwurf: zurücknehmen (Firmware Undo)? before = Punkte davor.
func want_undo(_sim, _before: float) -> bool:
	return false

## Nach jedem Wurf: {"action": "take"|"reroll", "slots": Array[int]}.
## take: slots = gewertete Auswahl; reroll: slots = gehaltene Würfel.
func after_throw(sim) -> Dictionary:
	return take_or_reroll_all(sim)

## Nächster Laden-Kauf {"type": "charm"|"pack"|"patch", "index": i[, "slot": s]} oder {} = fertig.
func shop_buys(_sim, _spread) -> Dictionary:
	return {}

## Gewählte Optionen eines Karten-Pakets (höchstens choice.picks).
func pick_cards(_sim, _choice: PackChoice) -> Array:
	return []

## Einbau des wartenden Moduls part_index: {"row", "slot"} oder {} = verwerfen/liegen lassen.
func install_module(_sim, _part_index: int) -> Dictionary:
	return {}

## Werkstatt: {"plan": Array (GameRun.press_cards, beide Bank-Blöcke)} oder {} = nicht prägen.
func workshop_press(_sim) -> Dictionary:
	return {}

## Schwarzmarkt: {"action": "buy"|"reroll", "index": i} oder {} = fertig.
func secret_buys(_sim) -> Dictionary:
	return {}

# --- Legale Antworten (für alle Bots) -----------------------------------------

## Blöcke mit Einsätzen.
static func open_blocks(run: GameRun) -> Array[int]:
	var out: Array[int] = []
	for k in run.block_count():
		if run.uses_left(k) > 0:
			out.append(k)
	return out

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
		var charm: Charm = spread.charm_options[i]
		var fits: bool = run.way_target(charm) >= 0 if charm.way != "" else not run.charms_full()
		if spread.charm_bought[i] or not fits:
			continue
		if run.can_afford(ShopStock.charm_price(run, spread.charm_options[i])):
			out.append({"type": "charm", "index": i})
	for i in spread.packs.size():
		if spread.pack_bought[i] or spread.packs[i] == null:
			continue
		if run.can_afford(ShopStock.pack_price(run, spread.packs[i])):
			out.append({"type": "pack", "index": i})
	if not spread.patch_sold:
		for i in spread.patches.size():
			if not run.can_afford(spread.patch_prices[i]):
				continue
			var slot := patch_slot(run, spread.patches[i])
			if run.patch_refusal(spread.patches[i], slot) == "":
				out.append({"type": "patch", "index": i, "slot": slot})
	return out

## Platz für einen Patch: frei, sonst der schwächste (nie die Firmware, außer für Firmware).
static func patch_slot(run: GameRun, patch: Patch) -> int:
	var e := run.rig.get_expansion(patch.expansion)
	if e == null:
		return -1
	if patch.is_firmware and e.firmware() != null:
		return e.slots.find(e.firmware())
	if e.free_slot() >= 0:
		return -1
	var best := -1
	var low := 99
	for i in e.slots.size():
		var p: Patch = e.slots[i]
		if p == null or p.is_firmware:
			continue
		if p.rarity < low:
			low = p.rarity
			best = i
	return best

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
			return not run.secret_part_blocked(offer)
		GameRun.KIND_PROJECTOR:
			return run.projectors < GameRun.MAX_PROJECTORS
		GameRun.KIND_POWERBANK:
			return run.powerbank_price() >= 0
	return true

## Aus dieser Reihenfolge, was zusammen mit taken in die vier Plätze paßt, höchstens limit Stück.
static func fitting(cards: Array[Pack], taken: Array[Pack] = [], limit := GameRun.PRESS_READERS) -> Array[Pack]:
	var out: Array[Pack] = []
	for pack in cards:
		if out.size() >= limit:
			break
		if GameRun.slots_fit(taken + out + [pack]):
			out.append(pack)
	return out

## Karten des Magazins mit Stempel und Ladung (Katalysatoren legt kein Bot).
static func press_cards(run: GameRun) -> Array[Pack]:
	var out: Array[Pack] = []
	for pack in run.owned_packs:
		if pack != null and pack.stamp != null and pack.charges > 0 and not pack.targets_die():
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
