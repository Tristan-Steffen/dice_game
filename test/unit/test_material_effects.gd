extends GutTest
## Tier-1-Tests der Seiten-Material-Wirkung (MaterialEffects) und ihrer
## Einrechnung in DiceScoring. Materialien wirken NUR auf beteiligte Seiten
## (participating) - genau die Seiten, die auch den Basiswert stellen.
## Seit dem Kanten-Umbau gibt es nur noch SEITEN-Materialien; was den Würfel
## mehrfach auslöst, ist Essenz-Land.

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

## ctx mit einer Argon-Seele auf slot - seit dem Kanten-Umbau die Standard-Quelle
## zweier Auslösungen (früher tat das die Quecksilber-Kante).
func _argon(slot: int) -> Dictionary:
	return {DiceScoring.CTX_ESSENCES: {slot: Essence.ARGON}}

## Würfel für die Nehmen-Tests; levels setzt die Stufe einzelner Seiten (Seite -> Stufe),
## jede andere Material-Seite trägt Stufe 1.
func _die(faces: Array, materials: Array = [], levels: Dictionary = {}) -> DieDefinition:
	var def := DieDefinition.new()
	var typed_faces: Array[int] = []
	typed_faces.assign(faces)
	def.faces = typed_faces
	if not materials.is_empty():
		var typed_materials: Array[String] = []
		typed_materials.assign(materials)
		def.materials = typed_materials
	for i in def.materials.size():
		def.levels[i] = 0 if def.materials[i] == "" else 1
	for face: int in levels:
		def.levels[face] = int(levels[face])
	return def

# --- Die beiden Auslöse-Achsen ---------------------------------------------------
# Würfel-Trigger × Seiten-Trigger. Innerhalb einer Achse addiert alles, die
# Achsen multiplizieren sich - mehr Achsen gibt es nicht.

func test_the_two_axes_multiply():
	# Quecksilberdampf (×3 Würfel) × Nachglühen (+1 Seite) = 6 Zündungen.
	var die_axis := MaterialEffects.die_trigger_count(0, NO_CHARMS, -1, _ids([Essence.MERCURY_VAPOR]))
	var face_axis := MaterialEffects.face_trigger_count(5, NO_CHARMS, 1)
	assert_eq(die_axis, 3)
	assert_eq(face_axis, 2)
	assert_eq(MaterialEffects.total_trigger_count(0, NO_CHARMS, 5, -1,
		_ids([Essence.MERCURY_VAPOR]), false, 0, 1), 6)

func test_a_retrigger_charm_sits_on_the_face_axis():
	# Argon (×2 Würfel) × Hasenpfote auf der 6 (+1 Seite) = 4, nie 3.
	var ids := _ids([Charm.RABBITS_FOOT])
	assert_eq(MaterialEffects.face_trigger_count(6, ids), 2, "die Hasenpfote zählt die SEITE erneut")
	assert_eq(MaterialEffects.face_trigger_count(5, ids), 1, "nur auf der 6")
	assert_eq(MaterialEffects.total_trigger_count(0, ids, 6, -1, _ids([Essence.ARGON])), 4)

func test_the_echo_chamber_sits_on_the_die_axis():
	# Ohne Seele: die Echo-Kammer addiert einen ANTRITT, die Seiten-Achse bleibt 1.
	var ids := _ids([Charm.ECHO_CHAMBER])
	assert_eq(MaterialEffects.die_trigger_count(0, ids, 0), 2, "der Echo-Slot tritt zweimal an")
	assert_eq(MaterialEffects.die_trigger_count(1, ids, 0), 1, "jeder andere Slot einmal")
	assert_eq(MaterialEffects.face_trigger_count(5, ids), 1)
	assert_eq(MaterialEffects.total_trigger_count(0, ids, 5, 0), 2)

func test_both_axes_never_fall_below_one():
	assert_eq(MaterialEffects.die_trigger_count(0, NO_CHARMS, -1, _ids([]), false, -5), 1)
	assert_eq(MaterialEffects.face_trigger_count(5, NO_CHARMS, -5), 1)

func test_the_six_pack_sits_on_the_die_axis():
	# Volle Hand: JEDER Slot tritt einmal öfter an, nicht nur ein ausgezeichneter.
	var ids := _ids([Charm.SIX_PACK])
	assert_eq(MaterialEffects.die_trigger_count(0, ids, -1, _ids([]), false, 0, 6), 2)
	assert_eq(MaterialEffects.die_trigger_count(3, ids, -1, _ids([]), false, 0, 6), 2)
	assert_eq(MaterialEffects.die_trigger_count(0, ids, -1, _ids([]), false, 0, 5), 1, "fünf Würfel reichen nicht")
	assert_eq(MaterialEffects.face_trigger_count(5, ids), 1, "die Seiten-Achse bleibt unberührt")

func test_the_six_pack_stacks_and_multiplies_with_the_face_axis():
	# Zwei Exemplare addieren auf der Würfel-Achse; die Hasenpfote multipliziert.
	var double := _ids([Charm.SIX_PACK, Charm.SIX_PACK])
	assert_eq(MaterialEffects.die_trigger_count(0, double, -1, _ids([]), false, 0, 6), 3)
	var mixed := _ids([Charm.SIX_PACK, Charm.RABBITS_FOOT])
	assert_eq(MaterialEffects.total_trigger_count(0, mixed, 6, -1, _ids([]), false, 0, 0, 6), 4)

# --- base_bonus (Bernstein) ------------------------------------------------------

func test_amber_adds_twenty_plus_its_eyes_to_base():
	var bonus := MaterialEffects.base_bonus(_d([5, 5, 1, 2, 3, 4]), _m([DieMaterial.AMBER, "", "", "", "", ""]), _p([0, 1]), NO_CHARMS)
	assert_eq(bonus, 25.0, "20 + 5")

func test_charm_retriggers_count_the_face_again():
	# Hasenpfote +1 Auslösung auf jede 6: beide Würfel zählen zweimal, der
	# Bernstein-Träger auch sein Material.
	var bonus := MaterialEffects.base_bonus(_d([6, 6, 1, 2, 3, 4]), _m([DieMaterial.AMBER, "", "", "", "", ""]), _p([0, 1]), _ids([Charm.RABBITS_FOOT]))
	assert_eq(bonus, 64.0, "Bernstein 2 × (20 + 6) plus die zweite Augen-Zählung beider Sechser")

func test_base_bonus_ignores_non_participating_faces():
	var bonus := MaterialEffects.base_bonus(_d([5, 5, 1, 2, 3, 4]), _m(["", "", DieMaterial.AMBER, "", "", ""]), _p([0, 1]), NO_CHARMS)
	assert_eq(bonus, 0, "Bernstein außerhalb der Kombination wirkt nicht")

func test_multiple_amber_faces_each_add():
	var bonus := MaterialEffects.base_bonus(_d([5, 5, 1, 2, 3, 4]), _m([DieMaterial.AMBER, DieMaterial.AMBER, "", "", "", ""]), _p([0, 1]), NO_CHARMS)
	assert_eq(bonus, 50.0, "zwei Bernstein-Seiten = 2 × (20 + 5)")

# --- mult_bonus (Rubin) ----------------------------------------------------------

func test_ruby_adds_four_mult():
	var bonus := MaterialEffects.mult_bonus(_d([5, 5, 1, 2, 3, 4]), _m([DieMaterial.RUBY, "", "", "", "", ""]), _p([0, 1]))
	assert_eq(bonus, 4)

func test_glass_adds_no_mult():
	var bonus := MaterialEffects.mult_bonus(_d([5, 5, 1, 2, 3, 4]), _m(["", DieMaterial.GLASS, "", "", "", ""]), _p([0, 1]))
	assert_eq(bonus, 0, "Glas kritet nur, es addiert nie")

