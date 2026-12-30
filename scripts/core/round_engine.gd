class_name RoundEngine
extends RefCounted

## Die Regeln einer Etappe ohne Tisch: Wurf, Neuwurf, Fumble, Nehmen, Zuteilen, Etappenende.
## Das Vorbild für scene_root: wer hier eine Buchung ändert, ändert sie dort. Der Wurf ist ein
## Zufalls-Index je Würfel.
##
## Ablauf: begin_stage → je Hand choose_block → throw (beliebig oft) → take(slots, bar) → mit der letzten
## Hand oder finish_stage() endet die Etappe → finish → take_pot → liegt run.offer aus: run.book_offer oder
## run.decline_offer → Laden.
##
## Expansions (geparkt): Etappenbeginn bucht das Rig (run.rig_round_begin), danach Ansage (run.announce)
## solange run.call_pending(). Hand: run.begin_hand() → run.note_throw(pit) → Fumble-Prüfung → Anker,
## Löschgas, run.forgive_fumble(...) → run.resolve_failed_reroll(...). Nehmen: run.roll_hand_chance →
## ctx[CTX_RIG_PLAN] → Schrittliste → remap → apply_take_effects(..., breakdown.rig) → run.note_take(...).

const HAND_SIZE := GameRun.BLOCK_SIZE
## DiceController.count(): die Grube hat immer sechs Plätze, auch bei kleinerer Hand.
const SLOT_COUNT := 6

const REASON_NONE := ""
const REASON_REROLL := "reroll"  # Neuwurf ohne Verbesserung
const REASON_ANCHOR := "anchor"
const REASON_SMOTHER := "smother"
## Sonst nennt reason, was den Fumble abfing (GameRun.fumble_shield).

var run: GameRun

# --- Zustand der Etappe (Namen wie in scene_root) ---
var active: Array[DieDefinition] = []  # active_kinds
## Je Grubenplatz die Def (gepolstert wie DiceController.set_slot_defs).
var slot_defs: Array[DieDefinition] = []
var faces: Array[int] = []  # dice.face_indices
var values: Array[int] = []  # dice.values
var lying: Array[bool] = []  # dice.roots[i].visible
var selected: Array[bool] = []  # dice.selected
## Ablage: die Würfel aller Blöcke, die in der Etappe schon gespielt haben, jeder einmal.
var discarded: Array[DieDefinition] = []
var discarded_faces: Array[int] = []
var has_rolled := false
var last_throw_was_reroll := false
var rerolls_this_hand := 0
var pendulum_acc := 0  # überlebt Etappen
var full_reroll_stacks := 0  # bis zum nächsten Nehmen
var momentum_streak := 0  # je Etappe
var first_hand_after_farkle := false
var smother_used := false  # je Hand
## Die Reihe der Grube - die Aufreihung schreibt sie, wie in scene_root._line_up_settled_dice.
var player_order: Array[int] = []
var scored_dice := 0
## Was run.note_take beim letzten Nehmen gebucht hat.
var last_take_rig: Dictionary = {}
## Geld der Expansions am letzten Etappenende (run.round_end_rig_income).
var last_rig_income: Array[Dictionary] = []
var hand_note := ""

# --- Wett-Bilanz der Etappe (Nebenwetten sind geparkt) ---
var best_hand_score := 0.0
var first_hand_score := 0.0
var farkled := false
var combo_keys := {}  # Kombination -> wie oft genommen
var combo_repeated := false
var high_hand := false
var max_hand_dice := 0
var full_combos := 0
var blind_hand := 0  # die Hand, nach der der erste Abschnitt stand

# --- Schnappschuss vor dem Neuwurf (Fumble-Vergleich) ---
var _pre_values: Array[int] = []
var _pre_materials: Array[String] = []
var _pre_essences := {}
var _pre_essence_links := {}
var _pre_levels := {}
var _pre_phosphor := {}
var _pre_phosphor_mult := {}
var _pre_order: Array = []
var _pre_faces: Array[int] = []
var _pre_selected: Array[bool] = []
var _last_thrown: Array[int] = []
## Hot-Swap des letzten Wurfs (run.note_throw).
var last_swap: Dictionary = {}

