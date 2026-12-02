class_name RoundEngine
extends RefCounted

## Die Hand- und Runden-Regeln ohne Tisch: Wurf, Neuwurf, Fumble, Nehmen, Rundenende.
## Spiegelt scene_root (Tabelle in docs/plan_balance_simulator.md) - wer dort eine
## Buchung der Hand ändert, zieht sie hier nach. Der Wurf ist ein Zufalls-Index je Würfel.

const HAND_SIZE := 6  # Spiegel von scene_root.HAND_SIZE
const MONEY_PER_ROUND_CLEAR := 5  # Spiegel von scene_root.MONEY_PER_ROUND_CLEAR
const MONEY_PER_UNUSED_DIE := 1  # Spiegel von scene_root.MONEY_PER_UNUSED_DIE
const NO_HAND_DICE := 99  # Spiegel von scene_root.NO_HAND_DICE
## DiceController.count(): die Grube hat immer sechs Plätze, auch bei kleinerer Hand.
const SLOT_COUNT := 6

const REASON_NONE := ""
const REASON_REROLL := "reroll"  # Neuwurf ohne Verbesserung
const REASON_DEAD := "dead"  # nichts Wertbares, nichts mehr nachzuziehen
const REASON_ANCHOR := "anchor"
const REASON_SMOTHER := "smother"
const REASON_CHIMNEY := "chimney"
const REASON_ANCHOR_CLAUSE := "anchor_clause"
const REASON_PATCHWORK := "patchwork"

var run: GameRun

# --- Zustand der Runde (Namen wie in scene_root) ---
var round_pool: Array[DieDefinition] = []  # round_pool_kinds
var next_draw_index := 0
var active: Array[DieDefinition] = []  # active_kinds
## Je Grubenplatz die Def (gepolstert wie DiceController.set_slot_defs).
var slot_defs: Array[DieDefinition] = []
var faces: Array[int] = []  # dice.face_indices
var values: Array[int] = []  # dice.values
var lying: Array[bool] = []  # dice.roots[i].visible
var selected: Array[bool] = []  # dice.selected
var slot_draw_positions: Array[int] = []
var discarded: Array[DieDefinition] = []  # discarded_this_round
var discarded_faces: Array[int] = []
var hands_taken := 0
var has_rolled := false
var last_throw_was_reroll := false
var rerolls_this_hand := 0
var pendulum_acc := 0  # überlebt Runden
var full_reroll_stacks := 0  # bis zum nächsten Nehmen
var momentum_streak := 0
var first_hand_after_farkle := false
var chimney_sweep_used := false
var anchor_clause_used := false
var phoenix_used := false
var recycling_used := false
## Die Reihe der Grube - die Aufreihung schreibt sie, wie in scene_root._line_up_settled_dice.
var player_order: Array[int] = []
var short_time_dice: Array[DieDefinition] = []
var taken_dice := 0
var round_committed := false
var route_pending := false
var hand_note := ""

# --- Wett-Bilanz der Runde (v1 nur mitgeführt) ---
var best_combo_rank := -1
var best_hand_score := 0
var first_hand_score := 0
var farkled := false
var combo_keys := {}
var combo_repeated := false
var high_hand := false
var max_hand_dice := 0
var min_hand_dice := NO_HAND_DICE

# --- Schnappschuss vor dem Neuwurf (Fumble-Vergleich) ---
var _pre_values: Array[int] = []
var _pre_materials: Array[String] = []
var _pre_essences := {}
var _pre_runes := {}
var _pre_det_links := {}
var _pre_essence_links := {}
var _pre_levels := {}
var _pre_phosphor := {}
var _pre_phosphor_mult := {}
var _pre_first_scoring := {}
var _pre_order: Array = []

var _ended := false
var _finished := false

## Die Punkte der Runde wohnen in GameRun (scene_root.hand_total ebenso).
var hand_total: int:
	get:
		return run.round_points if run != null else 0
	set(value):
		if run != null:
			run.round_points = value

func _init(p_run: GameRun) -> void:
	run = p_run
	_reset_slots()
	_pad_slots()

# --- Runde -----------------------------------------------------------------------

## _start_new_round: Rundenzustand leeren, Stapel = Pool-Reihenfolge. Ohne Auslage
## greifen die Rundenbeginn-Wirkungen sofort, sonst erst mit sign_deal.
func begin_round() -> void:
	round_committed = false
	hands_taken = 0
	chimney_sweep_used = false
	anchor_clause_used = false
	phoenix_used = false
	taken_dice = 0
	recycling_used = false
	first_hand_after_farkle = false
	best_combo_rank = -1
	best_hand_score = 0
	first_hand_score = 0
	farkled = false
	combo_keys = {}
	combo_repeated = false
	high_hand = false
	max_hand_dice = 0
	min_hand_dice = NO_HAND_DICE
	discarded = []
	discarded_faces = []
	slot_draw_positions = []
	route_pending = not run.route_offers.is_empty()
	if not route_pending:
		run.apply_round_start_charms()
	round_pool = run.playable_pool()
	short_time_dice.clear()
	next_draw_index = 0
	hand_total = 0
	hand_note = ""
	_ended = false
	_finished = false
	_start_new_hand()

## _on_pool_changed vor dem Zurren: der Stapel IST der Pool.
func refresh_pool() -> void:
	if not round_committed and next_draw_index == 0:
		round_pool = run.playable_pool()

## _on_deal_signed: take_route, Zurren, Kurzarbeit, Rundenbeginn-Wirkungen.
func sign_deal(index: int, face := -1, cell := 0, turns := 0) -> bool:
	if not route_pending or index < 0 or index >= run.route_offers.size():
		return false
	var card_stamp: BossStamp = run.route_offers[index].get(GameRun.CARD_STAMP)
	if card_stamp != null and card_stamp.faces_for(face, cell, turns).is_empty():
		return false
	var signed := run.take_route(index, face, cell, turns)
	if run.last_scrapped_part != null:
		run.last_scrapped_part = null
	refresh_pool()
	route_pending = false
	_commit_round()
	_apply_short_time()
	run.apply_round_start_charms()
	return signed