func test_mult_bonus_ignores_non_participating_faces():
	var bonus := MaterialEffects.mult_bonus(_d([5, 5, 1, 2, 3, 4]), _m(["", "", "", "", "", DieMaterial.RUBY]), _p([0, 1]))
	assert_eq(bonus, 0)

func test_multiple_rubies_stack():
	var bonus := MaterialEffects.mult_bonus(_d([5, 5, 1, 2, 3, 4]), _m([DieMaterial.RUBY, DieMaterial.RUBY, "", "", "", ""]), _p([0, 1]))
	assert_eq(bonus, 8)

# --- Randfälle ---------------------------------------------------------------------

func test_none_and_unknown_materials_have_no_effect():
	var vals := _d([5, 5, 1, 2, 3, 4])
	var part := _p([0, 1])
	assert_eq(MaterialEffects.base_bonus(vals, _m(["", "", "", "", "", ""]), part, NO_CHARMS), 0)
	assert_eq(MaterialEffects.mult_bonus(vals, _m([DieMaterial.NONE, DieMaterial.NONE, "", "", "", ""]), part), 0)
	# Eine unbekannte id (kein registriertes Material) wirkt ebenfalls nicht.
	assert_eq(MaterialEffects.mult_bonus(vals, _m(["chisel", "", "", "", "", ""]), part), 0,
		"Ätzungs-/Fremd-id ist kein Material")

func test_materials_shorter_than_values_are_safe():
	# materials kürzer als die beteiligten Indizes: der Guard überspringt still.
	var bonus := MaterialEffects.base_bonus(_d([5, 5, 1, 2, 3, 4]), _m([DieMaterial.AMBER]), _p([0, 1]), NO_CHARMS)
	assert_eq(bonus, 25.0, "nur Slot 0 hat ein Material; Slot 1 wird übersprungen")
	var mult := MaterialEffects.mult_bonus(_d([5, 5, 1, 2, 3, 4]), _m([DieMaterial.RUBY]), _p([0, 1]))
	assert_eq(mult, 4)

# --- apply_take_effects (Gold / Knochen / Glas) ----------------------------------

func test_gold_pays_its_last_digit_per_participating_face():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0]), _m([DieMaterial.GOLD, DieMaterial.GOLD]), _p([0, 1]))
	assert_eq(report.total_money(), 10, "$5 je beteiligter Gold-Seite mit 5 Augen")
	assert_eq(defs[0].faces[0], 5, "Gold verändert die Seite nicht")

func test_gold_pays_twice_on_a_retriggered_six():
	# Hasenpfote löst die 6 erneut aus - inklusive Nehmen-Effekte.
	var defs: Array[DieDefinition] = [_die([6, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GOLD]), _p([0]), _ids([Charm.RABBITS_FOOT]))
	assert_eq(report.total_money(), 12, "Gold-Seite feuert je Auslösung")

func test_take_retrigger_checks_the_transformed_value():
	# Glückszigaretten: die 1 IST eine 6 - Hasenpfote löst auch sie erneut aus, Gold liest die 6.
	var defs: Array[DieDefinition] = [_die([1, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GOLD]), _p([0]),
		_ids([Charm.RABBITS_FOOT, Charm.LUCKY_CIGARETTES]))
	assert_eq(report.total_money(), 12, "zwei Auslösungen à $6")

func test_gold_vein_pays_per_gold_firing_before_it():
	# Drei Gold-Seiten, je eine Zündung: die Ader wächst in Zählreihenfolge um $1
	# je Gold-Zündung davor - $5 + $6 + $7.
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6])]
	var faces := _m([DieMaterial.GOLD, DieMaterial.GOLD, DieMaterial.GOLD])
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0, 0]), faces, _p([0, 1, 2]), _ids([Charm.GOLD_VEIN]))
	assert_eq(report.total_money(), 18, "$5 + $6 + $7")
	var two_copies := MaterialEffects.apply_take_effects(defs, _p([0, 0, 0]), faces, _p([0, 1, 2]),
		_ids([Charm.GOLD_VEIN, Charm.GOLD_VEIN]))
	assert_eq(two_copies.total_money(), 21, "je Exemplar $1 je Zündung davor")

func test_gold_vein_ignores_other_materials():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6])]
	var faces := _m([DieMaterial.GOLD, DieMaterial.RUBY])
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0]), faces, _p([0, 1]), _ids([Charm.GOLD_VEIN]))
	assert_eq(report.total_money(), 5, "ein Rubin ist keine Gold-Zündung")

func test_gold_vein_counts_every_firing_of_the_same_die():
	# Hasenpfote zündet die 6 zweimal: die zweite Zündung sieht die erste.
	var defs: Array[DieDefinition] = [_die([6, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GOLD]), _p([0]),
		_ids([Charm.GOLD_VEIN, Charm.RABBITS_FOOT]))
	assert_eq(report.total_money(), 13, "$6 + $7")

func test_gold_vein_without_other_carriers_pays_the_plain_rate():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GOLD]), _p([0]), _ids([Charm.GOLD_VEIN]))
	assert_eq(report.total_money(), 5, "allein bleibt Gold bei seiner Ziffer")

func test_bone_grows_the_face_permanently():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.BONE]), _p([0]))
	assert_eq(defs[0].faces[0], 8, "Knochen: Seite +3")
	assert_eq(report.grown, [0])

func test_glass_shrinks_the_face_permanently():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]))
	assert_eq(defs[0].faces[0], 4, "Glas: Seite −1")
	assert_eq(report.shrunk, [0])

func test_glass_never_shrinks_below_one():
	var defs: Array[DieDefinition] = [_die([1, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]))
	assert_eq(defs[0].faces[0], 1, "eine 1 schrumpft nicht weiter")
	assert_eq(report.shrunk.size(), 0)

func test_take_effects_ignore_non_participating_faces():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0]), _m([DieMaterial.GOLD, DieMaterial.BONE]), _p([0]))
	assert_eq(report.total_money(), 5, "nur die beteiligte Gold-Seite zahlt")
	assert_eq(defs[1].faces[0], 5, "unbeteiligter Knochen wächst nicht")

func test_bone_grows_without_upper_cap():
	var defs: Array[DieDefinition] = [_die([6, 2, 3, 4, 5, 1])]
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.BONE]), _p([0]))
	assert_eq(defs[0].faces[0], 9, "Knochen kennt keine Obergrenze")

func test_take_effects_skip_unrolled_face():
	# face_indices[i] < 0 (Slot lag nicht oben / kein Wert) -> kein Effekt.
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([-1]), _m([DieMaterial.GOLD]), _p([0]))
	assert_eq(report.money, 0, "ohne oben liegende Seite zahlt Gold nicht")
	assert_eq(defs[0].faces[0], 5)

func test_take_effects_combined_report_across_slots():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0, 0]), _m([DieMaterial.GOLD, DieMaterial.BONE, DieMaterial.GLASS]), _p([0, 1, 2]))
	assert_eq(report.total_money(), 5, "eine Gold-Seite")
	assert_eq(report.grown, [1], "Slot 1 ist gewachsen")
	assert_eq(report.shrunk, [2], "Slot 2 ist geschrumpft")
	assert_eq(defs[1].faces[0], 8)
	assert_eq(defs[2].faces[0], 4)

func test_multiple_bone_faces_each_grow():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6]), _die([3, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0]), _m([DieMaterial.BONE, DieMaterial.BONE]), _p([0, 1]))
	assert_eq(report.grown, [0, 1])
	assert_eq(defs[0].faces[0], 8)
	assert_eq(defs[1].faces[0], 6)

# --- Einrechnung in DiceScoring ---------------------------------------------------