var _finished := false

var hands_taken: int:
	get:
		return run.hands_taken if run != null else 0

func _init(p_run: GameRun) -> void:
	run = p_run
	_reset_slots()
	_pad_slots()

# --- Etappe ----------------------------------------------------------------------

## Der Laden schließt: die Etappe beginnt. false = GameRun.begin_stage erlaubt es nicht.
func begin_stage() -> bool:
	if not run.begin_stage():
		return false
	scored_dice = 0
	first_hand_after_farkle = false
	momentum_streak = 0
	best_hand_score = 0.0
	first_hand_score = 0.0
	farkled = false
	combo_keys = {}
	combo_repeated = false
	high_hand = false
	max_hand_dice = 0
	full_combos = 0
	blind_hand = 0
	discarded = []
	discarded_faces = []
	hand_note = ""
	_finished = false
	_start_new_hand()
	return true

## Der Block der nächsten Hand; er bleibt gewählt, solange er Einsätze hat.
func choose_block(k: int) -> bool:
	return run.choose_block(k)

## BEENDEN der gesicherten Etappe; danach finish().
func finish_stage() -> bool:
	return not run.finish_stage().is_empty()

func _note_assignment(receipt: Dictionary) -> void:
	if receipt.is_empty():
		return
	if blind_hand == 0 and run.stage.sections_filled() > 0:
		blind_hand = hands_taken

func _note_booking(booking: Dictionary) -> void:
	_note_assignment(booking["assignment"])
	for receipt: Dictionary in booking["flows"] + booking["eased"]:
		_note_assignment(receipt)

func _start_new_hand() -> void:
	has_rolled = false
	active = []
	rerolls_this_hand = 0
	smother_used = false
	run.begin_hand()
	# dice.reset(): die Defs bleiben stehen, nur Wert, Seite und Lage fallen.
	for i in SLOT_COUNT:
		selected[i] = false
		values[i] = 0
		faces[i] = -1
		lying[i] = false

## Keine Hand mehr zu spielen: gewonnen oder verloren.
func stage_over() -> bool:
	return not run.stage_running()

# --- Wurf ------------------------------------------------------------------------

## Erster Wurf (keep leer): der gewählte Block. Neuwurf: die nicht gehaltenen Würfel
## DESSELBEN Blocks rollen neu. Ergebnis {fumble, forgiven, reason};
## leer, wenn nicht geworfen werden darf.
func throw(keep: Array[int] = []) -> Dictionary:
	if stage_over() or (not has_rolled and not run.can_throw()):
		return {}
	# Prognose: ohne Ansage fällt der erste Wurf der Etappe nicht.
	if not has_rolled and run.call_pending():
		return {}
	var thrown: Array[int] = []
	if has_rolled:
		for i in active.size():
			if lying[i] and not keep.has(i):
				thrown.append(i)
		if thrown.is_empty():
			return {}
	last_throw_was_reroll = has_rolled
	var declared_before := player_order.duplicate()
	var faces_before: Array[int] = faces.duplicate()
	var first_throw := not has_rolled
	player_order.clear()
	if not has_rolled:
		hand_note = ""
		active = run.block_dice(run.chosen_block)
		for i in active.size():
			thrown.append(i)
		_set_slot_defs()
	else:
		for i in SLOT_COUNT:
			selected[i] = lying[i] and keep.has(i)
		_pre_values = values.duplicate()
		_pre_materials = rolled_materials()
		_pre_essences = _slot_essences()
		_pre_essence_links = _essence_link_map()
		_pre_levels = _material_levels()
		_pre_phosphor = _phosphor_stores()
		_pre_phosphor_mult = _phosphor_mults()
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
	_read_values()
	return _on_roll_finished()

