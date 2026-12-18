class_name RoundEngine
extends RefCounted

## Die Hand- und Runden-Regeln ohne Tisch: Wurf, Neuwurf, Fumble, Nehmen, Rundenende.
## Spiegelt scene_root (Tabelle in docs/plan_balance_simulator.md) - wer dort eine
## Buchung der Hand ändert, zieht sie hier nach. Der Wurf ist ein Zufalls-Index je Würfel.
##
## Expansions, dieselbe Folge wie in scene_root:
## - Rundenbeginn: apply_round_start_charms bucht das Rig (run.rig_round_begin), danach Ansage
##   (run.announce) solange run.call_pending(); Monochrom über run.choose_monochrome.
## - Hand: run.begin_hand() → Wurf landet → run.note_throw(pit) → Fumble-Prüfung (ctx mit
##   run.rig_score_ctx(), Vergleich sicher) → Anker, Löschgas, Ankerklausel, Flickenteppich →
##   run.resolve_failed_reroll(...): undo/rollback stellt den Tisch zurück, fumble ist gebucht.
## - Undo von Hand: run.undo_reroll(), dann den Tisch zurückstellen.
## - Nehmen: run.roll_hand_chance → ctx[CTX_RIG_PLAN] → Schrittliste, Zündungs-Geld (rig der
##   Schrittliste) → remap → apply_take_effects(..., breakdown.rig) → run.note_take(...).
## - Rundenende: run.round_end_rig_income(ungeworfene Blöcke), dann die Topf-Entscheidung
##   (open_pot_decision bzw. grant_boss_reward) → take_pot / keep_pot vor dem Laden.

const HAND_SIZE := GameRun.BLOCK_SIZE
## Einmal für den geschafften Blind.
const MONEY_PER_ROUND_CLEAR := 5
const MONEY_PER_UNUSED_DIE := 1  # je noch nicht gezogenem Würfel im Rundenpool
## Platzhalter für "noch keine Hand genommen" (Vollgriff prüft das Minimum).
const NO_HAND_DICE := 99
## DiceController.count(): die Grube hat immer sechs Plätze, auch bei kleinerer Hand.
const SLOT_COUNT := 6

const REASON_NONE := ""
const REASON_REROLL := "reroll"  # Neuwurf ohne Verbesserung
const REASON_ANCHOR := "anchor"
const REASON_SMOTHER := "smother"
const REASON_PATCHWORK := "patchwork"

var run: GameRun

# --- Zustand der Runde (Namen wie in scene_root) ---
var round_pool: Array[DieDefinition] = []  # round_pool_kinds
var next_draw_index := 0
## Würfelzahl je Block des Stapels; eine Hand spielt genau einen Block.
var block_sizes: Array[int] = []
var next_block := 0
var active: Array[DieDefinition] = []  # active_kinds
## Je Grubenplatz die Def (gepolstert wie DiceController.set_slot_defs).
var slot_defs: Array[DieDefinition] = []
var faces: Array[int] = []  # dice.face_indices
var values: Array[int] = []  # dice.values
var lying: Array[bool] = []  # dice.roots[i].visible
var selected: Array[bool] = []  # dice.selected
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
var phoenix_used := false
var recycling_used := false
var patchwork_used := false  # je Hand
var smother_used := false  # je Hand
## Die Reihe der Grube - die Aufreihung schreibt sie, wie in scene_root._line_up_settled_dice.
var player_order: Array[int] = []
var taken_dice := 0
var round_committed := false
## Ein Boss-Angebot liegt: der Aufrufer nimmt an (accept_boss) oder schiebt auf (postpone_boss).
var boss_pending := false
## Was run.note_take beim letzten Nehmen gebucht hat.
var last_take_rig: Dictionary = {}
## Geld der Expansions am letzten Rundenende (run.round_end_rig_income).
var last_rig_income: Array[Dictionary] = []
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
var _pre_essence_links := {}
var _pre_levels := {}
var _pre_phosphor := {}
var _pre_phosphor_mult := {}
var _pre_first_scoring := {}
var _pre_order: Array = []
var _pre_faces: Array[int] = []
var _pre_selected: Array[bool] = []
var _last_thrown: Array[int] = []
## Hot-Swap des letzten Wurfs (run.note_throw).
var last_swap: Dictionary = {}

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

