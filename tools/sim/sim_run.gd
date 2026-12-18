extends RefCounted
## EIN simulierter Lauf: nur core/ und data/, der Bot entscheidet jede Frage. Reihenfolge wie
## scene_root: begin_round → (Boss-Angebot annehmen/aufschieben) → Ansage → Hände → finish_round
## → Topf-Entscheidung → (Boss-Sieg: Expansion bzw. Firmware) → Laden → Schwarzmarkt → Werkstatt und Münzen
## → advance_round.

const SimBan := preload("res://tools/sim/sim_ban.gd")

const ENDED_WON := "won"
const ENDED_BLIND := "blind"
const ENDED_BOSS := "boss"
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
## Lauf-Optionen: grant (Expansions ab Start), grant_patches (zufällige Patches ab Start),
## force_expansion (erste Wahl erzwungen).
var options := {}
var offered: Array = []
var taken: Array = []
var rounds: Array = []
var score_share := {}
var error_reason := ""
## Wo der Lauf gerade steht - ein Skriptfehler hinterläßt hier seine Stelle.
var step := ""
var completed := false
## Protokoll der laufenden Runde.
var cur := {}
var expansions_log: Array = []
var max_debt := 0
var credit_seen := 0

## Spielt den Lauf und liefert die Protokoll-Zeile.
func play(p_seed: int, p_bot, max_rounds: int, banned: Array, p_options := {}) -> Dictionary:
	seed_value = p_seed
	bot = p_bot
	options = p_options
	ban = SimBan.new(banned)
	seed(p_seed)
	step = "new_run"
	run = GameRun.new_run()
	engine = RoundEngine.new(run)
	_apply_grants()
	bot.begin_run(self)
	var ended := ENDED_MAX
	var reached := 0
	while error_reason == "":
		_open_round_log()
		step = "round %d start" % run.round_number
		engine.begin_round()
		if engine.boss_pending and not _decide_boss():
			break
		cur["boss"] = run.is_boss_round()
		cur["leg"] = run.bosses_beaten + 1
		cur["leg_round"] = run.leg_round
		if run.is_boss_round():
			cur["condition"] = run.boss_clause
		if not _rig_pending() or not _announce() or not _check():
			break
		var mark := _mark()
		if not _play_hands():
			break
		_book_delta(mark, "hands")
		step = "round %d finish" % run.round_number
		mark = _mark()
		var result := engine.finish_round()
		_book_delta(mark, "round")
		_log_deposit(result.get("boss_receipt", {}))
		for entry: Dictionary in engine.last_rig_income:
			_bump("rig_income", int(entry["money"]))
		_close_round_log(result)
		if not _check():
			break
		if not bool(result.get("won", false)):
			ended = ENDED_BOSS if run.is_boss_round() else ENDED_BLIND
			break
		reached = run.round_number
		if bool(result.get("run_won", false)):
			ended = ENDED_WON
			break
		if not _decide_pot(result) or not _check():
			break
		if not _rig_choice() or not _check():
			break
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
		"policy": bot.policy,
		"options": options,
		"banned": banned,
		"reached_round": reached,
		"ended": ended,
		"won": ended == ENDED_WON,
		"bosses": run.bosses_beaten,
		"postponed": _postponed_total(),
		"expansions": expansions_log,
		"rig": run.rig.owned_ids(),
		"max_debt": max_debt,
		"pot_left": run.pot.total(),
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

func _postponed_total() -> int:
	var n := 0
	for r: Dictionary in rounds:
		n += int(r.get("postponed", 0))
	return n

func _fail(reason: String) -> void:
	if error_reason == "":
		error_reason = "%s (%s)" % [reason, step]

