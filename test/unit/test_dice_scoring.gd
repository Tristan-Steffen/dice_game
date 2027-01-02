extends GutTest
## Tier-1-Tests der reinen Wertungslogik (DiceScoring). Deckt Kategorie-
## Erkennung, Punktwerte, Priorität, charm-modifizierte Wertung und den
## Farkle-Vergleich (is_strictly_better) ab.
##
## Würfel bewusst OHNE versehentliche Straße (keine 5 aufeinanderfolgenden Werte)
## und ohne ungewollte höhere Kombination, damit wirklich die beabsichtigte
## Kategorie gewertet wird - genau die Falle, in die frühere Ad-hoc-Tests liefen.

const Pyramid := preload("res://test/pyramid_fixture.gd")

# GDScript wandelt untypisierte Array-Literale nicht automatisch in die von
# DiceScoring erwarteten getypten Arrays - daher diese kleinen Helfer.
## Punkte und Mult der ganzen Kombination: alles, was ihr Licht trifft.
func _light(key: String) -> Vector2i:
	return DiceScoring.light_values({}, key)

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _ids(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _m(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

# --- Grundwerte und Module (Steckplätze, siehe ComboPartEffects) --------------

func test_points_and_mult_are_the_pure_category_values():
	var sum := Vector2i.ZERO
	for cat: Dictionary in DiceScoring.CATEGORIES:
		assert_eq(DiceScoring.points_for(cat["key"]), cat["points"])
		assert_eq(DiceScoring.mult_for(cat["key"]), cat["mult"])
		sum += Vector2i(cat["points"], cat["mult"])
	assert_eq(_light(DiceScoring.SIX_KIND), sum, "die Spitze sammelt alle zwölf ein")
	assert_eq(DiceScoring.points_for("not_a_category"), 0)

func test_categories_carry_no_level_steps():
	for cat in DiceScoring.CATEGORIES:
		assert_false(cat.has("points_step"), "%s trägt keine Stufen mehr" % cat["key"])
		assert_false(cat.has("mult_step"))

## Ein Zählwerk mit zwei Wertungen: +3 Mult.
func _plus_three() -> ComboPart:
	var part := ComboPart.counter_part()
	part.counter = 2
	return part

func test_score_category_uses_combo_parts():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var no_mats: Array[String] = []
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice), Pyramid.pays(10))
	var parts := Pyramid.layout({DiceScoring.TWO_KIND: _plus_three()})
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, dice, _ids([]), false, no_mats, parts), Pyramid.pays(10, 3))

func test_best_hand_reports_the_part_mult():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var no_mats: Array[String] = []
	var hand := DiceScoring.best_hand(dice, _ids([]), false, no_mats, Pyramid.layout({DiceScoring.TWO_KIND: _plus_three()}))
	assert_eq(hand["mult"], 5, "angezeigter Mult = Mult mit Zählwerk")
	assert_eq(hand["score"], Pyramid.pays(10, 3))

func test_parts_in_the_dark_do_not_leak():
	var dice := _d([5, 5, 1, 2, 3, 6])
	var no_mats: Array[String] = []
	var hand := DiceScoring.best_hand(dice, _ids([]), false, no_mats, Pyramid.layout({DiceScoring.SIX_KIND: _plus_three()}))
	assert_eq(hand["score"], Pyramid.pays(10), "ein Modul an der Spitze ändert das Paar nicht")

# --- Kategorie-Erkennung: best_hand wählt die richtige Kombination ------------

func test_detects_six_of_a_kind():
	assert_eq(DiceScoring.best_hand(_d([4,4,4,4,4,4]))["key"], "six_kind")

func test_detects_five_of_a_kind():
	assert_eq(DiceScoring.best_hand(_d([5,5,5,5,5,1]))["key"], "five_kind")

func test_detects_large_straight():
	assert_eq(DiceScoring.best_hand(_d([1,2,3,4,5,6]))["key"], "large_straight")

func test_detects_four_kind_and_pair():
	assert_eq(DiceScoring.best_hand(_d([3,3,3,3,5,5]))["key"], "four_kind_and_pair")

func test_detects_double_three_kind():
	assert_eq(DiceScoring.best_hand(_d([2,2,2,5,5,5]))["key"], "double_three_kind")

func test_detects_three_pairs():
	assert_eq(DiceScoring.best_hand(_d([1,1,3,3,5,5]))["key"], "three_pairs")

func test_detects_four_of_a_kind():
	assert_eq(DiceScoring.best_hand(_d([6,6,6,6,2,3]))["key"], "four_kind")