func _commit_round() -> void:
	round_committed = true

## Kurzarbeit: die letzten Würfel des Stapels ruhen bis zum Rundenende.
func _apply_short_time() -> void:
	var cut := mini(run.short_time_cut(), remaining_in_pool() - 1)
	if cut <= 0:
		return
	var from := round_pool.size() - cut
	short_time_dice.assign(round_pool.slice(from, round_pool.size()))
	round_pool.resize(from)

func _start_new_hand() -> void:
	has_rolled = false
	active = []
	rerolls_this_hand = 0
	# dice.reset(): die Defs bleiben stehen, nur Wert, Seite und Lage fallen.
	for i in SLOT_COUNT:
		selected[i] = false
		values[i] = 0
		faces[i] = -1
		lying[i] = false

func remaining_in_pool() -> int:
	return round_pool.size() - next_draw_index

func _draw_one() -> DieDefinition:
	var def: DieDefinition = round_pool[next_draw_index]
	next_draw_index += 1
	return def

func round_over() -> bool:
	return _ended or _finished

## Bank-Knopf: ab einer gefüllten Überladungs-Stufe darf die Runde enden.
func can_bank() -> bool:
	return not _finished and run.stages_cleared(hand_total) >= 1

func _round_should_end() -> bool:
	return run.stages_cleared(hand_total) >= run.max_overcharge_stages() \
		or hands_taken >= run.max_hands_this_round() \
		or remaining_in_pool() <= 0

# --- Wurf ------------------------------------------------------------------------

## Erster Wurf (keep leer) oder Neuwurf: nicht gehaltene Slots ZIEHEN einen neuen
## Würfel. Ergebnis {fumble, forgiven, reason}; leer, wenn nicht geworfen werden darf.
func throw(keep: Array[int] = []) -> Dictionary:
	if route_pending or round_over() or remaining_in_pool() <= 0:
		return {}
	refresh_pool()
	_commit_round()
	var discard_defs: Array[DieDefinition] = []
	var discard_faces: Array[int] = []
	if has_rolled:
		for i in SLOT_COUNT:
			selected[i] = lying[i] and keep.has(i)
		for i in SLOT_COUNT:
			if selected[i] or not lying[i]:
				continue
			discard_defs.append(active[i])
			discard_faces.append(faces[i])
			lying[i] = false
	last_throw_was_reroll = has_rolled
	var declared_before := player_order.duplicate()
	player_order.clear()
	var thrown: Array[int] = []
	if not has_rolled:
		hand_note = ""
		active = []
		slot_draw_positions = []
		for i in HAND_SIZE:
			if remaining_in_pool() <= 0:
				break
			slot_draw_positions.append(next_draw_index)
			active.append(_draw_one())
			thrown.append(i)
		_set_slot_defs()
	else:
		_pre_values = values.duplicate()
		_pre_materials = rolled_materials()
		_pre_essences = _slot_essences()
		_pre_runes = _slot_runes()
		_pre_det_links = _link_map(false)
		_pre_essence_links = _link_map(true)
		_pre_levels = _material_levels()
		_pre_phosphor = _phosphor_stores()
		_pre_phosphor_mult = _phosphor_mults()
		_pre_first_scoring = _first_scoring_flags()
		_pre_order = declared_before
		for i in SLOT_COUNT:
			# Ein Slot hinter der Hand hat keinen Würfel, der ersetzt werden könnte.
			if not selected[i] and remaining_in_pool() > 0 and i < active.size():
				if i < slot_draw_positions.size():
					slot_draw_positions[i] = next_draw_index
				active[i] = _draw_one()
				thrown.append(i)
		_set_slot_defs()
		rerolls_this_hand += 1
		pendulum_acc += 2 * thrown.size()
		if thrown.size() == SLOT_COUNT:
			full_reroll_stacks += 1
	# Die Ablage bucht scene_root bei Ankunft der Hüllen-Fuhre, also vor dem Liegen.
	for k in discard_defs.size():
		_discard_kind(discard_defs[k], discard_faces[k])
	for i in thrown:
		var def := slot_defs[i]
		faces[i] = randi() % def.faces.size()
		values[i] = def.faces[faces[i]]
		lying[i] = true
	return _on_roll_finished()

func _set_slot_defs() -> void:
	slot_defs = active.duplicate()
	_pad_slots()

func _pad_slots() -> void:
	while slot_defs.size() < SLOT_COUNT:
		slot_defs.append(DieDefinition.standard())

func _reset_slots() -> void:
	faces.clear()
	values.clear()
	lying.clear()
	selected.clear()
	for i in SLOT_COUNT:
		faces.append(-1)
		values.append(0)
		lying.append(false)
		selected.append(false)

