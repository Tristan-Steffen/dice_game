extends RefCounted
## EIN simulierter Lauf: nur core/ und data/, der Bot entscheidet jede Frage. Die
## Reihenfolge der GameRun-Aufrufe zwischen den Runden folgt scene_root
## (_on_round_complete → _play_tray_return → begin_shop_visit → Laden … → _on_shop_closed
## → advance_round → _start_new_round → _on_deal_signed).

const SimBan := preload("res://tools/sim/sim_ban.gd")

const ENDED_GAME_OVER := "game_over"
const ENDED_MAX := "max_rounds"
const ENDED_ERROR := "error"
## Netze gegen Endlosschleifen (ein Lauf, der sie reißt, ist ein Fehler, kein Hänger).
const MAX_STEPS_PER_ROUND := 400
const MAX_SHOP_ACTIONS := 40

var run: GameRun
var engine: RoundEngine
var bot
var ban
## Gesperrtes, das trotzdem im Protokoll landete - muß leer bleiben.
var ban_leaks: Array = []
var seed_value := 0
var offered: Array = []
var taken: Array = []
var rounds: Array = []
var score_share := {}
var error_reason := ""
## Wo der Lauf gerade steht - ein Skriptfehler hinterläßt hier seine Stelle.
var step := ""
var completed := false

## Spielt den Lauf und liefert die Protokoll-Zeile.
func play(p_seed: int, p_bot, max_rounds: int, banned: Array) -> Dictionary:
	seed_value = p_seed
	bot = p_bot
	ban = SimBan.new(banned)
	seed(p_seed)
	step = "new_run"
	run = GameRun.new_run()
	engine = RoundEngine.new(run)
	bot.begin_run(self)
	var ended := ENDED_MAX
	var reached := 0
	while error_reason == "":
		step = "round %d start" % run.round_number
		if not run.pending_dice.is_empty():
			_fail("pending_dice nicht leer vor der Runde")
			break
		engine.begin_round()
		if not _sign_deal() or not _check():
			break
		if not _play_hands():
			break
		step = "round %d finish" % run.round_number
		var result := engine.finish_round()
		_log_round(result)
		if not _check():
			break
		if not bool(result.get("won", false)):
			ended = ENDED_GAME_OVER
			break
		reached = run.round_number
		if run.round_number >= max_rounds:
			ended = ENDED_MAX
			break
		if not _between_rounds():
			break
		step = "advance_round"
		run.advance_round()
	completed = true
	return line(ENDED_ERROR if error_reason != "" else ended, reached, banned)

func line(ended: String, reached: int, banned: Array) -> Dictionary:
	var out := {
		"seed": seed_value,
		"bot": bot.bot_name,
		"banned": banned,
		"reached_round": reached,
		"ended": ended,
		"rounds": rounds,
		"offered": offered,
		"taken": taken,
		"score_share": score_share,
	}
	if not banned.is_empty():
		out["ban_hits"] = ban.hits
		out["ban_leaks"] = ban_leaks
	if ended == ENDED_ERROR:
		out["reason"] = error_reason
		out["step"] = step
	return out

func _fail(reason: String) -> void:
	if error_reason == "":
		error_reason = "%s (%s)" % [reason, step]

## Die Invarianten nach jedem Schritt.
func _check() -> bool:
	if run.money < 0:
		_fail("Geld < 0: %d" % run.money)
	elif run.energy < 0 or run.energy > run.energy_cap():
		_fail("Energie %d außerhalb 0..%d" % [run.energy, run.energy_cap()])
	elif run.owned_charms.size() > run.charm_capacity():
		_fail("Charms %d > Kapazität %d" % [run.owned_charms.size(), run.charm_capacity()])
	elif run.owned_pool.size() != GameRun.POOL_SIZE:
		_fail("Vorrat %d statt %d" % [run.owned_pool.size(), GameRun.POOL_SIZE])
	return error_reason == ""

func _offer(kind: String, id: String) -> void:
	_note_leak(kind, id)
	offered.append({"round": run.round_number, "kind": kind, "id": id})

func _take(kind: String, id: String) -> void:
	_note_leak(kind, id)
	taken.append({"round": run.round_number, "kind": kind, "id": id})

func _note_leak(kind: String, id: String) -> void:
	if ban != null and ban.is_banned(kind, id):
		ban_leaks.append({"round": run.round_number, "kind": kind, "id": id})

# --- Deal ------------------------------------------------------------------------