func test_detects_full_house():
	assert_eq(DiceScoring.best_hand(_d([2,2,2,4,4,1]))["key"], "full_house")

func test_detects_small_straight():
	assert_eq(DiceScoring.best_hand(_d([1,2,3,4,5,5]))["key"], "small_straight")

func test_detects_three_of_a_kind():
	assert_eq(DiceScoring.best_hand(_d([4,4,4,1,2,6]))["key"], "three_kind")

func test_detects_two_pair():
	assert_eq(DiceScoring.best_hand(_d([2,2,5,5,1,6]))["key"], "two_pair")

func test_detects_two_of_a_kind():
	assert_eq(DiceScoring.best_hand(_d([3,3,1,2,4,6]))["key"], "two_kind")

# --- Priorität: Rang schlägt rohen Punktwert ---------------------------------

func test_straight_beats_the_pair_hidden_inside_it():
	# 1-2-3-4-5 ist eine kleine Straße, obwohl auch ein Paar 5er vorhanden ist.
	assert_eq(DiceScoring.best_hand(_d([1,2,3,4,5,5]))["key"], "small_straight")

func test_four_kind_and_pair_beats_full_house():
	# 4x3 + 2x5 erfüllt auch Full House, ist aber prestigeträchtiger.
	assert_eq(DiceScoring.best_hand(_d([3,3,3,3,5,5]))["key"], "four_kind_and_pair")

# --- Punktwerte: Basis (charm-frei) ------------------------------------------
# Basis = feste Kategorie-Punkte (points_for) + beteiligte Würfelaugen.

func test_score_six_of_a_kind():
	assert_eq(DiceScoring.best_hand(_d([4,4,4,4,4,4]))["score"], (_light(DiceScoring.SIX_KIND).x + 4 * 6) * _light(DiceScoring.SIX_KIND).y)

func test_score_full_house_sums_participating_dice():
	# Nur die beteiligten Würfel (2+2+2+4+4 = 14), der unbeteiligte 1er zählt
	# NICHT; dazu, was das Licht des Full House trifft.
	assert_eq(DiceScoring.best_hand(_d([2,2,2,4,4,1]))["score"], (_light(DiceScoring.FULL_HOUSE).x + 14) * _light(DiceScoring.FULL_HOUSE).y)

func test_score_two_of_a_kind():
	# Paar 3er: eye(3)=3 ×2 Würfel
	assert_eq(DiceScoring.best_hand(_d([3,3,1,2,4,6]))["score"], Pyramid.pays(3 * 2))

func test_score_large_straight():
	assert_eq(DiceScoring.best_hand(_d([1,2,3,4,5,6]))["score"], (_light(DiceScoring.LARGE_STRAIGHT).x + 21) * _light(DiceScoring.LARGE_STRAIGHT).y)

func test_no_combination_is_no_hand():
	# Ohne Paar und Straße gibt es keine Rückfall-Kategorie mehr.
	var hand := DiceScoring.best_hand(_d([1, 3, 6]))
	assert_eq(hand["key"], DiceScoring.NO_HAND)
	assert_eq(int(hand["score"]), 0)
	assert_false(DiceScoring.CATEGORIES.any(func(c: Dictionary) -> bool: return c["key"] == "one_kind"))

# --- Charm-modifizierte Wertung ----------------------------------------------

func test_rabbits_foot_retriggers_sixes():
	# Paar 6er: Augen (6+6) + Retrigger-Nachzählung (6+6).
	assert_eq(DiceScoring.best_hand(_d([6,6,1,2,3,5]), _ids([Charm.RABBITS_FOOT]))["score"], Pyramid.pays(12 + 12))

func test_rabbits_foot_retriggers_material_effects_too():
	# Retrigger wie Quecksilber: der Rubin auf der beteiligten 6 feuert doppelt.
	var mats := _m([DieMaterial.RUBY, "", "", "", "", ""])
	var hand := DiceScoring.best_hand(_d([6,6,1,2,3,5]), _ids([Charm.RABBITS_FOOT]), false, mats)
	# Mult: 2 (Paar) + 4×2 (Rubin, zwei Aktivierungen) = 10.
	assert_eq(hand["mult"], 10)

func test_horseshoe_raises_full_house_mult():
	var hand := DiceScoring.best_hand(_d([2,2,2,5,5,1]), _ids([Charm.HORSESHOE]))
	assert_eq(hand["mult"], _light(DiceScoring.FULL_HOUSE).y + 8, "Full-House-Mult inkl. Hufeisen-Bonus (+8)")
	# Beteiligt 2 2 2 5 5 = 16 (der 1er zählt nicht).
	assert_eq(hand["score"], (_light(DiceScoring.FULL_HOUSE).x + 16) * (_light(DiceScoring.FULL_HOUSE).y + 8))

