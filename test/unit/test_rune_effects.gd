extends GutTest
## Tier-1-Tests der Runen: Datensatz, Besitzregel (Stufen in der Glasur, Runen in
## der Struktur), die vier Wirkungen und ihre Einrechnung.

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _m(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _ids(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _p(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

const NO_CHARMS: Array[String] = []
const NO_MATS: Array[String] = []

func _rune_ctx(slot: int, rune_ids: Array) -> Dictionary:
	return {DiceScoring.CTX_RUNES: {slot: _ids(rune_ids)}}

# --- Datensatz ---------------------------------------------------------------------

func test_all_four_runes_are_registered_and_filled():
	assert_eq(Rune.all().size(), 4)
	var seen := {}
	for rune in Rune.all():
		assert_false(seen.has(rune.id), "doppelte id: %s" % rune.id)
		seen[rune.id] = true
		assert_ne(rune.display_name, "", "display_name fehlt bei %s" % rune.id)
		assert_ne(rune.short, "", "short fehlt bei %s" % rune.id)
		assert_ne(rune.description, "", "description fehlt bei %s" % rune.id)
		assert_ne(rune.kind, "", "Klasse fehlt bei %s" % rune.id)
		assert_false(Rune.glyph_lines(rune.glyph).is_empty(), "Zeichen fehlt bei %s" % rune.id)

func test_harvest_wears_the_base_cyan():
	assert_eq(Rune.by_id(Rune.HARVEST).tint.b, 1.0, "Ernte trägt das Cyan der Basis")

func test_hint_and_tint_fall_back_without_a_rune():
	assert_eq(Rune.hint(""), "")
	assert_eq(Rune.tint_for(""), Color.BLACK)
	assert_true(Rune.hint(Rune.ECHO).contains("Echo"))

# --- Besitzregel: Runen überleben das Übermalen ------------------------------------

func test_a_repaint_keeps_the_rune():
	# Die Veredelung wohnt in der Glasur, die Rune in der Struktur der Schale.
	var def := DieDefinition.new()
	def.set_face_material(0, DieMaterial.RUBY)
	def.set_rune(0, Rune.ECHO)
	def.dope(0)
	def.set_face_material(0, DieMaterial.GOLD)
	assert_eq(def.material_level(0), 1, "die Veredelung fängt neu an")
	assert_eq(def.runes_on(0), _ids([Rune.ECHO]), "der Rune bleibt")

func test_become_and_instantiate_copy_the_runes_independently():
	var def := DieDefinition.new()
	def.set_rune(2, Rune.SHIELD)
	var copy := def.instantiate()
	assert_eq(copy.runes_on(2), _ids([Rune.SHIELD]))
	copy.set_rune(2, "")
	assert_eq(def.runes_on(2), _ids([Rune.SHIELD]), "die Kopie teilt das Array nicht")
	var host := DieDefinition.new()
	host.become(def)
	assert_eq(host.runes_on(2), _ids([Rune.SHIELD]))
	host.set_rune(2, "")
	assert_eq(def.runes_on(2), _ids([Rune.SHIELD]), "become teilt das Array nicht")

func test_a_fresh_definition_has_no_runes():
	var def := DieDefinition.new()
	for face in 6:
		assert_eq(def.runes_on(face), _ids([]), "Seite %d bricht erst durch eine Gravur" % face)

func test_breaking_an_occupied_face_replaces_the_rune():
	var def := DieDefinition.new()
	def.set_rune(0, Rune.ECHO)
	def.set_rune(0, Rune.HARVEST)
	assert_eq(def.runes_on(0), _ids([Rune.HARVEST]), "neu brechen ist erlaubt")

# --- Vakuum: zwei Runen je Seite, nur dort ------------------------------------------

func test_only_vacuum_carries_a_second_rune():
	var plain := DieDefinition.new()
	assert_eq(plain.rune_slots(), 1)
	assert_false(plain.set_rune(0, Rune.ECHO, 1), "ohne Vakuum kein Zweitriss")
	assert_eq(plain.runes_on(0), _ids([]))
	var vacuum := DieDefinition.new()
	vacuum.essence_id = Essence.VACUUM
	assert_eq(vacuum.rune_slots(), 2)
	assert_true(vacuum.set_rune(0, Rune.ECHO, 0))
	assert_true(vacuum.set_rune(0, Rune.LOT, 1))
	assert_eq(vacuum.runes_on(0), _ids([Rune.ECHO, Rune.LOT]))

func test_vacuum_cracks_are_black_whatever_the_rune():
	assert_ne(RuneEffects.glyph_color(Rune.LOT, ""), Color(0.02, 0.02, 0.04))
	assert_eq(RuneEffects.glyph_color(Rune.LOT, Essence.VACUUM), Color(0.02, 0.02, 0.04),
		"das Vakuum saugt das Kernlicht nach innen")

func test_vacuum_is_an_essence_without_its_own_effect():
	assert_eq(EssenceEffects.activation_factor(Essence.VACUUM), 1)
	assert_eq(EssenceEffects.eye_value(Essence.VACUUM, 5), 5)
	assert_eq(EssenceEffects.money_for(Essence.VACUUM, 5, 3), 0)

# --- Nachglühen: +1 Auslösung, additiv ----------------------------------------------

func test_afterglow_adds_one_activation():
	assert_eq(RuneEffects.extra_activations(_ids([Rune.ECHO])), 1)
	assert_eq(RuneEffects.extra_activations(_ids([Rune.HARVEST])), 0)
	assert_eq(RuneEffects.extra_activations(_ids([Rune.ECHO, Rune.ECHO])), 2,
		"der Vakuum-Doppelriss glüht zweimal nach")

func test_afterglow_sits_on_the_face_axis():
	# Das Nachglühen addiert auf der SEITEN-Achse, Argon multipliziert die WÜRFEL-
	# Achse: 2 × 2 = 4 Zündungen. Innerhalb einer Achse bleibt alles additiv.
	var face := MaterialEffects.face_trigger_count(5, NO_CHARMS,
		RuneEffects.extra_activations(_ids([Rune.ECHO])))
	assert_eq(face, 2)
	assert_eq(MaterialEffects.die_trigger_count(0, NO_CHARMS, -1, _ids([Essence.ARGON])), 2)
	assert_eq(MaterialEffects.total_trigger_count(0, NO_CHARMS, 5, -1, _ids([Essence.ARGON]), false, 0,
		RuneEffects.extra_activations(_ids([Rune.ECHO]))), 4)

func test_afterglow_flows_through_the_score():
	# Paar Fünfer: Slot 0 zählt seine Augen zweimal.
	var plain := DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5, 1, 2, 3, 6]), NO_CHARMS, false, NO_MATS)
	var glowing := DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5, 1, 2, 3, 6]),
		NO_CHARMS, false, NO_MATS, {}, _rune_ctx(0, [Rune.ECHO]))
	assert_eq(plain, 40)
	assert_eq(glowing, (10 + 5 + 5 + 5) * 2)

