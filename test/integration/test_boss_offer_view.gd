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