func _on_roll_finished() -> Dictionary:
	if last_throw_was_reroll:
		var old_ctx := score_ctx()
		old_ctx[DiceScoring.CTX_DET_LINKS] = _pre_det_links
		old_ctx[DiceScoring.CTX_ESSENCE_LINKS] = _pre_essence_links
		old_ctx[DiceScoring.CTX_MATERIAL_LEVELS] = _pre_levels
		old_ctx[DiceScoring.CTX_ESSENCES] = _pre_essences
		old_ctx[DiceScoring.CTX_ESSENCE_SET] = EssenceEffects.effective_sets(_pre_essences, _discarded_essence_ids())
		old_ctx[DiceScoring.CTX_RUNES] = _pre_runes
		old_ctx[DiceScoring.CTX_PHOSPHOR_STORE] = _pre_phosphor
		old_ctx[DiceScoring.CTX_PHOSPHOR_MULT] = _pre_phosphor_mult
		old_ctx[DiceScoring.CTX_FIRST_SCORING] = _pre_first_scoring
		old_ctx[DiceScoring.CTX_PLAYER_ORDER] = _pre_order
		if not DiceScoring.is_strictly_better(values, _pre_values, run.charm_ids(), rolled_materials(),
				_pre_materials, run.scoring_parts(), score_ctx(), old_ctx):
			if CharmEffects.anchor_saves(run.charm_ids(), rerolls_this_hand):
				hand_note = "Anker"
				_resume_hand(true)
				return _result(false, true, REASON_ANCHOR)
			if run.smother_slot(active, visible_slots()) >= 0:
				hand_note = "Löschgas"
				_resume_hand(true)
				return _result(false, true, REASON_SMOTHER)
			return _on_farkle(true, REASON_REROLL)
	_clear_selection()
	_auto_select_best_combo()
	if best_selection().is_empty() and remaining_in_pool() <= 0:
		return _on_farkle(false, REASON_DEAD)
	_line_up()
	has_rolled = true
	return _result(false, false, REASON_NONE)

func _result(fumble: bool, forgiven: bool, reason: String) -> Dictionary:
	return {"fumble": fumble, "forgiven": forgiven, "reason": reason}

func _resume_hand(line_up: bool) -> void:
	_clear_selection()
	_auto_select_best_combo()
	if line_up:
		_line_up()
	has_rolled = true
	last_throw_was_reroll = false

func _clear_selection() -> void:
	for i in SLOT_COUNT:
		selected[i] = false

func _auto_select_best_combo() -> void:
	for slot in best_selection():
		selected[slot] = true

## _line_up_settled_dice: die Reihe aus der Ansage, Rest kanonisch dahinter.
func _line_up() -> void:
	var indices := visible_slots()
	if indices.is_empty():
		return
	var chosen: Array[int] = []
	for i in indices:
		if selected[i]:
			chosen.append(i)
	player_order = DiceScoring.trigger_order(indices, shown_pit_values(), player_order, chosen)

# --- Fumble ----------------------------------------------------------------------

func _on_farkle(forgivable: bool, cause: String) -> Dictionary:
	var ids := run.charm_ids()
	if forgivable and CharmEffects.forgives_first_farkle(ids) and not chimney_sweep_used:
		chimney_sweep_used = true
		hand_note = "Schornsteinfeger"
		_resume_hand(false)
		return _result(false, true, REASON_CHIMNEY)
	if forgivable and run.deal_anchor_active() and not anchor_clause_used:
		anchor_clause_used = true
		hand_note = "Ankerklausel"
		_resume_hand(false)
		return _result(false, true, REASON_ANCHOR_CLAUSE)
	if CharmEffects.farkle_keeps_high_die(ids) and remaining_in_pool() > 0:
		_keep_highest_die_and_continue()
		return _result(false, true, REASON_PATCHWORK)
	hand_note = ""
	farkled = true
	run.note_fumble(_volcanic_in_pit())
	var lost := run.fumble_charm_loss()
	if lost >= 0:
		run.destroy_charm(lost)
	run.scar_fumble_dice(active, faces)
	momentum_streak = 0
	first_hand_after_farkle = true
	var shard_income := CharmEffects.farkle_shard_income(active.size(), ids)
	if shard_income > 0:
		run.add_money(shard_income)
	if CharmEffects.farkle_doubles_points(ids) and hand_total > 0:
		hand_total *= 2
	if CharmEffects.has_phoenix(ids) and not phoenix_used:
		phoenix_used = true
		round_pool.append_array(active)
	else:
		_discard_pit()
	var consolation := run.farkle_consolation()
	if consolation > 0:
		run.add_money(consolation)
	if _round_should_end():
		_ended = true
	else:
		var income := CharmEffects.farkle_survival_income(ids)
		if income > 0:
			run.add_money(income)
		_start_new_hand()
	return _result(true, false, cause)

## Flickenteppich: nur der höchste Würfel bleibt gehalten, die Hand läuft weiter.
func _keep_highest_die_and_continue() -> void:
	_clear_selection()
	var all: Array[int] = []
	for i in SLOT_COUNT:
		all.append(i)
	var best := CharmEffects.target_die(shown_pit_values(), all, true)
	if best >= 0:
		selected[best] = true
	_line_up()
	has_rolled = true
	last_throw_was_reroll = false
	hand_note = "Flickenteppich"

func _volcanic_in_pit() -> bool:
	for i in SLOT_COUNT:
		if slot_defs[i] != null and lying[i] and slot_defs[i].essence_id == Essence.VOLCANIC_LIGHTNING:
			return true
	return false

func _discard_kind(def: DieDefinition, face: int) -> void:
	discarded.append(def)
	discarded_faces.append(face)

## _discard_pit: JEDER Eintrag von active, auch ein schon verborgener.
func _discard_pit() -> void:
	for i in active.size():
		_discard_kind(active[i], faces[i] if i < faces.size() else -1)
		if i < SLOT_COUNT:
			lying[i] = false

# --- Auswahl und Vorschau ----------------------------------------------------------

## Was _auto_select_best_combo vorschlägt: die beste Kombination der liegenden Würfel.
func best_selection() -> Array[int]:
	return _combination_in(visible_slots())["participating"]