func _sign_deal() -> bool:
	if run.route_offers.is_empty():
		return true
	step = "round %d deal" % run.round_number
	ban.filter_deals(self)
	var state := run.route_view_state()
	for card: Dictionary in state["cards"]:
		_log_card(card, false)
	var index: int = bot.pick_deal(self, state)
	var card: Dictionary = state["cards"][index]
	var placements: Array = (card["stamp"] as Dictionary).get("placements", [])
	var signed := false
	if placements.is_empty():
		signed = engine.sign_deal(index)
	else:
		var p: Dictionary = bot.place_stamp(self, index, placements)
		signed = engine.sign_deal(index, int(p["face"]), int(p["cell"]), int(p["turns"]))
	if not signed:
		_fail("Deal %d nicht unterschrieben" % index)
		return false
	_log_card(card, true)
	return true

func _log_card(card: Dictionary, chosen: bool) -> void:
	var record: Callable = _take if chosen else _offer
	record.call("deal_tier", str(int(card.get("tier", 0))))
	for side in ["bonus", "malus"]:
		for clause: Dictionary in card.get(side, []):
			record.call("clause", String(clause["id"]))
	var soul: Dictionary = card.get("soul", {})
	if not soul.is_empty():
		record.call("boss_soul", String(soul["id"]))

# --- Hände -----------------------------------------------------------------------

func _play_hands() -> bool:
	var steps := 0
	while not engine.round_over():
		steps += 1
		step = "round %d hand %d" % [run.round_number, engine.hands_taken]
		if steps > MAX_STEPS_PER_ROUND:
			_fail("Runde endet nicht")
			return false
		if not engine.has_rolled:
			if engine.throw().is_empty():
				_fail("Erster Wurf verweigert")
				return false
			if not _check():
				return false
			continue
		var decision: Dictionary = bot.after_throw(self)
		var slots: Array[int] = []
		slots.assign(decision.get("slots", []))
		match String(decision.get("action", "")):
			"bank":
				if not engine.can_bank():
					_fail("Kassieren ohne Stufe")
					return false
				return true
			"take":
				var defs := engine.slot_defs.duplicate()
				var faces := engine.faces.duplicate()
				var result := engine.take(slots)
				if result.is_empty():
					_fail("Nehmen verweigert")
					return false
				_book_share(result, defs, faces)
				if bot.has_method("note_take"):
					bot.note_take(String(result["key"]))
			"reroll":
				if engine.throw(slots).is_empty():
					_fail("Neuwurf verweigert")
					return false
			_:
				_fail("unbekannte Hand-Antwort")
				return false
		if not _check():
			return false
	return true

func _log_round(result: Dictionary) -> void:
	rounds.append({
		"round": run.round_number,
		"blind": run.effective_goal(),
		"points": run.round_points,
		"stages": int(result.get("stages", 0)),
		"hands": engine.hands_taken,
		"fumbles": run.round_fumbles,
		"money": run.money,
		"energy": run.energy,
	})

# --- Punkt-Anteile ---------------------------------------------------------------

## Je Quelle die Basis- und Mult-Zuwächse der Schrittliste (wie RoundLog.flatten sie
## zerlegt): Kombination, Augen, Material, Rune, Seele, Charm-Id, Modul-Id. Krits zählen
## mit dem Zuwachs, den sie dem laufenden Mult geben.
func _book_share(result: Dictionary, defs: Array, faces: Array) -> void:
	var breakdown: Dictionary = result["breakdown"]
	var ids := run.charm_ids()
	var key := String(breakdown.get("key", ""))
	var combo: Dictionary = breakdown.get("combo", {})
	var base := float(combo.get("base_add", 0))
	var mult := float(combo.get("mult_add", 0))
	_add_share("combination:" + key, base, mult)
	for f: Dictionary in breakdown.get("combo_factor_steps", []):
		var nb := float(f.get("base_after", base))
		var nm := float(f.get("mult_after", mult))
		_add_share("charm:" + Charm.DOUBLE_BOTTOM, nb - base, nm - mult)
		base = nb
		mult = nm
	for p: Dictionary in breakdown.get("part_steps", []):
		var nb := float(p.get("base_after", base))
		var nm := float(p.get("mult_after", mult))
		var source := "combination:" + String(p.get("key", key)) if bool(p.get("activated", false)) \
			else "module:" + String(p.get("part_id", ""))
		_add_share(source, nb - base, nm - mult)
		base = nb
		mult = nm
	for die_step: Dictionary in breakdown.get("die_steps", []):
		var slot := int(die_step.get("slot", -1))
		var def: DieDefinition = defs[slot] if slot >= 0 and slot < defs.size() else null
		var face := int(faces[slot]) if slot >= 0 and slot < faces.size() else -1
		for group: Dictionary in die_step.get("die_triggers", []):
			for firing: Dictionary in group.get("firings", []):
				var bm := _book_firing(firing, def, face, ids, base, mult, "")
				base = bm.x
				mult = bm.y
			for link: Dictionary in group.get("links", []):
				var soul := "soul:" + def.essence_id if def != null else "soul:"
				var bm := _book_firing(link, def, int(link.get("face", face)), ids, base, mult, soul)
				base = bm.x
				mult = bm.y
		for link: Dictionary in die_step.get("det_links", []):
			var bm := _book_firing(link, def, int(link.get("face", face)), ids, base, mult,
				"rune:" + Rune.REVERSE)
			base = bm.x
			mult = bm.y
	for crit: Dictionary in breakdown.get("part_crit_steps", []):
		var nb := float(crit.get("base_after", base))
		var nm := float(crit.get("mult_after", mult))
		_add_share("module:" + String(crit.get("part_id", "")), nb - base, nm - mult)
		base = nb
		mult = nm
	for charm_step: Dictionary in breakdown.get("charm_steps", []):
		var source := _charm_source(charm_step.get("charm_indices", []), ids)
		var pulses: Array = charm_step.get("pulses", [])
		if pulses.is_empty():
			var nb := float(charm_step.get("base_after", base))
			var nm := float(charm_step.get("mult_after", mult))
			_add_share(source, nb - base, nm - mult)
			base = nb
			mult = nm
		else:
			for pulse: Dictionary in pulses:
				var nb := float(pulse.get("base_after", base))
				var nm := float(pulse.get("mult_after", mult))
				_add_share(source, nb - base, nm - mult)
				base = nb
				mult = nm

