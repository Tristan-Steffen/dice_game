extends GutTest
## Der Ofen der Karten-Fläche (StampNetOven): der Schlüssel hängt am INHALT, nicht an der
## Karte, und die Abdunkelung ist ein eigener Schlüssel.

func _face(amount := 2) -> Dictionary:
	return {"cells": [
		{"at": Vector2i(0, 0), "cell": StampNet.value_cell(amount)},
		{"at": Vector2i(1, 0), "cell": StampNet.material_cell(DieMaterial.all()[0].id)}],
		"charges": 2, "charges_max": 2}

func test_der_schluessel_haengt_am_inhalt_nicht_an_der_karte() -> void:
	var accent := Color("#8be9fd")
	assert_eq(StampNetOven.face_signature(_face(), accent),
		StampNetOven.face_signature(_face(), accent), "gleiche Flächen sind dasselbe Bild")
	assert_ne(StampNetOven.face_signature(_face(), accent),
		StampNetOven.face_signature(_face(5), accent), "ein anderer Wert backt neu")
	assert_ne(StampNetOven.face_signature(_face(), accent),
		StampNetOven.face_signature(_face(), Color("#ffb347")), "und ein anderer Ton auch")

func test_die_abdunkelung_ist_ein_eigener_schluessel() -> void:
	var accent := Color("#8be9fd")
	assert_ne(StampNetOven.face_signature(_face(), accent, -1, true),
		StampNetOven.face_signature(_face(), accent, -1, false))

func test_die_leere_flaeche_hat_ihren_eigenen_schluessel() -> void:
	var accent := Color("#8be9fd")
	assert_ne(StampNetOven.face_signature(StampShapeView.blank_face(), accent),
		StampNetOven.face_signature(_face(), accent))

func test_die_backung_ist_klein_und_steht_hochkant() -> void:
	var span := StampNetOven.span()
	var pixels := StampNetOven.size_px()
	assert_almost_eq(span.x, DieNetView.net_size(StampNetOven.CELL).y, 0.001)
	assert_gt(span.y, span.x, "die Backung liegt hochkant - die Karte dreht sie auf")
	assert_gte(float(pixels.x), span.x, "aufgerundet, nie beschnitten")
	assert_lte(pixels.x, 256, "eine Karten-Fläche, kein Plakat")

func test_der_ofen_backt_die_flaeche_in_ihrer_groesse() -> void:
	var oven := StampNetOven.bake_face(_face(), Color("#8be9fd"))
	autofree(oven)
	assert_eq(oven.size, StampNetOven.size_px())
	assert_true(oven.transparent_bg, "die Zellen tragen echtes Alpha")
	assert_false(oven.use_hdr_2d)
	assert_true(oven.disable_3d)