## Kombination und Punkte einer Auswahl, ohne zu buchen.
func preview(slots: Array[int]) -> Dictionary:
	var saved := selected.duplicate()
	for i in SLOT_COUNT:
		selected[i] = lying[i] and slots.has(i)
	var out := {}
	var hand_slots := _hand_slots()
	if not hand_slots.is_empty():
		var ids := run.charm_ids()
		var materials := rolled_materials()
		var sel_values: Array[int] = []
		var sel_materials: Array[String] = []
		for s in hand_slots:
			sel_values.append(values[s])
			sel_materials.append(materials[s])
		var ctx := score_ctx_for(hand_slots)
		var hand := DiceScoring.best_hand(sel_values, ids, hands_taken == 0, sel_materials, run.scoring_parts(), ctx)
		var key := String(hand["key"])
		out = {"key": key, "slots": hand_slots, "total": 0}
		if key != DiceScoring.NO_HAND:
			var breakdown := ScoreBreakdown.build(key, sel_values, ids, hands_taken == 0, sel_materials, run.scoring_parts(), ctx)
			out["total"] = int(breakdown["total"])
			out["breakdown"] = breakdown
	selected.assign(saved)
	return out

func visible_slots() -> Array[int]:
	var slots: Array[int] = []
	for i in SLOT_COUNT:
		if lying[i]:
			slots.append(i)
	return slots

func _scoring_slots() -> Array[int]:
	var slots: Array[int] = []
	for i in SLOT_COUNT:
		if selected[i] and lying[i]:
			slots.append(i)
	return slots

## _hand_slots: Vollzähler und Nebenschluss werten die ganze Grube, Krypton zählt immer mit.
func _hand_slots() -> Array[int]:
	if run.charm_ids().has(Charm.FULL_COUNTER):
		return visible_slots()
	var slots := _scoring_slots()
	if _shunt_widens(slots):
		return visible_slots()
	var sets := _effective_essence_sets()
	if sets.is_empty():
		return slots
	var widened: Array[int] = []
	for i in SLOT_COUNT:
		if slots.has(i):
			widened.append(i)
		elif lying[i] and EssenceEffects.always_scored_of(sets, i):
			widened.append(i)
	return widened

func _hand_scores() -> bool:
	var slots := _hand_slots()
	if slots.is_empty():
		return false
	return String(_hand_of(slots)["key"]) != DiceScoring.NO_HAND

func _hand_of(slots: Array[int]) -> Dictionary:
	var materials := rolled_materials()
	var sel_values: Array[int] = []
	var chosen: Array[String] = []
	for s in slots:
		sel_values.append(values[s])
		chosen.append(materials[s])
	return DiceScoring.best_hand(sel_values, run.charm_ids(), hands_taken == 0, chosen,
		run.scoring_parts(), score_ctx_for(slots))

func _shunt_widens(slots: Array[int]) -> bool:
	if slots.is_empty():
		return false
	var shunted := ComboPartEffects.shunted_keys(run.scoring_parts(), run.throttled_combos, run.energy)
	if shunted.is_empty():
		return false
	return shunted.has(String(_hand_of(slots)["key"]))

func _combination_in(slots: Array[int]) -> Dictionary:
	var result: Array[int] = []
	if slots.is_empty():
		return {"key": "", "participating": result}
	var ids := run.charm_ids()
	var materials := rolled_materials()
	var sel_values: Array[int] = []
	var sel_materials: Array[String] = []
	for s in slots:
		sel_values.append(values[s])
		sel_materials.append(materials[s])
	var ctx := score_ctx_for(slots)
	var hand := DiceScoring.best_hand(sel_values, ids, hands_taken == 0, sel_materials, run.scoring_parts(), ctx)
	for p in DiceScoring.participating_indices(hand["key"], sel_values, ids, ctx):
		result.append(slots[p])
	return {"key": hand["key"], "participating": result}

# --- Nehmen ----------------------------------------------------------------------

