extends GutTest
## Die Wanne unter dem mittleren Balken: jede Ware paßt in ihre Zelle und unter die Scheibe, rutscht auf Abruf fort,
## Neues steigt auf, der harte Weg kennt nur Endzustände. Dazu die Rohlinge in der EINEN Größe ihrer Art.

const RECT := Rect2(10.0, -8.9, 2.9, 17.8)
const KINDS: Array[String] = [PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL, PotPrize.ITEM_PART, PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY]

var body: BarWareBody

func before_each() -> void:
	body = BarWareBody.new()
	add_child_autofree(body)
	body.setup(RECT)
	body.set_process(false)

func _cells(parts: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var wide := RECT.size.y / float(parts)
	for k in parts:
		out.append(Rect2(RECT.position.x, RECT.position.y + wide * float(k), RECT.size.x, wide))
	return out

func _state(parts := 5, tag := "a", open := true) -> Dictionary:
	var wares: Array = []
	for k in parts:
		wares.append({"key": "%s%d" % [tag, k], "kind": KINDS[k % KINDS.size()], "count": 2 if k == parts - 1 else 1})
	return {"open": open, "cells": _cells(parts), "wares": wares}

func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05) + 2:
		body.tick(0.05)

func _box(node: Node3D) -> AABB:
	return node.global_transform * (node as MeshInstance3D).mesh.get_aabb()

func test_blanks_have_the_one_size_of_their_kind() -> void:
	var stick := LootBlank.size_of(PotPrize.ITEM_STAMP)
	assert_almost_eq(stick.x, StampStick.LENGTH, 0.01)
	assert_almost_eq(stick.z, StampStick.WIDTH, 0.01)
	assert_almost_eq(LootBlank.size_of(PotPrize.ITEM_SOUL).x, StampStick.LENGTH, 0.05)
	var part := LootBlank.size_of(PotPrize.ITEM_PART)
	assert_almost_eq(part.x, ComboPartBody.HULL.y, 0.05)
	assert_almost_eq(part.z, ComboPartBody.HULL.x, 0.05)
	for kind in KINDS:
		var node := LootBlank.make(kind) as MeshInstance3D
		autofree(node)
		assert_almost_eq(node.mesh.get_aabb().position.y, 0.0, 0.001, "%s steht auf" % kind)
		var twin := LootBlank.make(kind) as MeshInstance3D
		autofree(twin)
		assert_same(node.mesh, twin.mesh)
		LootBlank.tint(node, Color.RED, 1.0)
		assert_ne(node.material_override, twin.material_override, "nur dieser glüht")

func test_every_ware_stays_in_its_cell_and_under_the_glass() -> void:
	for wide: float in [2.5, 2.9, 3.4]:
		for kind in KINDS:
			for parts: int in [3, 4, 5]:
				for count in range(1, BarWareBody.MAX_SHOWN + 1):
					var cell := Vector2(wide, 17.8 / float(parts))
					var lay := BarWareBody.poses(kind, count, cell)
					assert_eq(lay.size(), count)
					var origins := {}
					for at in lay:
						origins[at.origin.snapped(Vector3.ONE * 0.01)] = true
					assert_eq(origins.size(), count, "jedes an seinem Platz")
					for at in lay:
						var box := at * LootBlank.shape(kind).get_aabb()
						var tag := "%s ×%d in %s" % [kind, count, cell]
						assert_lte(box.end.y, -BarWareBody.GLASS_GAP + 0.01, "%s unter der Scheibe" % tag)
						assert_gt(box.position.y, -BarWareBody.depth_for(wide), "%s über dem Boden" % tag)
						assert_lte(maxf(absf(box.position.x), absf(box.end.x)), cell.x * 0.5, tag)
						assert_lte(maxf(absf(box.position.z), absf(box.end.z)), cell.y * 0.5, tag)

func test_new_wares_rise_and_the_last_cell_holds_two() -> void:
	body.seat(_state())
	assert_true(body.animating())
	assert_eq(body.blanks_in(0).size(), 0, "von unten")
	_run(BarWareBody.RISE_TIME + BarWareBody.RISE_STAGGER * 5.0)
	assert_false(body.animating())
	for k in 4:
		assert_eq(body.blanks_in(k).size(), 1)
	assert_eq(body.blanks_in(4).size(), 2)