func test_pearl_necklace_boosts_only_three_kind():
	# Dreierpasch 3er: 9 Augen, +6 Mult.
	assert_eq(DiceScoring.best_hand(_d([3,3,3,1,2,6]), _ids([Charm.PEARL_NECKLACE]))["score"], Pyramid.pays(9, 6, 1, 0, DiceScoring.THREE_KIND))
	# Drei Zweierpäsche bleiben unberührt, obwohl sie tiefer weiterzünden.
	assert_eq(DiceScoring.best_hand(_d([1,1,3,3,5,5]), _ids([Charm.PEARL_NECKLACE]))["score"], (_light(DiceScoring.THREE_PAIRS).x + 18) * _light(DiceScoring.THREE_PAIRS).y)

func test_rainbow_trout_adds_mult_to_straight():
	# kleine Straße: beteiligt 1 2 3 4 5 = 15 (die zweite 5 zählt nicht),
	# dazu +8 Mult.
	assert_eq(DiceScoring.best_hand(_d([1,2,3,4,5,5]), _ids([Charm.RAINBOW_TROUT]))["score"], Pyramid.pays(15, 8, 1, 0, DiceScoring.SMALL_STRAIGHT))

func test_collectors_amulet_adds_mult_per_other_charm():
	# Nur das Amulett greift bei einem Paar 3er; die anderen sind neutral.
	# +2 Mult je anderem Charm.
	var ids := _ids([Charm.COLLECTORS_AMULET, Charm.RABBITS_FOOT, Charm.OLD_PENNY])
	assert_eq(DiceScoring.best_hand(_d([3,3,1,2,4,6]), ids)["score"], Pyramid.pays(6, 2 * 2))

func test_retrigger_charms_never_change_the_category():
	# Ein Paar bleibt ein Paar - Retrigger zählt nach, verwandelt aber nicht.
	var key: String = DiceScoring.best_hand(_d([6,6,1,2,3,5]), _ids([Charm.RABBITS_FOOT]))["key"]
	assert_eq(key, "two_kind")

# --- Verwandlungs-Charms: Augen ändern sich VOR der Erkennung ------------------

func test_lucky_cigarettes_pair_ones_into_twos():
	# [1,1,x]: die verwandelten 1er bilden ein echtes 2er-Paar.
	var hand := DiceScoring.best_hand(_d([1,1,3,4,4,5]), _ids([Charm.LUCKY_CIGARETTES]))
	assert_eq(hand["key"], "two_pair", "2er-Paar aus 1ern + 4er-Paar")

func test_fox_tail_builds_combinations_from_threes():
	# 3+4 sind ohne Charm keine Kombination - mit Fuchsschwanz ein 4er-Paar.
	var hand := DiceScoring.best_hand(_d([3,4,1,2,6,6]), _ids([Charm.FOX_TAIL]))
	assert_eq(hand["key"], "two_pair")
	# Beteiligt: 4er-Paar (4 + verwandelte 3->4) und 6er-Paar.
	assert_eq(hand["score"], Pyramid.pays(4 + 4 + 6 + 6, 0, 1, 0, DiceScoring.TWO_PAIR))

func test_pencil_stub_chains_through_fox_tail():
	# 2 -> 3 -> 4: mit beiden Charms wird aus [2,4] ein 4er-Paar.
	var hand := DiceScoring.best_hand(_d([2,4,1,3,5,6]), _ids([Charm.PENCIL_STUB, Charm.FOX_TAIL]))
	assert_ne(hand["key"], DiceScoring.NO_HAND, "verwandelte Werte bilden eine Kombination")

func test_top_hat_turns_a_four_into_a_fifth_five():
	assert_eq(DiceScoring.best_hand(_d([4,5,1,1,1,2]))["key"], "three_kind", "ohne Charm nur die 1er")
	assert_eq(DiceScoring.best_hand(_d([4,5,1,1,1,2]), _ids([Charm.TOP_HAT]))["key"], "full_house",
		"die verwandelte 4 bildet mit der 5 das Paar")

func test_silver_dollar_turns_a_five_into_a_sixth_six():
	assert_eq(DiceScoring.best_hand(_d([5,6,1,1,1,2]), _ids([Charm.SILVER_DOLLAR]))["key"], "full_house")

func test_transform_chain_climbs_from_two_to_six():
	# 2 -> 3 -> 4 -> 5 -> 6 und 4 -> 5 -> 6: beide landen auf der 6.
	var ids := _ids([Charm.PENCIL_STUB, Charm.FOX_TAIL, Charm.TOP_HAT, Charm.SILVER_DOLLAR])
	assert_eq(DiceScoring.best_hand(_d([2,6,1,1,1,4]), ids)["key"], "double_three_kind")