## Der ganze Rumpf von _on_take_button_pressed samt den Buchungen der Zähl-Animation.
## Ergebnis {key, total, breakdown, slots}; leer, wenn die Auswahl nichts wertet.
func take(slots: Array[int]) -> Dictionary:
	if not has_rolled or round_over():
		return {}
	for i in SLOT_COUNT:
		selected[i] = lying[i] and slots.has(i)
	_line_up()
	if not _hand_scores():
		return {}
	var hand_slots := _hand_slots()
	var ids := run.charm_ids()
	var materials := rolled_materials()
	var sel_values: Array[int] = []
	var sel_materials: Array[String] = []
	for s in hand_slots:
		sel_values.append(values[s])
		sel_materials.append(materials[s])
	var sel_ctx := score_ctx_for(hand_slots)
	var hand := DiceScoring.best_hand(sel_values, ids, hands_taken == 0, sel_materials, run.scoring_parts(), sel_ctx)
	var key := String(hand["key"])
	var sel_shape := DiceScoring.hand_shape(key, sel_values, ids, sel_ctx)
	var sel_participating: Array[int] = sel_shape["participating"]
	var sel_scored: Array[int] = sel_shape["scored"]
	var sel_order: Array[int] = sel_shape["order"]
	var breakdown := ScoreBreakdown.build(key, sel_values, ids, hands_taken == 0, sel_materials, run.scoring_parts(), sel_ctx)
	var sel_defs: Array[DieDefinition] = []
	var sel_faces: Array[int] = []
	for s in hand_slots:
		sel_defs.append(slot_defs[s])
		sel_faces.append(faces[s])
	ScoreBreakdown.attach_activation_money(breakdown, MaterialEffects.plan_activation_money(
		sel_defs, sel_faces, sel_materials, sel_scored, ids,
		int(sel_shape["echo_slot"]), DiceScoring.essence_sets_in(sel_ctx), sel_order,
		run.is_boss_round(), hands_taken, sel_participating, run.chain_chip(key)))
	_remap_breakdown_to_slots(breakdown, hand_slots)
	var scored_slots: Array[int] = []
	for p in sel_scored:
		scored_slots.append(hand_slots[p])
	var take_parts := run.chain_chip(key)
	run.book_combo_scored(key)
	run.book_part_energy(key)
	hands_taken += 1
	var new_total: int = hand_total + int(breakdown["total"])
	var hand_fee := run.hand_fee()
	if hand_fee > 0:
		run.add_money(-mini(hand_fee, run.money))
	var hand_wage := run.hand_wage()
	if hand_wage > 0:
		run.add_money(hand_wage)
	run.tax_side_bets(hand_slots.size())
	_book_take_ceremony(breakdown, key)
	hand_total = new_total
	best_combo_rank = maxi(best_combo_rank, SideBet.combo_rank(key))
	best_hand_score = maxi(best_hand_score, int(breakdown["total"]))
	var participating: Array[int] = scored_slots.duplicate()
	var combination: Array[int] = []
	for p in sel_participating:
		combination.append(hand_slots[p])
	_note_hand_for_side_bets(key, int(breakdown["total"]), hand_slots.size(),
		CharmEffects.transform_values(sel_values, ids), sel_scored)
	var echo_sel: int = sel_shape["echo_slot"]
	var echo_slot := hand_slots[echo_sel] if echo_sel >= 0 else -1
	var take_order := DiceScoring.trigger_order(participating, shown_pit_values(), player_order, combination)
	var report := MaterialEffects.apply_take_effects(active, faces, materials, participating,
		ids, echo_slot, _effective_essence_sets(), take_order,
		run.is_boss_round(), visible_slots(),
		hands_taken - 1, run.round_bare_dice, discarded, combination,
		run.clause_face_growth(), take_parts)
	run.note_dice_scored(active, participating)
	run.note_bare_dice(report.bare_dice)
	run.note_phosphor_stores(active, breakdown)
	run.note_hand_counters(breakdown)
	run.apply_glaze_brush(active, faces, participating)
	if report.energy > 0:
		run.add_energy(report.energy)
	var energy_spent := int(breakdown.get("energy_spent", 0))
	if energy_spent > 0:
		run.spend_energy(energy_spent)
	if report.copper_energy > 0:
		run.book_copper_energy(report.copper_energy)
	var take_money := report.money
	if not report.grown.is_empty() or not report.shrunk.is_empty() or report.discard_grown:
		run.note_pool_changed()
	run.apply_midas_glove(active, faces, participating)
	var handshake_slot: int = take_order[0] if not take_order.is_empty() else -1
	if handshake_slot >= 0 and handshake_slot < active.size():
		run.apply_golden_handshake(active[handshake_slot], int(breakdown["total"]))
	take_money += CharmEffects.rag_collector_income(values, run.lumpensammler_value, ids)
	take_money += CharmEffects.jackpot_income(ids, int(breakdown["total"]),
		run.effective_goal(), hands_taken == 1)
	if take_money > 0:
		run.add_money(take_money)
	if CharmEffects.gold_rush_applies(ids, participating.size(), hands_taken == 1):
		var rush := CharmEffects.gold_rush_income(run.money)
		if rush > 0:
			run.add_money(rush)
	momentum_streak += 1
	first_hand_after_farkle = false
	taken_dice += SLOT_COUNT  # scene_root zählt dice.count(), nicht die Hand
	pendulum_acc = maxi(0, pendulum_acc - SLOT_COUNT)
	full_reroll_stacks = 0
	run.note_hand_taken(key)
	if CharmEffects.recycles_first_hand(ids) and not recycling_used:
		recycling_used = true
		round_pool.append_array(active)
	_discard_pit()
	if _round_should_end():
		_ended = true
	else:
		_start_new_hand()
	return {"key": key, "total": int(breakdown["total"]), "breakdown": breakdown, "slots": hand_slots}

## Was _play_take_animation bucht, in Schritt-Reihenfolge: je Würfel-Schritt Abzocke,
## Straßenmusiker und Zündungs-Geld; je Charm-Schritt Schutzgeld, Rampenlicht, Trinkgeld.
func _book_take_ceremony(breakdown: Dictionary, key: String) -> void:
	var ids := run.charm_ids()
	var musicians := ids.count(Charm.STREET_MUSICIAN)
	var die_fee := run.scored_die_fee()
	for step: Dictionary in breakdown["die_steps"]:
		if die_fee > 0:
			run.add_money(-mini(die_fee, run.money))
		for _c in musicians:
			run.add_money(1)
		var money := _die_step_money(step)
		if money > 0:
			run.add_money(money)
	for step: Dictionary in breakdown["charm_steps"]:
		var fee := int(step.get("fee", 0))
		if fee > 0:
			run.add_money(-mini(fee, run.money))
		if step.get("spotlight", false):
			run.claim_spotlight(key)
			continue
		if step.has("pulses") and not step["pulses"].is_empty():
			continue
		if float(step.get("crit_x", 1.0)) > 1.0:
			var tip := int(step.get("tip_money", 0))
			if tip > 0:
				run.add_money(tip)
	run.claim_spotlight(key)  # Rampenlicht aus der Klausel

## Zündungs-Geld und Trinkgeld eines Würfel-Schritts (Zündungen, Glieder, Kehrseite).
func _die_step_money(step: Dictionary) -> int:
	var total := 0
	for group: Dictionary in step["die_triggers"]:
		for pulse: Dictionary in group["firings"]:
			total += _pulse_money(pulse)
		for pulse: Dictionary in group["links"]:
			total += _pulse_money(pulse)
	for pulse: Dictionary in step.get("det_links", []):
		total += _pulse_money(pulse)
	return total

func _pulse_money(pulse: Dictionary) -> int:
	var total := int(pulse.get("money", 0))
	for crit: Dictionary in pulse.get("crit_steps", []):
		total += int(crit.get("tip_money", 0))
	return total

