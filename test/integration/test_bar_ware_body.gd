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
				for count in [1, 2]:
					var cell := Vector2(wide, 17.8 / float(parts))
					var lay := BarWareBody.poses(kind, count, cell)
					assert_eq(lay.size(), count)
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
