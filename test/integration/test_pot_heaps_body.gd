extends GutTest
## Die drei Haufen auf dem Glas (docs/plan_topf_haufen.md): je Feld der Inhalt als Körper, die nicht
## gewählten fallen zum Abfluß, Module des gewählten übernimmt der Aufrufer.

var heaps: PotHeapsBody
var offers: Array

const FIELDS := [Vector3(0, 0, -8), Vector3(0, 0, 0), Vector3(0, 0, 8)]
const HALF := Vector2(4.5, 3.6)

func before_each() -> void:
	heaps = add_child_autofree(PotHeapsBody.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	offers = PotBundle.roll(GameRun.new_run(), 300, rng)

func _seat(hover := -1) -> void:
	heaps.seat({"bundles": offers, "fields": FIELDS, "half": HALF, "hover": hover}, true)

func _items(field: int) -> int:
	return PotHeapsBody.entries_of(offers[field]).size()

func test_every_item_lies_in_its_field() -> void:
	_seat()
	for field in offers.size():
		var pieces := heaps.pieces_of(field)
		assert_eq(pieces.size(), _items(field), "Feld %d zeigt jedes Stück" % field)
		for piece in pieces:
			assert_almost_eq(piece.position.z, (FIELDS[field] as Vector3).z, HALF.y + 2.5,
				"Stück bleibt um seine Feldmitte")

func test_the_layout_is_pure_and_centered() -> void:
	var lay := PotHeapsBody.layout(offers[1], HALF)
	assert_eq(lay.size(), _items(1))
	var lo := INF
	var hi := -INF
	for entry in lay:
		lo = minf(lo, (entry["at"] as Vector3).z)
		hi = maxf(hi, (entry["at"] as Vector3).z)
	assert_almost_eq(lo + hi, 0.0, 2.0, "der Haufen steht mittig")
	var order := PotHeapsBody.entries_of({"items": [{"kind": PotBundle.ITEM_MONEY, "amount": 5},
		{"kind": PotBundle.ITEM_STAMP, "pack": Pack.number_pack()}]})
	assert_eq(String(order[0]["kind"]), PotHeapsBody.KIND_STICK, "Riegel zuerst, Geld zuletzt")

func test_the_unchosen_fall_and_vanish() -> void:
	_seat()
	var time := heaps.fall([0, 2], Vector3(0, -9, 0))
	assert_true(heaps.animating())
	for i in ceili(time / 0.1) + 2:
		heaps.tick(0.1)
	await wait_frames(1)
	assert_eq(heaps.pieces_of(0).size(), 0)
	assert_eq(heaps.pieces_of(2).size(), 0)
	assert_eq(heaps.pieces_of(1).size(), _items(1), "das gewählte bleibt")

func test_modules_of_the_chosen_heap_are_handed_over() -> void:
	_seat()
	var parts := 0
	for item: Dictionary in offers[1]["items"]:
		parts += 1 if String(item["kind"]) == PotBundle.ITEM_PART else 0
	assert_gt(parts, 0)
	var bodies := heaps.take_parts(1)
	assert_eq(bodies.size(), parts)
	for body in bodies:
		assert_null(body.get_parent(), "der Aufrufer hängt sie um")
		body.free()
	assert_eq(heaps.pieces_of(1).size(), _items(1) - parts)

func test_hover_lifts_and_hard_settles() -> void:
	_seat()
	heaps.grow()
	assert_true(heaps.animating())
	heaps.settle_hard()
	assert_false(heaps.animating())
	heaps.seat({"bundles": offers, "fields": FIELDS, "half": HALF, "hover": 1})
	for i in 30:
		heaps.tick(0.05)
	var piece := heaps.pieces_of(1)[0]
	assert_gt(piece.position.y, 0.2, "das überfahrene Feld hebt sich")
