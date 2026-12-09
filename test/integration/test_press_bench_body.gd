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

func test_fields_lie_under_the_net_cells() -> void:
	var bed: Rect2 = (parts["beds"] as Array)[0]
	var cell := float(parts["cell"])
	for face in 6:
		var px := bed.position + (Vector2(DieNet.cell_of(face)) + Vector2.ONE * 0.5) * cell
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