## Eine Zündung bzw. ein Glied: Augen (bzw. die Glied-Quelle), Material/Seele, Charm-Anteil, Krits.
func _book_firing(entry: Dictionary, def: DieDefinition, face: int, ids: Array[String],
		base: float, mult: float, link_source: String) -> Vector2:
	var material := ""
	if def != null and face >= 0 and face < def.materials.size():
		material = def.materials[face]
	var soul := def.essence_id if def != null else ""
	var extra_source := "material:" + material if material != "" \
		else ("soul:" + soul if soul != "" else "dice")
	var nb := float(entry.get("base_after", base))
	var nm := float(entry.get("mult_after", mult))
	var eyes := clampf(float(entry.get("value", 0)), 0.0, maxf(0.0, nb - base))
	_add_share(link_source if link_source != "" else "dice", eyes, 0.0)
	_add_share(link_source if link_source != "" else extra_source, nb - base - eyes, nm - mult)
	base = nb
	mult = nm
	var cb := float(entry.get("charm_base_after", base))
	var cm := float(entry.get("charm_mult_after", mult))
	_add_share(_charm_source(entry.get("die_charm_indices", []), ids), cb - base, cm - mult)
	base = cb
	mult = cm
	for crit: Dictionary in entry.get("crit_steps", []):
		var crb := float(crit.get("base_after", base))
		var crm := float(crit.get("mult_after", mult))
		var source := extra_source
		if not bool(crit.get("from_die", false)):
			source = _charm_source(crit.get("charm_indices", []), ids)
		_add_share(source, crb - base, crm - mult)
		base = crb
		mult = crm
	return Vector2(base, mult)

func _charm_source(indices: Array, ids: Array[String]) -> String:
	for j in indices:
		if int(j) >= 0 and int(j) < ids.size():
			return "charm:" + ids[int(j)]
	return "charm:?"

func _add_share(source: String, base: float, mult: float) -> void:
	if is_zero_approx(base) and is_zero_approx(mult):
		return
	var entry: Dictionary = score_share.get(source, {"base": 0.0, "mult": 0.0})
	entry["base"] = float(entry["base"]) + base
	entry["mult"] = float(entry["mult"]) + mult
	score_share[source] = entry

# --- Zwischen den Runden ---------------------------------------------------------

func _between_rounds() -> bool:
	# _play_tray_return: der Pit-Inhalt wird zum neuen Pool, VOR dem Laden.
	step = "round %d pool" % run.round_number
	run.reorder_pool_full(engine.pool_order_after_round())
	step = "round %d shop" % run.round_number
	run.begin_shop_visit()
	if not _resolve_forced() or not _shop() or not _check():
		return false
	step = "round %d secret" % run.round_number
	if not _secret_shop() or not _check():
		return false
	step = "round %d workshop" % run.round_number
	if not _workshop() or not _check():
		return false
	_discard_pack_parts()
	return _resolve_forced() and _check()