## _start_new_round: Rundenzustand leeren, Stapel = Pool-Reihenfolge. Ohne Boss-Angebot
## greifen die Rundenbeginn-Wirkungen sofort, sonst erst mit accept_boss/postpone_boss.
func begin_round() -> void:
	round_committed = false
	hands_taken = 0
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
	boss_pending = run.boss_pending()
	if not boss_pending:
		run.apply_round_start_charms()
	next_draw_index = 0
	_load_blocks()
	hand_total = 0
	hand_note = ""
	_ended = false
	_finished = false
	_start_new_hand()

## _on_pool_changed vor dem Zurren: der Stapel IST der Pool.
func refresh_pool() -> void:
	if not round_committed and next_draw_index == 0:
		_load_blocks()

func _load_blocks() -> void:
	round_pool = []
	block_sizes = []
	next_block = 0
	for dice: Array in run.round_blocks():
		_append_block(dice)

func _append_block(dice: Array) -> void:
	round_pool.append_array(dice)
	block_sizes.append(dice.size())

## ANNEHMEN: die Boss-Runde beginnt.
func accept_boss() -> bool:
	if not boss_pending or not run.accept_boss():
		return false
	_start_decided_round()
	return true

## AUFSCHIEBEN: eine weitere normale Runde beginnt.
func postpone_boss() -> bool:
	if not boss_pending or not run.postpone_boss():
		return false
	_start_decided_round()
	return true

func _start_decided_round() -> void:
	boss_pending = false
	refresh_pool()
	_commit_round()
	run.apply_round_start_charms()

func _commit_round() -> void:
	round_committed = true

func _start_new_hand() -> void:
	has_rolled = false
	active = []
	rerolls_this_hand = 0
	patchwork_used = false
	smother_used = false
	run.begin_hand()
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

## Erster Wurf (keep leer): der nächste Block. Neuwurf: die nicht gehaltenen Würfel
## DESSELBEN Blocks rollen neu, gezogen wird nie. Ergebnis {fumble, forgiven, reason};
## leer, wenn nicht geworfen werden darf.
func throw(keep: Array[int] = []) -> Dictionary:
	if boss_pending or round_over():
		return {}
	if not has_rolled and remaining_in_pool() <= 0:
		return {}
	# Prognose: ohne Ansage fällt der erste Wurf der Runde nicht.
	if not has_rolled and run.call_pending():
		return {}
	var thrown: Array[int] = []
	if has_rolled:
		for i in active.size():
			if lying[i] and not keep.has(i):
				thrown.append(i)
		if thrown.is_empty():
			return {}
	refresh_pool()
	_commit_round()
	last_throw_was_reroll = has_rolled
	var declared_before := player_order.duplicate()
	var faces_before: Array[int] = faces.duplicate()
	var first_throw := not has_rolled
	player_order.clear()
	if not has_rolled:
		hand_note = ""
		active = []
		var size: int = block_sizes[next_block]
		next_block += 1
		for i in size:
			active.append(_draw_one())
			thrown.append(i)
		_set_slot_defs()
	else:
		for i in SLOT_COUNT:
			selected[i] = lying[i] and keep.has(i)
		_pre_values = values.duplicate()
		_pre_materials = rolled_materials()
		_pre_essences = _slot_essences()
		_pre_runes = _slot_runes()
		_pre_essence_links = _essence_link_map()
		_pre_levels = _material_levels()
		_pre_phosphor = _phosphor_stores()
		_pre_phosphor_mult = _phosphor_mults()
		_pre_first_scoring = _first_scoring_flags()
		_pre_order = declared_before
		_pre_faces = faces_before
		_pre_selected = selected.duplicate()
		rerolls_this_hand += 1
		pendulum_acc += 2 * thrown.size()
		if thrown.size() == active.size():
			full_reroll_stacks += 1
	for i in thrown:
		var def := slot_defs[i]
		faces[i] = randi() % def.faces.size()
		values[i] = def.faces[faces[i]]
		lying[i] = true
	_last_thrown = thrown
	var kept: Array[int] = []
	for i in SLOT_COUNT:
		if lying[i] and not thrown.has(i):
			kept.append(i)
	last_swap = run.note_throw({"defs": slot_defs, "faces_before": faces_before, "faces": faces,
		"thrown": thrown, "kept": kept, "first_throw": first_throw,
		"anchored": not first_throw and CharmEffects.anchor_saves(run.charm_ids(), rerolls_this_hand),
		"order": declared_before})
	# Hot-Swap kann die Seite der gehaltenen Würfel wachsen lassen.
	for i in SLOT_COUNT:
		if lying[i] and faces[i] >= 0:
			values[i] = slot_defs[i].faces[faces[i]]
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
		old_ctx[DiceScoring.CTX_ESSENCE_LINKS] = _pre_essence_links
		old_ctx[DiceScoring.CTX_MATERIAL_LEVELS] = _pre_levels
		old_ctx[DiceScoring.CTX_ESSENCES] = _pre_essences
		old_ctx[DiceScoring.CTX_ESSENCE_SET] = EssenceEffects.effective_sets(_pre_essences, discarded_essence_ids(run, discarded))
		old_ctx[DiceScoring.CTX_RUNES] = _pre_runes
		old_ctx[DiceScoring.CTX_PHOSPHOR_STORE] = _pre_phosphor
		old_ctx[DiceScoring.CTX_PHOSPHOR_MULT] = _pre_phosphor_mult
		old_ctx[DiceScoring.CTX_FIRST_SCORING] = _pre_first_scoring
		old_ctx[DiceScoring.CTX_PLAYER_ORDER] = _pre_order
		if not DiceScoring.is_strictly_better(values, _pre_values, run.charm_ids(), rolled_materials(),
				_pre_materials, run.scoring_parts(), score_ctx(), old_ctx, hands_taken == 0):
			if CharmEffects.anchor_saves(run.charm_ids(), rerolls_this_hand):
				hand_note = "Anker"
				_resume_hand(true)
				return _result(false, true, REASON_ANCHOR)
			if not smother_used and run.smother_slot(active, visible_slots()) >= 0:
				smother_used = true
				hand_note = "Löschgas"
				_resume_hand(true)
				return _result(false, true, REASON_SMOTHER)
			return _on_farkle(true, REASON_REROLL)
	_clear_selection()
	_auto_select_best_combo()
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

