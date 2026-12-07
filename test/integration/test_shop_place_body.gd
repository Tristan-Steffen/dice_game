extends GutTest

var body: ShopPlaceBody

func _info(sold := false) -> Dictionary:
	return {"word": "ZAHLEN", "line": "4er Karten-Paket", "price": "$10",
		"price_color": CasinoStyle.MONEY, "affordable": true, "sold": sold,
		"tint": Color("#50fa7b"), "grade": "EDEL", "grade_color": Color.WHITE, "grade_wide": false}

func before_each() -> void:
	body = ShopPlaceBody.new()
	add_child_autofree(body)
	body.setup(Vector2(6.4, 7.5), Rect2(Vector2(-2.9, -3.0), Vector2(4.2, 6.0)))

func _slats_over_bay() -> int:
	return body.slats_shown()

func test_an_offer_stands_open_and_names_itself() -> void:
	body.show_sign(_info())
	body.settle_hard()
	assert_eq(body.shut(), 0.0, "das Tor steht offen")
	assert_eq(_slats_over_bay(), 0, "keine Lamelle über der Mulde")
	var word := body.find_child("Sorte", true, false) as Label3D
	assert_not_null(word)
	assert_eq(word.text, "ZAHLEN")
	assert_not_null(body.find_child("Schaerpe", true, false), "die Güte als Schärpe")
	var face := (body.get_node("Schirmbild") as Node3D).global_basis.z
	assert_lt(face.x, -0.3, "der Schirm schaut zum Betrachter")
	assert_gt(face.y, 0.8, "und nach oben, zur steilen Hub-Kamera")

func test_a_sold_place_rolls_the_shutter_over_the_bay() -> void:
	body.show_sign(_info())
	body.settle_hard()
	body.show_sign(_info(true))
	body.settle_hard()
	assert_eq(body.shut(), 1.0, "verkauft: zu")
	assert_gt(_slats_over_bay(), 12, "die Lamellen decken die Mulde")
	assert_eq((body.find_child("Zeile", true, false) as Label3D).text, ShopPlaceBody.SOLD_TEXT)

func test_restock_swaps_under_the_closed_shutter() -> void:
	body.show_sign(_info())
	body.settle_hard()
	var seen: Array = []
	body.restock(0.0, func() -> void: seen.append(body.shut()))
	assert_true(body.busy(), "der Schirm sagt NACHSCHUB")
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