## Der ZWANG: jeder wartende Würfel braucht SOFORT einen Sitz.
func _resolve_forced() -> bool:
	var guard := 0
	while not run.pending_dice.is_empty():
		guard += 1
		if guard > 50:
			_fail("Zwang löst sich nicht")
			return false
		var die := run.pending_dice[0]
		var seat: int = bot.resolve_forced_die(self, 0)
		if not run.exchange_pending_die(0, seat):
			_fail("Tausch auf Sitz %d verweigert" % seat)
			return false
		_take("forced_die", _soul_id(die))
	return true

func _soul_id(die: DieDefinition) -> String:
	return die.essence_id if die.essence_id != "" else "none"

# --- Laden -----------------------------------------------------------------------

func _shop() -> bool:
	var spread = ShopStock.roll(run)
	ban.filter_spread(self, spread)
	for charm in spread.charm_options:
		_offer("charm", charm.id)
	for i in spread.packs.size():
		if not spread.pack_bought[i] and spread.packs[i] != null:
			_offer(_pack_kind(spread.packs[i]), _pack_id(spread.packs[i]))
	for _a in MAX_SHOP_ACTIONS:
		var buy: Dictionary = bot.shop_buys(self, spread)
		if buy.is_empty():
			return true
		var index := int(buy["index"])
		if buy["type"] == "charm":
			if not _buy_charm(spread, index):
				return false
		elif not _buy_pack(spread, index):
			return false
		if not _check():
			return false
	return true

func _buy_charm(spread, index: int) -> bool:
	var charm: Charm = spread.charm_options[index]
	var price := ShopStock.charm_price(run, charm)
	if spread.charm_bought[index] or run.charms_full() or run.money < price:
		_fail("Charm-Kauf %d unzulässig" % index)
		return false
	var was_free := run.charm_is_free()
	if not run.purchase_charm(charm, price):
		_fail("Charm-Kauf verweigert")
		return false
	if was_free:
		run.consume_free_charm()
	spread.charm_bought[index] = true
	_take("charm", charm.id)
	return true

func _buy_pack(spread, index: int) -> bool:
	var pack: Resource = spread.packs[index]
	var price := ShopStock.pack_price(run, pack)
	if spread.pack_bought[index] or pack == null or run.money < price:
		_fail("Paket-Kauf %d unzulässig" % index)
		return false
	_take(_pack_kind(pack), _pack_id(pack))
	if pack is Pack:
		run.purchase_pack(pack as Pack, price)
	elif pack is CardPack or pack is DicePack:
		var choice: PackChoice = run.purchase_card_pack(pack as CardPack, price) if pack is CardPack \
			else run.purchase_dice_pack(pack as DicePack, price)
		if choice == null:
			_fail("Paket-Kauf verweigert")
			return false
	elif pack is ModulePack:
		if run.purchase_module_pack(pack as ModulePack, price).is_empty():
			_fail("Modul-Paket verweigert")
			return false
		ban.filter_pack_parts(self, pack as ModulePack)
	spread.pack_bought[index] = true
	return _resolve_choices() and _install_modules()

## Jede offene Auswahl sofort entscheiden (der Kauf öffnet).
func _resolve_choices() -> bool:
	var guard := 0
	while not run.pending_pack_choices.is_empty():
		guard += 1
		if guard > 20:
			_fail("Paket-Auswahl löst sich nicht")
			return false
		var choice: PackChoice = run.pending_pack_choices[0]
		ban.filter_choice(self, choice)
		for option in choice.options:
			if option is DieDefinition:
				_offer("soul", _soul_id(option))
			elif option is Pack:
				_offer("card", _card_id(option))
		if choice.is_dice():
			var assignments: Dictionary = bot.assign_dice(self, choice)
			if assignments.is_empty():
				run.confirm_dice_choice(choice, {})  # "Nichts nehmen" schließt die Auswahl
				continue
			var booked := run.confirm_dice_choice(choice, assignments)
			if booked.is_empty():
				_fail("Würfel-Wahl verweigert")
				return false
			for entry: Dictionary in booked:
				_take("soul", _soul_id(entry["option"]))
		else:
			var indices: Array = bot.pick_cards(self, choice)
			if indices.is_empty():
				run.confirm_pack_choice(choice, [])
				continue
			var result := run.confirm_pack_choice(choice, indices)
			if (result["cards"] as Array).is_empty():
				_fail("Karten-Wahl verweigert")
				return false
			for card: Pack in result["cards"]:
				_take("card", _card_id(card))
	return true