## Ein Fumble: der Flickenteppich rettet die Hand, sonst bucht GameRun.book_fumble alles
## (Punkte, Topf, Reihe, Zähler); hier bleiben nur Grube und Stapel. last_fumble = sein Beleg.
var last_fumble: Dictionary = {}

func _on_farkle(_forgivable: bool, cause: String) -> Dictionary:
	var ids := run.charm_ids()
	if CharmEffects.farkle_keeps_high_die(ids) and not patchwork_used:
		patchwork_used = true
		_keep_highest_die_and_continue()
		return _result(false, true, REASON_PATCHWORK)
	var thrown_eyes := 0
	for i in _last_thrown:
		thrown_eyes += values[i]
	var resolved := run.resolve_failed_reroll(_volcanic_in_pit(),
		{"dice": active, "faces": faces, "thrown_eyes": thrown_eyes})
	if String(resolved["kind"]) != "fumble":
		_restore_before_reroll()
		if bool(resolved["fork"]):
			_append_block(active)
		hand_note = "Rollback" if resolved["kind"] == "rollback" else "Undo"
		var saved := _result(false, true, String(resolved["kind"]))
		saved["rig"] = resolved
		return saved
	hand_note = ""
	farkled = true
	last_fumble = resolved
	var lost := int(last_fumble["charm_loss"])
	if lost >= 0:
		run.destroy_charm(lost)
	momentum_streak = 0
	first_hand_after_farkle = true
	if CharmEffects.has_phoenix(ids) and not phoenix_used:
		phoenix_used = true
		_append_block(active)
	else:
		_discard_pit()
	if _round_should_end():
		_ended = true
	else:
		var income := CharmEffects.farkle_survival_income(ids)
		if income > 0:
			run.add_money(income)
		_start_new_hand()
	var out := _result(true, false, cause)
	out["fumble_booking"] = last_fumble
	return out

## Rollback und Undo: Werte, Seiten und gehaltene Würfel wie VOR dem Neuwurf.
func _restore_before_reroll() -> void:
	values.assign(_pre_values)
	faces.assign(_pre_faces)
	selected.assign(_pre_selected)
	player_order = _pre_order.duplicate()
	for i in SLOT_COUNT:
		if lying[i] and faces[i] >= 0:
			values[i] = slot_defs[i].faces[faces[i]]
	has_rolled = true
	last_throw_was_reroll = false

## Undo von Hand (Firmware Undo): nimmt den letzten Neuwurf zurück. {} = nicht erlaubt.
func undo() -> Dictionary:
	if not has_rolled or round_over() or _pre_faces.is_empty():
		return {}
	var result := run.undo_reroll()
	if result.is_empty():
		return {}
	_restore_before_reroll()
	return result

## Prognose: die Ansage per Kombi-Chip (keys: 1 oder 3 Kombinationen).
func announce(keys: Array) -> bool:
	return run.announce(keys)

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