func _read_values() -> void:
	for i in SLOT_COUNT:
		if lying[i] and faces[i] >= 0:
			values[i] = slot_defs[i].faces[faces[i]]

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
		old_ctx[DiceScoring.CTX_PHOSPHOR_STORE] = _pre_phosphor
		old_ctx[DiceScoring.CTX_PHOSPHOR_MULT] = _pre_phosphor_mult
		old_ctx[DiceScoring.CTX_PLAYER_ORDER] = _pre_order
		if not DiceScoring.is_strictly_better(values, _pre_values, run.charm_ids(), rolled_materials(),
				_pre_materials, run.scoring_parts(), score_ctx(), old_ctx, run.first_hand()):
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

## Ein Fumble: Schornsteinfeger, Freiwurf, Phönixfeder oder Flickenteppich fangen ihn ab, sonst bucht GameRun.book_fumble alles
## (Einsatz, Topf, Zähler, Niederlage); hier bleibt nur die Grube. last_fumble = sein Beleg.
var last_fumble: Dictionary = {}

func _on_farkle(_forgivable: bool, cause: String) -> Dictionary:
	var forgiven := run.forgive_fumble(_volcanic_in_pit(), {"dice": active, "faces": faces})
	if not forgiven.is_empty():
		first_hand_after_farkle = first_hand_after_farkle or forgiven["by"] == Charm.PHOENIX_FEATHER
		_read_values()  # die Narbe wächst mit
		hand_note = "Freiwurf" if forgiven["by"] == Upgrade.FREE_THROW else String(forgiven["by"])
		_resume_hand(true)
		return _result(false, true, String(forgiven["by"]))
	var thrown_eyes := 0
	for i in _last_thrown:
		thrown_eyes += values[i]
	var resolved := run.resolve_failed_reroll(_volcanic_in_pit(),
		{"dice": active, "faces": faces, "thrown_eyes": thrown_eyes})
	if String(resolved["kind"]) != "fumble":
		_restore_before_reroll()
		hand_note = "Rollback" if resolved["kind"] == "rollback" else "Undo"
		var saved := _result(false, true, String(resolved["kind"]))
		saved["rig"] = resolved
		return saved
	hand_note = ""
	farkled = true
	last_fumble = resolved
	momentum_streak = 0
	first_hand_after_farkle = true
	for receipt: Dictionary in last_fumble["eased"]:
		_note_assignment(receipt)
	_discard_pit()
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
	_read_values()
	has_rolled = true
	last_throw_was_reroll = false

## Undo von Hand (Firmware Undo): nimmt den letzten Neuwurf zurück. {} = nicht erlaubt.
func undo() -> Dictionary:
	if not has_rolled or stage_over() or _pre_faces.is_empty():
		return {}
	var result := run.undo_reroll()
	if result.is_empty():
		return {}
	_restore_before_reroll()
	return result

## Prognose: die Ansage per Kombinations-Zeile (keys: 1 oder 3 Kombinationen).
func announce(keys: Array) -> bool:
	return run.announce(keys)

func _volcanic_in_pit() -> bool:
	for i in SLOT_COUNT:
		if slot_defs[i] != null and lying[i] and slot_defs[i].essence_id == Essence.VOLCANIC_LIGHTNING:
			return true
	return false

func _discard_kind(def: DieDefinition, face: int) -> void:
	var at := discarded.find(def)
	if at >= 0:
		discarded.remove_at(at)
		discarded_faces.remove_at(at)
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