func test_ruby_raises_pair_score():
	# Paar Fünfer: Basis (10 Punkte + 10 Augen), Mult 2 -> 40.
	# Mit Rubin auf einer Paar-Seite: Mult 6 -> 120.
	var dice := _d([5, 5, 1, 2, 3, 6])
	var plain: int = DiceScoring.best_hand(dice)["score"]
	var with_ruby: int = DiceScoring.best_hand(dice, NO_CHARMS, false, _m([DieMaterial.RUBY, "", "", "", "", ""]))["score"]
	assert_eq(plain, 40)
	assert_eq(with_ruby, 120, "(10+5+5) × (2+4)")

func test_ruby_outside_combo_changes_nothing():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var score: int = DiceScoring.best_hand(dice, NO_CHARMS, false, _m(["", "", DieMaterial.RUBY, "", "", ""]))["score"]
	assert_eq(score, 40, "Rubin auf der 1 (unbeteiligt) wirkt nicht")

func test_amber_raises_base_of_pair():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var score: int = DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, _m([DieMaterial.AMBER, "", "", "", "", ""]))
	assert_eq(score, 90, "(10+5+5+20+5) × 2")

func test_glass_crit_flows_through_best_hand():
	# Paar Sechser: Basis (10+12), Mult 2 -> 44. Glas auf einer Paar-Seite: Krit ×2.
	var dice := _d([6, 6, 1, 2, 3, 5])
	var glass_first := _m([DieMaterial.GLASS, "", "", "", "", ""])
	assert_eq(DiceScoring.best_hand(dice)["score"], 44)
	assert_eq(DiceScoring.best_hand(dice, NO_CHARMS, false, glass_first)["score"], 88, "(10+6+6) × (2 ×2)")

func test_best_hand_mult_field_includes_material_bonus():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var hand := DiceScoring.best_hand(dice, NO_CHARMS, false, _m([DieMaterial.RUBY, "", "", "", "", ""]))
	assert_eq(hand["mult"], 6, "angezeigter Mult = 2 (Paar) + 4 (Rubin)")

func test_empty_materials_score_unchanged():
	var dice := _d([5, 5, 1, 2, 3, 6])
	assert_eq(DiceScoring.best_hand(dice, NO_CHARMS, false, _m(["", "", "", "", "", ""]))["score"],
		DiceScoring.best_hand(dice)["score"], "lauter leere Materialien = wie ohne")

func test_is_strictly_better_counts_material_points():
	# Gleicher Rang: ein Rubin oben macht die Hand punktreicher, also besser.
	var same := _d([5, 5, 1, 2, 3, 6])
	var ruby_first := _m([DieMaterial.RUBY, "", "", "", "", ""])
	var none := _m(["", "", "", "", "", ""])
	assert_true(DiceScoring.is_strictly_better(same, same, NO_CHARMS, ruby_first, none),
		"mehr Punkte durch den Rubin im neuen Wurf")
	assert_false(DiceScoring.is_strictly_better(same, same, NO_CHARMS, none, ruby_first))

func test_is_strictly_better_judges_each_side_with_its_own_levels():
	# Die alte Seite bringt ihre Stufe als eigenes old_ctx mit (Momentaufnahme vor dem Neuwurf).
	var same := _d([5, 5, 1, 2, 3, 6])
	var better := _d([5, 5, 5, 2, 3, 6])
	var ruby := _m([DieMaterial.RUBY, "", "", "", "", ""])
	var new_ctx := {DiceScoring.CTX_MATERIAL_LEVELS: {0: {"level": 2, "eye_sum": 21}}}
	var old_ctx := {DiceScoring.CTX_MATERIAL_LEVELS: {0: {"level": 1, "eye_sum": 21}}}
	assert_true(DiceScoring.is_strictly_better(same, same, NO_CHARMS, ruby, ruby, {}, new_ctx, old_ctx),
		"Rubin II (+10) wertet mehr als Rubin (+4)")
	assert_false(DiceScoring.is_strictly_better(same, same, NO_CHARMS, ruby, ruby, {}, old_ctx, new_ctx))
	assert_true(DiceScoring.is_strictly_better(better, same, NO_CHARMS, ruby, ruby, {}, old_ctx, new_ctx),
		"Dreierpasch schlägt das Paar - unabhängig von der Stufe")

# --- Stufen: jede Stufe ihre reine Formel ------------------------------------------
# Charm-Aufschläge liegen über JEDER Stufe (Bernsteinzimmer, Knochenleim, Goldschmied ...), nie als Faktor.

## Material-Infos eines Slots (Form wie DiceScoring.CTX_MATERIAL_LEVELS).
func _ctx_lvl(slot: int, level: int, eye_sum := 0) -> Dictionary:
	return {DiceScoring.CTX_MATERIAL_LEVELS: {slot: {"level": level, "eye_sum": eye_sum}}}

func test_amber_at_every_level():
	assert_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, NO_CHARMS, 1, 5), 25.0, "20 + 5")
	assert_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, NO_CHARMS, 2, 5), 50.0, "10 × 5")
	assert_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, NO_CHARMS, 3, 5), 25.0, "5², unter 10 Augen weniger - gewollt")
	assert_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, NO_CHARMS, 3, 40), 1600.0)

func test_amber_squares_in_float():
	var eyes := 3000000000
	assert_almost_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, NO_CHARMS, 3, eyes), 9.0e18, 1.0e6,
		"Augen² sprengt int nicht")

func test_amber_keeps_the_amber_room_surplus_on_every_level():
	var surplus := float(MaterialEffects.AMBER_ROOM_SURPLUS)
	var room := _ids([Charm.AMBER_ROOM])
	assert_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, room, 1, 5), 25.0 + surplus)
	assert_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, room, 2, 5), 50.0 + surplus)
	assert_eq(MaterialEffects.base_once_for(DieMaterial.AMBER, room, 3, 5), 25.0 + surplus)

func test_amber_levels_flow_through_the_score():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.AMBER, "", "", "", "", ""])
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 1)),
		90.0, "(10+5+5+25) × 2")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 2)),
		140.0, "(10+5+5+50) × 2")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 3)),
		90.0, "(10+5+5+25) × 2")

func test_ruby_at_every_level_never_crits():
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, NO_CHARMS, 1), 4)
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, NO_CHARMS, 2), 10)
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, NO_CHARMS, 3), 5, "Mult + Augen")
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 40, NO_CHARMS, 3), 40)
	for level in [1, 2, 3]:
		assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.RUBY, 5, NO_CHARMS, level), 1.0, "Rubin kritet nie")

func test_ruby_keeps_the_blood_diamond_additive_on_every_level():
	var diamond := _ids([Charm.BLOOD_DIAMOND])
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, diamond, 1), 9, "4 + 5")
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, diamond, 2), 15, "10 + 5")
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, diamond, 3), 10, "5 + 5")
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, _ids([Charm.BLOOD_DIAMOND, Charm.BLOOD_DIAMOND]), 2), 15,
		"kein Stapeln je Exemplar")

func test_ruby_levels_flow_through_the_score():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.RUBY, "", "", "", "", ""])
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 1)),
		120.0, "20 × (2 + 4)")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 2)),
		240.0, "20 × (2 + 10)")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 3)),
		140.0, "20 × (2 + 5)")

func test_glass_crits_on_every_level():
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.GLASS, 5, NO_CHARMS, 1), 0, "Glas addiert nie")
	assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.GLASS, 6, NO_CHARMS, 1), 2.0)
	assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.GLASS, 6, NO_CHARMS, 2), 3.0)
	assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.GLASS, 193, NO_CHARMS, 3), 9.0, "höchste Ziffer")
	assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.GLASS, 6, NO_CHARMS, 3), 6.0)
	assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.GLASS, 11, NO_CHARMS, 3), 1.0, "×1 ist kein Krit")
	assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.GLASS, 0, NO_CHARMS, 3), 1.0, "nie unter ×1")