## Der ganze Rumpf von _on_take_button_pressed samt den Buchungen der Zähl-Animation; die
## erreichten Überladungen zahlen in den Topf, BEVOR die nächste Hand beginnt.
## Ergebnis {key, total, breakdown, slots, receipts}; leer, wenn die Auswahl nichts wertet.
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
	var plan := run.roll_hand_chance(key, sel_values, sel_materials, sel_ctx)
	if not plan.is_empty():
		sel_ctx[DiceScoring.CTX_RIG_PLAN] = plan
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
		run.is_boss_round(), hands_taken, sel_participating, run.chain_chip(key), breakdown.get("rig", {})))
	remap_breakdown_to_slots(breakdown, hand_slots)
	var scored_slots: Array[int] = []
	for p in sel_scored:
		scored_slots.append(hand_slots[p])
	var take_parts := run.chain_chip(key)
	run.book_combo_scored(key)
	run.book_part_energy(key)
	hands_taken += 1
	var old_total := hand_total
	var new_total: int = hand_total + int(breakdown["total"])
	run.tax_side_bets(hand_slots.size())
	_book_take_ceremony(breakdown, key)
	hand_total = new_total
	var receipts := run.pay_overcharge(old_total, new_total)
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
		0, take_parts, breakdown.get("rig", {}))
	run.note_dice_scored(active, participating)
	run.note_bare_dice(report.bare_dice)
	run.note_phosphor_stores(active, breakdown)
	run.note_hand_counters(breakdown)
	run.apply_glaze_brush(active, faces, participating)
	run.book_take_runes(report, key)
	last_take_rig = run.note_take(key, breakdown, active, faces)
	var energy_spent := int(breakdown.get("energy_spent", 0))
	if energy_spent > 0:
		run.spend_energy(energy_spent)
	if report.copper_energy > 0:
		run.book_copper_energy(report.copper_energy)
	var take_money := report.money
	if not report.grown.is_empty() or not report.shrunk.is_empty() or report.discard_grown:
		run.note_pool_changed()
	run.apply_midas_glove(active, faces, participating)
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
		_append_block(active)
	_discard_pit()
	if _round_should_end():
		_ended = true
	else:
		_start_new_hand()
	return {"key": key, "total": int(breakdown["total"]), "breakdown": breakdown, "slots": hand_slots,
		"receipts": receipts}

## Was _play_take_animation bucht, in Schritt-Reihenfolge: je Würfel-Schritt Straßenmusiker
## und Zündungs-Geld; je Charm-Schritt Schutzgeld, Rampenlicht, Trinkgeld.
func _book_take_ceremony(breakdown: Dictionary, key: String) -> void:
	var ids := run.charm_ids()
	var musicians := ids.count(Charm.STREET_MUSICIAN)
	for step: Dictionary in breakdown["die_steps"]:
		for _c in musicians:
			run.add_money(1)
		var money := _die_step_money(step)
		if money > 0:
			run.add_money(money)
	for step: Dictionary in breakdown["charm_steps"]:
		var fee := int(step.get("fee", 0))
		if fee > 0:
			run.add_money(-mini(fee, maxi(0, run.money)))
		if step.get("spotlight", false):
			run.claim_spotlight(key)
			continue
		if step.has("pulses") and not step["pulses"].is_empty():
			continue
		if float(step.get("crit_x", 1.0)) > 1.0:
			var tip := int(step.get("tip_money", 0))
			if tip > 0:
				run.add_money(tip)

## Zündungs-Geld und Trinkgeld eines Würfel-Schritts (Zündungen, Glieder).
func _die_step_money(step: Dictionary) -> int:
	var total := 0
	for group: Dictionary in step["die_triggers"]:
		for pulse: Dictionary in group["firings"]:
			total += _pulse_money(pulse)
		for pulse: Dictionary in group["links"]:
			total += _pulse_money(pulse)
	return total

func _pulse_money(pulse: Dictionary) -> int:
	var total := int(pulse.get("money", 0))
	for crit: Dictionary in pulse.get("crit_steps", []):
		total += int(crit.get("tip_money", 0))
	return total

## Rechnet die Indizes einer über den Auswahl-Teilwurf gebauten Schrittliste
## auf echte Würfel-Slots zurück - so leuchten die richtigen Würfel auf.
static func remap_breakdown_to_slots(breakdown: Dictionary, slots: Array[int]) -> void:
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
	var rig: Dictionary = breakdown.get("rig", {})
	if not rig.is_empty():
		breakdown["rig"] = remap_rig_info(rig, slots)