func test_eight_knot_pairs_a_seven_with_a_nine():
	# Gravierte Seiten über 6: 7 und 9 rutschen beide zur 8 - dieselbe
	# Kombinationsziffer, also ein echtes Paar.
	var ids := _ids([Charm.EIGHT_KNOT])
	assert_eq(DiceScoring.best_hand(_d([7,9,1,2,3,5]), ids)["key"], "two_kind")
	assert_eq(DiceScoring.best_hand(_d([7,9,1,2,3,5]))["key"], DiceScoring.NO_HAND,
		"ohne Knoten bilden 7 und 9 nichts")
	# Punkte zählen die verwandelte 8, nicht 7 und 9.
	assert_eq(DiceScoring.score_category("two_kind", _d([7,9,1,2,3,5]), ids), Pyramid.pays(8 + 8))

func test_transformed_values_count_for_points_too():
	# Das 2er-Paar aus 1ern zählt auch die Augen als 2er.
	var score: int = DiceScoring.score_category("two_kind", _d([1,1,3,4,6,8]), _ids([Charm.LUCKY_CIGARETTES]))
	assert_eq(DiceScoring.score_category("two_kind", _d([1,1,3,5,2,5])), Pyramid.pays(5 + 5))
	assert_eq(score, int(Pyramid.pays(2 + 2)))

# --- Nur die letzte Ziffer zählt für die Kombination (Überzahlen) --------------

func test_last_digit_forms_a_pasch():
	# 1, 11, 21 enden alle auf 1 -> Dreierpasch (nur die letzte Ziffer zählt).
	var hand := DiceScoring.best_hand(_d([1, 11, 21, 2, 3, 6]))
	assert_eq(hand["key"], "three_kind")
	# Punkte: die ECHTEN Werte der beteiligten Würfel zählen (1+11+21 = 33),
	# plus 18 feste Punkte, × Mult 3.
	assert_eq(hand["score"], Pyramid.pays(33, 0, 1, 0, DiceScoring.THREE_KIND))

func test_last_digit_pairs_use_real_values():
	# 6 und 16 enden beide auf 6 -> Paar; Basis = eye(6)+eye(16) = 22.
	var dice := _d([6, 16, 1, 2, 3, 5])
	assert_eq(DiceScoring.best_hand(dice)["key"], "two_kind")
	assert_eq(DiceScoring.best_hand(dice)["score"], Pyramid.pays(22))

func test_last_digit_forms_a_straight():
	# 11-12-13-14-15 (Ziffern 1-5) gilt wie 1-2-3-4-5 -> Kleine Straße (der
	# zusätzliche 22er = Ziffer 2 vervollständigt sie NICHT zur großen Straße).
	assert_eq(DiceScoring.best_hand(_d([11, 12, 13, 14, 15, 22]))["key"], "small_straight")

func test_last_digit_holds_for_arbitrarily_large_faces():
	# Beliebig große Seiten: 1/11/51/1991/31 enden alle auf 1 -> Fünferpasch,
	# und 1-2-3-44-15-26 deckt die Ziffern 1-6 -> Große Straße.
	assert_eq(DiceScoring.best_hand(_d([1, 11, 51, 1991, 31]))["key"], "five_kind")
	assert_eq(DiceScoring.best_hand(_d([1, 2, 3, 44, 15, 26]))["key"], "large_straight")

# --- Straßen auf dem Ziffernring 0-9 -----------------------------------------

func test_the_ring_wraps_through_the_zero():
	# 8,9,0,1,2,3 sind sechs Positionen in Folge - Umlauf über die 0 erlaubt.
	assert_eq(DiceScoring.best_hand(_d([8, 9, 10, 21, 22, 23]))["key"], "large_straight")
	assert_eq(DiceScoring.participating_indices("large_straight", _d([8, 9, 10, 21, 22, 23])),
		_d([0, 1, 2, 3, 4, 5]), "alle sechs bilden sie")

func test_the_zero_is_a_full_citizen_of_the_ring():
	# 5,6,7,8,9 läuft ohne Umlauf, 6,7,8,9,0 mit - beides kleine Straßen.
	assert_eq(DiceScoring.best_hand(_d([5, 6, 7, 8, 9]))["key"], "small_straight")
	assert_eq(DiceScoring.best_hand(_d([16, 7, 8, 9, 20]))["key"], "small_straight")