func test_glass_levels_flow_through_the_score():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.GLASS, "", "", "", "", ""])
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 1)),
		80.0, "20 × (2 ×2)")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 2)),
		120.0, "20 × (2 ×3)")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, _ctx_lvl(0, 3)),
		200.0, "20 × (2 ×5)")

## Eine Seite trägt genau EIN Material - also höchstens ein Material-Krit.
func test_only_glass_can_crit():
	assert_eq(MaterialEffects.mult_crit_once_for("", 5, NO_CHARMS, 2), 1.0)
	assert_eq(MaterialEffects.mult_crit_once_for(DieMaterial.AMBER, 5, NO_CHARMS, 2), 1.0)

# Der Material-Krit schlägt an der Position SEINES Würfels ein.

func test_material_crit_fires_at_its_own_die_not_at_the_end():
	# Glas auf Slot 0 (Krit ×2), Rubin auf Slot 1 (+4 Mult danach).
	# Feuerte der Krit erst am Ende, wäre es (2+4)×2 = 12 statt 8.
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.GLASS, DieMaterial.RUBY, "", "", "", ""])
	var score := DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats)
	assert_eq(score, 160.0, "20 × (2 ×2 + 4)")

func test_the_material_crit_lands_in_the_die_phase_beherit_only_after_it():
	# Slot 0: Mult 3 -> Glas-Krit ×2 = 6, dann Rubin +4 = 10 - und ERST in der
	# Charm-Phase Beherit ×6 (1 + niedrigste gewertete 5) = 60.
	var dice := _d([5, 5, 5, 2, 3, 6])
	var mats := _m([DieMaterial.GLASS, DieMaterial.RUBY, "", "", "", ""])
	var score := DiceScoring.score_category(DiceScoring.THREE_KIND, dice, _ids([Charm.BEHERIT]), false, mats)
	assert_eq(score, 1980.0, "33 × 60")

func test_breakdown_mirrors_the_material_crit():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.GLASS, DieMaterial.RUBY, "", "", "", ""])
	var ctx := {}
	var breakdown := ScoreBreakdown.build(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, ctx)
	assert_eq(float(breakdown["total"]), DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, ctx))
	var first_step: Dictionary = breakdown["die_steps"][0]
	assert_eq(int(first_step["crit_x"]), 2, "der Material-Krit steht im Schritt")
	assert_eq((first_step["crit_charm_indices"] as Array).size(), 0, "kein Charm-Index dafür")
	var activation: Dictionary = ((first_step["die_triggers"] as Array)[0]["firings"] as Array)[0]
	assert_true(bool(activation["crit_from_die"]), "der Strahl kommt vom Würfel, nicht vom Dock-Pad")

# Gold: Einerstelle, Einer + Zehner, Quersumme der Augen.

func test_digit_helpers():
	assert_eq(MaterialEffects.last_digit(59), 9)
	assert_eq(MaterialEffects.tens_digit(59), 5)
	assert_eq(MaterialEffects.tens_digit(7), 0)
	assert_eq(MaterialEffects.digit_sum(9999), 36)
	assert_eq(MaterialEffects.digit_sum(0), 0)
	assert_eq(MaterialEffects.highest_digit(193), 9)
	assert_eq(MaterialEffects.highest_digit(1000), 1)
	assert_eq(MaterialEffects.highest_digit(-47), 7, "das Vorzeichen zählt nicht")

func test_gold_at_every_level():
	assert_eq(MaterialEffects.gold_money_once_for(DieMaterial.GOLD, 1, 59, 0, NO_CHARMS), 9)
	assert_eq(MaterialEffects.gold_money_once_for(DieMaterial.GOLD, 2, 59, 0, NO_CHARMS), 14, "59 → $14")
	assert_eq(MaterialEffects.gold_money_once_for(DieMaterial.GOLD, 3, 9999, 0, NO_CHARMS), 36, "9999 → $36")
	assert_eq(MaterialEffects.gold_money_once_for(DieMaterial.GOLD, 1, 10, 0, NO_CHARMS), 0, "eine 0 zahlt nichts")
	assert_eq(MaterialEffects.gold_money_once_for(DieMaterial.RUBY, 1, 59, 0, NO_CHARMS), 0)

func test_gold_levels_through_the_take():
	var defs: Array[DieDefinition] = [_die([59, 2, 3, 4, 5, 6], [DieMaterial.GOLD, "", "", "", "", ""], {0: 2})]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GOLD]), _p([0]))
	assert_eq(report.total_money(), 14)
	var rich: Array[DieDefinition] = [_die([9999, 2, 3, 4, 5, 6], [DieMaterial.GOLD, "", "", "", "", ""], {0: 3})]
	assert_eq(MaterialEffects.apply_take_effects(rich, _p([0]), _m([DieMaterial.GOLD]), _p([0])).total_money(), 36)

func test_gold_ignores_the_other_gold_faces_of_its_die():
	var gilded := _die([5, 2, 3, 4, 5, 6], [DieMaterial.GOLD, DieMaterial.GOLD, DieMaterial.GOLD, "", "", ""], {0: 2, 2: 2})
	var defs: Array[DieDefinition] = [gilded]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GOLD]), _p([0]))
	assert_eq(report.total_money(), 5, "Stufe 2 mit 5 Augen: 5 + 0, keine Nachbar-Zuschläge mehr")

func test_gold_keeps_the_goldsmith_surplus_on_every_level():
	var defs: Array[DieDefinition] = [_die([59, 2, 3, 4, 5, 6], [], {0: 2})]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GOLD]), _p([0]), _ids([Charm.GOLDSMITH]))
	assert_eq(report.total_money(), 17, "$14 + $3 Aufschlag")

func test_gold_reads_the_eyes_each_firing_starts_with():
	# Helium hebt die obere Seite je Zündung: die zweite Argon-Zündung liest die gewachsene Zahl.
	var def := _die([9, 2, 3, 4, 5, 6], [DieMaterial.GOLD, "", "", "", "", ""])
	var souls := _ids([Essence.ARGON, Essence.HELIUM])
	var essences := {0: souls}
	var plan := MaterialEffects.plan_activation_money([def] as Array[DieDefinition], _p([0]),
		_m([DieMaterial.GOLD]), _p([0]), NO_CHARMS, -1, essences, _p([0]))
	var firings: Array = []
	for group: Dictionary in plan[0]["groups"]:
		firings.append_array(group["firings"])
	assert_eq(firings.size(), 2)
	var grown := 9 + EssenceEffects.face_growth_of(souls, NO_CHARMS, 9)
	assert_ne(grown, 9, "Helium wächst die Seite")
	assert_eq(firings[0], 9)
	assert_eq(firings[1], MaterialEffects.last_digit(grown), "die zweite Zündung zahlt die Ziffer des neuen Werts")

# Knochen: +3, dann 10 % und 20 % (aufgerundet, ohne Mindestschritt) - je Aktivierung neu.

func test_bone_grows_by_three_on_level_one():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.BONE]), _p([0]))
	assert_eq(defs[0].faces[0], 8, "Stufe 1 wächst flach +3")
	assert_eq(report.grown, [0])

func test_bone_grows_by_percent_on_levels_two_and_three():
	var cases := [[100, 2, 110], [30, 2, 33], [5, 2, 6], [100, 3, 120], [7, 3, 9], [30, 3, 36]]
	for case in cases:
		var defs: Array[DieDefinition] = [_die([int(case[0]), 2, 3, 4, 5, 6], [], {0: int(case[1])})]
		MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.BONE]), _p([0]))
		assert_eq(defs[0].faces[0], int(case[2]), "%d Augen, Stufe %d" % [case[0], case[1]])

