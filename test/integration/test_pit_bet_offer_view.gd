extends GutTest
## Das Wett-Angebot auf dem Grubenboden (PitBetOfferView): liest die Auslage,
## gesetzt wird über SideBetPanel.place.

var panel: SideBetPanel
var view: PitBetOfferView
var run: GameRun

func after_each() -> void:
	SideBet.ENABLED = false

func before_each() -> void:
	SideBet.ENABLED = true
	run = GameRun.new_run()
	run.pot.add_value(20000)
	panel = SideBetPanel.new()
	panel.size = Vector2(1000, 600)
	add_child_autofree(panel)
	panel.run = run
	view = add_child_autofree(PitBetOfferView.new())
	view.size = Vector2(1000, 460)

func _gem_offers() -> Array[SideBet]:
	var bets: Array[SideBet] = []
	for id in ["two_pair", "big_hand", "bulk_order"]:
		for t in SideBet.TEMPLATES:
			if t["id"] == id:
				bets.append(_dressed(SideBet._from_template(t)))
	return bets

func _dressed(bet: SideBet) -> SideBet:
	if not bet.is_share():
		bet.stake_gem(Pack.RARITY_COMMON)
	bet.prize = PotPrize.roll_piece(run, bet.prize_tier)
	return bet

func _labels(root: Node) -> Array[String]:
	var out: Array[String] = []
	for node in root.find_children("*", "Label", true, false):
		out.append((node as Label).text)
	return out

func _rich_text(card: Node, node_name: String) -> String:
	return (card.find_child(node_name, true, false) as RichTextLabel).get_parsed_text()

## Ziel groß, darunter „Einsatz → Gewinn“; Name und Beschriftungen fallen weg.
func test_one_card_per_offer_with_goal_and_trade() -> void:
	var offers := _gem_offers()
	panel.open_betting(offers)
	view.show_offers(panel)
	assert_eq(view.buttons.size(), offers.size())
	assert_does_not_have(_labels(view), offers[0].display_name, "kein Wett-Name")
	for i in offers.size():
		var card := view.buttons[i]
		assert_eq(_rich_text(card, "Goal"), offers[i].goal_text())
		assert_eq(_rich_text(card, "Trade"), "%s %s %s" % [PitBetOfferView.stake_text(offers[i]),
			PitBetOfferView.ARROW, panel.prize_label(i)])

func test_a_loot_stake_is_yours() -> void:
	var bet := _dressed(SideBet._from_template(SideBet.TEMPLATES[0]))
	bet.stake_loot(PotPrize.powerbank_piece())
	assert_eq(PitBetOfferView.stake_text(bet), "Deine Powerbank")
	bet.stake_loot({"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()})
	assert_string_starts_with(PitBetOfferView.stake_text(bet), "Dein ")
	bet.stake_loot(PotPrize.money_piece(Pack.RARITY_RARE))
	assert_string_ends_with(PitBetOfferView.stake_text(bet), "in Chips")

func test_place_on_the_card_books_like_the_counter() -> void:
	var offers := _gem_offers()
	panel.open_betting(offers)
	view.show_offers(panel)
	view.place_requested.connect(panel.place)
	var before := run.pot.value()
	view.buttons[0].pressed.emit()
	assert_eq(run.pot.value(), before - offers[0].stake_gems, "Einsatz aus dem Topf")
	assert_true(panel.placed[0])
	view.show_offers(panel)
	assert_true(view.buttons[0].disabled, "gesetzt: die Karte schweigt")
	assert_has(_labels(view.buttons[0]), PitBetOfferView.PLACED_TEXT)
	assert_does_not_have(_labels(view.buttons[1]), PitBetOfferView.PLACED_TEXT)

func test_unaffordable_offer_steps_back() -> void:
	run.pot.clear()
	panel.open_betting(_gem_offers())
	view.show_offers(panel)
	assert_true(view.buttons[0].disabled)
	assert_almost_eq(view.buttons[0].modulate.a, PitBetOfferView.SHORT_ALPHA, 0.001, "gedimmt")

## JEDE Vorlage mit den längsten Einsätzen und Gewinnen paßt auf eine Karte, gesetzt wie offen.
func test_every_text_of_the_catalogue_fits_a_card() -> void:
	view.size = Vector2(1200, 540)
	var pieces: Array[Dictionary] = [PotPrize.powerbank_piece()]
	for i in 300:
		pieces.append(PotPrize.roll_piece(run, i % 4))
	pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return PotPrize.item_name(a).length() > PotPrize.item_name(b).length())
	var u := view._unit()
	for t: Dictionary in SideBet.TEMPLATES:
		var bet := _dressed(SideBet._from_template(t, 32250))
		if not bet.is_share():
			bet.stake_loot(pieces[0])
			bet.returns_stake = true
		bet.prize = pieces[1]
		for placed: bool in [false, true]:
			panel.open_betting([bet] as Array[SideBet])
			panel.placed[0] = placed
			var fonts := view.fit_fonts(panel)
			assert_true(view._fits(panel, view.get_theme_default_font(), view.card_room(), u,
				float(fonts.y) / (u * PitBetOfferView.TRADE_UNITS)), "%s paßt" % t["id"])
			assert_gte(float(fonts.y), u * PitBetOfferView.TRADE_MIN_UNITS - 2.0, "%s bleibt lesbar" % t["id"])
			assert_false(PitBetOfferView.stake_text(bet).contains("⚡"))

func test_hit_only_on_cards() -> void:
	panel.open_betting(_gem_offers())
	view.show_offers(panel)
	await wait_frames(2)
	assert_true(view.hit(view.buttons[1].get_global_rect().get_center()))
	assert_false(view.hit(Vector2(view.size.x * 0.5, view.size.y * 0.97)), "der Fuß bleibt der Grube")
	view.close()
	assert_false(view.hit(view.buttons[1].get_global_rect().get_center()))
