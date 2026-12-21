extends GutTest
## Das Boss-Angebot in der Grube (BossOfferView) aus GameRun.leg_state().

var view: BossOfferView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(BossOfferView.new())
	view.size = Vector2(1000, 460)
	run = GameRun.new_run()
	run.leg_round = GameRun.LEG_ROUNDS
	run.advance_round()

func _labels(root: Node) -> Array[String]:
	var out: Array[String] = []
	for node in root.find_children("*", "Label", true, false):
		out.append((node as Label).text)
	return out

func test_the_card_names_condition_goal_and_reward() -> void:
	assert_true(run.boss_pending(), "nach vier Runden liegt das Angebot")
	view.open(run.leg_state())
	var texts := _labels(view)
	var offer: Dictionary = run.leg_state()["offer"]
	assert_has(texts, String(offer["clause"]["name"]))
	assert_has(texts, BigNumber.short(int(offer["goal"])))
	assert_has(texts, BossOfferView.POT_LINE % PotReadoutView.group_digits(int(offer["pot_value"])))
	assert_gt(int(offer["boss_gems"]), 0)
	assert_has(texts, BossOfferView.DEPOSIT_LINE % PotReadoutView.group_digits(int(offer["boss_gems"])),
		"die Boss-Einzahlung steht genau")
	assert_false(offer.has("soul"), "keine Seele mehr als Lohn")
	assert_has(texts, "Expansion", "Boss 1 bringt eine Expansion")
	assert_has(texts, BossOfferView.GOAL_SHARE % view.goal_percent())
	var want := 500 if String(offer["clause"]["id"]) == DealClause.HIGH_EXPECTATIONS else 250
	assert_eq(view.goal_percent(), want, "250 % des Blinds, Hohe Erwartungen 500 %")

func test_the_reward_names_loot_and_what_the_value_buys_today() -> void:
	view.open(run.leg_state())
	assert_eq(view.loot_line(), "", "ohne Beute keine Zeile")
	assert_has(_labels(view), BossOfferView.NO_PRIZE, "ein leerer Topf kauft nichts")
	run.pot.gems[100] = 19
	run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 1, "pack": Pack.number_pack(null, 1)})
	view.open(run.leg_state())
	assert_eq(view.loot_line(), BossOfferView.LOOT_LINE % [1, "Stück"])
	assert_has(_labels(view), view.loot_line())
	assert_eq(view.prize_line(), "%s 2 Selten, 1 Gewöhnlich" % BossOfferView.PRIZE_HEAD)
	var colors: Array[Color] = []
	for part in view.prize_parts():
		colors.append(part["color"])
	assert_eq(colors, [Pack.rarity_color(Pack.RARITY_RARE), Pack.rarity_color(Pack.RARITY_COMMON)] as Array[Color],
		"jede Stufe in ihrer Farbe")

func test_the_whole_ladder_fits_uncut() -> void:
	for i in 12:
		run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()})
	run.pot.gems[5000] = 4
	run.pot.gems[1000] = 2
	run.pot.gems[500] = 1
	run.pot.gems[200] = 1
	run.pot.gems[100] = 2
	view.size = Vector2(1048, 549)
	view.open(run.leg_state())
	var counts: Array = run.leg_state()["offer"]["counts"]
	for n in counts:
		assert_gt(int(n), 0, "jede Stufe kommt vor")
	await wait_frames(3)
	var card := Rect2(view.global_position, view.size)
	for node in view.find_children("*", "Label", true, false):
		var label := node as Label
		var rect := label.get_global_rect()
		assert_true(card.encloses(rect.grow(-0.5)), "„%s“ liegt ganz auf der Karte" % label.text)
		var font := label.get_theme_font("font")
		var w := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			label.get_theme_font_size("font_size")).x
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			assert_lte(w, rect.size.x + 1.0, "„%s“ ungeschnitten" % label.text)

func test_postpone_names_its_cost() -> void:
	view.open(run.leg_state())
	var texts := _labels(view.postpone_button)
	assert_has(texts, BossOfferView.POSTPONE_TEXT)
	var growth := int(run.leg_state()["next_growth_percent"])
	var later := int(run.leg_state()["offer"]["postponed_gems"])
	assert_gt(later, int(run.leg_state()["offer"]["boss_gems"]), "aufgeschoben zahlt der Boss mehr")
	assert_has(texts, BossOfferView.POSTPONE_NOTE % [growth, PotReadoutView.group_digits(later)])

func test_buttons_report() -> void:
	view.open(run.leg_state())
	var got: Array[String] = []
	view.accepted.connect(func() -> void: got.append("a"))
	view.postponed.connect(func() -> void: got.append("p"))
	view.accept_button.pressed.emit()
	view.postpone_button.pressed.emit()
	assert_eq(got, ["a", "p"] as Array[String])

func test_rewards_by_boss() -> void:
	assert_eq(BossOfferView.reward_of(1), "Expansion")
	assert_eq(BossOfferView.reward_of(2), "Expansion")
	assert_eq(BossOfferView.reward_of(3), "Seltener Patch")
	assert_eq(BossOfferView.reward_of(4), "Firmware")
	assert_eq(HubView.BossTrack.reward_of(3), BossOfferView.reward_of(3), "Karte und Hub sagen dasselbe")
	assert_eq(BossOfferView.reward_of(5), "Finale")

func test_text_fits_without_clipping() -> void:
	for clause_id in DealClause.boss_ids():
		run.boss_offer["clause"] = clause_id
		run.boss_offer["goal"] = run.boss_goal(clause_id)
		view.open(run.leg_state())
		await wait_frames(2)
		var card := view.get_node("Card") as Control
		for node in view.find_children("*", "Label", true, false):
			var label := node as Label
			if label.text == "" or not label.is_visible_in_tree():
				continue
			var rect := label.get_global_rect()
			assert_true(card.get_global_rect().grow(1.0).encloses(rect),
				"%s: '%s' bleibt in der Karte" % [clause_id, label.text])