func test_the_magic_card_grows_only_the_combination_bone():
	# Die Nehmen-Seite muss dieselbe Grenze ziehen wie die Wertung: die Zauberkarte
	# gibt dem Kombinations-Würfel einen zweiten Antritt, dem nur mitgewerteten nicht.
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6]), _die([5, 2, 3, 4, 5, 6])]
	MaterialEffects.apply_take_effects(defs, _p([0, 0]), _m([DieMaterial.BONE, DieMaterial.BONE]),
		_p([0, 1]), _ids([Charm.MAGIC_CARD]), -1, {}, _p([0, 1]), false, _p([0, 1]), 0, 0,
		[] as Array[DieDefinition], _p([0]))
	assert_eq(defs[0].faces[0], 11, "Kombinations-Würfel: zwei Auslösungen à +3")
	assert_eq(defs[1].faces[0], 8, "nur mitgewertet: eine Auslösung")

func test_bone_keeps_the_glue_surplus():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6])]
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.BONE]), _p([0]), _ids([Charm.BONE_GLUE]))
	assert_eq(defs[0].faces[0], 11, "+3 (Stufe 1) +3 (Aufschlag)")

func test_percent_bone_compounds_per_marrow_trigger():
	# Knochenmark gibt eine zweite Auslösung; Stufe 2 rechnet ihren Prozentschritt am
	# schon gewachsenen Wert neu (40 -> +4+3 = 47 -> +5+3 = 55).
	var defs: Array[DieDefinition] = [_die([40, 2, 3, 4, 5, 6], [], {0: 2})]
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.BONE]), _p([0]),
		_ids([Charm.BONE_GLUE, Charm.BONE_MARROW]))
	assert_eq(defs[0].faces[0], 55)

# Kupfer: 1, 2, 3 Energie.

func test_copper_at_every_level():
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.COPPER, 1, NO_CHARMS), 1)
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.COPPER, 2, NO_CHARMS), 2)
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.COPPER, 3, NO_CHARMS), 3)

# Härteofen: nur Seiten der Stufe 3 wirken doppelt.

func test_the_kiln_doubles_level_three_only():
	var kiln := _ids([Charm.KILN])
	assert_eq(MaterialEffects.payoff_repeats(2, kiln), 1)
	assert_eq(MaterialEffects.payoff_repeats(3, kiln), 2)
	assert_eq(MaterialEffects.payoff_repeats(3, NO_CHARMS), 1)
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.COPPER, 2, kiln), 2)
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.COPPER, 3, kiln), 6)
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, kiln, 2), 10)
	assert_eq(MaterialEffects.mult_once_for(DieMaterial.RUBY, 5, kiln, 3), 10, "(Augen) × 2")
	assert_eq(MaterialEffects.gold_money_once_for(DieMaterial.GOLD, 3, 59, 0, kiln), 28)

func test_the_kiln_strikes_the_glass_crit_twice_on_level_three():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.GLASS, "", "", "", "", ""])
	var kiln := _ids([Charm.KILN])
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, kiln, false, mats, {}, _ctx_lvl(0, 2)),
		120.0, "Stufe 2: ein Schlag ×3")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, kiln, false, mats, {}, _ctx_lvl(0, 3)),
		1000.0, "Stufe 3: zwei Schläge ×5")

# Firnis: eine Stufe höher in der Wertung, höchstens 3.

func test_varnish_raises_the_scored_level_by_one():
	var varnish := _ids([Essence.VARNISH])
	assert_eq(EssenceEffects.boosted_level(1, varnish), 2)
	assert_eq(EssenceEffects.boosted_level(2, varnish), 3)
	assert_eq(EssenceEffects.boosted_level(3, varnish), 3, "höchstens 3")
	assert_eq(EssenceEffects.boosted_level(0, varnish), 0, "eine nackte Seite bleibt nackt")
	assert_eq(EssenceEffects.boosted_level(1, NO_CHARMS), 1)

# Quarz: weitere Auslösungen der Seite, additiv auf der Seiten-Achse.

func test_quartz_activations_per_level():
	assert_eq(MaterialEffects.quartz_activations(DieMaterial.QUARTZ, 1), 1)
	assert_eq(MaterialEffects.quartz_activations(DieMaterial.QUARTZ, 2), 2)
	assert_eq(MaterialEffects.quartz_activations(DieMaterial.QUARTZ, 3), 3)
	assert_eq(MaterialEffects.quartz_activations(DieMaterial.RUBY, 3), 0)
	assert_eq(MaterialEffects.quartz_activations(DieMaterial.QUARTZ, 0), 0)

func test_quartz_fires_the_face_again_in_the_score():
	# Paar Fünfer, Quarz II auf Slot 0: die Seite zählt dreimal - (10 + 5 × 3 + 5) × 2.
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.QUARTZ, "", "", "", "", ""])
	var ctx := {DiceScoring.CTX_MATERIAL_LEVELS: {0: {"level": 2, "raw_level": 2}}}
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, ctx), 60.0)
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats), 50.0, "Stufe 1: zweimal")
	var breakdown := ScoreBreakdown.build(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, ctx)
	assert_eq(float(breakdown["total"]), 60.0, "die Schrittliste zählt dieselben Zündungen")
	assert_eq(_firings(breakdown["die_steps"][0]).size(), 3)

func test_quartz_counts_its_true_level_not_the_varnish():
	# Firnis hebt die Wertung, die Zahl der Zündungen bleibt bei der echten Stufe.
	var dice := _d([5, 5, 1, 2, 3, 6])
	var mats := _m([DieMaterial.QUARTZ, "", "", "", "", ""])
	var ctx := {DiceScoring.CTX_MATERIAL_LEVELS: {0: {"level": 2, "raw_level": 1}}}
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, NO_CHARMS, false, mats, {}, ctx), 50.0)

func test_quartz_stacks_with_a_retrigger_charm():
	assert_eq(MaterialEffects.face_trigger_count(6, _ids([Charm.RABBITS_FOOT]),
		MaterialEffects.quartz_activations(DieMaterial.QUARTZ, 2)), 4, "1 + Hasenpfote + 2")

func test_quartz_activations_drive_the_take():
	# Helium wächst je Zündung: Quarz III zündet viermal, die Def landet auf der Simulation.
	var def := _die([6, 2, 3, 4, 5, 6], [DieMaterial.QUARTZ, "", "", "", "", ""], {0: 3})
	def.essence_id = Essence.HELIUM
	var defs: Array[DieDefinition] = [def]
	var essences := {0: Essence.HELIUM}
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.QUARTZ]), _p([0]), NO_CHARMS, -1, essences, _p([0]))
	var activations := MaterialEffects.total_trigger_count(0, NO_CHARMS, 6, -1, _ids([Essence.HELIUM]), false, 0, 3)
	assert_eq(activations, 4)
	assert_eq(defs[0].faces[0], MaterialEffects.value_after_activations(6, activations, DieMaterial.QUARTZ,
		NO_CHARMS, 3, _ids([Essence.HELIUM])))

# Glas: in jeder Stufe −20 %, aufgerundet.

func test_glass_shrinks_by_a_fifth_on_level_one():
	var defs: Array[DieDefinition] = [_die([40, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]))
	assert_eq(defs[0].faces[0], 32, "20 % von 40")
	assert_eq(report.shrunk, [0])

func test_glass_shrinks_by_a_fifth_on_every_level():
	for level in [2, 3]:
		var defs: Array[DieDefinition] = [_die([40, 2, 3, 4, 5, 6], [], {0: level})]
		MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]))
		assert_eq(defs[0].faces[0], 32, "Stufe %d" % level)

func test_glass_always_loses_at_least_one():
	# Aufgerundet, damit auch eine kleine Seite wirklich fällt.
	var defs: Array[DieDefinition] = [_die([3, 2, 3, 4, 5, 6], [], {0: 2})]
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]))
	assert_eq(defs[0].faces[0], 2, "3 verliert 1")