func test_gaps_on_the_ring_do_not_qualify():
	# 1,2,3,4,6 lässt die 5 aus - kein Fenster von fünf Positionen trägt sie.
	assert_false(DiceScoring.qualifies("small_straight", _d([1, 2, 3, 4, 6])))
	assert_false(DiceScoring.qualifies("large_straight", _d([8, 9, 10, 21, 23, 24])))

# --- Zahnlücke: eine Straße darf ein Loch tragen ------------------------------

func test_the_gap_tooth_allows_exactly_one_hole():
	var gap := _ids([Charm.GAP_TOOTH])
	var holed := _d([1, 2, 3, 4, 6, 7])  # die 5 fehlt
	assert_false(DiceScoring.qualifies("large_straight", holed), "ohne Charm keine Straße")
	assert_true(DiceScoring.qualifies("large_straight", holed, {}, gap))
	assert_eq(DiceScoring.participating_indices("large_straight", holed, gap), _d([0, 1, 2, 3, 4, 5]),
		"alle sechs Würfel bilden die gelochte Straße")

func test_the_gap_tooth_covers_the_small_straight_too():
	var gap := _ids([Charm.GAP_TOOTH])
	# Ziffern 1,2,4,5,6 - Fenster 1-6 (sechs Positionen), ein Loch auf der 3.
	assert_false(DiceScoring.qualifies("small_straight", _d([1, 2, 4, 5, 6])))
	assert_true(DiceScoring.qualifies("small_straight", _d([1, 2, 4, 5, 6]), {}, gap))

func test_two_holes_stay_out():
	var gap := _ids([Charm.GAP_TOOTH])
	# Ziffern 1,2,4,6,8 - zwei Löcher, kein Fenster von sieben reicht.
	assert_false(DiceScoring.qualifies("large_straight", _d([1, 2, 4, 6, 8, 9]), {}, gap))
	assert_false(DiceScoring.qualifies("small_straight", _d([1, 2, 4, 6, 8]), {}, gap))

func test_the_full_window_still_wins_over_the_holed_one():
	# Mit Charm bleibt 1-2-3-4-5-6 die lückenlose Straße - dieselben sechs Slots.
	var gap := _ids([Charm.GAP_TOOTH])
	assert_eq(DiceScoring.participating_indices("large_straight", _d([1, 2, 3, 4, 5, 6]), gap),
		_d([0, 1, 2, 3, 4, 5]))
	assert_eq(DiceScoring.participating_indices("small_straight", _d([1, 2, 3, 4, 5, 6]), gap).size(), 5)

func test_two_pair_with_overcounts_sums_real_values():
	# 5-5 und 11-11 (Ziffern 5 und 1): Zwei Paare; die Basis summiert die ECHTEN
	# Werte aller vier beteiligten Würfel (5+5+11+11 = 32), plus 15, × Mult 3.
	var dice := _d([5, 5, 11, 11, 2, 3])
	var hand := DiceScoring.best_hand(dice)
	assert_eq(hand["key"], "two_pair")
	assert_eq(hand["score"], Pyramid.pays(32, 0, 1, 0, DiceScoring.TWO_PAIR))

# --- Farkle-Vergleich (is_strictly_better) -----------------------------------

func test_reroll_into_a_higher_rank_is_better():
	assert_true(DiceScoring.is_strictly_better(_d([6,6,6,1,2,4]), _d([3,3,1,2,4,6])))

func test_the_same_hand_is_not_strictly_better():
	var same := _d([3,3,1,2,4,6])
	assert_false(DiceScoring.is_strictly_better(same, same))

func test_a_lower_rank_with_fewer_points_is_not_better():
	assert_false(DiceScoring.is_strictly_better(_d([2,2,1,3,4,6]), _d([6,6,6,1,3,4])))

func test_the_same_rank_with_more_points_is_better():
	assert_true(DiceScoring.is_strictly_better(_d([6,6,1,2,3,5]), _d([2,2,1,3,4,6])),
		"Paar Sechser schlägt Paar Zweier")
	assert_false(DiceScoring.is_strictly_better(_d([2,2,1,3,4,6]), _d([6,6,1,2,3,5])))

func test_a_lower_rank_with_more_points_is_safe():
	# Paar Hunderter (10 + 200) × 2 zahlt mehr als Zwei Paare (15 + 6) × 3 - mehr Punkte retten.
	var new_dice := _d([100,100,3,4,5,7])
	var old_dice := _d([1,1,2,2,4,7])
	assert_gt(int(DiceScoring.best_hand(new_dice)["score"]), int(DiceScoring.best_hand(old_dice)["score"]))
	assert_true(DiceScoring.is_strictly_better(new_dice, old_dice))