func test_send_slides_towards_the_pit_and_stays_gone() -> void:
	body.seat(_state(), true)
	var node := body.blanks_in(1)[0]
	var from := node.position
	assert_almost_eq(body.send(1), BarWareBody.send_time(), 0.001)
	assert_eq(body.send(1), 0.0, "zweimal geht nicht")
	body.tick(BarWareBody.SLIDE_TIME * 0.6)
	assert_lt(node.position.x, from.x - 0.3, "nach Bild-unten")
	assert_lt(node.position.y, from.y, "unter den Tisch")
	body.seat(_state())
	_run(1.0)
	assert_eq(body.blanks_in(1).size(), 0)
	body.settle_hard()
	assert_eq(body.blanks_in(1).size(), 0, "auch hart kommt es nicht wieder")
	var next := _state()
	next["wares"][1] = {}
	body.seat(next)
	_run(1.0)
	assert_false(body.animating())
	assert_eq(body.send(1), 0.0)

func test_nothing_ever_rises_above_the_table() -> void:
	body.seat(_state())
	for i in 60:
		if i == 25:
			for k in 5:
				body.send(k)
		if i == 28:
			body.seat(_state(4, "b"))
		body.tick(0.04)
		for child in body.find_children("Rohling*", "MeshInstance3D", true, false):
			if child.visible:
				var box := _box(child)
				assert_lt(box.end.y, -0.05)
				var over := box.end.x > RECT.end.x + 0.02 or box.position.z < RECT.position.y - 0.02 or box.end.z > RECT.end.y + 0.02
				assert_false(over, "nur nach vorn verläßt es die Wanne")

func test_hard_ends_everything_and_closing_empties() -> void:
	body.seat(_state())
	body.tick(0.1)
	body.send(0)
	body.seat(_state(4, "b"), true)
	assert_false(body.animating())
	for k in 4:
		assert_gt(body.blanks_in(k).size(), 0)
	body.seat(_state(4, "b", false))
	assert_false(body.visible)
	assert_eq(body.blanks_in(0).size(), 0)
	body.seat(_state(4, "b"))
	assert_true(body.visible)
	assert_true(body.animating(), "nach der Regelwahl steigen sie neu auf")

func _counted(count: int) -> Dictionary:
	var state := _state()
	for ware: Dictionary in state["wares"]:
		ware["count"] = count
	return state

func test_more_pieces_join_and_the_old_ones_never_sink() -> void:
	body.seat(_counted(1), true)
	var old: Array[Node3D] = []
	var high: Array[float] = []
	for k in 5:
		old.append(body.blanks_in(k)[0])
		high.append(old[k].position.y)
	body.seat(_counted(2))
	assert_true(body.animating())
	for i in 40:
		body.tick(0.03)
		for k in 5:
			assert_true(old[k].visible)
			assert_gt(old[k].position.y, high[k] - 0.05, "das alte bleibt oben")
	assert_false(body.animating())
	for k in 5:
		assert_eq(body.blanks_in(k).size(), 2)
		assert_same(body.blanks_in(k)[0], old[k], "derselbe Körper")
	body.seat(_counted(40), true)
	for k in 5:
		assert_eq(body.blanks_in(k).size(), BarWareBody.MAX_SHOWN, "mehr zeigt eine Zelle nicht")
	body.seat(_counted(60))
	assert_false(body.animating(), "darüber ändert sich nichts")
	body.seat(_counted(1), true)
	assert_eq(body.blanks_in(0).size(), 1)

func test_more_pieces_during_a_rise_or_after_a_send() -> void:
	body.seat(_counted(1))
	body.tick(0.2)
	body.send(0)
	body.seat(_counted(3))
	_run(2.0)
	assert_false(body.animating())
	assert_eq(body.blanks_in(0).size(), 0, "Abgeschicktes kommt nicht wieder")
	assert_eq(body.blanks_in(1).size(), 3)
	body.settle_hard()
	var at := body.blanks_in(1)[0].transform
	body.seat(_counted(2))
	_run(2.0)
	body.seat(_counted(3))
	_run(2.0)
	assert_true(at.is_equal_approx(body.blanks_in(1)[0].transform), "gleicher Stand, gleiche Lage")

func test_pace_scales_every_ride() -> void:
	assert_almost_eq(BarWareBody.send_time(0.3), BarWareBody.send_time() * 0.3, 0.0001)
	body.pace = 0.3
	body.seat(_state())
	_run((BarWareBody.RISE_TIME + BarWareBody.RISE_STAGGER * 5.0) * 0.3)
	assert_false(body.animating())
	assert_almost_eq(body.send(4), BarWareBody.send_time(0.3), 0.0001)
	body.tick((BarWareBody.SLIDE_TIME + BarWareBody.PAIR_GAP) * 0.3 + 0.01)
	assert_eq(body.blanks_in(4).size(), 0)
