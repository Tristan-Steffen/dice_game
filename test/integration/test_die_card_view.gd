extends GutTest
## Die WÜRFEL-AUSKUNFT: Essenz mit Element-Kachel, Seiten nach Augenzahl gruppiert in der
## Farbe ihres Materials, Summe und Schnitt.

var card: DieCardView

func before_each() -> void:
	card = DieCardView.new()
	card.size = Vector2(600, 250)
	add_child_autofree(card)

func _die(essence := "", faces: Array = [2, 2, 3, 5, 5, 5]) -> DieDefinition:
	var def := DieDefinition.standard()
	def.essence_id = essence
	for i in 6:
		def.faces[i] = int(faces[i])
	return def

func test_every_essence_has_a_symbol_and_a_number() -> void:
	var seen := {}
	for essence in Essence.all():
		assert_ne(Essence.symbol_of(essence.id), "", essence.display_name)
		assert_gte(Essence.number_of(essence.id), 0, essence.display_name)
		assert_false(seen.has(Essence.symbol_of(essence.id)), "Kürzel doppelt: %s" % essence.id)
		seen[Essence.symbol_of(essence.id)] = true
	assert_eq(Essence.symbol_of(Essence.SODIUM_VAPOR), "Na")
	assert_eq(Essence.number_of(Essence.SODIUM_VAPOR), 11)
	assert_eq(Essence.number_of(""), -1, "ohne Essenz keine Zahl")

func test_faces_group_by_value() -> void:
	var groups := DieCardView.face_groups(_die())
	assert_eq(groups.size(), 3)
	assert_eq(groups[0], [2, [0, 1]])
	assert_eq(groups[2], [5, [3, 4, 5]])
	assert_eq(DieCardView.average_text(_die()), "3,7")
	var digits := DieCardView.face_groups(_die("", [8, 80008, 233458, 10, 3, 21]))
	assert_eq(digits.map(func(g: Array) -> int: return int(g[0])), [0, 1, 3, 8],
		"nur die Einer-Ziffer, von 0 bis 9")
	assert_eq(digits[3][1], [0, 1, 2], "8, 80008 und 233458 zählen als 8")
	assert_eq(DieCardView.average_text(_die("", [3, 3, 3, 3, 3, 3])), "3")

func test_effect_splits_its_value_from_the_words() -> void:
	assert_eq(DieCardView.effect_parts("+$1 je Mitwürfel"), ["+$1", FaceCardView.KIND_MONEY,
		"je Mitwürfel"])
	assert_eq(DieCardView.effect_parts("+4 Mult je Seite")[1], FaceCardView.KIND_MULT)
	assert_eq(DieCardView.effect_parts("borgt die Nachbar-Essenzen")[0], "", "ohne Zahl spricht der Satz")

func test_the_card_names_the_soul_once() -> void:
	card.show_die(_die(Essence.SODIUM_VAPOR))
	var names := 0
	for label in card.find_children("*", "Label", true, false):
		if (label as Label).text == "Natriumdampf":
			names += 1
	assert_eq(names, 1, "der Name steht genau einmal")
	assert_eq((card.get_node("Essenz/Kachel/Kuerzel") as Label).text, "Na")
	assert_eq((card.get_node("Essenz/Kachel/Ordnungszahl") as Label).text, "11")
	assert_eq((card.get_node("Summe/Wert") as Label).text, "22")
	assert_eq((card.get_node("Schnitt/Wert") as Label).text, "3,7")

func test_a_lit_pip_wears_its_material() -> void:
	var def := _die()
	def.set_face_material(3, DieMaterial.GOLD)
	card.show_die(def)
	var pip := card.get_node("Seiten/Feld2_0") as Panel
	var box := pip.get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(box.bg_color, DieMaterial.tint_for(DieMaterial.GOLD, 1), "Seite 3 ist Gold")
	var off := (card.get_node("Seiten/Feld2_5") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(off.bg_color, DieCardView.PIP_OFF, "nur drei der sechs leuchten")

func test_a_soulless_die_says_normal() -> void:
	card.show_die(_die())
	assert_eq((card.get_node("Essenz/Name") as Label).text, WorkshopInfoView.SOULLESS)

## VERGLEICH: beide Essenzen untereinander, die Seiten des neuen gefüllt und golden umrissen,
## wo der alte sie trug, die Änderung je Ziffer, Summe und Schnitt mit dem alten Wert.
func test_compare_overlays_both_dice() -> void:
	var old := _die("", [1, 2, 3, 4, 5, 6])
	var fresh := _die(Essence.SODIUM_VAPOR, [5, 5, 5, 4, 6, 6])
	card.show_compare(old, fresh)
	assert_true(card.comparing())
	assert_not_null(card.get_node_or_null("EssenzJetzt"), "die alte Essenz")
	assert_not_null(card.get_node_or_null("EssenzNeu"), "die neue Essenz")
	assert_null(card.get_node_or_null("Essenz"))
	var faces := card.get_node("Seiten")
	# Ziffern 1..6: die 5 ist Zeile 4, der neue trägt sie dreimal, der alte einmal.
	assert_eq((faces.get_node("Aenderung4") as Label).text, "+2")
	assert_eq((faces.get_node("Aenderung0") as Label).text, "–1", "die 1 geht")
	assert_not_null(faces.get_node("Feld4_0/Vorher"), "der alte trug eine 5")
	assert_null(faces.get_node_or_null("Feld4_1/Vorher"))
	assert_null(faces.get_node_or_null("Aenderung3"), "die 4 bleibt")
	assert_eq((card.get_node("Summe/Wert") as Label).text, "31")
	assert_eq((card.get_node("Summe/Vorher") as Label).text, "jetzt 21")
	card.show_die(fresh)
	assert_false(card.comparing(), "show_die beendet den Vergleich")

## Hoch und schmal (der Info-Schirm der Werkstatt): kein Wort der Wirkung bricht mittendrin.
func test_a_tall_card_never_breaks_a_word() -> void:
	card.size = Vector2(360, 360)
	for essence: Essence in Essence.all():
		card.show_die(_die(essence.id))
		var label := card.get_node("Essenz/Platte/Wirkung") as Label
		var px := label.get_theme_font_size("font_size")
		for word in label.text.split(" "):
			assert_lte(label.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x,
				label.size.x, "%s: %s" % [essence.id, word])
