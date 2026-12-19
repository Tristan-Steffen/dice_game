extends GutTest
## Das Wett-Angebot auf dem Grubenboden (PitBetOfferView): liest die Auslage des Tresens,
## gesetzt wird über SideBetPanel.place.

var panel: SideBetPanel
var view: PitBetOfferView
var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 100
	panel = SideBetPanel.new()
	panel.size = Vector2(1000, 600)
	add_child_autofree(panel)
	panel.run = run
	view = add_child_autofree(PitBetOfferView.new())
	view.size = Vector2(1000, 460)

func _money_offers() -> Array[SideBet]:
	var bets: Array[SideBet] = []
	for id in ["two_pair", "big_hand", "economist"]:
		for t in SideBet.TEMPLATES:
			if t["id"] == id:
				bets.append(SideBet._from_template(t))
	return bets

func _labels(root: Node) -> Array[String]:
	var out: Array[String] = []
	for node in root.find_children("*", "Label", true, false):
		out.append((node as Label).text)
	return out

func _rich_text(card: Node, node_name: String) -> String:
	return (card.find_child(node_name, true, false) as RichTextLabel).get_parsed_text()

## Ziel groß, darunter „Einsatz → Gewinn“; Name und Beschriftungen fallen weg.
func test_one_card_per_offer_with_goal_and_trade() -> void:
	var offers := _money_offers()
	panel.open_betting(offers)
	view.show_offers(panel)
	assert_eq(view.buttons.size(), offers.size())
	assert_does_not_have(_labels(view), offers[0].display_name, "kein Wett-Name")
	for i in offers.size():
		var card := view.buttons[i]
		assert_eq(_rich_text(card, "Goal"), offers[i].goal_text())
		assert_eq(_rich_text(card, "Trade"), "%s %s %s" % [PitBetOfferView.stake_text(offers[i]),
			PitBetOfferView.ARROW, PitBetOfferView.prize_text(panel.prize_label(i))])

func test_a_single_prize_drops_its_one() -> void:
	assert_eq(PitBetOfferView.prize_text("1 Material-Stempel"), "Material-Stempel")
	assert_eq(PitBetOfferView.prize_text("12 ⚡"), "12 Energie")

func test_place_on_the_card_books_like_the_counter() -> void:
	var offers := _money_offers()
	panel.open_betting(offers)
	view.show_offers(panel)
	view.place_requested.connect(panel.place)
	var before := run.money
	view.buttons[0].pressed.emit()
	assert_eq(run.money, before - offers[0].stake, "Einsatz abgezogen")
	assert_true(panel.placed[0])
	view.show_offers(panel)
	assert_true(view.buttons[0].disabled, "gesetzt: die Karte schweigt")
	assert_has(_labels(view.buttons[0]), PitBetOfferView.PLACED_TEXT)
	assert_does_not_have(_labels(view.buttons[1]), PitBetOfferView.PLACED_TEXT)

func test_unaffordable_offer_steps_back() -> void:
	run.money = 0
	panel.open_betting(_money_offers())
	view.show_offers(panel)
	if run.can_place_side_bet(panel.offers[0]):
		pass_test("Schuldenrahmen deckt den Einsatz")
		return
	assert_true(view.buttons[0].disabled)
	assert_almost_eq(view.buttons[0].modulate.a, PitBetOfferView.SHORT_ALPHA, 0.001, "gedimmt")

func test_energy_stake_never_shows_the_glyph() -> void:
	for t in SideBet.TEMPLATES:
		assert_false(PitBetOfferView.stake_text(SideBet._from_template(t)).contains("⚡"))

func test_hit_only_on_cards() -> void:
	panel.open_betting(_money_offers())
	view.show_offers(panel)
	await wait_frames(2)
	assert_true(view.hit(view.buttons[1].get_global_rect().get_center()))
	assert_false(view.hit(Vector2(view.size.x * 0.5, view.size.y * 0.97)), "der Fuß bleibt der Grube")
	view.close()
	assert_false(view.hit(view.buttons[1].get_global_rect().get_center()))
