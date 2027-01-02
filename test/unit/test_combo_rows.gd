extends GutTest
## Die Pyramide als Ort: Ebenen, Plätze, Titel und der Platz für weitere Module.

const Pyramid := preload("res://test/pyramid_fixture.gd")

func test_every_combination_has_exactly_one_socket() -> void:
	assert_eq(range(ComboRows.ROWS).map(ComboRows.slots_of), [1, 2, 2, 3, 4])
	assert_eq(ComboRows.ORDER.size(), ComboRows.SLOTS)
	var homes: Array[Vector2i] = []
	for key: String in DiceScoring.HAND_PRIORITY:
		var home := ComboRows.home_of(key)
		assert_false(homes.has(home), key)
		homes.append(home)
		assert_eq(ComboRows.key_at(home.x, home.y), key)
		assert_eq(ComboRows.row_of(key), home.x)
		assert_eq(ComboRows.home_at(ComboRows.ORDER.find(key)), home)
	assert_eq(homes.size(), ComboRows.SLOTS)
	assert_eq(ComboRows.home_of(DiceScoring.NO_HAND), Vector2i(-1, -1))
	assert_eq(ComboRows.key_at(0, 1), "")
	assert_eq(ComboRows.slots_of(-1), 0)
	assert_true(ComboRows.keys_of(5).is_empty())

func test_the_tier_climbs_from_the_bottom_to_the_top() -> void:
	assert_eq(range(ComboRows.ROWS).map(ComboRows.tier_of), [4, 3, 2, 1, 0])
	assert_eq(ComboRows.tier_of(0), ComboPart.TOP_TIER)
	assert_eq(ComboRows.tier_of(-1), 0, "ungesteckt zählt es wie unten")
	assert_eq(ComboRows.title_of(0), "Ebene 5")
	assert_eq(ComboRows.title_of(4), "Ebene 1")

func test_a_rarer_combination_never_stands_lower() -> void:
	for row in range(1, ComboRows.ROWS):
		for key in ComboRows.keys_of(row):
			for above in ComboRows.keys_of(0):
				assert_lt(DiceScoring.hand_rank(above), DiceScoring.hand_rank(key))

# --- Platz -----------------------------------------------------------------------

func test_the_room_prefers_the_twin_and_keeps_the_free_socket() -> void:
	var room := ComboRows.room_of(Pyramid.layout({DiceScoring.TWO_KIND: ComboPart.relay()}))
	assert_eq(int(room["free"]), 11)
	assert_true(ComboRows.claim(room, ComboPart.relay()))
	assert_eq(int(room["free"]), 11, "verschmolzen, kein Platz verbraucht")
	assert_true(ComboRows.claim(room, ComboPart.relay()))
	assert_eq(int(room["free"]), 10, "der Zwilling ist schon vergeben")

func test_a_full_room_takes_a_twin_only_once() -> void:
	var room := {"free": 0, "twins": {}}
	assert_false(ComboRows.claim(room, ComboPart.relay()))
	room = ComboRows.room_of(_full_with(ComboPart.relay()))
	assert_eq(int(room["free"]), 0)
	assert_false(ComboRows.fits(room, ComboPart.starter()))
	assert_true(ComboRows.claim(room, ComboPart.relay()))
	assert_false(ComboRows.claim(room, ComboPart.relay()), "ein Relais II hat keinen Zwilling der Stufe I")

func test_the_top_level_and_secret_parts_offer_no_twin() -> void:
	var top := ComboPart.relay()
	top.level = ComboPart.MAX_LEVEL
	assert_false(ComboRows.fits(ComboRows.room_of(_full_with(top)), top.instantiate()))
	assert_false(ComboRows.fits(ComboRows.room_of(_full_with(ComboPart.amplifier_tube())), ComboPart.amplifier_tube()))

func _full_with(part: ComboPart) -> Dictionary:
	var layout := Pyramid.full(ComboPart.AMPLIFIER_TUBE)
	layout[4][0] = part
	return layout
