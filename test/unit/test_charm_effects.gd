extends GutTest
## Tier-1-Tests der reinen Charm-Effektlogik (CharmEffects). Ein Test je Wirkungs-
## Hook; die Charm-ids kommen als Konstanten aus Charm, damit ein Tippfehler ein
## Compilerfehler wäre statt eines stillen No-ops.

func _ids(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

# --- Verwandlung (Wert für Kombination UND Punkte) ---------------------------

func test_transform_lucky_cigarettes_one_becomes_two():
	assert_eq(CharmEffects.transform_value(1, _ids([Charm.LUCKY_CIGARETTES])), 2)
	assert_eq(CharmEffects.transform_value(2, _ids([Charm.LUCKY_CIGARETTES])), 2, "nur 1 betroffen")

func test_transform_fox_tail_three_becomes_four():
	assert_eq(CharmEffects.transform_value(3, _ids([Charm.FOX_TAIL])), 4)

func test_transform_pencil_stub_two_becomes_three():
	assert_eq(CharmEffects.transform_value(2, _ids([Charm.PENCIL_STUB])), 3)

func test_transform_chains_pencil_into_fox_tail():
	# Feste Kettenreihenfolge: die verwandelte 2 wird zur 3 und weiter zur 4.
	var ids := _ids([Charm.PENCIL_STUB, Charm.FOX_TAIL])
	assert_eq(CharmEffects.transform_value(2, ids), 4)
	assert_eq(CharmEffects.transform_value(2, _ids([Charm.FOX_TAIL, Charm.PENCIL_STUB])), 4, "Besitz-Reihenfolge egal")

func test_transform_top_hat_four_becomes_five():
	assert_eq(CharmEffects.transform_value(4, _ids([Charm.TOP_HAT])), 5)
	assert_eq(CharmEffects.transform_value(3, _ids([Charm.TOP_HAT])), 3, "nur 4 betroffen")

func test_transform_silver_dollar_five_becomes_six():
	assert_eq(CharmEffects.transform_value(5, _ids([Charm.SILVER_DOLLAR])), 6)
	assert_eq(CharmEffects.transform_value(4, _ids([Charm.SILVER_DOLLAR])), 4, "nur 5 betroffen")

func test_transform_eight_knot_pulls_seven_and_nine_to_eight():
	var ids := _ids([Charm.EIGHT_KNOT])
	assert_eq(CharmEffects.transform_value(7, ids), 8)
	assert_eq(CharmEffects.transform_value(9, ids), 8)
	assert_eq(CharmEffects.transform_value(8, ids), 8, "die 8 bleibt")
	assert_eq(CharmEffects.transform_value(6, ids), 6, "unter 7 rührt er nichts an")

func test_transform_chain_lifts_a_one_all_the_way_to_six():
	# Aufsteigende Kette: 1 -> 2 -> 3 -> 4 -> 5 -> 6.
	var ids := _ids([Charm.LUCKY_CIGARETTES, Charm.PENCIL_STUB, Charm.FOX_TAIL, Charm.TOP_HAT, Charm.SILVER_DOLLAR])
	assert_eq(CharmEffects.transform_value(1, ids), 6)
	assert_eq(CharmEffects.transform_value(4, ids), 6, "auch von der Mitte aus")

func test_transform_is_idempotent():
	# best_hand -> score_category verwandelt doppelt - darf nichts ändern.
	var ids := _ids([Charm.LUCKY_CIGARETTES, Charm.PENCIL_STUB, Charm.FOX_TAIL,
		Charm.TOP_HAT, Charm.SILVER_DOLLAR, Charm.EIGHT_KNOT])
	for v in range(1, 13):
		var once := CharmEffects.transform_value(v, ids)
		assert_eq(CharmEffects.transform_value(once, ids), once, "Wert %d" % v)

func test_number_charms_read_the_last_digit_and_keep_the_tens():
	assert_eq(CharmEffects.transform_value(11, _ids([Charm.LUCKY_CIGARETTES])), 12)
	assert_eq(CharmEffects.transform_value(12, _ids([Charm.PENCIL_STUB])), 13)
	assert_eq(CharmEffects.transform_value(139, _ids([Charm.EIGHT_KNOT])), 138)
	assert_eq(CharmEffects.transform_value(20, _ids([Charm.PENCIL_STUB])), 20, "die Zehner zählen nicht")
	assert_eq(CharmEffects.retrigger_count(16, _ids([Charm.RABBITS_FOOT])), 1)
	assert_eq(CharmEffects.retrigger_count(24, _ids([Charm.RABBITS_FOOT])), 0)
	assert_eq(CharmEffects.retrigger_count(61, _ids([Charm.RABBITS_FOOT])), 0)

func test_transform_values_keeps_slots_aligned():
	assert_eq(CharmEffects.transform_values(_d([1, 5, 3]), _ids([Charm.LUCKY_CIGARETTES])), _d([2, 5, 3]))

# --- Retrigger (Würfel löst erneut aus) --------------------------------------

func test_retrigger_rabbits_foot_counts_sixes():
	assert_eq(CharmEffects.retrigger_count(6, _ids([Charm.RABBITS_FOOT])), 1)
	assert_eq(CharmEffects.retrigger_count(5, _ids([Charm.RABBITS_FOOT])), 0, "nur 6 betroffen")

func test_retrigger_stacks_per_copy():
	assert_eq(CharmEffects.retrigger_count(6, _ids([Charm.RABBITS_FOOT, Charm.RABBITS_FOOT])), 2)

func test_full_hand_retriggers_arm_only_on_all_six():
	var ids := _ids([Charm.SIX_PACK])
	assert_eq(CharmEffects.full_hand_retriggers(ids, 6), 1)
	assert_eq(CharmEffects.full_hand_retriggers(ids, 5), 0, "fünf Würfel reichen nicht")
	assert_eq(CharmEffects.full_hand_retriggers(ids, 0), 0)
	assert_eq(CharmEffects.full_hand_retriggers(_ids([]), 6), 0, "ohne Charm nichts")

func test_full_hand_retriggers_stack_per_copy():
	assert_eq(CharmEffects.full_hand_retriggers(_ids([Charm.SIX_PACK, Charm.SIX_PACK]), 6), 2)

# --- Quadratur (würfelgebunden, ab vier gewerteten Würfeln) ------------------

func test_quadrature_squares_the_lowest_of_four():
	# Vier gewertete Würfel: die 2 auf Slot 1 ist die niedrigste, 2² = 4.
	var ids := _ids([Charm.QUADRATURE])
	var values := _d([5, 2, 4, 3, 6, 6])
	var scored := _d([0, 1, 2, 3])
	assert_eq(CharmEffects.die_charm_base_at(0, 1, DiceScoring.FOUR_KIND, values, ids, {}, scored), 4)
	for slot in [0, 2, 3]:
		assert_eq(CharmEffects.die_charm_base_at(0, slot, DiceScoring.FOUR_KIND, values, ids, {}, scored), 0,
			"nur der niedrigste Würfel, Slot %d" % slot)

func test_quadrature_stays_quiet_below_four_dice():
	var ids := _ids([Charm.QUADRATURE])
	var values := _d([5, 2, 4, 3, 6, 6])
	assert_eq(CharmEffects.die_charm_base_at(0, 1, DiceScoring.THREE_KIND, values, ids, {}, _d([0, 1, 2])), 0,
		"drei gewertete Würfel sind zu wenig")
	assert_eq(CharmEffects.die_charm_base_at(0, 1, DiceScoring.THREE_KIND, values, ids), 0,
		"ohne gewertete Slots nichts")

func test_quadrature_breaks_ties_toward_the_smallest_slot():
	# Zwei gleich niedrige Zweien: der kleinere Slot gewinnt (target_die).
	var ids := _ids([Charm.QUADRATURE])
	var values := _d([2, 5, 2, 6])
	var scored := _d([0, 1, 2, 3])
	assert_eq(CharmEffects.die_charm_base_at(0, 0, DiceScoring.TWO_PAIR, values, ids, {}, scored), 4)
	assert_eq(CharmEffects.die_charm_base_at(0, 2, DiceScoring.TWO_PAIR, values, ids, {}, scored), 0)

# --- Gewertete Menge (Vollzähler) --------------------------------------------

func test_scored_indices_is_participating_without_full_counter():
	assert_eq(CharmEffects.scored_indices(_d([0, 1]), 6, _ids([])), _d([0, 1]))

func test_scored_indices_expands_to_all_dice_with_full_counter():
	assert_eq(CharmEffects.scored_indices(_d([0, 1]), 4, _ids([Charm.FULL_COUNTER])), _d([0, 1, 2, 3]))

# --- Wertung (ganze Hand) ----------------------------------------------------

func test_mult_bonus_horseshoe_only_full_house():
	assert_eq(CharmEffects.mult_bonus("full_house", _ids([Charm.HORSESHOE])), 8)
	assert_eq(CharmEffects.mult_bonus("two_kind", _ids([Charm.HORSESHOE])), 0)

func test_mult_bonus_ladybug_pairs():
	assert_eq(CharmEffects.mult_bonus("two_kind", _ids([Charm.LADYBUG])), 4)
	assert_eq(CharmEffects.mult_bonus("two_pair", _ids([Charm.LADYBUG])), 0, "nur die Kategorie Paar")
	assert_eq(CharmEffects.mult_bonus("three_kind", _ids([Charm.LADYBUG])), 0)

func test_mult_bonus_pearl_three_kind():
	assert_eq(CharmEffects.mult_bonus("three_kind", _ids([Charm.PEARL_NECKLACE])), 6)
	assert_eq(CharmEffects.mult_bonus("three_pairs", _ids([Charm.PEARL_NECKLACE])), 0)
	assert_eq(CharmEffects.mult_bonus("full_house", _ids([Charm.PEARL_NECKLACE])), 0)

func test_rainbow_trout_gives_mult_on_straights_only():
	assert_eq(CharmEffects.mult_bonus("small_straight", _ids([Charm.RAINBOW_TROUT])), 8)
	assert_eq(CharmEffects.mult_bonus("large_straight", _ids([Charm.RAINBOW_TROUT])), 8)
	assert_eq(CharmEffects.mult_bonus("full_house", _ids([Charm.RAINBOW_TROUT])), 0)

func test_collectors_amulet_gives_mult_per_other_charm():
	# 3 Charms -> +2 Mult je anderem Charm (= +4); mit nur sich selbst -> +0.
	assert_eq(CharmEffects.charm_mult_bonus("two_kind", [] as Array[int], [] as Array[String], _ids([Charm.COLLECTORS_AMULET, Charm.HORSESHOE, Charm.LADYBUG])), 4)
	assert_eq(CharmEffects.charm_mult_bonus("two_kind", [] as Array[int], [] as Array[String], _ids([Charm.COLLECTORS_AMULET])), 0)

# --- Geld --------------------------------------------------------------------

func test_old_penny_grows_with_every_payout():
	var penny := _ids([Charm.OLD_PENNY])
	assert_eq(CharmEffects.stage_end_income(0, 0, penny), 8, "erste Auszahlung: $8")
	assert_eq(CharmEffects.stage_end_income(0, 0, penny, 2), 14, "nach zwei Auszahlungen: $14")
	assert_eq(CharmEffects.stage_end_income(0, 0, _ids([]), 3), 0)