func test_glass_stops_at_the_floor():
	var defs: Array[DieDefinition] = [_die([1, 2, 3, 4, 5, 6])]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]))
	assert_eq(defs[0].faces[0], EtchingEffects.MIN_FACE_VALUE, "unter den Boden geht nichts")
	assert_eq(report.shrunk, [], "was nicht fällt, meldet auch nichts")

func test_glass_shrinks_to_the_lungs_floor():
	# Die Glasbläserpfeife hebt nur den Boden: der Schritt läuft weiter.
	var defs: Array[DieDefinition] = [_die([40, 2, 3, 4, 5, 6])]
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([DieMaterial.GLASS]), _p([0]), _ids([Charm.GLASSBLOWER_LUNG]))
	assert_eq(defs[0].faces[0], 32, "−20 % - auch mit Lunge")
	var low: Array[DieDefinition] = [_die([7, 2, 3, 4, 5, 6])]
	MaterialEffects.apply_take_effects(low, _p([0]), _m([DieMaterial.GLASS]), _p([0]), _ids([Charm.GLASSBLOWER_LUNG]))
	assert_eq(low[0].faces[0], MaterialEffects.GLASSBLOWER_LUNG_FLOOR, "7 − 2 = 5, der Boden hält auf 6")

# --- Wertwandel ZWISCHEN den Aktivierungen --------------------------------------
# Knochen wächst, Glas schrumpft und Helium hebt mitten im Zug: die zweite
# Auslösung zählt schon den neuen Wert. Simulation (DiceScoring) und Buchung
# (apply_take_effects) rechnen dieselbe Kette - dieser Block sichert das ab.

## Fälle: [Seitenwert, Seiten-Material, Charms, Stufe, Essenz].
func _mutation_cases() -> Array:
	return [
		[5, DieMaterial.BONE, [], 1, ""],
		[5, DieMaterial.BONE, [Charm.BONE_GLUE], 1, ""],
		[5, DieMaterial.BONE, [Charm.BONE_MARROW], 1, ""],
		[5, DieMaterial.BONE, [Charm.BONE_GLUE, Charm.BONE_MARROW], 2, ""],
		[40, DieMaterial.BONE, [], 1, ""],
		[40, DieMaterial.BONE, [], 2, ""],
		[40, DieMaterial.GLASS, [], 1, ""],
		[40, DieMaterial.GLASS, [], 2, ""],
		[40, DieMaterial.GLASS, [], 3, ""],
		[40, DieMaterial.BONE, [], 3, ""],
		[40, DieMaterial.BONE, [Charm.KILN], 3, ""],
		[8, DieMaterial.GLASS, [Charm.GLASSBLOWER_LUNG], 2, ""],
		[3, DieMaterial.GLASS, [], 2, ""],
		[6, "", [], 1, Essence.HELIUM],
		[6, DieMaterial.BONE, [], 1, Essence.HELIUM],
		[40, DieMaterial.GLASS, [], 2, Essence.NITROGEN],
	]

func test_take_effects_land_on_the_simulated_running_value():
	# Die Zeremonie zeigt den Zwischenstand aus der Simulation - endet sie
	# woanders als die Def, springt die Zahl nach dem Zählen.
	for case in _mutation_cases():
		var value: int = case[0]
		var face_material: String = case[1]
		var level: int = case[3]
		var essence_id: String = case[4]
		# Die Echo-Kammer stapelt Aktivierungen, ohne die Essenz zu belegen -
		# so lässt sich jeder Fall ein-, zwei- und dreifach prüfen.
		for echoes in 3:
			var ids := _ids(case[2])
			for _e in echoes:
				ids.append(Charm.ECHO_CHAMBER)
			var defs: Array[DieDefinition] = [
				_die([value, 2, 3, 4, 5, 6], [face_material, "", "", "", "", ""], {0: level})]
			defs[0].essence_id = essence_id
			var essences := {0: essence_id} if essence_id != "" else {}
			MaterialEffects.apply_take_effects(defs, _p([0]), _m([face_material]), _p([0]),
				ids, 0, essences, _p([0]))
			var activations := MaterialEffects.total_trigger_count(0, ids, value, 0, _ids([essence_id] if essence_id != "" else []))
			assert_eq(defs[0].faces[0],
				MaterialEffects.value_after_activations(value, activations, face_material,
					ids, level, _ids([essence_id] if essence_id != "" else [])),
				"Wert %d, Seite '%s', Zustand %d, Essenz '%s', %d Echos" % [value, face_material, level, essence_id, echoes])

func test_the_six_pack_take_lands_on_the_simulated_running_value():
	# Volle Hand: der Knochen tritt zweimal an, wächst also 5 -> 7 -> 9. Die
	# Buchung muss exakt dort landen, wo die Simulation aufhört.
	var ids := _ids([Charm.SIX_PACK])
	var defs: Array[DieDefinition] = []
	for _i in 6:
		defs.append(_die([5, 2, 3, 4, 5, 6], [DieMaterial.BONE, "", "", "", "", ""]))
	var slots := _p([0, 1, 2, 3, 4, 5])
	var mats := _m([DieMaterial.BONE, DieMaterial.BONE, DieMaterial.BONE,
		DieMaterial.BONE, DieMaterial.BONE, DieMaterial.BONE])
	MaterialEffects.apply_take_effects(defs, _p([0, 0, 0, 0, 0, 0]), mats, slots, ids, -1, {}, slots)
	var activations := MaterialEffects.total_trigger_count(0, ids, 5, -1, _ids([]), false, 0, 0, 6)
	assert_eq(activations, 2)
	assert_eq(defs[0].faces[0],
		MaterialEffects.value_after_activations(5, activations, DieMaterial.BONE, ids))

func test_a_single_activation_is_unchanged_by_the_running_value():
	# Ohne zweite Auslösung darf der Wertwandel nichts verschieben.
	var mats := _m([DieMaterial.BONE, "", "", "", "", ""])
	var score := DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5, 1, 2, 3, 4]), NO_CHARMS, false, mats)
	assert_eq(score, (10 + 5 + 5) * 2)

## Alle Zündungen eines Würfel-Schritts, über die Trigger-Gruppen hinweg.
func _firings(step: Dictionary) -> Array:
	var out: Array = []
	for group in step["die_triggers"]:
		out.append_array(group["firings"])
	return out

func test_the_second_activation_counts_the_grown_bone():
	# Argon löst zweimal aus: 5 Augen, dann 8 (der Knochen wuchs dazwischen).
	var mats := _m([DieMaterial.BONE, "", "", "", "", ""])
	var score := DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5, 1, 2, 3, 4]),
		NO_CHARMS, false, mats, {}, _argon(0))
	assert_eq(score, float((10 + 5 + 8 + 5) * 2))

func test_the_second_activation_counts_the_shrunken_glass():
	# Basis zählt 6 dann 4 (−20 %, aufgerundet 2); jede Zündung kritet ×2.
	var mats := _m([DieMaterial.GLASS, "", "", "", "", ""])
	var score := DiceScoring.score_category(DiceScoring.TWO_KIND, _d([6, 6, 1, 2, 3, 4]),
		NO_CHARMS, false, mats, {}, _argon(0))
	assert_eq(score, float((10 + 6 + 4 + 6) * (2 * 2 * 2)))

func test_preview_and_take_agree_on_a_growing_bone():
	# Vorschau (best_hand) und Nahme (score_category) laufen durch dieselbe
	# Rechnung - der laufende Wert darf sie nicht auseinanderbringen.
	var mats := _m([DieMaterial.BONE, "", "", "", "", ""])
	var dice := _d([5, 5, 1, 2, 3, 4])
	var hand := DiceScoring.best_hand(dice, NO_CHARMS, false, mats, {}, _argon(0))
	assert_eq(int(hand["score"]),
		DiceScoring.score_category(String(hand["key"]), dice, NO_CHARMS, false, mats, {}, _argon(0)))