func test_hand_options_lists_every_matching_category_best_first():
	var dice := _d([3,3,5,5,6,6])
	var options := DiceScoring.hand_options(dice)
	var keys: Array = []
	for option in options:
		keys.append(option["key"])
	assert_eq(keys, [DiceScoring.THREE_PAIRS, DiceScoring.TWO_PAIR, DiceScoring.TWO_KIND])
	var best := DiceScoring.best_hand(dice)
	assert_eq(options[0]["key"], best["key"])
	assert_eq(options[0]["score"], best["score"])
	assert_eq(options[2]["participating"], _d([4, 5]), "das Paar ist das höchste")
	assert_eq(DiceScoring.top_score(options), int(options[0]["score"]))

func test_hand_options_skips_throttled_categories():
	var ctx := {DiceScoring.CTX_THROTTLED: [DiceScoring.THREE_PAIRS]}
	var options := DiceScoring.hand_options(_d([3,3,5,5,6,6]), [], false, [], {}, ctx)
	assert_eq(options[0]["key"], DiceScoring.TWO_PAIR)

# --- best_hand nimmt die RANGHÖCHSTE Kombination, nicht die punktträchtigste ---

func test_best_hand_prefers_the_higher_rank_over_points():
	# [6,6,2,3,4,5] ist zugleich Kleine Straße (rang-höher) UND Paar 6er. Auch mit
	# zwei Zählwerken am Paar gewinnt, was daliegt: die Straße.
	var dice := _d([6, 6, 2, 3, 4, 5])
	var no_mats: Array[String] = []
	var hand := DiceScoring.best_hand(dice, _ids([]), false, no_mats, {ComboRows.row_of(DiceScoring.TWO_KIND): [_plus_three(), _plus_three()]})
	assert_eq(hand["key"], "small_straight", "der Rang entscheidet, nicht die Punkte")

func test_three_pairs_beat_an_upgraded_two_pair():
	# Der Playtest-Fall: drei Zweierpäsche liegen da, Zwei Paare ist voll bestückt -
	# genommen wird trotzdem, was auf dem Tisch liegt.
	var no_mats: Array[String] = []
	var hand := DiceScoring.best_hand(_d([1, 1, 3, 3, 5, 5]), _ids([]), false, no_mats,
		{ComboRows.row_of(DiceScoring.TWO_PAIR): [_plus_three(), _plus_three()]})
	assert_eq(hand["key"], DiceScoring.THREE_PAIRS)

func test_a_reroll_into_a_higher_rank_never_farkles():
	# Der ranghöhere Wurf ist sicher, auch wenn er WENIGER zahlt: das bestückte
	# Paar steht im Rang unter der Großen Straße (528).
	var levels := {ComboRows.row_of(DiceScoring.TWO_KIND): [_plus_three(), _plus_three()]}
	var no_mats: Array[String] = []
	var new_dice := _d([1, 2, 3, 4, 5, 6])  # Große Straße, 528
	var old_dice := _d([6, 6, 1, 2, 3, 5])  # Paar Sechser mit zwei Zählwerken
	assert_true(DiceScoring.is_strictly_better(new_dice, old_dice, _ids([]),
		no_mats, no_mats, levels))

# --- Kleine Helfer-APIs ------------------------------------------------------

func test_mult_for_known_and_unknown_keys():
	assert_eq(DiceScoring.mult_for("six_kind"), 3)
	assert_eq(DiceScoring.mult_for("not_a_category"), 1)

func test_label_for_falls_back_to_key():
	assert_eq(DiceScoring.label_for("nope"), "nope")

func test_qualifies_two_pair_needs_two_groups():
	assert_true(DiceScoring.qualifies("two_pair", _d([2,2,5,5,1,6])))
	assert_false(DiceScoring.qualifies("two_pair", _d([2,2,1,3,4,6])))

func test_example_dice_score_their_own_category():
	# Die Piktogramm-Beispiele der Bildschirmliste (siehe EXAMPLE_DICE/ComboCellView)
	# müssen echte Vertreter ihrer Kategorie sein: best_hand über genau diese
	# Würfel liefert genau den zugehörigen Key - sonst zeigt der Tisch ein Bild,
	# das die Wertung so nie einordnen würde.
	for key in DiceScoring.HAND_PRIORITY:
		assert_true(DiceScoring.EXAMPLE_DICE.has(key), "Beispiel fehlt für %s" % key)
		var example := _d(DiceScoring.EXAMPLE_DICE[key])
		assert_eq(DiceScoring.best_hand(example)["key"], key,
			"Beispiel %s wertet als seine eigene Kategorie" % key)

