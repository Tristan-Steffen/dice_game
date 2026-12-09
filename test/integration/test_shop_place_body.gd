extends GutTest

var body: ShopPlaceBody

func _info(sold := false, closed := false) -> Dictionary:
	return {"word": "KARTEN", "price": "$10", "price_color": CasinoStyle.MONEY,
		"affordable": true, "sold": sold, "closed": closed, "tint": Color("#50fa7b")}

func before_each() -> void:
	body = ShopPlaceBody.new()
	add_child_autofree(body)
	body.setup(Vector2(6.5, 5.6), Rect2(Vector2(-2.9, -2.0), Vector2(5.8, 3.4)))

func test_an_offer_stands_open_and_names_its_lane() -> void:
	body.show_sign(_info())
	body.settle_hard()
	assert_eq(body.shut(), 0.0, "das Tor steht offen")
	assert_eq(body.slats_shown(), 0, "keine Lamelle über der Mulde")
	assert_eq(body.sign_lines(), ["KARTEN", "$10"] as Array[String])
	var face := (body.get_node("Schildbild") as Node3D)
	assert_lt(face.position.x, -2.0, "das Schild liegt VOR der Wanne")
	var bahn := face.get_node("Bahn") as Label3D
	assert_gt(bahn.global_basis.y.dot(Vector3.UP), -0.5, "flach auf dem Schild")

func test_a_sold_place_rolls_the_shutter_over_the_bay() -> void:
	body.show_sign(_info())
	body.settle_hard()
	body.show_sign(_info(true))
	body.settle_hard()
	assert_eq(body.shut(), 1.0, "verkauft: zu")
	assert_gt(body.slats_shown(), 8, "die Lamellen decken die Mulde")
	assert_eq(body.state_text(), ShopPlaceBody.SOLD_TEXT)

func test_a_running_round_closes_the_gate_and_says_so() -> void:
	body.show_sign(_info(false, true))
	body.settle_hard()
	assert_eq(body.shut(), 1.0)
	assert_eq(body.state_text(), ShopPlaceBody.CLOSED_TEXT)

func test_the_gate_clears_the_tallest_ware() -> void:
	body.setup(Vector2(9.2, 8.8), Rect2(Vector2(-3.8, -3.8), Vector2(7.6, 7.6)), 1.0, 1.4)
	assert_almost_eq(body.well_depth(), 1.4 + ShopPlaceBody.TOP_AIR - ShopPlaceBody.COLLAR, 0.001,
		"die Charm-Wanne bestellt ihren Schacht für den Projektor")
	assert_lt(body.gate_height(), ShopPlaceBody.COLLAR + 0.05, "das Tor liegt bündig auf dem Kragen")

func test_restock_swaps_under_the_closed_shutter() -> void:
	body.show_sign(_info())
	body.settle_hard()
	var seen: Array = []
	body.restock(0.0, func() -> void: seen.append(body.shut()))
	assert_true(body.busy(), "der Schirm sagt NACHSCHUB")
	assert_eq(body.state_text(), ShopPlaceBody.BUSY_TEXT)
	body.settle_hard()
	assert_eq(seen, [1.0], "der Wechsel läuft genau einmal, bei geschlossenem Tor")
	assert_eq(body.shut(), 0.0, "danach steht es wieder offen")
	assert_false(body.held)

func test_restock_without_reopen_stays_shut() -> void:
	body.show_sign(_info())
	body.settle_hard()
	body.restock(0.0, func() -> void: pass, false)
	body.settle_hard()
	assert_eq(body.shut(), 1.0, "der Abgang läßt das Tor zu")

## Kein Paket ragt durch das geschlossene Tor: gemessen am echten Modell, wie der Laden es legt.
func test_no_pack_reaches_through_the_gate() -> void:
	var s := PackDrawerView.CASSETTE_SCALE
	var rest := -DataCellView.DEPTH * s
	var hulls: Array[CardPackView] = []
	for sort in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL, CardPack.SORT_RUNE, CardPack.SORT_SPECIAL]:
		for size in [2, 6]:
			var hull := CardPackView.new()
			add_child_autofree(hull)
			hull.setup_pack(sort, size, false, DicePack.QUALITY_ROYAL, null)
			hulls.append(hull)
	var case := CardPackView.new()
	add_child_autofree(case)
	case.setup_pack("soul", 6, true, DicePack.QUALITY_ROYAL, null)
	hulls.append(case)
	for hull in hulls:
		hull.rotation.y = -PI / 2.0
		hull.badge_on_face = true
		hull.set_body_scale(s)
		hull.lie_on_glass(Vector3(0.0, rest, 0.0))
	await wait_frames(1)
	for hull in hulls:
		for child in hull.find_children("*", "VisualInstance3D", true, false):
			var v := child as VisualInstance3D
			if not v.is_visible_in_tree() or v is Label3D:
				continue
			var top := (v.global_transform * v.get_aabb()).end.y
			assert_lt(top, ShopPlaceBody.ware_top() + ShopPlaceBody.TOP_AIR - 0.02,
				"%s bleibt unter dem Tor" % v.name)