func test_the_running_value_rides_the_physical_face_not_the_transform():
	# Glückszigaretten zeigen die 1 als 6, gewachsen wird die ECHTE Seite:
	# Auslösung 1 zählt 6, Auslösung 2 die gewachsene 4.
	var mats := _m([DieMaterial.BONE, "", "", "", "", ""])
	var ids := _ids([Charm.LUCKY_CIGARETTES])
	var score := DiceScoring.score_category(DiceScoring.TWO_KIND, _d([1, 1, 3, 4, 5, 2]),
		ids, false, mats, {}, _argon(0))
	assert_eq(score, float((10 + 6 + 4 + 6) * 2))

func test_breakdown_carries_the_value_of_every_activation():
	var mats := _m([DieMaterial.BONE, "", "", "", "", ""])
	var breakdown := ScoreBreakdown.build(DiceScoring.TWO_KIND, _d([5, 5, 1, 2, 3, 4]),
		NO_CHARMS, false, mats, {}, _argon(0))
	var acts: Array = _firings(breakdown["die_steps"][0])
	assert_eq(acts.size(), 2, "Argon löst zweimal aus")
	assert_eq(acts[0]["value"], 5)
	assert_eq(acts[0]["value_after"], 8, "zwischen den Zählungen gewachsen")
	assert_eq(acts[1]["value"], 8)
	assert_eq(acts[1]["value_after"], 11)

# --- Gleichrichter: der LETZTE Wertwandel des Zuges ------------------------------

## Drei gewertete Würfel mit den Werten a/b/c, alle ohne Material.
func _rectifier_defs(values: Array) -> Array[DieDefinition]:
	var defs: Array[DieDefinition] = []
	for v: int in values:
		defs.append(_die([v, 2, 3, 4, 5, 6]))
	return defs

func test_the_rectifier_levels_the_scored_faces_to_the_rounded_mean():
	# 2 + 3 + 6 = 11, /3 = 3,67 -> aufgerundet 4.
	var defs := _rectifier_defs([2, 3, 6])
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0, 0]), _m(["", "", ""]),
		_p([0, 1, 2]), _ids([Charm.RECTIFIER]))
	for i in 3:
		assert_eq(defs[i].faces[0], 4, "Slot %d steht auf dem Mittelwert" % i)
	assert_eq(report.grown, [0, 1], "die beiden niedrigen sind gewachsen")
	assert_eq(report.shrunk, [2], "der hohe ist geschrumpft")

func test_the_rectifier_runs_after_the_value_mutations():
	# Der Knochen wächst erst von 5 auf 8, DANN wird gemittelt: (8 + 2) / 2 = 5.
	var defs := _rectifier_defs([5, 2])
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0]),
		_m([DieMaterial.BONE, ""]), _p([0, 1]), _ids([Charm.RECTIFIER]))
	assert_eq(defs[0].faces[0], 5, "der gewachsene Knochen fällt auf den Mittelwert")
	assert_eq(defs[1].faces[0], 5)
	assert_true(report.grown.has(0), "gewachsen ist er trotzdem gemeldet")

func test_the_rectifier_ignores_protection():
	# Stickstoff mindert keinen Ausgleich: (6 + 2) / 2 = 4 für beide.
	var defs := _rectifier_defs([6, 2])
	defs[0].essence_id = Essence.NITROGEN
	MaterialEffects.apply_take_effects(defs, _p([0, 0]), _m(["", ""]), _p([0, 1]),
		_ids([Charm.RECTIFIER]), -1, {0: Essence.NITROGEN})
	assert_eq(defs[0].faces[0], 4, "der Gleichrichter gleicht auch die geschützte Seite an")
	assert_eq(defs[1].faces[0], 4)

func test_the_rectifier_still_grows_a_protected_face():
	# Schutz wehrt nur den Verlust ab: (2 + 6) / 2 = 4, Slot 0 steigt.
	var defs := _rectifier_defs([2, 6])
	defs[0].essence_id = Essence.NITROGEN
	MaterialEffects.apply_take_effects(defs, _p([0, 0]), _m(["", ""]), _p([0, 1]),
		_ids([Charm.RECTIFIER]), -1, {0: Essence.NITROGEN})
	assert_eq(defs[0].faces[0], 4)

func test_the_rectifier_leaves_unscored_dice_alone():
	var defs := _rectifier_defs([2, 6, 5])
	MaterialEffects.apply_take_effects(defs, _p([0, 0, 0]), _m(["", "", ""]), _p([0, 1]),
		_ids([Charm.RECTIFIER]), -1, {}, _p([]), false, _p([0, 1, 2]))
	assert_eq(defs[0].faces[0], 4, "(2 + 6) / 2 = 4")
	assert_eq(defs[1].faces[0], 4)
	assert_eq(defs[2].faces[0], 5, "der ungewertete Würfel bleibt, wie er liegt")

func test_without_the_rectifier_nothing_levels():
	var defs := _rectifier_defs([2, 3, 6])
	MaterialEffects.apply_take_effects(defs, _p([0, 0, 0]), _m(["", "", ""]), _p([0, 1, 2]))
	assert_eq(defs[0].faces[0], 2)
	assert_eq(defs[2].faces[0], 6)

# --- Datensatz: der Zustand gehört dem Würfel, nicht der geteilten Vorlage ------

func test_instantiate_and_become_copy_the_levels():
	var def := _die([5, 2, 3, 4, 5, 6], [], {2: 2})
	var copy := def.instantiate()
	assert_eq(copy.levels[2], 2)
	copy.levels[2] = 1
	assert_eq(def.levels[2], 2, "die Kopie teilt das Array nicht")
	var host := DieDefinition.new()
	host.become(def)
	assert_eq(host.levels[2], 2)
	host.levels[2] = 1
	assert_eq(def.levels[2], 2, "become teilt das Array nicht")

func test_a_fresh_definition_has_no_levels():
	assert_eq(DieDefinition.new().levels, [0, 0, 0, 0, 0, 0] as Array[int])

# --- raise: eine Stufe höher, höchstens MAX_LEVEL --------------------------------

func test_raise_lifts_the_face_one_level_at_a_time():
	var def := DieDefinition.new()
	def.set_face_material(0, DieMaterial.RUBY)
	assert_eq(def.material_level(0), 1, "ein frisches Material steht auf Stufe 1")
	assert_true(def.raise(0))
	assert_eq(def.material_level(0), 2)
	assert_true(def.raise(0))
	assert_eq(def.material_level(0), DieMaterial.MAX_LEVEL)
	assert_false(def.raise(0), "Stufe 3 ist das Ende")
	assert_eq(def.material_level(0), 3)

func test_raise_needs_a_material():
	var def := DieDefinition.new()
	assert_false(def.raise(0), "eine nackte Seite hat nichts zu heben")
	assert_eq(def.material_level(0), 0)

func test_raise_ignores_faces_out_of_range():
	var def := DieDefinition.new()
	assert_false(def.raise(-1))
	assert_false(def.raise(9))

# --- set_face_material: EINZIGER Schreibweg, setzt die Stufe ----------------------

func test_set_face_material_resets_the_level():
	var def := _die([5, 2, 3, 4, 5, 6], [DieMaterial.RUBY, "", "", "", "", ""], {0: 2})
	def.set_face_material(0, DieMaterial.GOLD)
	assert_eq(def.materials[0], DieMaterial.GOLD)
	assert_eq(def.material_level(0), 1, "ein neues Material bringt seine eigene Stufe")

func test_set_face_material_takes_a_level():
	var def := DieDefinition.new()
	def.set_face_material(0, DieMaterial.GOLD, 2)
	assert_eq(def.material_level(0), 2)
	def.set_face_material(1, DieMaterial.GOLD, 7)
	assert_eq(def.material_level(1), DieMaterial.MAX_LEVEL, "nie über MAX_LEVEL")