func _remap_breakdown_to_slots(breakdown: Dictionary, slots: Array[int]) -> void:
	var mapped_eyes: Array[int] = []
	for idx: int in breakdown["eye_slots"]:
		mapped_eyes.append(slots[idx])
	breakdown["eye_slots"] = mapped_eyes
	var mapped_part: Array[int] = []
	for idx: int in breakdown["participating"]:
		mapped_part.append(slots[idx])
	breakdown["participating"] = mapped_part
	for step: Dictionary in breakdown["die_steps"]:
		step["slot"] = slots[step["slot"]]
		for group: Dictionary in step["die_triggers"]:
			for firing: Dictionary in group["firings"]:
				if not firing.has("miasma_recipients"):
					continue
				var mapped: Array[int] = []
				for idx: int in firing["miasma_recipients"]:
					mapped.append(slots[idx])
				firing["miasma_recipients"] = mapped
	for step: Dictionary in breakdown["charm_steps"]:
		if step.has("pulses"):
			for pulse: Dictionary in step["pulses"]:
				pulse["slot"] = slots[int(pulse["slot"])]

func _note_hand_for_side_bets(combo_key: String, score: int, hand_dice: int,
		shown: Array[int], scored: Array[int]) -> void:
	if hands_taken == 1:
		first_hand_score = score
	if combo_keys.has(combo_key):
		combo_repeated = true
	combo_keys[combo_key] = true
	max_hand_dice = maxi(max_hand_dice, hand_dice)
	min_hand_dice = mini(min_hand_dice, hand_dice)
	if _is_high_dice_hand(shown, scored):
		high_hand = true

func _is_high_dice_hand(shown: Array[int], scored: Array[int]) -> bool:
	if scored.size() < SideBet.HIGH_DICE_MIN:
		return false
	for i in scored:
		if i < 0 or i >= shown.size() or shown[i] < SideBet.HIGH_DICE_EYES:
			return false
	return true

## Die Rundenbilanz der Nebenwetten (scene_root._side_bet_stats).
func side_bet_stats() -> Dictionary:
	return {
		"best_combo_rank": best_combo_rank,
		"best_hand_score": best_hand_score,
		"first_hand_score": first_hand_score,
		"dice_taken": taken_dice,
		"farkled": farkled,
		"stages_cleared": run.stages_cleared(hand_total),
		"distinct_combos": combo_keys.size(),
		"hands_taken": hands_taken,
		"combo_repeated": combo_repeated,
		"high_hand": high_hand,
		"max_hand_dice": max_hand_dice,
		"min_hand_dice": min_hand_dice,
	}

# --- Rundenende ------------------------------------------------------------------

## _on_round_complete bis vor den Laden. Ruft NICHT advance_round - das tut scene_root
## erst beim Schließen des Ladens (_on_shop_closed).
func finish_round() -> Dictionary:
	if _finished:
		return {}
	_finished = true
	var money_before := run.money
	var energy_before := run.energy
	var stages := run.stages_cleared(hand_total)
	var reward_dice: Array[DieDefinition] = []
	if stages < 1:
		return {"won": false, "stages": stages, "money": 0, "energy": 0, "reward_dice": reward_dice}
	if not run.active_side_bets.is_empty():
		var stats := side_bet_stats()
		stats["cleared"] = true
		run.resolve_side_bets(stats)
		run.last_side_bet_refund = {}
	var ids := run.charm_ids()
	var factor := run.round_payout_factor()
	var base_blind := roundi(MONEY_PER_ROUND_CLEAR * factor)
	var per_die := 0
	if run.unused_dice_pay():
		per_die = roundi((MONEY_PER_UNUSED_DIE + CharmEffects.unused_die_bonus(ids)
			+ run.deal_unused_die_bonus()) * factor)
	var leftover := unused_dice()
	var souls: Array[String] = []
	for def in leftover:
		souls.append(def.essence_id)
	var per_die_row := EssenceEffects.leftover_die_payouts(souls, per_die, ids)
	run.apply_jewelry_box(leftover)
	run.apply_encore(stages)
	var split := run.energy_split(stages)
	var interest := run.interest_income()
	var exchange := run.exchange_income()
	# _play_round_clear_payout
	run.add_money(base_blind + interest + exchange)
	_book_bank_discharge(base_blind, int(split["stored"]), stages)
	for i in leftover.size():
		run.add_money(per_die_row[i] if i < per_die_row.size() else 0)
	_book_round_end_charms(ids, stages)
	if ids.has(Charm.OLD_PENNY):
		run.old_penny_payouts += 1
	if run.is_boss_round():
		run.settle_block_deals()
		reward_dice = run.grant_stress_reward()
	return {"won": true, "stages": stages, "money": run.money - money_before,
		"energy": run.energy - energy_before, "reward_dice": reward_dice}

## _play_bank_discharge: je Stufe (oberste zuerst) erst Energie, der Rest bar, dazu die Goldader.
func _book_bank_discharge(base_blind: int, stored: int, comets: int) -> void:
	if comets <= 0:
		return
	var per_stage := maxi(1, run.energy_per_stage())
	var vein := run.gold_vein_income()
	var minted := 0
	for _k in range(comets, 0, -1):
		var energys := clampi(stored - minted, 0, per_stage)
		var cash := per_stage - energys
		if energys > 0:
			run.add_energy(energys)
		if cash > 0:
			run.add_money(base_blind * cash)
		minted += per_stage
		if vein > 0:
			run.add_money(vein)

## _play_round_end_charm_ceremony: strikt in Dock-Reihenfolge, Beträge einmal vorab.
func _book_round_end_charms(ids: Array[String], stages: int) -> void:
	var amounts := {}
	for entry in CharmEffects.round_end_income_entries(run.money, stages, ids,
			run.old_penny_payouts, run.owned_packs.size(), run.farkle_count):
		amounts[int(entry["charm_index"])] = int(entry["amount"])
	for j in ids.size():
		match ids[j]:
			Charm.INTEREST_PENNY, Charm.HIGH_FLYER, Charm.OLD_PENNY, Charm.EMERGENCY_FUND, \
					Charm.DEPOSIT_SHELF, Charm.FUMBLE_PENSION:
				if amounts.has(j):
					run.add_money(amounts[j])
			Charm.STAMP_MACHINE:
				for i in GameRun.STAMP_PACKS:
					run.grant_pack(run.roll_stamp_pack())
			Charm.DYNAMO:
				var count := CharmEffects.round_end_energy_at(j, ids)
				if count > 0:
					run.add_energy(count)

