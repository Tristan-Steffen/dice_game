extends GutTest
## Der Körper des STEMPELLAGERS: gebaut aus den gemeldeten Rechtecken, EIN Stiftgitter für das
## Fenster, seat() der EINE Schreiber, alles Rollende unter der Tischfläche.

const CELL := 72.0
const PX := 37.5

var body: StampStoreBody

func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / PX, 0.0, px.x / PX)

func _state(scroll := 0.0) -> Dictionary:
	var tint := StampStoreView.tint_of(Engraving.CATEGORY_NUMBER)
	return {"scroll": scroll, "cols_total": 40,
		"sections": [{"sort": Engraving.CATEGORY_NUMBER, "col": 0, "cols": 30, "count": 5,
			"text": "Zahl 5"}],
		"cells": {Vector2i(0, 0): tint, Vector2i(1, 0): tint, Vector2i(3, 2): tint},
		"reserved": {Vector2i(6, 1): tint}}

func before_each() -> void:
	body = StampStoreBody.new()
	add_child_autofree(body)
	var store := Rect2(Vector2(100, 200), StampStoreView.size_for(CELL))
	body.setup(StampStoreView.parts_in(store, CELL), _to_world)

func test_it_builds_one_pin_grid_for_the_window() -> void:
	assert_true(body.built())
	assert_almost_eq(body.cell_world(), CELL / PX, 0.001, "die Zelle ist die Brettzelle")
	var grids := body.find_children("*", "PinGridBody", true, false)
	assert_eq(grids.size(), 1, "EIN Stiftgitter")
	assert_eq(body.pins().cols, StampStoreView.WINDOW_COLS + StampStoreBody.MARGIN * 2)
	assert_eq(body.pins().rows, StampStoreView.ROWS)
	for part in ["Fassung", "Fase", "HaubeLinks", "HaubeRechts", "HaubenschlitzLinks", "Leiste",
			"Schiene", "Schieber", "Schlitten"]:
		assert_not_null(body.find_child(part, true, false), "%s steht" % part)

func test_the_same_layout_does_not_rebuild() -> void:
	var sled := body.find_child("Schlitten", true, false)
	var store := Rect2(Vector2(100, 200), StampStoreView.size_for(CELL))
	body.setup(StampStoreView.parts_in(store, CELL), _to_world)
	assert_eq(body.find_child("Schlitten", true, false), sled)

func test_seat_writes_pins_bar_and_thumb_and_skips_repeats() -> void:
	body.seat(_state(), true)
	var writes := body.writes()
	assert_true(body.pins().wanted(Vector2i(StampStoreBody.MARGIN, 0)), "Stifte an der Ecke")
	assert_true(body.pins().wanted(Vector2i(StampStoreBody.MARGIN + 2, 1)))
	assert_false(body.pins().wanted(Vector2i(StampStoreBody.MARGIN + 6, 1)),
		"ein freigehaltener Platz hat keine Stifte")
	assert_eq(body.bar_text(0), "Zahl 5")
	assert_true(body.bar_visible(0))
	var thumb := body.thumb_span()
	body.seat(_state(), false)
	assert_eq(body.writes(), writes, "gleicher Stand schreibt nichts neu")
	body.seat(_state(3.0), true)
	assert_eq(body.writes(), writes + 1)
	assert_gt(body.thumb_span().x, thumb.x, "der Schieber folgt dem Stand")
	body.seat(_state(3.5), false)
	assert_eq(body.writes(), writes + 1, "ein gebrochener Stand schiebt nur")

func test_everything_that_rolls_stays_below_the_table() -> void:
	body.seat(_state(), true)
	body.settle_hard()
	assert_lt(StampStoreBody.FLOOR_Y + StampBody.THICK + 0.035 + 0.03, 0.0,
		"ein gehobener Stempel bleibt unter der Fläche")
	assert_lt(StampStoreBody.FLOOR_Y + PinGridBody.HEIGHT, 0.0, "die Stifte auch")
	var a := body.cell_center(0.0, 0, 0.0)
	var b := body.cell_center(1.0, 0, 0.0)
	assert_almost_eq(b.z - a.z, body.cell_world(), 0.001, "Spalten laufen nach Welt +Z")
	assert_lt(body.cell_center(0.0, 1, 0.0).x, a.x, "Reihen laufen nach Welt -X")

func test_settle_hard_ends_every_pin_ride() -> void:
	body.seat(_state(), false)
	body.settle_hard()
	assert_false(body.pins().moving())
