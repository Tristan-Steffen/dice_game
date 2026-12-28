extends GutTest
## Das FELD der Expansions: EIN Schreiber, hart und weich enden gleich, Treffer, Tausch, harter Weg mitten in der Fahrt.

var field: ExpansionFieldBody

static func _lines(_id: String) -> Array:
	return [PackedVector2Array([Vector2(0.2, 0.2), Vector2(0.8, 0.8)])]

static func _slot(id: String, rarity := 0, firmware := false) -> Dictionary:
	return {"id": id, "rarity": rarity, "firmware": firmware}

static func _lids() -> Array:
	return [{"id": ""}, {"id": ""}]

static func _open() -> Array:
	return [
		{"id": "rollback", "slots": [_slot("a", 1), _slot("b", 4), {}, _slot("c", 4, true), {}], "armed": true},
		{"id": "overflow", "slots": [_slot("a"), {}, {}, {}, {}], "digits": "-35"},
	]

## Nur die erste Expansion steht, der zweite Platz trägt noch den Deckel.
static func _half() -> Array:
	return [_open()[0], {"id": ""}]

func before_each() -> void:
	field = ExpansionFieldBody.new()
	field.set_sources(_lines)
	add_child_autofree(field)

func _fresh_hard(state: Array) -> Array:
	var other := ExpansionFieldBody.new()
	other.set_sources(_lines)
	add_child_autofree(other)
	other.seat(state, true)
	return other.pose()

func test_seat_is_idempotent() -> void:
	field.seat(_open(), true)
	var before := var_to_str(field.pose())
	field.seat(_open())
	assert_false(field.riding(), "gleicher Zustand fährt nichts")
	assert_eq(var_to_str(field.pose()), before)

func test_soft_and_hard_end_identically() -> void:
	field.seat(_lids(), true)
	field.seat(_open())
	assert_true(field.riding(), "Deckel auf ist eine Fahrt")
	# Endzustand zuerst: die Kacheln stehen schon im Modell.
	assert_not_null(field.places[0].tile(0))
	field.settle_hard()
	assert_false(field.riding())
	assert_eq(var_to_str(field.pose()), var_to_str(_fresh_hard(_open())))

func test_settle_hard_mid_animation() -> void:
	field.seat(_lids(), true)
	field.seat(_open())
	await wait_frames(20)
	field.settle_hard()
	var settled := var_to_str(field.pose())
	assert_eq(settled, var_to_str(_fresh_hard(_open())))
	await wait_frames(30)
	assert_eq(var_to_str(field.pose()), settled, "nach dem harten Weg schreibt keine Fahrt mehr")

func test_replace_flow() -> void:
	field.seat(_open(), true)
	var next := _open()
	next[0].slots[0] = _slot("z", 3)
	next[0].slots[1] = {}
	field.seat(next)
	var body := field.places[0]
	assert_eq(body.tile(0).rarity(), 3, "die neue Kachel steht sofort im Modell")
	assert_null(body.tile(1))
	assert_eq(body.pose().leaving, 2, "zwei alte Kacheln klappen hoch und brechen")
	await wait_seconds(2.0)
	assert_false(field.riding())
	assert_eq(body.pose().leaving, 0)
	assert_eq(var_to_str(field.pose()), var_to_str(_fresh_hard(next)))

func test_seat_during_ride_jumps_to_end_first() -> void:
	field.seat(_lids(), true)
	field.seat(_open())
	await wait_frames(5)
	var next := _open()
	next[1].slots[2] = _slot("y", 2)
	field.seat(next)
	field.settle_hard()
	assert_eq(var_to_str(field.pose()), var_to_str(_fresh_hard(next)))