func test_the_two_axes_multiply_in_the_score():
	# Quecksilberdampf (×3 Antritte) × Nachglühen (2 Zündungen je Antritt) = 6.
	var ctx := _rune_ctx(0, [Rune.ECHO])
	ctx[DiceScoring.CTX_ESSENCES] = {0: Essence.MERCURY_VAPOR}
	var score := DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5, 1, 2, 3, 6]),
		NO_CHARMS, false, NO_MATS, {}, ctx)
	assert_eq(score, (10 + 5 * 6 + 5) * 2, "Slot 0 zählt sechsmal")

func test_the_farkle_comparison_sees_the_old_runes():
	# Das Nachglühen ändert Auslösungen - der Vergleich muss die alten Runen
	# kennen, sonst bewertet er die alte Seite mit den neuen.
	var same := _d([5, 5, 1, 2, 3, 6])
	var better := _d([5, 5, 5, 2, 3, 6])
	var new_ctx := _rune_ctx(0, [Rune.ECHO])
	var old_ctx := _rune_ctx(0, [])
	assert_true(DiceScoring.is_strictly_better(same, same, NO_CHARMS, NO_MATS, NO_MATS, {}, new_ctx, old_ctx),
		"das Echo der neuen Seite wertet mehr")
	assert_false(DiceScoring.is_strictly_better(same, same, NO_CHARMS, NO_MATS, NO_MATS, {}, old_ctx, new_ctx),
		"das Echo lag vorher oben: kein Fortschritt")
	assert_true(DiceScoring.is_strictly_better(better, same, NO_CHARMS, NO_MATS, NO_MATS, {}, new_ctx, old_ctx))

func test_links_never_fire_a_rune():
	# Eine Rune gehört der OBEN liegenden Seite; ein Glied ist per Definition eine
	# andere Seite und lässt sie kalt - das Röntgen-Glied feuert je Antritt einmal.
	var dice := _d([5, 5, 1, 2, 3, 6])
	var ctx := _rune_ctx(0, [Rune.ECHO])
	ctx[DiceScoring.CTX_ESSENCE_LINKS] = {0: [{"face": 2, "value": 4, "material": "", "level": 1}]}
	# Basis: Paar (10) + 5 + 5 (Echo zählt Slot 0 zweimal) + Glied 4 + 5.
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, NO_MATS, {}, ctx),
		(10 + 5 + 5 + 4 + 5) * 2, "das Glied feuert einmal, ohne Echo")

# --- Einbrand: der Wert ist eingebrannt ----------------------------------------------

func test_burn_in_shields_three_and_stacks():
	assert_eq(MaterialEffects.loss_shield([], _ids([Rune.SHIELD])), 3)
	assert_eq(MaterialEffects.loss_shield([], _ids([Rune.ECHO])), 0)
	assert_eq(MaterialEffects.loss_shield(_ids([Essence.NITROGEN]), _ids([Rune.SHIELD, Rune.SHIELD])), 9,
		"Stickstoff und zwei Einbrände")