## Wartende Module: der Bot steckt oder läßt sie; Paket-Module, die keiner steckt, verfallen.
func _install_modules() -> bool:
	for part in run.pending_parts:
		if part.from_pack:
			_offer("module", part.id)
	var tries := 0
	var index := 0
	while index < run.pending_parts.size():
		tries += 1
		if tries > 60:
			_fail("Einbau löst sich nicht")
			return false
		var part := run.pending_parts[index]
		var place: Dictionary = bot.install_module(self, index)
		if place.is_empty():
			if part.from_pack:
				run.discard_pending_part(index)
			else:
				index += 1
			continue
		if not run.install_pending_part_at(index, String(place["key"]), int(place["slot"])):
			_fail("Einbau %s verweigert" % part.id)
			return false
		_take("module", part.id)
	return true

func _discard_pack_parts() -> void:
	for i in range(run.pending_parts.size() - 1, -1, -1):
		if run.pending_parts[i].from_pack:
			run.discard_pending_part(i)

func _pack_kind(pack: Resource) -> String:
	if pack is DicePack:
		return "dice_pack"
	if pack is ModulePack:
		return "module_pack"
	if pack is CardPack:
		return "card_pack"
	return "card"

func _pack_id(pack: Resource) -> String:
	if pack is DicePack:
		return "%s:q%d" % [(pack as DicePack).sort, (pack as DicePack).quality]
	if pack is ModulePack:
		return "grade%d" % (pack as ModulePack).grade
	if pack is CardPack:
		return "%s:q%d" % [(pack as CardPack).sort, (pack as CardPack).quality]
	return _card_id(pack as Pack)

## Karten nach Pack-Art: Katalysator, Operator, Sonder-Gravur, Multiplikator, sonst Sorte:Größe.
func _card_id(pack: Pack) -> String:
	if pack == null:
		return "?"
	if pack.catalyst_id != "":
		return "catalyst:" + pack.catalyst_id
	if pack.operator_id != "":
		return "operator:" + pack.operator_id
	if pack.is_compressed():
		return "compressed"
	if pack.fixed_engraving != null:
		return "special:" + pack.fixed_engraving.id
	if pack.is_multiplier():
		return "multiplier:t%d" % pack.tier
	return "%s:t%d" % [pack.type, pack.tier]

# --- Schwarzmarkt ----------------------------------------------------------------

func _secret_shop() -> bool:
	ban.filter_secret(self)
	for offer: Dictionary in run.secret_stock:
		if not bool(offer[GameRun.OFFER_SOLD]):
			_offer("secret", _secret_id(offer))
	for _a in MAX_SHOP_ACTIONS:
		var action: Dictionary = bot.secret_buys(self)
		if action.is_empty():
			return true
		var index := int(action["index"])
		if action["action"] == "reroll":
			if not run.reroll_secret_offer(index):
				_fail("Neuwurf %d verweigert" % index)
				return false
			ban.filter_secret(self)
			_offer("secret", _secret_id(run.secret_stock[index]))
			continue
		var offer: Dictionary = run.secret_stock[index]
		if not run.buy_secret_offer(index):
			_fail("Schwarzmarkt-Kauf %d verweigert" % index)
			return false
		_take("secret", _secret_id(offer))
		if not _resolve_forced() or not _install_modules() or not _check():
			return false
	return true

func _secret_id(offer: Dictionary) -> String:
	var item = offer.get(GameRun.OFFER_ITEM)
	var kind := String(offer[GameRun.OFFER_KIND])
	if item is Charm:
		return kind + ":" + (item as Charm).id
	if item is DieDefinition:
		return kind + ":" + _soul_id(item)
	if item is ComboPart:
		return kind + ":" + (item as ComboPart).id
	if item is Pack:
		return _card_id(item)
	return kind

# --- Werkstatt -------------------------------------------------------------------

func _workshop() -> bool:
	var guard := 0
	while bot.workshop_buy_slot(self):
		guard += 1
		if guard > GameRun.SERIES_SLOT_CAP or not run.buy_drum_slot():
			_fail("Scheiben-Kauf verweigert")
			return false
		_take("drum_slot", str(run.drum_slots))
	var press: Dictionary = bot.workshop_press(self)
	if press.is_empty():
		return true
	var uids: Array[int] = []
	uids.assign(press["uids"])
	if not run.series_press_allowed(uids):
		return true  # Prägung verbraucht bzw. gesperrt: der Bot fragt, das Spiel verweigert
	var die := run.owned_pool[int(press["die"])]
	if run.apply_series(uids, die).is_empty():
		return true  # nur Katalysatoren: prägt nicht
	_take("press", str(uids.size()))
	return true