## Kombination und Punkte einer Auswahl, ohne zu buchen. bar = gewertet unter SEINEN Regeln (run.preview_assign(bar,
## total, facts) rechnet weiter): {key, slots, total, breakdown, free_total (ohne die Regeln), broken (ids gebrochener
## Bedingungen, dann total 0), hidden (liegende Plätze, die dort nicht zählen), facts}.
func preview(slots: Array[int], bar := -1) -> Dictionary:
	var saved := selected.duplicate()
	for i in SLOT_COUNT:
		selected[i] = lying[i] and slots.has(i)
	var out := {}
	var hand_slots := _hand_slots()
	if not hand_slots.is_empty():
		var free := _score(hand_slots, bar, false)
		var ruled := free
		var facts := run.hand_facts(_scoring_slots().size())
		var broken: Array[String] = []
		if bar >= 0 and not (run.stage.bars[bar]["rules"] as Array).is_empty():
			for rule in run.stage.broken(bar, facts):
				broken.append(rule.id)
			ruled = _score(hand_slots, bar, true) if broken.is_empty() else {"key": DiceScoring.NO_HAND, "total": 0.0}
		out = ruled.duplicate()
		facts["combo"] = "" if out["key"] == DiceScoring.NO_HAND else out["key"]
		out.merge({"slots": hand_slots, "free_total": free["total"], "broken": broken, "hidden": hidden_slots(bar),
			"facts": facts})
	selected.assign(saved)
	return out

## Liegende Würfel, die an diesem Balken gerade nicht zählen.
func hidden_slots(bar: int) -> Array[int]:
	var ctx := run.bar_score_ctx(bar)
	var shown := shown_pit_values()
	var legal := DiceScoring.legal_indices(shown, ctx)
	return visible_slots().filter(func(slot: int) -> bool: return not legal.has(slot))

func _score(hand_slots: Array[int], bar: int, rules: bool) -> Dictionary:
	var ids := run.charm_ids()
	var materials := rolled_materials()
	var sel_values: Array[int] = []
	var sel_materials: Array[String] = []
	for s in hand_slots:
		sel_values.append(values[s])
		sel_materials.append(materials[s])
	var ctx := score_ctx_for(hand_slots)
	ctx.merge(run.bar_score_ctx(bar, rules), true)
	var first := run.first_hand(bar)
	var hand := DiceScoring.best_hand(sel_values, ids, first, sel_materials, run.scoring_parts(), ctx)
	var out := {"key": String(hand["key"]), "total": 0.0}
	if out["key"] != DiceScoring.NO_HAND:
		var breakdown := ScoreBreakdown.build(out["key"], sel_values, ids, first, sel_materials, run.scoring_parts(), ctx)
		out["total"] = float(breakdown["total"])
		out["breakdown"] = breakdown
	return out