## Das "rig" der Schrittliste auf echte Slots (passed, extra, threads, install, Kette).
static func remap_rig_info(rig: Dictionary, slots: Array[int]) -> Dictionary:
	var out := rig.duplicate()
	for field in ["passed", "extra", "threads"]:
		out[field] = _remap_keys(rig.get(field, {}), slots)
	var install: Dictionary = rig.get("install", {})
	if not install.is_empty():
		out["install"] = {"slot": slots[int(install["slot"])], "rune": install["rune"]}
	var hits: Array = []
	for hit: Dictionary in rig.get("hits", []):
		var mapped := hit.duplicate()
		mapped["slot"] = slots[int(hit["slot"])]
		hits.append(mapped)
	out["hits"] = hits
	var chain: Dictionary = rig.get("chain", {})
	if not chain.is_empty():
		var mapped_chain := chain.duplicate()
		mapped_chain["extra"] = _remap_keys(chain.get("extra", {}), slots)
		mapped_chain["misses"] = _remap_keys(chain.get("misses", {}), slots)
		out["chain"] = mapped_chain
	return out

static func _remap_keys(source: Dictionary, slots: Array[int]) -> Dictionary:
	var out := {}
	for k in source:
		out[slots[int(k)]] = source[k]
	return out

func _note_hand_for_side_bets(combo_key: String, score: int, hand_dice: int,
		shown: Array[int], scored: Array[int]) -> void:
	if hands_taken == 1:
		first_hand_score = score
	if combo_keys.has(combo_key):
		combo_repeated = true
	combo_keys[combo_key] = true
	max_hand_dice = maxi(max_hand_dice, hand_dice)
	min_hand_dice = mini(min_hand_dice, hand_dice)
	if is_high_dice_hand(shown, scored):
		high_hand = true

## Oberklasse: mindestens HIGH_DICE_MIN gewertete Würfel, jeder mit HIGH_DICE_EYES+ Augen.
static func is_high_dice_hand(shown: Array[int], scored: Array[int]) -> bool:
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

## Die Topf-Entscheidung nach finish_round: {} = keine offen, sonst der Beleg von GameRun.
func take_pot() -> Dictionary:
	return run.take_pot()

func keep_pot() -> Dictionary:
	return run.keep_pot()

## _on_round_complete bis vor den Laden. Ruft NICHT advance_round - das tut scene_root
## erst beim Schließen des Ladens (_on_shop_closed). Ein Boss-Sieg zahlt den Topf als
## Überladung BOSS_POT_NUMBER + Aufschübe und bringt die Seelen-Karte; danach steht die
## Topf-Entscheidung (run.pot_decision_pending, selbst entschieden: pot_auto).
func finish_round() -> Dictionary:
	if _finished:
		return {}
	_finished = true
	var money_before := run.money
	var energy_before := run.energy
	var stages := run.stages_cleared(hand_total)
	if stages < 1:
		return {"won": false, "stages": stages, "money": 0, "energy": 0, "soul_card": null,
			"boss_receipt": {}, "run_won": false, "pot_auto": {}}
	if not run.active_side_bets.is_empty():
		var stats := side_bet_stats()
		stats["cleared"] = true
		run.resolve_side_bets(stats)
		run.last_side_bet_refund = {}
	var ids := run.charm_ids()
	var per_die := MONEY_PER_UNUSED_DIE + CharmEffects.unused_die_bonus(ids)
	var leftover := unused_dice()
	var souls: Array[String] = []
	for def in leftover:
		souls.append(def.essence_id)
	var per_die_row := EssenceEffects.leftover_die_payouts(souls, per_die, ids)
	run.apply_jewelry_box(leftover)
	run.apply_encore(stages)
	last_rig_income = run.round_end_rig_income(block_sizes.size() - next_block)
	# _play_round_clear_payout
	run.add_money(MONEY_PER_ROUND_CLEAR)
	for i in leftover.size():
		run.add_money(per_die_row[i] if i < per_die_row.size() else 0)
	_book_round_end_charms(ids, stages)
	if ids.has(Charm.OLD_PENNY):
		run.old_penny_payouts += 1
	var soul_card: Pack = null
	var boss_receipt := {}
	var pot_auto := {}
	if run.is_boss_round():
		var reward := run.grant_boss_reward()
		soul_card = reward.get("soul_card", null)
		boss_receipt = reward.get("receipt", {})
		pot_auto = reward.get("decision", {})
	else:
		pot_auto = run.open_pot_decision()
	return {"won": true, "stages": stages, "money": run.money - money_before,
		"energy": run.energy - energy_before, "soul_card": soul_card,
		"boss_receipt": boss_receipt, "run_won": run.run_won(), "pot_auto": pot_auto}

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