func test_two_places_flank_a_span() -> void:
	assert_eq(ExpansionFieldBody.PLACES, ExpansionRig.MAX_OWNED)
	var at := ExpansionFieldBody.flank(-5.0, 5.0, 11.0)
	assert_eq(at.size(), 2)
	var b := ExpansionFieldBody.wabe_bounds()
	assert_almost_eq(at[0].z + b.end.y, -5.0 - ExpansionFieldBody.FLANK_GAP, 0.001, "links bündig mit Luft")
	assert_almost_eq(at[1].z + b.position.y, 5.0 + ExpansionFieldBody.FLANK_GAP, 0.001, "rechts bündig mit Luft")
	assert_almost_eq(at[0].x + b.get_center().x, 11.0 + ExpansionFieldBody.FLANK_LIFT, 0.001, "knapp über der Mitte der Spanne")
	field.arrange(at)
	var left := field.place_footprint(0)
	var right := field.place_footprint(1)
	assert_lt(left.end.y, -5.0, "die linke Expansion samt Schild bleibt links der Spanne")
	assert_gt(right.position.y, 5.0, "die rechte rechts")

func test_hit_testing() -> void:
	field.seat(_half(), true)
	for i in 2:
		assert_eq(field.hit(field.place_world(i)), {"place": i, "slot": -1})
	for s in ExpansionBody.SLOTS:
		var at := field.slot_world(0, s)
		at.y = 0.0
		assert_eq(field.hit(at), {"place": 0, "slot": s}, "Kachel %d" % s)
	# Der Deckel nimmt nur seine Fläche.
	var bed := field.slot_world(1, 0)
	bed.y = 0.0
	assert_eq(field.hit(bed), {})
	assert_eq(field.hit(field.place_world(0).lerp(field.place_world(1), 0.5)), {}, "zwischen den Plätzen")
	assert_eq(field.hit(field.label_world(1)), {"place": 1, "slot": -1})

func test_slot_world_lies_on_the_tile() -> void:
	field.seat(_open(), true)
	var tile := field.places[0].tile(1)
	var top := field.slot_world(0, 1)
	assert_almost_eq(top.y, LiftShaftView.FLOOR_CLEAR + PatchTileBody.HEIGHT, 0.001)
	assert_almost_eq(Vector2(top.x, top.z).distance_to(Vector2(tile.global_position.x, tile.global_position.z)), 0.0, 0.001)

func test_labels_counters_and_digits() -> void:
	field.seat(_open(), true)
	assert_eq(field.name_label(0).text, "ROLLBACK")
	assert_eq(field.lit_counters(0), 3)
	assert_eq(field.places[0].lamp_level(), ExpansionBody.LAMP_ON)
	assert_eq(field.places[1].lamp_level(), 0.0)
	var mask := ExpansionBody.segment_mask("-35")
	assert_eq(mask & 0x7f, 1 << 6, "Minus ist nur g")
	assert_eq(field.places[1].pose().segments, mask)
	field.seat(_half(), true)
	assert_eq(field.name_label(1).text, "ETAPPE 2")
	assert_eq(field.lit_counters(1), 0)

func test_firmware_tile_differs() -> void:
	field.seat(_open(), true)
	assert_true(field.places[0].tile(3).is_firmware())
	assert_false(field.places[0].tile(1).is_firmware())

func test_flash_and_draw_calls() -> void:
	field.seat(_open(), true)
	assert_gt(field.flash("rollback"), 0.0)
	assert_gt(field.flash("rollback", 0), 0.0)
	assert_eq(field.flash("backup"), 0.0)
	field.settle_hard()
	assert_lte(field.draw_calls(), 24)
	var full := ExpansionBody.new()
	add_child_autofree(full)
	full.seat({"id": "shader", "slots": [_slot("a"), _slot("b"), _slot("c"), _slot("d"), _slot("e")]}, true)
	assert_eq(full.draw_calls(), 6, "Korpus und fünf Kacheln")

func test_every_machine_model_loads() -> void:
	for id in ExpansionBody.IDS:
		assert_true(ResourceLoader.exists(ExpansionBody.MODEL % id), id)