func _values_at(slots: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for s in slots:
		out.append(values[s])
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
	var sets := _slot_essences()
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
	return DiceScoring.best_hand(sel_values, run.charm_ids(), run.first_hand(), chosen,
		run.scoring_parts(), score_ctx_for(slots))

func _shunt_widens(slots: Array[int]) -> bool:
	if slots.is_empty():
		return false
	var shunted := ComboPartEffects.shunted_keys(run.scoring_parts())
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
	var hand := DiceScoring.best_hand(sel_values, ids, run.first_hand(), sel_materials, run.scoring_parts(), ctx)
	for p in DiceScoring.participating_indices(hand["key"], sel_values, ids, ctx):
		result.append(slots[p])
	return {"key": hand["key"], "participating": result}

# --- Nehmen ----------------------------------------------------------------------

## NEHMEN: wertet die Auswahl unter den Regeln von Balken bar und bucht sie dort; bricht sie eine Bedingung oder
## bleibt keine Kombination, ist sie 0 wert. {key, total, breakdown, slots, booking (GameRun.book_hand)}; leer, wenn die
## Auswahl auch ohne Regeln nichts wertet oder der Balken nicht nehmen darf.
func take(slots: Array[int], bar: int) -> Dictionary:
	if not has_rolled or stage_over() or not run.stage.can_take(bar):
		return {}
	for i in SLOT_COUNT:
		selected[i] = lying[i] and slots.has(i)
	_line_up()
	if not _hand_scores():
		return {}
	var hand_slots := _hand_slots()
	var facts := run.hand_facts(_scoring_slots().size())
	if not run.stage.broken(bar, facts).is_empty():
		return _take_nothing(hand_slots, bar, facts)
	var first := run.first_hand(bar)
	var at_goal := run.at_goal(bar)
	var ids := run.charm_ids()
	var materials := rolled_materials()
	var sel_values: Array[int] = []
	var sel_materials: Array[String] = []
	for s in hand_slots:
		sel_values.append(values[s])
		sel_materials.append(materials[s])
	var sel_ctx := score_ctx_for(hand_slots)
	sel_ctx.merge(run.bar_score_ctx(bar), true)
	var hand := DiceScoring.best_hand(sel_values, ids, first, sel_materials, run.scoring_parts(), sel_ctx)
	var key := String(hand["key"])
	if key == DiceScoring.NO_HAND:
		return _take_nothing(hand_slots, bar, facts)
	var plan := run.roll_hand_chance(key, sel_values, sel_materials, sel_ctx)
	if not plan.is_empty():
		sel_ctx[DiceScoring.CTX_RIG_PLAN] = plan
	var sel_shape := DiceScoring.hand_shape(key, sel_values, ids, sel_ctx)
	var sel_participating: Array[int] = sel_shape["participating"]
	var sel_scored: Array[int] = sel_shape["scored"]
	var sel_order: Array[int] = sel_shape["order"]
	var breakdown := ScoreBreakdown.build(key, sel_values, ids, first, sel_materials, run.scoring_parts(), sel_ctx)
	var sel_defs: Array[DieDefinition] = []
	var sel_faces: Array[int] = []
	for s in hand_slots:
		sel_defs.append(slot_defs[s])
		sel_faces.append(faces[s])
	ScoreBreakdown.attach_activation_money(breakdown, MaterialEffects.plan_activation_money(
		sel_defs, sel_faces, sel_materials, sel_scored, ids,
		int(sel_shape["echo_slot"]), DiceScoring.counted_essences(sel_ctx, sel_order, ids), sel_order,
		at_goal, run.block_mark(GameRun.MARK_HANDS), sel_participating, run.scoring_chip(key), breakdown.get("rig", {}),
		0, run.paths))
	remap_breakdown_to_slots(breakdown, hand_slots)
	var scored_slots: Array[int] = []
	for p in sel_scored:
		scored_slots.append(hand_slots[p])
	run.measure_hand(key, sel_values, sel_materials, sel_ctx, float(breakdown["total"]))
	var take_parts := run.scoring_chip(key)
	run.book_combo_scored(key)
	run.book_part_energy(key)
	_book_take_ceremony(breakdown, key)
	best_hand_score = maxf(best_hand_score, float(breakdown["total"]))
	var participating: Array[int] = scored_slots.duplicate()
	var combination: Array[int] = []
	for p in sel_participating:
		combination.append(hand_slots[p])
	_note_hand_for_side_bets(key, float(breakdown["total"]), hand_slots.size(), combination.size(),
		CharmEffects.transform_values(sel_values, ids), sel_scored)
	var echo_sel: int = sel_shape["echo_slot"]
	var echo_slot := hand_slots[echo_sel] if echo_sel >= 0 else -1
	var take_order := DiceScoring.trigger_order(participating, shown_pit_values(), player_order, combination)
	var report := MaterialEffects.apply_take_effects(active, faces, materials, participating,
		ids, echo_slot, EssenceEffects.effective_sets(_slot_essences(), take_order,
			EssenceEffects.borrows_whole_hand(ids)), take_order,
		at_goal, visible_slots(),
		run.block_mark(GameRun.MARK_HANDS), run.block_mark(GameRun.MARK_BARE), discarded, combination,
		0, take_parts, breakdown.get("rig", {}), run.paths)
	run.note_bare_dice(report.bare_dice)
	run.note_phosphor_stores(active, breakdown)
	run.note_hand_counters(breakdown)
	run.apply_glaze_brush(active, faces, participating)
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
	take_money += CharmEffects.rag_collector_income(_values_at(participating), run.lumpensammler_value, ids)
	if take_money > 0:
		run.add_money(take_money)
	run.apply_protection_money(active, faces, take_order)
	momentum_streak += 1
	first_hand_after_farkle = false
	pendulum_acc = maxi(0, pendulum_acc - SLOT_COUNT)
	full_reroll_stacks = 0
	_discard_pit()
	facts["mult"] = breakdown["mult"]
	var booking := run.book_hand(float(breakdown["total"]), key, bar, facts)
	_note_booking(booking)
	_start_new_hand()
	return {"key": key, "total": float(breakdown["total"]), "breakdown": breakdown, "slots": hand_slots,
		"booking": booking}

## Die Hand wertet an diesem Balken nicht: sie ist verbraucht und bringt ihm 0.
func _take_nothing(hand_slots: Array[int], bar: int, facts: Dictionary) -> Dictionary:
	_discard_pit()
	var booking := run.book_hand(0.0, "", bar, facts)
	_note_booking(booking)
	_start_new_hand()
	return {"key": DiceScoring.NO_HAND, "total": 0.0, "breakdown": {}, "slots": hand_slots,
		"booking": booking}

## Was _play_take_animation bucht, in Schritt-Reihenfolge: je Würfel-Schritt Straßenmusiker
## und Zündungs-Geld; je Charm-Schritt Rampenlicht, Trinkgeld.
func _book_take_ceremony(breakdown: Dictionary, key: String) -> void:
	var ids := run.charm_ids()
	var musicians := ids.count(Charm.STREET_MUSICIAN)
	for step: Dictionary in breakdown["die_steps"]:
		if musicians > 0:
			var paid := musicians * CharmEffects.musician_income(run.paths)
			run.add_money(paid)
			run.note_path_paid(Charm.STREET_MUSICIAN, paid)
		var money := _die_step_money(step)
		if money > 0:
			run.add_money(money)
	for step: Dictionary in breakdown["charm_steps"]:
		if step.get("spotlight", false):
			run.claim_spotlight(key)
			continue
		if step.has("pulses") and not step["pulses"].is_empty():
			continue
		if float(step.get("crit_x", 1.0)) > 1.0:
			var tip := int(step.get("tip_money", 0))
			if tip > 0:
				run.add_money(tip)

## Was _book_take_ceremony an Geld zahlt.
static func ceremony_money(breakdown: Dictionary, ids: Array[String], paths: Dictionary) -> int:
	var total := ids.count(Charm.STREET_MUSICIAN) * CharmEffects.musician_income(paths) * (breakdown["die_steps"] as Array).size()
	for step: Dictionary in breakdown["die_steps"]:
		total += _die_step_money(step)
	for step: Dictionary in breakdown["charm_steps"]:
		if not step.get("spotlight", false) and (step.get("pulses", []) as Array).is_empty() \
				and float(step.get("crit_x", 1.0)) > 1.0:
			total += int(step.get("tip_money", 0))
	return total

## Zündungs-Geld und Trinkgeld eines Würfel-Schritts (Zündungen, Glieder).
static func _die_step_money(step: Dictionary) -> int:
	var total := 0
	for group: Dictionary in step["die_triggers"]:
		for pulse: Dictionary in group["firings"]:
			total += _pulse_money(pulse)
		for pulse: Dictionary in group["links"]:
			total += _pulse_money(pulse)
	return total

static func _pulse_money(pulse: Dictionary) -> int:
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
		out["install"] = {"slot": slots[int(install["slot"])]}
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

func _note_hand_for_side_bets(combo_key: String, score: float, hand_dice: int, combo_dice: int,
		shown: Array[int], scored: Array[int]) -> void:
	if hands_taken == 0:
		first_hand_score = score
	if combo_keys.has(combo_key):
		combo_repeated = true
	combo_keys[combo_key] = int(combo_keys.get(combo_key, 0)) + 1
	scored_dice += scored.size()
	max_hand_dice = maxi(max_hand_dice, hand_dice)
	if combo_dice >= SideBet.FULL_HAND_DICE:
		full_combos += 1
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

## Die Bilanz der Nebenwetten (scene_root._side_bet_stats).
func side_bet_stats() -> Dictionary:
	return {
		"best_hand_score": best_hand_score,
		"first_hand_score": first_hand_score,
		"dice_scored": scored_dice,
		"farkled": farkled,
		"stages_cleared": run.stage.sections_filled(),
		"distinct_combos": combo_keys.size(),
		"combo_counts": combo_keys.duplicate(),
		"hands_taken": hands_taken,
		"combo_repeated": combo_repeated,
		"high_hand": high_hand,
		"max_hand_dice": max_hand_dice,
		"full_combos": full_combos,
		"blind_hand": blind_hand,
	}

# --- Etappenende -----------------------------------------------------------------

## Der Topf nach dem Sieg, ohne Wahl: {} = nichts gebucht, sonst der Beleg von GameRun.
func take_pot() -> Dictionary:
	return run.take_pot()

## Etappenende vor dem Laden: Wetten und Charms des Etappenendes; die Beute wartet auf take_pot. Zinsgroschen
## und Goldrausch rechnen auf dem Geld in der Kasse, bevor irgendetwas hier zahlt.
## {} = die Etappe läuft noch oder ist schon abgerechnet.
func finish() -> Dictionary:
	if _finished or not stage_over():
		return {}
	_finished = true
	if run.run_lost():
		return {"won": false, "lost_reason": run.stage.lost_reason(run.hands_left())}
	var money_before := run.money
	var energy_before := run.energy
	if not run.active_side_bets.is_empty():
		var stats := side_bet_stats()
		stats["cleared"] = true
		run.resolve_side_bets(stats)
	var ids := run.charm_ids()
	last_rig_income = run.round_end_rig_income()
	_book_stage_end_charms(ids, money_before)
	if ids.has(Charm.OLD_PENNY):
		run.old_penny_payouts += 1
	var cleared_income := run.round_cleared_income()
	return {"won": true, "win": run.last_win, "money": run.money - money_before, "energy": run.energy - energy_before,
		"cleared_income": cleared_income}

## _play_round_end_charm_ceremony: strikt in Dock-Reihenfolge, Beträge einmal vorab.
func _book_stage_end_charms(ids: Array[String], penny_basis: int) -> void:
	var amounts := {}
	for entry in CharmEffects.stage_end_income_entries(run.money, penny_basis, ids,
			run.old_penny_payouts, run.owned_packs.size(), run.stage_fumbles == 0, run.paths):
		amounts[int(entry["charm_index"])] = int(entry["amount"])
	for j in ids.size():
		match ids[j]:
			Charm.INTEREST_PENNY, Charm.GOLD_RUSH, Charm.OLD_PENNY, Charm.EMERGENCY_FUND, \
					Charm.DEPOSIT_SHELF:
				if amounts.has(j):
					run.add_money(amounts[j])
					run.note_path_paid(ids[j], amounts[j])
			Charm.STAMP_MACHINE:
				for i in GameRun.STAMP_PACKS:
					run.grant_pack(run.roll_stamp_pack())
			Charm.DYNAMO:
				var count := CharmEffects.stage_end_energy_at(j, ids)
				if count > 0:
					run.add_energy(count)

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
		{DiceScoring.CTX_ESSENCES: _slot_essences()})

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