## Die übrigen Würfel der Runde: ungezogener Stapel, dann die liegende Grube in Reihen-Ordnung.
func unused_dice() -> Array[DieDefinition]:
	var out: Array[DieDefinition] = []
	out.assign(round_pool.slice(next_draw_index, round_pool.size()))
	var pit: Array[int] = []
	for i in player_order:
		if i < active.size() and lying[i] and not pit.has(i):
			pit.append(i)
	for i in SLOT_COUNT:
		if i < active.size() and lying[i] and not pit.has(i):
			pit.append(i)
	for i in pit:
		out.append(active[i])
	return out

## Der Pool der nächsten Runde wie _reorder_pool_from_pit: [Rest][Kurzarbeit][Ablage].
## Die Ablage-Reihen mischt das Spiel je Tray-Reihe - das fehlt hier (siehe Plan).
func pool_order_after_round() -> Array[DieDefinition]:
	var order: Array[DieDefinition] = []
	order.assign(round_pool.slice(next_draw_index, round_pool.size()))
	order.append_array(short_time_dice)
	order.append_array(discarded)
	return order

# --- Wertungs-Kontext (Ports von _score_ctx und seinen Helfern) -------------------

func rolled_materials() -> Array[String]:
	var materials: Array[String] = []
	for i in SLOT_COUNT:
		var face: int = faces[i]
		var def: DieDefinition = slot_defs[i]
		if face >= 0 and face < def.materials.size():
			materials.append(def.materials[face])
		else:
			materials.append("")
	return materials

func shown_pit_values() -> Array[int]:
	return DiceScoring.shown_values(values, run.charm_ids(),
		{DiceScoring.CTX_ESSENCE_SET: _effective_essence_sets()})

func _slot_runes() -> Dictionary:
	var out := {}
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def == null:
			continue
		var on_face := def.runes_on(faces[i])
		if not on_face.is_empty():
			out[i] = on_face
	return out

func _slot_essences() -> Dictionary:
	var essences := {}
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def != null and def.essence_id != "":
			essences[i] = def.essence_id
	return essences

func _phosphor_stores() -> Dictionary:
	var stores := {}
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def == null:
			continue
		var stored := run.phosphor_store(def)
		if stored > 0:
			stores[i] = stored
	return stores

func _phosphor_mults() -> Dictionary:
	var stores := {}
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def == null:
			continue
		var stored := run.phosphor_mult(def)
		if stored > 0.0:
			stores[i] = stored
	return stores

func _discarded_essence_ids() -> Array[String]:
	var ids: Array[String] = []
	if not run.charm_ids().has(Charm.ALKAHEST):
		return ids
	for def in discarded:
		if def != null and def.essence_id != "" and not ids.has(def.essence_id):
			ids.append(def.essence_id)
	return ids

func _effective_essence_sets() -> Dictionary:
	return EssenceEffects.effective_sets(_slot_essences(), _discarded_essence_ids())

func _link_map(essence: bool) -> Dictionary:
	var links := {}
	var sets := _effective_essence_sets()
	var ids := run.charm_ids()
	for i in SLOT_COUNT:
		var face: int = faces[i]
		var def: DieDefinition = slot_defs[i]
		if face < 0 or def == null:
			continue
		var essence_ids := EssenceEffects.set_at(sets, i)
		var rune_ids := def.runes_on(face)
		var chain: Array[int] = EssenceEffects.link_faces(def, face, rune_ids)
		if essence:
			chain = EssenceEffects.essence_link_faces(def, face, essence_ids)
		if chain.is_empty():
			continue
		var entries: Array[Dictionary] = []
		for link_face in chain:
			var material: String = def.materials[link_face] if link_face < def.materials.size() else ""
			var level := MaterialEffects.face_level(def, link_face)
			var running: int = def.faces[link_face]
			var fires := 1 if essence else EssenceEffects.det_link_fire_count(face, link_face, rune_ids, ids)
			for _s in fires:
				entries.append({
					"face": link_face,
					"value": running,
					"material": material,
					"level": EssenceEffects.boosted_level(level, essence_ids),
					"raw_level": level,
				})
				running = MaterialEffects.mutate_link_value_once(running, material, ids,
					level, essence_ids, run.clause_face_growth())
		links[i] = entries
	return links

func _material_levels() -> Dictionary:
	var levels := {}
	var sets := _effective_essence_sets()
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def == null:
			continue
		var eye_sum := 0
		for value in def.faces:
			eye_sum += value
		levels[i] = {
			"level": EssenceEffects.boosted_level(
				MaterialEffects.face_level(def, faces[i]), EssenceEffects.set_at(sets, i)),
			"eye_sum": eye_sum,
		}
	return levels