## Die Invarianten nach jedem Schritt.
func _check() -> bool:
	credit_seen = maxi(credit_seen, run.credit_limit())
	max_debt = maxi(max_debt, -run.money)
	var pot := run.pot
	if run.money < -credit_seen:
		_fail("Geld %d unter dem Rahmen −%d" % [run.money, credit_seen])
	elif run.energy < 0 or run.energy > run.energy_cap():
		_fail("Energie %d außerhalb 0..%d" % [run.energy, run.energy_cap()])
	elif run.owned_charms.size() > run.charm_capacity():
		_fail("Charms %d > Kapazität %d" % [run.owned_charms.size(), run.charm_capacity()])
	elif run.owned_pool.size() != GameRun.POOL_SIZE:
		_fail("Vorrat %d statt %d" % [run.owned_pool.size(), GameRun.POOL_SIZE])
	elif pot.keeps < 0 or pot.keeps > Pot.MAX_KEEPS or _negative_crystals(pot):
		_fail("Topf kaputt: %s Faktor-Schritte %d" % [pot.crystals, pot.keeps])
	elif run.pot_decision_pending and step.ends_with("shop"):
		_fail("Topf-Entscheidung offen im Laden")
	elif run.station_coins < 0:
		_fail("Münzen %d" % run.station_coins)
	elif run.round_points < 0:
		_fail("Punkte %d" % run.round_points)
	elif run.rig.owned.size() > ExpansionRig.MAX_OWNED:
		_fail("%d Expansions" % run.rig.owned.size())
	elif run.bosses_beaten > GameRun.BOSS_COUNT:
		_fail("%d Bosse" % run.bosses_beaten)
	else:
		for e in run.rig.owned:
			var firmware := 0
			for p in e.slots:
				if p != null and p.is_firmware:
					firmware += 1
				if p != null and p.expansion != e.id:
					_fail("Patch %s steckt in %s" % [p.id, e.id])
			if e.slots.size() != Expansion.SLOTS or firmware > 1:
				_fail("%s: %d Plätze, %d Firmware" % [e.id, e.slots.size(), firmware])
	return error_reason == ""

static func _negative_crystals(pot: Pot) -> bool:
	for ware in Pot.WARES:
		if int(pot.crystals.get(ware, -1)) < 0:
			return true
	return pot.coins < 0 or pot.crystals.size() != Pot.WARES.size()

func _offer(kind: String, id: String) -> void:
	_note_leak(kind, id)
	offered.append({"round": run.round_number, "kind": kind, "id": id})

func _take(kind: String, id: String) -> void:
	_note_leak(kind, id)
	taken.append({"round": run.round_number, "kind": kind, "id": id})

func _note_leak(kind: String, id: String) -> void:
	if ban != null and ban.is_banned(kind, id):
		ban_leaks.append({"round": run.round_number, "kind": kind, "id": id})

# --- Startgaben (Absturz-Test) ------------------------------------------------------