func test_set_face_material_clears_the_level_when_wiped():
	var def := _die([5, 2, 3, 4, 5, 6], [DieMaterial.RUBY, "", "", "", "", ""], {0: 2})
	def.set_face_material(0, "")
	assert_eq(def.material_level(0), 0, "ohne Material keine Stufe")

func test_set_face_material_leaves_other_faces_alone():
	var def := _die([5, 2, 3, 4, 5, 6], [DieMaterial.RUBY, DieMaterial.GOLD, "", "", "", ""], {0: 1, 1: 2})
	def.set_face_material(0, DieMaterial.AMBER)
	assert_eq(def.material_level(1), 2, "die Nachbarseite behält ihre Stufe")

func test_set_face_material_ignores_faces_out_of_range():
	var def := _die([5, 2, 3, 4, 5, 6])
	def.set_face_material(-1, DieMaterial.GOLD)
	def.set_face_material(9, DieMaterial.GOLD)
	assert_eq(def.materials, _m(["", "", "", "", "", ""]), "nichts geschrieben")

# --- Zündungs-Geld: was an einer Zündung hängt, zahlt in ihrem Moment ------------
# plan_activation_money plant es in derselben Verschachtelung, die der Zug läuft;
# der Zug meldet es nur noch als Summe (activation_money) und bucht es NICHT.
# Diese Batterie hält Plan, Bericht und Schrittliste auf einer Zahl.

## Summiert einen Plan von Hand - so bleibt der Test unabhängig von der Summe,
## die MaterialEffects selbst zieht.
func _plan_sum(plan: Dictionary) -> int:
	var total := 0
	for slot in plan:
		var entry: Dictionary = plan[slot]
		for group: Dictionary in entry["groups"]:
			for amount: int in group["firings"]:
				total += amount
			for amount: int in group["links"]:
				total += amount
	return total

## Fälle: [Name, Seiten-Material, Stufe, Charms, Seelen, Rest].
func _activation_money_cases() -> Array:
	return [
		["Neon einfach", "", 1, [], [Essence.NEON], {}],
		["Neon × Argon", "", 1, [], [Essence.NEON, Essence.ARGON], {}],
		["Neon × Quecksilberdampf", "", 1, [], [Essence.NEON, Essence.MERCURY_VAPOR], {}],
		["Gold Stufe 1", DieMaterial.GOLD, 1, [], [], {}],
		["Gold Stufe 2", DieMaterial.GOLD, 2, [], [], {}],
		["Gold Stufe 3", DieMaterial.GOLD, 3, [], [], {}],
		["Gold im Härteofen", DieMaterial.GOLD, 3, [Charm.KILN], [], {}],
		["Quarz + Seele", DieMaterial.QUARTZ, 2, [], [Essence.NEON], {}],
		["Gold + Seele", DieMaterial.GOLD, 1, [], [Essence.NEON], {}],
	]

func test_activation_money_is_planned_exactly_as_the_take_reports_it():
	for case in _activation_money_cases():
		var label: String = case[0]
		var mats := _m([case[1], "", DieMaterial.GOLD, "", "", ""])
		var def := _die([5, 2, 3, 4, 5, 6], mats, {0: int(case[2]), 2: 1})
		var ids := _ids(case[3])
		var souls := _ids(case[4])
		var essences := {0: souls} if not souls.is_empty() else {}
		var plan := MaterialEffects.plan_activation_money([def] as Array[DieDefinition], _p([0]),
			_m([case[1]]), _p([0]), ids, -1, essences, _p([0]), false)
		var report := MaterialEffects.apply_take_effects([def] as Array[DieDefinition], _p([0]),
			_m([case[1]]), _p([0]), ids, -1, essences, _p([0]), false, _p([0]))
		assert_eq(report.activation_money, _plan_sum(plan), "%s: Plan == Bericht" % label)
		assert_eq(report.money, 0, "%s: nichts davon bleibt in money" % label)
		assert_gt(report.total_money(), 0, "%s: es floss überhaupt Geld" % label)

func test_the_breakdown_carries_the_same_activation_money():
	# Argon-Neon-Gold: zwei Würfel-Trigger, je eine Zündung - jede zahlt selbst.
	var mats := _m([DieMaterial.GOLD, "", "", "", "", ""])
	var def := _die([5, 5, 3, 4, 5, 6], mats)
	var defs: Array[DieDefinition] = [def, _die([5, 2, 3, 4, 5, 6])]
	var essences := {0: Essence.ARGON}
	var ctx := {DiceScoring.CTX_ESSENCES: essences}
	var plan := MaterialEffects.plan_activation_money(defs, _p([0, 0]),
		_m([DieMaterial.GOLD, ""]), _p([0, 1]), NO_CHARMS, -1, essences, _p([0, 1]))
	var breakdown := ScoreBreakdown.build(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS,
		false, _m([DieMaterial.GOLD, ""]), {}, ctx)
	ScoreBreakdown.attach_activation_money(breakdown, plan)
	var shown := 0
	for step: Dictionary in breakdown["die_steps"]:
		for group: Dictionary in step["die_triggers"]:
			for firing: Dictionary in group["firings"]:
				shown += int(firing.get("money", 0))
			for link: Dictionary in group["links"]:
				shown += int(link.get("money", 0))
	assert_eq(shown, _plan_sum(plan), "die Zeremonie zeigt exakt den Plan")
	assert_eq(shown, 2 * 5, "zwei Argon-Zündungen à $5")

func test_per_turn_money_stays_out_of_the_activation_plan():
	# Schwarzlicht zahlt je ZUG - es gehört weiter in money, damit der
	# Schluss-Komet es trägt.
	var lit := _die([5, 2, 3, 4, 5, 6])
	lit.essence_id = Essence.BLACK_LIGHT
	var idle := _die([5, 2, 3, 4, 5, 6])
	var defs: Array[DieDefinition] = [lit, idle]
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0]), _m(["", ""]), _p([0]),
		NO_CHARMS, -1, {0: Essence.BLACK_LIGHT}, _p([0]), false, _p([0, 1]))
	assert_eq(report.activation_money, 0, "nichts davon hängt an einer Zündung")
	assert_eq(report.money, EssenceEffects.BLACK_LIGHT_PER_DIE)

# --- Kaltverfestigung: ein Knochen auf Zeit -------------------------------------

func test_work_hardening_adds_its_eye_to_every_firing():
	# Sie legt ihr Auge ÜBER das, was sonst auf der Seite passiert - nie statt ihm.
	var no_ids: Array[String] = []
	assert_eq(MaterialEffects.mutate_value_once(5, "", NO_CHARMS, 1, no_ids, 1, 1), 6)
	assert_eq(MaterialEffects.mutate_link_value_once(5, "", NO_CHARMS, 1, no_ids, 1), 6,
		"auch das gezündete Glied")
	assert_eq(MaterialEffects.mutate_value_once(5, DieMaterial.BONE, NO_CHARMS, 1, no_ids, 1, 1),
		5 + MaterialEffects.BONE_GROWTH + 1, "additiv über dem Knochen")
	assert_eq(MaterialEffects.mutate_value_once(5, "", NO_CHARMS, 1, no_ids, 1, 0), 5,
		"ohne Klausel wächst nichts")

func test_work_hardening_lands_in_sim_and_def_alike():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6])]
	var no_defs: Array[DieDefinition] = []
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([""]), _p([0]),
		NO_CHARMS, -1, {}, _p([0]), false, _p([]), 0, 0, no_defs, _p([]), 1)
	assert_eq(defs[0].faces[0], 6, "eine Zündung, ein Auge")
	assert_true(report.grown.has(0), "die Seite meldet sich als gewachsen")