# --- Stresstest-Drossel (CTX_THROTTLED) --------------------------------------------

## Gesperrt sind Drei Zweierpäsche: Zwei Paare werten nur ihre vier Würfel, nie alle sechs.
func test_two_pair_takes_only_the_two_highest_of_three_pairs():
	var part := DiceScoring.participating_indices(DiceScoring.TWO_PAIR, [2, 2, 9, 9, 5, 5] as Array[int])
	part.sort()
	assert_eq(Array(part), [2, 3, 4, 5])

func test_throttled_category_scores_zero():
	var ctx := {DiceScoring.CTX_THROTTLED: _ids([DiceScoring.FOUR_KIND])}
	assert_gt(DiceScoring.score_category(DiceScoring.FOUR_KIND, _d([6, 6, 6, 6])), 0)
	assert_eq(DiceScoring.score_category(DiceScoring.FOUR_KIND, _d([6, 6, 6, 6]),
		[], false, [], {}, ctx), 0)

func test_best_hand_falls_back_past_the_throttle():
	# Vier Sechser mit gedrosseltem Viererpasch werten als Dreierpasch - die
	# Drossel schaltet die Kategorie ab, nicht die Würfel.
	var ctx := {DiceScoring.CTX_THROTTLED: _ids([DiceScoring.FOUR_KIND])}
	var hand := DiceScoring.best_hand(_d([6, 6, 6, 6]), [], false, [], {}, ctx)
	assert_eq(hand["key"], DiceScoring.THREE_KIND)

func test_throttled_higher_rank_is_no_fumble():
	var ctx := {DiceScoring.CTX_THROTTLED: _ids([DiceScoring.FULL_HOUSE])}
	var triple := _d([4, 4, 4, 1, 2, 6])
	assert_true(DiceScoring.is_strictly_better(_d([4, 4, 4, 1, 1, 6]), triple, [], [], [], {}, ctx, ctx),
		"ein gedrosseltes Full House hebt den Rang")
	assert_false(DiceScoring.is_strictly_better(triple, _d([4, 4, 4, 1, 1, 6]), [], [], [], {}, ctx, ctx),
		"zurück unter das gedrosselte Full House ist ein Fumble")
	assert_false(DiceScoring.is_strictly_better(_d([4, 4, 4, 2, 2, 6]), _d([4, 4, 4, 1, 1, 6]), [], [], [], {}, ctx, ctx),
		"derselbe gedrosselte Rang ohne mehr Punkte bleibt ein Fumble")

func test_best_hand_falls_past_two_throttled_categories():
	# Doppelbelastung schaltet zwei Chips ab - die Hand rutscht entsprechend tiefer.
	var ctx := {DiceScoring.CTX_THROTTLED: _ids([DiceScoring.FOUR_KIND, DiceScoring.THREE_KIND])}
	var hand := DiceScoring.best_hand(_d([6, 6, 6, 6]), [], false, [], {}, ctx)
	assert_eq(hand["key"], DiceScoring.TWO_KIND)

func test_best_hand_survives_its_only_category_throttled():
	var ctx := {DiceScoring.CTX_THROTTLED: _ids([DiceScoring.TWO_KIND])}
	var hand := DiceScoring.best_hand(_d([4, 4]), [], false, [], {}, ctx)
	assert_eq(hand["key"], DiceScoring.NO_HAND)
	assert_eq(int(hand["score"]), 0)

# --- Augen-Grenzen (CTX_PIPS_MIN, CTX_PIPS_MAX) ---------------------------------------

func test_the_pip_limits_are_inclusive_and_stack_with_parity() -> void:
	var ctx := {DiceScoring.CTX_PIPS_MIN: 3, DiceScoring.CTX_PIPS_MAX: 5}
	assert_eq(DiceScoring.legal_indices(_d([1, 3, 5, 6, 12, 4]), ctx), _d([1, 2, 5]))
	ctx[DiceScoring.CTX_PARITY] = DiceScoring.PARITY_EVEN
	assert_eq(DiceScoring.legal_indices(_d([1, 3, 5, 6, 12, 4]), ctx), _d([5]))

func test_the_pip_limits_filter_before_the_combination() -> void:
	var ids: Array[String] = []
	var limited := DiceScoring.best_hand(_d([6, 6, 4, 4, 1, 1]), ids, false, [], {}, {DiceScoring.CTX_PIPS_MIN: 3})
	assert_eq(String(limited["key"]), DiceScoring.TWO_PAIR)
	limited = DiceScoring.best_hand(_d([6, 6, 6, 6, 1, 2]), ids, false, [], {}, {DiceScoring.CTX_PIPS_MAX: 4})
	assert_eq(String(limited["key"]), DiceScoring.NO_HAND)