## Seelen der Würfel in der Ablage dieser Runde - nur mit dem Alkahest.
static func discarded_essence_ids(game_run: GameRun, pile: Array[DieDefinition]) -> Array[String]:
	var ids: Array[String] = []
	if not game_run.charm_ids().has(Charm.ALKAHEST):
		return ids
	for def in pile:
		if def != null and def.essence_id != "" and not ids.has(def.essence_id):
			ids.append(def.essence_id)
	return ids

func _effective_essence_sets() -> Dictionary:
	return EssenceEffects.effective_sets(_slot_essences(), discarded_essence_ids(run, discarded))

func _essence_link_map() -> Dictionary:
	var links := {}
	var sets := _effective_essence_sets()
	for i in SLOT_COUNT:
		var face: int = faces[i]
		var def: DieDefinition = slot_defs[i]
		if face < 0 or def == null:
			continue
		var essence_ids := EssenceEffects.set_at(sets, i)
		var chain: Array[int] = EssenceEffects.essence_link_faces(def, face, essence_ids)
		if chain.is_empty():
			continue
		var entries: Array[Dictionary] = []
		for link_face in chain:
			var material: String = def.materials[link_face] if link_face < def.materials.size() else ""
			var level := MaterialEffects.face_level(def, link_face)
			entries.append({
				"face": link_face,
				"value": def.faces[link_face],
				"material": material,
				"level": EssenceEffects.boosted_level(level, essence_ids),
				"raw_level": level,
				"runes": def.runes_on(link_face),
			})
		links[i] = entries
	return links

func _material_levels() -> Dictionary:
	var levels := {}
	var sets := _effective_essence_sets()
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def == null:
			continue
		levels[i] = {
			"level": EssenceEffects.boosted_level(
				MaterialEffects.face_level(def, faces[i]), EssenceEffects.set_at(sets, i)),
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
		DiceScoring.CTX_COMBO_GROWTH: run.scoring_combo_growth(),
		DiceScoring.CTX_THROTTLED: run.throttled_combos,
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(run.scoring_parts(), run.throttled_combos, run.energy),
		DiceScoring.CTX_PARITY: run.parity_filter(),
		DiceScoring.CTX_ESSENCE_LINKS: _essence_link_map(),
		DiceScoring.CTX_MATERIAL_LEVELS: _material_levels(),
		DiceScoring.CTX_ESSENCES: _slot_essences(),
		DiceScoring.CTX_EQUAL_FACES: equal_face_values(slot_defs, SLOT_COUNT),
		DiceScoring.CTX_ESSENCE_SET: _effective_essence_sets(),
		DiceScoring.CTX_RUNES: _slot_runes(),
		DiceScoring.CTX_BOSS: run.is_boss_round(),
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
		DiceScoring.CTX_DISCARD_SOULS: discard_souls(discarded),
		DiceScoring.CTX_DISCARD_VALUES: _discard_values(),
		DiceScoring.CTX_FIRST_SCORING: _first_scoring_flags(),
		DiceScoring.CTX_POOL_MATERIALS: run.pool_material_faces(),
	}.merged(run.rig_score_ctx())

## Beseelte Würfel in der Ablage (Flaschenregal) - gezählt wird der WÜRFEL.
static func discard_souls(pile: Array[DieDefinition]) -> int:
	var souls := 0
	for def in pile:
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

## Slot -> die Zahl, die auf ALLEN SECHS Seiten steht (Gleichschliff); aus der Def gelesen.
static func equal_face_values(defs: Array[DieDefinition], count: int) -> Dictionary:
	var uniform := {}
	for i in count:
		var def: DieDefinition = defs[i]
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
	var mapped_links := {}
	var links: Dictionary = ctx.get(DiceScoring.CTX_ESSENCE_LINKS, {})
	for s in links:
		if to_filtered.has(s):
			mapped_links[to_filtered[s]] = links[s]
	ctx[DiceScoring.CTX_ESSENCE_LINKS] = mapped_links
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

## Bodensatz: die Slots des LETZTEN Blocks.
func _late_slots() -> Array:
	var late: Array = []
	if remaining_in_pool() <= 0:
		for i in active.size():
			late.append(i)
	return late