func test_burn_in_stops_the_glass_from_shrinking():
	var kept := MaterialEffects.mutate_value_once(5, DieMaterial.GLASS, NO_CHARMS, 1, _ids([]), _ids([Rune.SHIELD]))
	assert_eq(kept, 5, "eingebrannt: die Seite verliert nichts")
	var plain := MaterialEffects.mutate_value_once(5, DieMaterial.GLASS, NO_CHARMS, 1, _ids([]), _ids([]))
	assert_eq(plain, 4, "ohne Einbrand schrumpft Glas normal")

func test_burn_in_survives_a_take():
	var def := DieDefinition.new()
	def.faces[0] = 5
	def.set_face_material(0, DieMaterial.GLASS)
	def.set_rune(0, Rune.SHIELD)
	var defs: Array[DieDefinition] = [def]
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]))
	assert_eq(def.faces[0], 5, "auch beim Nehmen bleibt der Wert stehen")

# --- Ernte: die genommene Kombination wächst -----------------------------------------

func test_harvest_writes_a_fifth_of_the_eyes_rounded_up():
	assert_eq(RuneEffects.harvest_points(_ids([Rune.HARVEST]), 12), 3, "20 % von 12 = 2,4 -> 3")
	assert_eq(RuneEffects.harvest_points(_ids([Rune.HARVEST]), 1), 1, "mindestens 1")
	assert_eq(RuneEffects.harvest_points(_ids([Rune.ECHO]), 12), 0)

func test_harvest_books_once_per_take_not_per_activation():
	# Argon löst den Würfel zweimal aus - die Ernte schreibt trotzdem einmal.
	var def := DieDefinition.new()
	def.faces[0] = 10
	def.essence_id = Essence.ARGON
	def.set_rune(0, Rune.HARVEST)
	var defs: Array[DieDefinition] = [def]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([""]), _p([0]),
		NO_CHARMS, -1, {0: Essence.ARGON}, _p([0]))
	assert_eq(report.harvest, 2)
	assert_eq(report.harvests, _p([0]))

func test_harvest_grows_the_taken_combination():
	var run := GameRun.new_run()
	var report := MaterialEffects.TakeReport.new()
	report.harvest = 4
	run.book_take_runes(report, DiceScoring.TWO_KIND)
	assert_eq(run.growth_of(DiceScoring.TWO_KIND), Vector2i(4, 0))
	assert_eq(run.growth_of(DiceScoring.THREE_KIND), Vector2i.ZERO, "nur die genommene")

# --- Los: +1 Glück, einmal je Runde ---------------------------------------------------

func test_the_lot_gives_luck_once_per_round_per_face():
	var run := GameRun.new_run()
	var def := DieDefinition.new()
	def.set_rune(0, Rune.LOT)
	var defs: Array[DieDefinition] = [def]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([""]), _p([0]))
	var luck := run.luck
	assert_eq(run.book_take_runes(report, DiceScoring.TWO_KIND), _p([0]))
	assert_eq(run.luck, luck + 1)
	assert_eq(run.book_take_runes(report, DiceScoring.TWO_KIND), _p([]), "dieselbe Runde: nichts")
	assert_eq(run.luck, luck + 1)
	run.apply_round_start_charms()
	run.book_take_runes(report, DiceScoring.TWO_KIND)
	assert_eq(run.luck, luck + 2, "neue Runde, neues Los")

func test_a_take_without_runes_books_nothing():
	var defs: Array[DieDefinition] = [DieDefinition.new()]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([""]), _p([0]))
	assert_eq(report.harvest, 0)
	assert_true(report.lots.is_empty())

# --- Rune: die Würfel-Kategorie ------------------------------------------------

func test_every_rune_has_its_break_pattern():
	var dice_ids: Array[String] = []
	for engraving in Engraving.all():
		if engraving.category == Engraving.CATEGORY_DICE:
			dice_ids.append(engraving.id)
	for rune in Rune.all():
		var id := Engraving.RUNE_PREFIX + rune.id
		assert_true(dice_ids.has(id), "Rune für %s" % rune.id)
		assert_eq(Engraving.rune_id_of(id), rune.id, "die Gravur-id trägt die Runen-id")

func test_break_patterns_are_not_special_items():
	# Sie gehören in die Würfel-Schublade, nicht in die Sonderbestand-Vitrine.
	for rune in Rune.all():
		assert_false(Engraving.is_special_id(Engraving.RUNE_PREFIX + rune.id))

func test_rune_id_of_rejects_everything_else():
	assert_eq(Engraving.rune_id_of(Engraving.POINTER), "")
	assert_eq(Engraving.rune_id_of(DieMaterial.GOLD), "")
	assert_eq(Engraving.rune_id_of(Engraving.RUNE_PREFIX + "unobtainium"), "")
	assert_false(Engraving.is_rune_id(Engraving.DOPING))