# --- Paritätsfilter (CTX_PARITY) ---------------------------------------------------

func _parity(mode: int) -> Dictionary:
	return {DiceScoring.CTX_PARITY: mode}

func test_parity_filter_marks_the_legal_dice():
	assert_eq(DiceScoring.legal_indices(_d([1, 2, 3, 4]), _parity(DiceScoring.PARITY_ODD)),
		_d([0, 2]))
	assert_eq(DiceScoring.legal_indices(_d([1, 2, 3, 4]), _parity(DiceScoring.PARITY_EVEN)),
		_d([1, 3]))
	assert_eq(DiceScoring.legal_indices(_d([1, 2]), {}), _d([0, 1]), "ohne Filter zählt alles")

func test_excluded_dice_never_form_a_combination():
	# Vier Sechser plus zwei Fünfer: unter "nur ungerade" bleibt ein Paar Fünfer.
	var ctx := _parity(DiceScoring.PARITY_ODD)
	assert_false(DiceScoring.qualifies(DiceScoring.FOUR_KIND, _d([6, 6, 6, 6, 5, 5]), ctx))
	assert_true(DiceScoring.qualifies(DiceScoring.TWO_KIND, _d([6, 6, 6, 6, 5, 5]), ctx))
	var hand := DiceScoring.best_hand(_d([6, 6, 6, 6, 5, 5]), [], false, [], {}, ctx)
	assert_eq(hand["key"], DiceScoring.TWO_KIND)

func test_participating_indices_map_back_to_the_real_slots():
	# Die gefilterte Erkennung muss die ECHTEN Slots melden, sonst zählen
	# Materialien und Charms am falschen Würfel.
	var ctx := _parity(DiceScoring.PARITY_EVEN)
	assert_eq(DiceScoring.participating_indices(DiceScoring.TWO_KIND, _d([5, 4, 5, 4]), [], ctx),
		_d([1, 3]))

func test_a_throw_without_legal_dice_scores_nothing():
	# Ausschließlich gerade Augen unter "nur ungerade": das Paar zählt nicht.
	var ctx := _parity(DiceScoring.PARITY_ODD)
	assert_false(DiceScoring.qualifies(DiceScoring.TWO_KIND, _d([2, 2, 6]), ctx))
	var hand := DiceScoring.best_hand(_d([2, 2, 6]), [], false, [], {}, ctx)
	assert_eq(int(hand["score"]), 0)
	assert_false(DiceScoring.is_strictly_better(_d([2, 2, 6]), _d([1, 2, 4]),
		[], [], [], {}, ctx, ctx), "ohne legalen Würfel wird nichts besser")

func test_parity_only_counts_the_legal_eyes_in_the_base():
	# Unter "nur gerade" trägt die 5 nichts bei - der Basiswert ist der eines
	# reinen Vierer-Paars.
	var ctx := _parity(DiceScoring.PARITY_EVEN)
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([4, 4, 5]), [], false,
			[], {}, ctx),
		DiceScoring.score_category(DiceScoring.TWO_KIND, _d([4, 4])))

# --- Gruppen der Kombination (Farbe der Auswahl-Podeste) ---------------------------

func test_two_pair_gives_each_pair_its_own_group():
	var dice := _d([3, 2, 3, 5, 2, 1])
	var groups := DiceScoring.combo_groups(DiceScoring.TWO_PAIR, dice, _d([0, 1, 2, 4]))
	assert_eq(groups[0], groups[2], "die beiden Dreien teilen eine Gruppe")
	assert_eq(groups[1], groups[4], "die beiden Zweien teilen eine Gruppe")
	assert_ne(groups[0], groups[1], "zwei Paare, zwei Gruppen")
	assert_false(groups.has(3), "wer nicht mitspielt, hat keine Gruppe")

func test_full_house_puts_the_triple_first():
	var dice := _d([2, 6, 2, 6, 6, 1])
	var groups := DiceScoring.combo_groups(DiceScoring.FULL_HOUSE, dice, _d([0, 1, 2, 3, 4]))
	assert_eq(groups[1], 0, "der Drilling ist die vorderste Gruppe")
	assert_eq(groups[0], 1)

func test_a_straight_is_one_group():
	var dice := _d([1, 2, 3, 4, 5, 5])
	var groups := DiceScoring.combo_groups(DiceScoring.SMALL_STRAIGHT, dice, _d([0, 1, 2, 3, 4]))
	for slot in [0, 1, 2, 3, 4]:
		assert_eq(groups[slot], 0, "eine Straße ist EINE Gruppe")
