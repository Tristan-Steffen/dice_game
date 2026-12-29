extends GutTest
## Verweis-Wörter in den Auskünften der Theke und der Grube: gefärbt, getroffen, hervorgehoben.

const TEXT := "Lang genug, damit der Satz hier wirklich umbricht: danach zählt jede Essenz, und am Ende steht +4 Mult."

func _linked(on := true) -> Array[Label]:
	var label := Label.new()
	add_child_autofree(label)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(30, 20)
	label.size = Vector2(300, 200)
	label.text = TEXT
	EffectText.colorize(label)
	EffectText.set_links(label, on)
	return [label]

func _middle(label: Label, word: String) -> Vector2:
	return label.get_character_bounds(label.text.find(word) + 1).get_center()

func test_the_word_under_the_pointer_is_its_entry() -> void:
	var labels := _linked()
	await wait_frames(2)
	var root := labels[0].get_parent() as Control
	var at := labels[0].position + _middle(labels[0], "Essenz")
	assert_gt(_middle(labels[0], "Essenz").y, 30.0, "das Wort steht in einer späteren Zeile")
	assert_eq(EffectText.point_at(root, labels, at), Lexikon.linkify("Essenz").get_slice("url=", 1).get_slice("]", 0))
	assert_string_contains(EffectText.overlay_of(labels[0]).text, "[u]")
	assert_eq(EffectText.point_at(root, labels, labels[0].position + _middle(labels[0], "Lang")), "")
	assert_false(EffectText.overlay_of(labels[0]).text.contains("[u]"), "daneben erlischt die Hervorhebung")

func test_a_link_keeps_the_text_and_the_kind_color() -> void:
	var labels := _linked()
	var rich := EffectText.overlay_of(labels[0])
	assert_eq(rich.get_parsed_text(), TEXT)
	assert_string_contains(rich.text, CasinoStyle.LEXIKON_LINK.to_html(false))
	assert_string_contains(rich.text, EffectText.color_of(EffectText.KIND_MULT).to_html(false))

func test_without_links_nothing_answers() -> void:
	var labels := _linked(false)
	await wait_frames(2)
	assert_eq(EffectText.point_at(labels[0].get_parent() as Control, labels, labels[0].position + _middle(labels[0], "Essenz")), "")
	assert_false(EffectText.overlay_of(labels[0]).text.contains(CasinoStyle.LEXIKON_LINK.to_html(false)))

func test_the_shop_display_and_the_pit_card_answer() -> void:
	var shop: SecretShopInfoView = add_child_autofree(SecretShopInfoView.new())
	shop.show_info({"title": "Ware", "body": TEXT})
	var card: PitModuleInfoView = add_child_autofree(PitModuleInfoView.new())
	card.size = Vector2(300, 300)
	card.set_links(true)
	card.show_info("Beute", TEXT, Color.WHITE)
	await wait_frames(2)
	assert_ne(shop.link_at(shop._body.position + _middle(shop._body, "Essenz")), "")
	assert_ne(card.link_at(card.body_label.position + _middle(card.body_label, "Essenz")), "")
	card.set_links(false)
	assert_eq(card.link_at(card.body_label.position + _middle(card.body_label, "Essenz")), "", "im Einbau sind es bloße Wörter")
	card.set_links(true)
	card.hide_info()
	assert_eq(card.link_at(card.body_label.position + _middle(card.body_label, "Essenz")), "")