func score_ctx() -> Dictionary:
	return {
		CharmEffects.CTX_PENDULUM: pendulum_acc,
		CharmEffects.CTX_FULL_REROLLS: full_reroll_stacks,
		CharmEffects.CTX_STREAK: momentum_streak,
		CharmEffects.CTX_POOL_EMPTY: remaining_in_pool() <= 0,
		CharmEffects.CTX_AFTER_FARKLE: first_hand_after_farkle,
		CharmEffects.CTX_FARKLE_STACKS: run.farkle_count,
		CharmEffects.CTX_LATE_SLOTS: _late_slots(),
		DiceScoring.CTX_PLAYER_ORDER: player_order.duplicate(),
		CharmEffects.CTX_SPOTLIGHT: "" if run.spotlight_claimed_this_round else run.spotlight_combo,
		DiceScoring.CTX_COMBO_GROWTH: run.combo_growth,
		DiceScoring.CTX_THROTTLED: run.throttled_combos,
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(run.scoring_parts(), run.throttled_combos, run.energy),
		DiceScoring.CTX_PARITY: run.parity_filter(),
		DiceScoring.CTX_DET_LINKS: _link_map(false),
		DiceScoring.CTX_ESSENCE_LINKS: _link_map(true),
		DiceScoring.CTX_MATERIAL_LEVELS: _material_levels(),
		DiceScoring.CTX_ESSENCES: _slot_essences(),
		DiceScoring.CTX_EQUAL_FACES: _equal_face_values(),
		DiceScoring.CTX_ESSENCE_SET: _effective_essence_sets(),
		DiceScoring.CTX_RUNES: _slot_runes(),
		DiceScoring.CTX_STRESS: run.is_boss_round(),
		DiceScoring.CTX_CLAUSE_GROWTH: run.clause_face_growth(),
		DiceScoring.CTX_SLOW_START: run.slow_start_active(),
		DiceScoring.CTX_PHOSPHOR_STORE: _phosphor_stores(),
		DiceScoring.CTX_PHOSPHOR_MULT: _phosphor_mults(),
		DiceScoring.CTX_ROUND_TRIGGERS: run.round_trigger_count,
		DiceScoring.CTX_ROUND_CRITS: run.round_crit_count,
		DiceScoring.CTX_ENERGY: run.energy,
		DiceScoring.CTX_ROUND: run.round_number,
		DiceScoring.CTX_CHARM_SLOTS: run.charm_capacity(),
		DiceScoring.CTX_HANDS_TAKEN: hands_taken,
		DiceScoring.CTX_FUMBLES: run.round_fumbles,
		DiceScoring.CTX_ASH_FUMBLES: run.ash_fumbles,
		DiceScoring.CTX_DISCARD_SOULS: _discard_souls(),
		DiceScoring.CTX_DISCARD_VALUES: _discard_values(),
		DiceScoring.CTX_FIRST_SCORING: _first_scoring_flags(),
		DiceScoring.CTX_POOL_MATERIALS: _pool_material_faces(),
	}

func _pool_material_faces() -> int:
	var count := 0
	for def: DieDefinition in run.owned_pool:
		if def == null:
			continue
		for material in def.materials:
			if material != "":
				count += 1
	return count

func _discard_souls() -> int:
	var souls := 0
	for def in discarded:
		if def != null and def.essence_id != "":
			souls += 1
	return souls

func _discard_values() -> Array[int]:
	var out: Array[int] = []
	for i in discarded.size():
		var def: DieDefinition = discarded[i]
		var face: int = discarded_faces[i] if i < discarded_faces.size() else -1
		if def == null or face < 0 or face >= def.faces.size():
			continue
		out.append(def.faces[face])
	return out

func _equal_face_values() -> Dictionary:
	var uniform := {}
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def == null or def.faces.is_empty():
			continue
		var value: int = def.faces[0]
		var same := true
		for face in def.faces:
			if face != value:
				same = false
				break
		if same and value > 0:
			uniform[i] = value
	return uniform

func _first_scoring_flags() -> Dictionary:
	var flags := {}
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def != null and run.first_scoring(def):
			flags[i] = true
	return flags

## score_ctx auf einen Auswahl-Teilwurf umgeschlüsselt (_score_ctx_for_slots).
func score_ctx_for(slots: Array[int]) -> Dictionary:
	var ctx := score_ctx()
	var to_filtered := {}
	for k in slots.size():
		to_filtered[slots[k]] = k
	var mapped_late: Array = []
	for s in ctx.get(CharmEffects.CTX_LATE_SLOTS, []):
		if to_filtered.has(s):
			mapped_late.append(to_filtered[s])
	ctx[CharmEffects.CTX_LATE_SLOTS] = mapped_late
	var mapped_order: Array = []
	for s in ctx.get(DiceScoring.CTX_PLAYER_ORDER, []):
		if to_filtered.has(s):
			mapped_order.append(to_filtered[s])
	ctx[DiceScoring.CTX_PLAYER_ORDER] = mapped_order
	for link_key in [DiceScoring.CTX_DET_LINKS, DiceScoring.CTX_ESSENCE_LINKS]:
		var mapped_links := {}
		var links: Dictionary = ctx.get(link_key, {})
		for s in links:
			if to_filtered.has(s):
				mapped_links[to_filtered[s]] = links[s]
		ctx[link_key] = mapped_links
	var mapped_levels := {}
	var levels: Dictionary = ctx.get(DiceScoring.CTX_MATERIAL_LEVELS, {})
	for s in levels:
		if to_filtered.has(s):
			mapped_levels[to_filtered[s]] = levels[s]
	ctx[DiceScoring.CTX_MATERIAL_LEVELS] = mapped_levels
	for essence_key in [DiceScoring.CTX_ESSENCES, DiceScoring.CTX_ESSENCE_SET, DiceScoring.CTX_RUNES,
			DiceScoring.CTX_PHOSPHOR_STORE, DiceScoring.CTX_PHOSPHOR_MULT,
			DiceScoring.CTX_FIRST_SCORING, DiceScoring.CTX_EQUAL_FACES]:
		var mapped := {}
		var source: Dictionary = ctx.get(essence_key, {})
		for slot in source:
			if to_filtered.has(slot):
				mapped[to_filtered[slot]] = source[slot]
		ctx[essence_key] = mapped
	return ctx

## Slots aus den letzten 6 Stapel-Positionen (Bodensatz).
func _late_slots() -> Array:
	var late: Array = []
	var threshold := round_pool.size() - 6
	for i in slot_draw_positions.size():
		if slot_draw_positions[i] >= threshold:
			late.append(i)
	return late