func _essence_link_map() -> Dictionary:
	var links := {}
	for i in SLOT_COUNT:
		var face: int = faces[i]
		var def: DieDefinition = slot_defs[i]
		if face < 0 or def == null:
			continue
		var chain: Array[int] = EssenceEffects.carried_link_faces(def, face)
		if chain.is_empty():
			continue
		var entries: Array[Dictionary] = []
		for link_face in chain:
			var material: String = def.materials[link_face] if link_face < def.materials.size() else ""
			entries.append({
				"face": link_face,
				"value": def.faces[link_face],
				"material": material,
				"level": MaterialEffects.face_level(def, link_face),
			})
		links[i] = entries
	return links

func _material_levels() -> Dictionary:
	var levels := {}
	for i in SLOT_COUNT:
		var def: DieDefinition = slot_defs[i]
		if def == null:
			continue
		levels[i] = {"level": MaterialEffects.face_level(def, faces[i])}
	return levels

func score_ctx() -> Dictionary:
	return {
		CharmEffects.CTX_PENDULUM: pendulum_acc,
		CharmEffects.CTX_FULL_REROLLS: full_reroll_stacks,
		CharmEffects.CTX_STREAK: momentum_streak,
		CharmEffects.CTX_LAST_USE: run.last_use(),
		CharmEffects.CTX_AFTER_FARKLE: first_hand_after_farkle,
		CharmEffects.CTX_FARKLE_STACKS: run.farkle_count,
		CharmEffects.CTX_LATE_SLOTS: _late_slots(),
		DiceScoring.CTX_PLAYER_ORDER: player_order.duplicate(),
		CharmEffects.CTX_SPOTLIGHT: "" if run.spotlight_claimed else run.spotlight_combo,
		DiceScoring.CTX_COMBO_GROWTH: run.scoring_combo_growth(),
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(run.scoring_parts()),
		DiceScoring.CTX_ESSENCE_LINKS: _essence_link_map(),
		DiceScoring.CTX_MATERIAL_LEVELS: _material_levels(),
		DiceScoring.CTX_ESSENCES: _slot_essences(),
		DiceScoring.CTX_EQUAL_FACES: equal_face_values(slot_defs, SLOT_COUNT),
		DiceScoring.CTX_AT_GOAL: false,
		DiceScoring.CTX_PHOSPHOR_STORE: _phosphor_stores(),
		DiceScoring.CTX_PHOSPHOR_MULT: _phosphor_mults(),
		DiceScoring.CTX_BLOCK_TRIGGERS: run.block_mark(GameRun.MARK_TRIGGERS),
		DiceScoring.CTX_BLOCK_CRITS: run.block_mark(GameRun.MARK_CRITS),
		DiceScoring.CTX_ENERGY: run.energy,
		DiceScoring.CTX_STAGE: run.stage_number,
		DiceScoring.CTX_CHARM_SLOTS: run.charm_capacity(),
		DiceScoring.CTX_BLOCK_HANDS: run.block_mark(GameRun.MARK_HANDS),
		DiceScoring.CTX_FIRST_HAND: run.first_hand(),
		DiceScoring.CTX_BLOCK_FUMBLES: run.block_mark(GameRun.MARK_FUMBLES),
		DiceScoring.CTX_ASH_FUMBLES: run.ash_fumbles,
		DiceScoring.CTX_DISCARD_VALUES: _discard_values(),
		DiceScoring.CTX_DIE_MATERIALS: material_face_counts(slot_defs, SLOT_COUNT),
	}.merged(run.charm_score_ctx()).merged(run.rig_score_ctx())

## Slot -> Zahl der Seiten mit Material (Inventur).
static func material_face_counts(defs: Array[DieDefinition], count: int) -> Dictionary:
	var out := {}
	for i in count:
		if defs[i] != null:
			out[i] = defs[i].materials.size() - defs[i].materials.count("")
	return out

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
	for essence_key in [DiceScoring.CTX_ESSENCES,
			DiceScoring.CTX_PHOSPHOR_STORE, DiceScoring.CTX_PHOSPHOR_MULT,
			DiceScoring.CTX_EQUAL_FACES, DiceScoring.CTX_DIE_MATERIALS]:
		var mapped := {}
		var source: Dictionary = ctx.get(essence_key, {})
		for slot in source:
			if to_filtered.has(slot):
				mapped[to_filtered[slot]] = source[slot]
		ctx[essence_key] = mapped
	var shown := shown_pit_values()
	var pit: Array[int] = []
	for s in visible_slots():
		pit.append(shown[s])
	ctx[DiceScoring.CTX_PIT_VALUES] = pit
	return ctx

## Bodensatz: die Slots im letzten Einsatz des Blocks.
func _late_slots() -> Array:
	var late: Array = []
	if run.last_use():
		for i in active.size():
			late.append(i)
	return late