func _apply_grants() -> void:
	var grants: Array = options.get("grant", []).duplicate()
	for k in int(options.get("grant_cycle", 0)):
		grants.append(Expansion.IDS[(seed_value + k) % Expansion.IDS.size()])
	for id in grants:
		if run.rig.add(String(id)) != null:
			expansions_log.append({"round": 0, "id": String(id), "how": "grant"})
	var count := int(options.get("grant_patches", 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	for _i in count:
		var rolled := run.rig.roll_patches(1, rng)
		if rolled.is_empty():
			break
		var patch: Patch = rolled[0]
		var slot = bot.patch_slot(run, patch)
		if run.patch_refusal(patch, slot) == "":
			run.rig.install(patch, slot)
	if run.monochrome_pending():
		run.choose_monochrome(DiceScoring.FULL_HOUSE)

# --- Rundenprotokoll ------------------------------------------------------------------

func _open_round_log() -> void:
	cur = {"round": run.round_number, "boss": false, "postponed": 0, "fumbles": 0, "rerolls": 0,
		"forgiven": {}, "dep": {}, "dep_n": {}, "shattered": {}, "pot": {}, "money": {}, "energy": {},
		"coins_in": 0, "coins_used": 0, "patches": [], "spent": {}}

func _close_round_log(result: Dictionary) -> void:
	cur["blind"] = run.effective_goal()
	cur["blind_value"] = snappedf(run.blind_value, 0.1)
	cur["points"] = run.round_points
	cur["stages"] = int(result.get("stages", 0))
	cur["bars"] = run.bars_paid
	cur["hands"] = engine.hands_taken
	cur["fumbles"] = run.round_fumbles
	cur["factor"] = run.pot.factor()
	cur["crystals"] = run.pot.total()
	cur["money_end"] = run.money
	cur["energy_end"] = run.energy
	cur["coins"] = run.station_coins
	cur["charms"] = run.owned_charms.size()
	rounds.append(cur)

func _bump(key: String, amount: float, field := "") -> void:
	if field == "":
		cur[key] = cur.get(key, 0) + amount
		return
	var d: Dictionary = cur[field]
	d[key] = d.get(key, 0) + amount

func _mark() -> Vector2i:
	return Vector2i(run.money, run.energy)

## Geld- und Energie-Zuwachs einer Phase unter ihrem Namen.
func _book_delta(mark: Vector2i, source: String) -> void:
	var dm := run.money - mark.x
	var de := run.energy - mark.y
	if dm != 0:
		_bump(source, dm, "money")
	if de != 0:
		_bump(source, de, "energy")

func _log_deposit(receipt: Dictionary) -> void:
	if receipt.is_empty():
		return
	_bump("all", 1, "dep_n")
	var added: Dictionary = receipt.get("added", {})
	for ware in added:
		_bump(String(ware), int(added[ware]), "dep")
	_bump(Pot.COIN, int(receipt.get("coins", 0)), "dep")

# --- Boss, Ansage, Expansions ---------------------------------------------------------

func _decide_boss() -> bool:
	step = "round %d boss" % run.round_number
	ban.filter_boss(self)
	_offer("condition", String(run.boss_offer.get("clause", "")))
	var accept: bool = bot.decide_boss(self)
	var ok := engine.accept_boss() if accept else engine.postpone_boss()
	if not ok:
		_fail("Boss-Entscheid verweigert")
		return false
	if accept:
		_take("condition", run.boss_clause)
	else:
		cur["postponed"] = 1
	return true

## Ansage vor dem ersten Wurf (Prognose, Ensemble).
func _announce() -> bool:
	if not run.call_pending():
		return true
	step = "round %d call" % run.round_number
	var keys: Array = bot.pick_calls(self, run.call_needed())
	if not engine.announce(keys):
		_fail("Ansage %s verweigert" % [keys])
		return false
	cur["calls"] = keys
	return true

## Offene Pflicht-Wahlen des Rigs (Monochrom).
func _rig_pending() -> bool:
	if run.monochrome_pending():
		var key: String = bot.pick_mono(self)
		if not run.choose_monochrome(key):
			_fail("Monochrom %s verweigert" % key)
			return false
	return true

## Nach dem Boss-Sieg: Expansion (Boss 1–2), seltener Patch (Boss 3) oder Firmware (Boss 4).
func _rig_choice() -> bool:
	if not run.expansion_offers.is_empty():
		step = "round %d expansion" % run.round_number
		var forced := String(options.get("force_expansion", ""))
		if forced != "" and run.rig.owned.is_empty() and not run.expansion_offers.has(forced):
			run.expansion_offers[0] = forced
		ban.filter_expansions(self)
		for id in run.expansion_offers:
			_offer("expansion", id)
		var pick: String = forced if forced != "" and run.rig.owned.is_empty() \
			else bot.pick_expansion(self, run.expansion_offers)
		if not run.take_expansion(pick):
			_fail("Expansion %s verweigert" % pick)
			return false
		_take("expansion", pick)
		expansions_log.append({"round": run.round_number, "id": pick, "how": "boss"})
	if not run.firmware_offers.is_empty():
		step = "round %d firmware" % run.round_number
		for p in run.firmware_offers:
			_offer("firmware" if p.is_firmware else "patch", p.id)
		var index: int = bot.pick_firmware(self, run.firmware_offers)
		if index >= 0:
			var patch := run.firmware_offers[index]
			var slot: int = bot.patch_slot(run, patch)
			if not run.take_firmware(index, slot):
				_fail("Firmware %s verweigert" % patch.id)
				return false
			_take("firmware" if patch.is_firmware else "patch", patch.id)
		else:
			run.firmware_offers.clear()
	return _rig_pending()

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
			var first := engine.throw()
			if first.is_empty():
				_fail("Erster Wurf verweigert")
				return false
			if not _note_throw(first) or not _check():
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
				for receipt: Dictionary in result.get("receipts", []):
					_log_deposit(receipt)
				_book_share(result, defs, faces)
				if bot.has_method("note_take"):
					bot.note_take(String(result["key"]), int(result["total"]))
			"reroll":
				var before := int(decision.get("now", 0))
				cur["rerolls"] += 1
				var thrown := engine.throw(slots)
				if thrown.is_empty():
					_fail("Neuwurf verweigert")
					return false
				if not _note_throw(thrown):
					return false
				if not bool(thrown["fumble"]) and not bool(thrown["forgiven"]) \
						and run.undo_available() and bot.want_undo(self, before):
					if engine.undo().is_empty():
						_fail("Undo verweigert")
						return false
					_bump("undo_manual", 1, "forgiven")
			_:
				_fail("unbekannte Hand-Antwort")
				return false
		if not _check():
			return false
	return true

## Wurf-Ausgang protokollieren und die Fumble-Invarianten prüfen.
func _note_throw(result: Dictionary) -> bool:
	if bool(result.get("forgiven", false)):
		_bump(String(result.get("reason", "")), 1, "forgiven")
	if not bool(result.get("fumble", false)):
		return true
	var booking: Dictionary = result.get("fumble_booking", {})
	var after := int(booking.get("points", 0))
	var before := after + int(booking.get("lost_points", 0))
	if after < before and run.stages_cleared(after) < run.stages_cleared(before):
		_fail("Fumble warf %d Punkte unter einen vollen Balken (%d)" % [after, before])
		return false
	var lost: Dictionary = booking.get("pot_lost", {})
	for ware in lost:
		_bump(String(ware), int(lost[ware]), "shattered")
	for receipt: Dictionary in booking.get("receipts", []):
		_log_deposit(receipt)
	var before_keeps := roundi((float(booking.get("factor_before", 1.0)) - 1.0) / Pot.KEEP_GAIN)
	var want := before_keeps if bool(booking.get("point_free", false)) \
		else clampi(before_keeps - run.rig.fumble_keep_loss(before_keeps), 0, Pot.MAX_KEEPS)
	if run.pot.keeps != want:
		_fail("Fumble: Faktor-Schritte %d statt %d" % [run.pot.keeps, want])
		return false
	return true

## Nach der geschafften Runde: NEHMEN oder STEHEN LASSEN (Live-System/Cold Storage entscheiden selbst).
func _decide_pot(result: Dictionary) -> bool:
	step = "round %d pot" % run.round_number
	var auto: Dictionary = result.get("pot_auto", {})
	if not run.pot_decision_pending:
		if auto.is_empty():
			_fail("Keine Topf-Entscheidung nach geschaffter Runde")
			return false
		cur["pot"] = {"take": false, "auto": true, "factor_before": float(auto["factor_before"]),
			"money": int(auto["money"])}
		return true
	var mark := _mark()
	var coins := run.station_coins
	var factor_before := run.pot.factor()
	var crystals := run.pot.total()
	if not bot.want_take_pot(self):
		var kept := engine.keep_pot()
		if kept.is_empty():
			_fail("Stehenlassen verweigert")
			return false
		cur["pot"] = {"take": false, "factor_before": factor_before, "crystals": crystals}
		_book_delta(mark, "pot")
		return true
	var receipt := engine.take_pot()
	if receipt.is_empty():
		_fail("Nehmen des Topfs verweigert (%s)" % run.pot_take_refusal())
		return false
	_book_delta(mark, "pot")
	cur["coins_in"] += run.station_coins - coins
	cur["pot"] = {"take": true, "factor_before": factor_before, "crystals": crystals,
		"pieces": receipt["pieces"], "coins": int(receipt["coins"]), "energy_money": int(receipt["energy_money"])}
	for pack: Pack in receipt["packs"]:
		_take("pot_card", _card_id(pack))
	return _install_modules()

# --- Punkt-Anteile ---------------------------------------------------------------

## Je Quelle die Basis- und Mult-Zuwächse der Schrittliste (wie RoundLog.flatten sie
## zerlegt): Kombination, Augen, Material, Rune, Seele, Charm-Id, Modul-Id, Expansion. Krits zählen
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
	for e: Dictionary in breakdown.get("expansion_steps", []):
		var nb := float(e.get("base_after", base))
		var nm := float(e.get("mult_after", mult))
		_add_share("expansion:" + String(e.get("expansion", "")), nb - base, nm - mult)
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
	step = "round %d shop" % run.round_number
	var mark := _mark()
	if not _shop() or not _check():
		return false
	_book_delta(mark, "shop")
	step = "round %d secret" % run.round_number
	mark = _mark()
	if not _secret_shop() or not _check():
		return false
	_book_delta(mark, "secret")
	step = "round %d workshop" % run.round_number
	mark = _mark()
	if not _coins() or not _check():
		return false
	if not _workshop() or not _check():
		return false
	if not _coins() or not _check():
		return false
	_book_delta(mark, "workshop")
	_discard_pack_parts()
	if not _rig_pending():
		return false
	return _check()

func _soul_id(die: DieDefinition) -> String:
	return die.essence_id if die.essence_id != "" else "none"

# --- Laden -----------------------------------------------------------------------

func _shop() -> bool:
	var spread = ShopStock.roll(run)
	ban.filter_spread(self, spread)
	ban.filter_patches(self, spread)
	for charm in spread.charm_options:
		_offer("charm", charm.id)
	for i in spread.packs.size():
		if not spread.pack_bought[i] and spread.packs[i] != null:
			_offer(_pack_kind(spread.packs[i]), _pack_id(spread.packs[i]))
	for p in spread.patches:
		_offer("patch", _patch_id(p))
	for _a in MAX_SHOP_ACTIONS:
		var buy: Dictionary = bot.shop_buys(self, spread)
		if buy.is_empty():
			return true
		var index := int(buy["index"])
		match String(buy["type"]):
			"charm":
				if not _buy_charm(spread, index):
					return false
			"patch":
				if not _buy_patch(spread, index, int(buy.get("slot", -1))):
					return false
			_:
				if not _buy_pack(spread, index):
					return false
		if not _rig_pending() or not _check():
			return false
	return true

func _patch_id(p: Patch) -> String:
	return p.id if p.is_firmware else "%s:%d" % [p.id, p.rarity]

func _buy_patch(spread, index: int, slot: int) -> bool:
	var patch: Patch = spread.patches[index]
	var price: int = spread.patch_prices[index]
	if not ShopStock.buy_patch(run, spread, index, slot):
		_fail("Patch-Kauf %s verweigert" % _patch_id(patch))
		return false
	_take("patch", _patch_id(patch))
	cur["patches"].append(_patch_id(patch))
	_bump("patch", price, "spent")
	return true

func _buy_charm(spread, index: int) -> bool:
	var charm: Charm = spread.charm_options[index]
	var price := ShopStock.charm_price(run, charm)
	if spread.charm_bought[index] or run.charms_full() or not run.can_afford(price):
		_fail("Charm-Kauf %d unzulässig" % index)
		return false
	if not run.purchase_charm(charm, price):
		_fail("Charm-Kauf verweigert")
		return false
	spread.charm_bought[index] = true
	_take("charm", charm.id)
	_bump("charm", price, "spent")
	return true

func _buy_pack(spread, index: int) -> bool:
	var pack: Resource = spread.packs[index]
	var price := ShopStock.pack_price(run, pack)
	if spread.pack_bought[index] or pack == null or not run.can_afford(price):
		_fail("Paket-Kauf %d unzulässig" % index)
		return false
	_take(_pack_kind(pack), _pack_id(pack))
	if pack is Pack:
		if run.purchase_pack(pack as Pack, price) < 0:
			_fail("Karten-Kauf verweigert")
			return false
	elif pack is CardPack:
		if run.purchase_card_pack(pack as CardPack, price) == null:
			_fail("Paket-Kauf verweigert")
			return false
	elif pack is ModulePack:
		if run.purchase_module_pack(pack as ModulePack, price).is_empty():
			_fail("Modul-Paket verweigert")
			return false
		ban.filter_pack_parts(self, pack as ModulePack)
	spread.pack_bought[index] = true
	_bump("pack", price, "spent")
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
		for option: Pack in choice.options:
			_offer(_option_kind(option), _card_id(option))
		var indices: Array = bot.pick_cards(self, choice)
		if indices.is_empty():
			run.confirm_pack_choice(choice, [])
			continue
		var result := run.confirm_pack_choice(choice, indices)
		if (result["cards"] as Array).is_empty():
			_fail("Karten-Wahl verweigert")
			return false
		for card: Pack in result["cards"]:
			_take(_option_kind(card), _card_id(card))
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

## Eine Seelen-Karte zählt als Seele, jede andere als Karte.
func _option_kind(card: Pack) -> String:
	return "soul" if card != null and card.targets_die() else "card"

func _pack_kind(pack: Resource) -> String:
	if pack is CardPack and (pack as CardPack).is_soul():
		return "soul_pack"
	if pack is ModulePack:
		return "module_pack"
	if pack is CardPack:
		return "card_pack"
	return "card"

func _pack_id(pack: Resource) -> String:
	if pack is ModulePack:
		return "grade%d" % (pack as ModulePack).grade
	if pack is CardPack:
		return "%s:q%d" % [(pack as CardPack).sort, (pack as CardPack).quality]
	return _card_id(pack as Pack)

## Karten nach Pack-Art: Katalysator, Operator, Sonder-Gravur, Multiplikator, sonst Sorte:Größe.
func _card_id(pack: Pack) -> String:
	if pack == null:
		return "?"
	if pack.targets_die():
		return pack.essence_id
	if pack.catalyst_id != "":
		return "catalyst:" + pack.catalyst_id
	if pack.operator_id != "":
		return "operator:" + pack.operator_id
	if pack.fixed_engraving != null:
		return "special:" + pack.fixed_engraving.id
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
		var price := run.secret_offer_price(offer)
		if not run.buy_secret_offer(index):
			_fail("Schwarzmarkt-Kauf %d verweigert" % index)
			return false
		_take("secret", _secret_id(offer))
		_bump("secret_energy", price, "spent")
		_bump("secret_buys", 1)
		if not _resolve_choices() or not _install_modules() or not _check():
			return false
	return true

func _secret_id(offer: Dictionary) -> String:
	var item = offer.get(GameRun.OFFER_ITEM)
	var kind := String(offer[GameRun.OFFER_KIND])
	if item is Charm:
		return kind + ":" + (item as Charm).id
	if item is CardPack:
		return kind + ((":" + (item as CardPack).sort) if not (item as CardPack).secret else ":secret")
	if item is ComboPart:
		return kind + ":" + (item as ComboPart).id
	if item is Pack:
		return _card_id(item)
	return kind

# --- Werkstatt und Stations-Münzen -----------------------------------------------

func _workshop() -> bool:
	var press: Dictionary = bot.workshop_press(self)
	if press.is_empty():
		return true
	var plan: Array = press["plan"]
	var row := int(press["row"])
	if run.press_plan_error(plan, row) != "":
		return true  # Prägung verbraucht bzw. gesperrt: der Bot fragt, das Spiel verweigert
	if run.press_cards(plan, row).is_empty():
		return true
	_take("press", str(plan.size()))
	return true

## Münzen einwerfen, eine Station wählen und einmal schlicht benutzen.
func _coins() -> bool:
	for _guard in 10:
		if run.station != "":
			if not _use_station():
				return true  # sie wartet, bis sie benutzt ist
			continue
		if run.station_coins <= 0 or not bot.want_coin(self):
			return true
		var offers := run.insert_station_coin()
		if offers.is_empty():
			return true
		cur["coins_used"] += 1
		for id in offers:
			_offer("station", id)
		var pick: String = bot.pick_station(self, offers)
		if not run.choose_station(pick):
			_fail("Station %s verweigert" % pick)
			return false
		_take("station", pick)
	return true

## Die schlichte Benutzung je Station; false = nichts gebucht (die Station wartet).
func _use_station() -> bool:
	var packs: Array = bot.press_cards(run)
	packs.sort_custom(func(a, b) -> bool: return bot.card_value(a) > bot.card_value(b))
	match run.station:
		Station.CHARGER, Station.COPIER:
			for pack in packs:
				if not run.station_book([pack.pack_uid]).is_empty():
					return true
		Station.SHREDDER:
			for i in range(packs.size() - 1, -1, -1):
				if not run.station_book([packs[i].pack_uid]).is_empty():
					return true
		Station.MILL:
			for pack in packs:
				for cell in pack.stamp.add_spots():
					if not run.station_book([pack.pack_uid], {"cell": cell, "add": true}).is_empty():
						return true
		Station.RESHAPER:
			if packs.size() >= 2 and not run.station_book([packs[0].pack_uid, packs[1].pack_uid]).is_empty():
				return true
		Station.FUSER:
			var by_sort := {}
			for i in range(packs.size() - 1, -1, -1):
				var sort := Pack.station_sort(packs[i])
				if sort == "":
					continue
				var group: Array = by_sort.get(sort, [])
				group.append(packs[i].pack_uid)
				by_sort[sort] = group
				if group.size() == 3 and not run.station_book(group).is_empty():
					return true
		Station.CONVERTER:
			for pack in packs:
				if run.station_book([pack.pack_uid]).is_empty():
					continue
				return not run.station_book([pack.pack_uid], {"option": 0}).is_empty()
		Station.SOULFORGE:
			for i in run.owned_pool.size():
				if run.soulforge_candidates(i, 1).is_empty():
					continue
				if run.station_book([], {"die": i}).is_empty():
					continue
				return not run.station_book([], {"die": i, "option": 0}).is_empty()
		Station.DISCHARGER:
			return _discharge()
	return false

## Entlader: der schwächste entladbare Stempel blind auf den ersten Block.
func _discharge() -> bool:
	var packs: Array = bot.press_cards(run)
	for i in range(packs.size() - 1, -1, -1):
		if GameRun.discharge_refusal(packs[i]) != "":
			continue
		var plan := [{"slice": 0, "uid": packs[i].pack_uid, "seat": GameRun.PRESS_SEAT_DOCK,
			"mode": GameRun.PRESS_BLIND}]
		if run.press_plan_error(plan, 0) == "" and not run.press_cards(plan, 0).is_empty():
			_take("press", "discharge")
			return true
	return false
