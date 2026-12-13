extends GutTest
## Der Körper der Prägebank: Bau aus den gemeldeten Rechtecken, EIN Schreiber, harter Weg.

const POOL := Rect2(2916.4, 1994.8, 585.0, 487.5)
const U := 5.042
const EDGE := 72.0
const PX := 37.5

var body: PressBenchBody
var parts: Dictionary

## Display +x = Welt +Z, Display +y = Welt -X (wie TableScreen.world_to_pixel).
func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / PX, 0.0, px.x / PX)

func before_each() -> void:
	parts = PressBenchView.layout(POOL, U, 0.0, EDGE)
	body = PressBenchBody.new()
	add_child_autofree(body)
	body.setup(parts, _to_world)

func _state(exists := true, tint: Variant = null) -> Dictionary:
	var bays: Array = []
	for i in 6:
		bays.append({"exists": exists, "number": str(7 + i), "soul_tint": tint, "symbol": "Fe 26",
			"lit": i == 0})
	return {"bays": bays}

func test_builds_six_bays_once() -> void:
	assert_eq(body.bay_count(), 6)
	var children := body.get_child_count()
	body.setup(parts, _to_world)
	assert_eq(body.get_child_count(), children, "derselbe Grundriß baut nicht neu")
	for i in 6:
		var bay := body.get_node("Bucht%d" % i)
		for face in 6:
			assert_not_null(bay.get_node_or_null("Feld%d" % face), "Feld %d/%d" % [i, face])

func test_fields_lie_under_the_column_cells() -> void:
	var net: Rect2 = (parts["nets"] as Array)[0]
	var cell := float(parts["cell"])
	for face in 6:
		var px := net.position + (Vector2(0, DieNet.LINE.find(face)) + Vector2.ONE * 0.5) * cell
		var want := _to_world(px)
		var field: MeshInstance3D = body.get_node("Bucht0/Feld%d" % face)
		assert_almost_eq(field.position.x, want.x, 0.01)
		assert_almost_eq(field.position.z, want.z, 0.01)
		assert_almost_eq(field.position.y + (field.mesh as BoxMesh).size.y * 0.5,
			PressBenchBody.BED_TOP, 0.001, "Oberkante = Bett")

func test_seat_writes_only_changes() -> void:
	body.seat(_state())
	var first := body.writes()
	assert_eq(first, 6)
	body.seat(_state())
	assert_eq(body.writes(), first, "derselbe Zustand schreibt nicht")
	assert_eq(body.number_text(2), "9")
	assert_eq(body.seam_color(0), PressBenchBody.SEAM_ON)
	assert_eq(body.seam_color(1), PressBenchBody.SEAM_IDLE)

func test_soul_lights_the_socket_and_engraves() -> void:
	body.seat(_state(true, Color(1.0, 0.4, 0.2)))
	assert_ne(body.ring_color(0), PressBenchBody.SOCKET_DARK)
	assert_eq(body.engraving(0), "Fe 26")
	body.seat(_state(true, null))
	assert_eq(body.ring_color(0), PressBenchBody.SOCKET_DARK, "ohne Seele dunkel")

func test_empty_bay_goes_dark() -> void:
	body.seat(_state(false, Color.RED))
	assert_eq(body.seam_color(0), PressBenchBody.SEAM_EMPTY)
	assert_eq(body.engraving(0), "")

func test_settle_hard_rewrites() -> void:
	body.seat(_state())
	var before := body.writes()
	body.settle_hard()
	body.seat(_state())
	assert_eq(body.writes(), before + 6)

## Der Würfel-Geist einer Seelen-Stempel färbt die Fassung; nur der Wechsel schreibt.
func test_the_soul_preview_tints_the_socket() -> void:
	body.seat(_state())
	var dark := body.ring_color(2)
	var writes := body.writes()
	body.set_soul_preview(2, Essence.ARGON, false)
	assert_eq(body.writes(), writes + 1)
	assert_ne(body.ring_color(2), dark, "die Fassung trägt die neue Seele")
	assert_eq(body.engraving(2), Essence.symbol_of(Essence.ARGON))
	var hover := body.ring_color(2)
	body.set_soul_preview(2, Essence.ARGON, false)
	assert_eq(body.writes(), writes + 1, "derselbe Stand schreibt nicht")
	body.set_soul_preview(2, Essence.ARGON, true)
	assert_gt(body.ring_color(2).get_luminance(), hover.get_luminance(), "angeheftet heller")
	body.set_soul_preview(2, "", false)
	assert_eq(body.ring_color(2), dark, "fort ist die gebuchte zurück")

## Der Zünd-Moment: die Seele steht sofort, ein Blitz klingt aus.
func test_ignite_writes_the_soul_first_and_flashes() -> void:
	body.seat(_state())
	body.ignite_soul(1, Essence.ARGON)
	assert_true(body.igniting(1))
	assert_eq(body.engraving(1), Essence.symbol_of(Essence.ARGON), "Endzustand zuerst")
	for i in 60:
		body._process(1.0 / 60.0)
	assert_false(body.igniting(1), "der Blitz ist aus")
	assert_eq(body.ring_color(1), Color(StampShapeView.soul_glow(Essence.ARGON) * 0.85, 1.0))
	body.settle_hard()
	assert_true(body.soul_preview(1).is_empty())

## Das Brett ist ein TRAY: Rahmen über die Würfelseiten, Stifte an den Kreuzungen.
func test_board_tray_and_pins_are_built() -> void:
	assert_not_null(body.get_node_or_null("Tray"))
	var pins := body.board_pins()
	assert_not_null(pins)
	assert_eq(pins.cols, (parts["nets"] as Array).size())
	assert_eq(pins.rows, 6)
	assert_almost_eq(pins.position.y, PressBenchBody.BOARD_FLOOR, 0.001)
	assert_gt(PressBenchBody.TRAY_RIM, PressBenchBody.BOARD_FLOOR + StampBody.THICK,
		"der Rahmen steht über dem angedockten Stempel")

func test_dock_has_its_own_pin_grid() -> void:
	var pins := body.dock_pins()
	assert_not_null(pins)
	assert_eq(pins.cols, int(parts["dock_cols"]))
	assert_eq(pins.rows, PressBenchView.DOCK_ROWS)
	var grid: Rect2 = parts["dock_grid"]
	var want := _to_world(grid.get_center())
	assert_almost_eq(pins.global_position.x, want.x, 0.01)
	assert_almost_eq(pins.global_position.z, want.z, 0.01)

func test_seat_raises_pins_and_dock_light_blinks() -> void:
	body.seat({"bays": [], "board_pins": {Vector2i(1, 1): Color.RED},
		"dock_pins": {Vector2i(0, 0): Color.BLUE}}, true)
	assert_eq(body.board_pins().up_count(), 1)
	assert_eq(body.dock_pins().up_count(), 1)
	body.set_dock_light(0.0, 0.0)
	var rest := body.dock_light()
	body.set_dock_light(0.0, 1.0)
	assert_eq(body.dock_light(), Color(PressBenchBody.DENY_COLOR, 1.0), "rot bei Abweisung")
	body.set_dock_light(1.0, 0.0)
	assert_gt(body.dock_light().get_luminance(), rest.get_luminance(), "Entladen leuchtet")
