extends GutTest
## Der BOSS-WÜRFEL: Rohling mit sechs Einsen, Auslage in drei Risiko-Stufen mit je einem
## STEMPEL, gelegt MIT der Unterschrift (take_route mit Lage), Boss-Karten mit Seelen, die
## Prämie und der feste Rahmen.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _stamp(shape: String, cells: Array) -> BossStamp:
	return BossStamp.make(shape, cells)

## Legt eine Auslage aus genau einer Karte mit diesem Stempel (ohne Malus).
func _offer(stamp: BossStamp) -> void:
	run.route_offers.clear()
	run.route_offers.append({GameRun.CARD_TIER: DealClause.Tier.ONE, GameRun.CARD_BOSS: false,
		GameRun.CARD_TREAT: true, GameRun.CARD_MALUS: [] as Array[String], GameRun.CARD_STAMP: stamp})

## Unterschreibt einen Punkt-Stempel mit dieser Zelle auf Seite face.
func _sign_point(cell: Dictionary, face: int) -> void:
	_offer(_stamp(BossStamp.PUNKT, [cell]))
	assert_true(run.take_route(0, face, 0, 0))

## Spielt einen ganzen Block: unterschreibt je Runde den Platz slot (Zelle 0 auf Seite
## Runde % 6), besteht die Boss-Runde.
func _play_block(slot: int) -> Array[DieDefinition]:
	var reward: Array[DieDefinition] = []
	for i in GameRun.GOAL_BLOCK:
		run.roll_route_offers()
		var index := mini(slot, run.route_offers.size() - 1)
		if run.is_boss_round():
			assert_true(run.take_route(index))
			run.settle_block_deals()
			reward = run.grant_stress_reward()
		else:
			assert_true(run.take_route(index, i % 6, 0, i % 4))
		run.advance_round()
	return reward

func test_a_fresh_run_lays_out_a_blank_of_ones() -> void:
	assert_not_null(run.boss_die)
	assert_eq(run.boss_die.display_name, GameRun.BOSS_DIE_NAME)
	assert_eq(run.boss_die.essence_id, "")
	assert_eq(run.boss_die.faces, [1, 1, 1, 1, 1, 1] as Array[int])
	for f in GameRun.BOSS_DIE_FACES:
		assert_eq(run.boss_die.materials[f], "")
		assert_eq(run.boss_die.runes[f], "")
	assert_false("pending_stamps" in run, "es gibt kein Zwischenlager für Stempel")
	assert_false(run.has_signal("stamps_changed"))
	assert_eq(int(run.boss_die_state()["sum"]), 6)

func test_the_offer_has_three_tiers_with_stamps() -> void:
	for i in 60:
		run.roll_route_offers()
		assert_eq(run.route_offers.size(), 3)
		for slot in 3:
			var card := run.route_offers[slot]
			assert_eq(int(card[GameRun.CARD_TIER]), int(GameRun.OFFER_TIERS[slot]))
			var stamp: BossStamp = card[GameRun.CARD_STAMP]
			assert_not_null(stamp)
			assert_eq(stamp.tier, int(GameRun.OFFER_TIERS[slot]))
			var treat := bool(card[GameRun.CARD_TREAT])
			assert_eq((card[GameRun.CARD_MALUS] as Array).size(), 0 if treat else 1)
			if slot == 2:
				assert_false(treat, "der Knebel ist nie ein Werbegeschenk")

func test_signing_books_clause_and_stamp_in_one_go() -> void:
	var hits: Array = []
	run.boss_die_changed.connect(func(faces: Array[int]) -> void: hits.append(faces))
	var stamp: BossStamp = run.route_offers[2][GameRun.CARD_STAMP]
	var clauses := GameRun.card_clauses(run.route_offers[2])
	var preview := run.stamp_preview(2, 4, 0, 1)
	assert_true(bool(preview["valid"]))
	assert_true(run.take_route(2, 4, 0, 1))
	assert_eq(run.boss_die_state()["faces"], preview["after"], "gebucht ist genau die Vorschau")
	assert_eq(hits, [stamp.faces_for(4, 0, 1)], "die getroffenen Seiten werden gemeldet")
	assert_true(run.route_offers.is_empty())
	for clause_id in clauses:
		var signed := false
		for entry in run.active_deals:
			signed = signed or entry["id"] == clause_id
		assert_true(signed, "die Klausel ist unterschrieben")
	assert_eq(run.block_log[1], {"tier": int(DealClause.Tier.THREE)})

func test_the_preview_follows_every_placement() -> void:
	_offer(_stamp(BossStamp.T4, [StampNet.value_cell(2), StampNet.material_cell(DieMaterial.all()[0].id),
		StampNet.value_cell(5), StampNet.rune_cell(Rune.all()[0].id)]))
	var stamp: BossStamp = run.route_offers[0][GameRun.CARD_STAMP]
	for lay: Dictionary in stamp.placements():
		var each := run.stamp_preview(0, int(lay["face"]), int(lay["cell"]), int(lay["turns"]))
		assert_true(bool(each["valid"]))
		assert_eq(each["faces"], lay["faces"])
	var before := run.boss_die_state()
	var preview := run.stamp_preview(0, 3, 1, 2)
	assert_eq(run.boss_die_state(), before, "die Vorschau bucht nichts")
	assert_true(run.take_route(0, 3, 1, 2))
	assert_eq(run.boss_die_state()["faces"], preview["after"])

func test_eyes_add_up() -> void:
	_sign_point(StampNet.value_cell(3), 0)
	_sign_point(StampNet.value_cell(4), 0)
	assert_eq(run.boss_die.faces[0], 8, "1 + 3 + 4")

func test_material_overpaints_and_twice_the_same_dopes() -> void:
	var first := DieMaterial.all()[0].id
	var second := DieMaterial.all()[1].id
	_sign_point(StampNet.material_cell(first), 4)
	assert_eq(run.boss_die.materials[4], first)
	_sign_point(StampNet.material_cell(second), 4)
	assert_eq(run.boss_die.materials[4], second, "übermalt")
	assert_eq(run.boss_die.material_level(4), 1)
	_sign_point(StampNet.material_cell(second), 4)
	assert_eq(run.boss_die.material_level(4), DieMaterial.MAX_LEVEL, "dasselbe zweimal veredelt")

func test_a_rune_takes_the_slot_of_the_face() -> void:
	var runes := Rune.all()
	_sign_point(StampNet.rune_cell(runes[0].id), 2)
	_sign_point(StampNet.rune_cell(runes[1].id), 2)
	assert_eq(run.boss_die.runes[2], runes[1].id)

func test_a_dope_without_material_fizzles() -> void:
	_offer(_stamp(BossStamp.PUNKT, [StampNet.dope_cell()]))
	var preview := run.stamp_preview(0, 1, 0, 0)
	assert_eq((preview["fizzled"] as Array).size(), 1, "die Vorschau sagt es vorher")
	assert_eq(String(preview["fizzled"][0]["reason"]), SeriesResolver.FIZZLE_NAKED)
	assert_true(run.take_route(0, 1, 0, 0), "die Lage ist trotzdem gültig")
	assert_eq(run.boss_die.material_level(1), 0)
	_offer(_stamp(BossStamp.PAAR, [StampNet.material_cell(DieMaterial.all()[0].id), StampNet.dope_cell()]))
	# Paar waagerecht auf Seite 1 und 0: das Material liegt auf 1, die Veredelung auf 0 verpufft.
	assert_true(run.take_route(0, 1, 0, 0))
	assert_eq(run.boss_die.materials[1], DieMaterial.all()[0].id)
	assert_eq(run.boss_die.material_level(0), 0)

func test_a_placement_across_the_edge() -> void:
	_offer(_stamp(BossStamp.LINIE4, [StampNet.value_cell(1), StampNet.value_cell(2),
		StampNet.value_cell(3), StampNet.value_cell(4)]))
	# Von Seite 5 nach rechts: über die Kante auf 1, dann 0 und 4.
	assert_true(run.take_route(0, 5, 0, 0))
	assert_eq(run.boss_die.faces, [4, 3, 1, 1, 5, 2] as Array[int])

func test_an_invalid_placement_books_nothing() -> void:
	run.roll_route_offers()
	var offers := run.route_offers.size()
	var before := run.boss_die_state()
	var deals := run.active_deals.size()
	watch_signals(run)
	assert_false(run.take_route(0), "ein Stempel braucht eine Lage")
	assert_false(run.take_route(1, 7, 0, 0), "keine Seite 7")
	assert_false(run.take_route(2, 0, 9, 0), "keine Zelle 9")
	assert_false(run.take_route(5, 0, 0, 0), "keine Karte 5")
	assert_false(bool(run.stamp_preview(0, 7, 0, 0)["valid"]))
	assert_eq(run.boss_die_state(), before)
	assert_eq(run.route_offers.size(), offers, "die Auslage bleibt liegen")
	assert_eq(run.active_deals.size(), deals, "keine Klausel unterschrieben")
	assert_signal_not_emitted(run, "boss_die_changed")

func test_the_boss_round_offers_three_souls_and_no_stamp() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	for i in 20:
		run.roll_route_offers()
		var souls: Array[String] = []
		for card: Dictionary in run.route_offers:
			assert_true(bool(card[GameRun.CARD_BOSS]))
			assert_eq(int(card[GameRun.CARD_TIER]), int(DealClause.Tier.BOSS))
			assert_false(card.has(GameRun.CARD_STAMP), "Boss-Karten tragen keinen Stempel")
			assert_eq((card[GameRun.CARD_MALUS] as Array).size(), 1, "eine Boss-Kondition")
			var soul := String(card[GameRun.CARD_SOUL])
			assert_true(Essence.is_valid_id(soul))
			assert_false(souls.has(soul), "drei verschiedene Seelen")
			souls.append(soul)

func test_signing_a_boss_card_sets_only_the_soul() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()
	var soul := String(run.route_offers[1][GameRun.CARD_SOUL])
	var faces := run.boss_die.faces.duplicate()
	assert_true(run.take_route(1), "eine Boss-Karte braucht keine Lage")
	assert_eq(run.boss_die.essence_id, soul)
	assert_eq(run.boss_die.faces, faces)

func test_the_reward_is_the_stamped_die() -> void:
	for i in GameRun.GOAL_BLOCK - 1:
		run.roll_route_offers()
		assert_true(run.take_route(1, i, 0, 0))
		run.advance_round()
	run.roll_route_offers()
	assert_true(run.take_route(1))
	var faces := run.boss_die.faces.duplicate()
	var soul := run.boss_die.essence_id
	var reward := run.grant_stress_reward()
	assert_eq(reward.size(), 1)
	assert_eq(run.pending_dice.size(), 1)
	assert_same(run.pending_dice[0], reward[0])
	assert_eq(reward[0].faces, faces)
	assert_eq(reward[0].essence_id, soul)
	assert_eq(run.boss_die.faces, [1, 1, 1, 1, 1, 1] as Array[int], "der Rohling des nächsten Blocks")
	assert_eq(run.boss_die.essence_id, "")
	assert_ne(run.boss_die, reward[0])

func test_the_reward_guarantees_a_soul() -> void:
	var reward := run.grant_stress_reward()
	assert_true(Essence.is_valid_id(reward[0].essence_id), "die Seele ist garantiert")

func test_the_seal_of_quality_dopes_a_material_side() -> void:
	run.owned_charms.append(Charm.seal_of_quality())
	_sign_point(StampNet.material_cell(DieMaterial.all()[0].id), 2)
	var reward := run.grant_stress_reward()
	assert_eq(reward[0].material_level(2), DieMaterial.MAX_LEVEL)

func test_the_overcharge_frame_is_fixed() -> void:
	assert_eq(run.overcharge_frame(), GameRun.OVERCHARGE_STAGES)
	assert_true(run.take_route(2, 0, 0, 0))
	assert_eq(run.overcharge_frame(), GameRun.OVERCHARGE_STAGES)
	assert_eq(int(run.side_bet_context()["overcharge_max"]), GameRun.OVERCHARGE_STAGES)

func test_a_fumble_leaves_the_die_alone() -> void:
	assert_true(run.take_route(1, 0, 0, 0))
	var before := run.boss_die_state()
	run.note_fumble(false)
	run.note_fumble(false)
	assert_eq(run.boss_die_state(), before)

func test_the_view_states_carry_tier_and_stamp() -> void:
	var view := run.route_view_state()
	for card: Dictionary in view["cards"]:
		assert_false((card["stamp"] as Dictionary).is_empty())
		assert_eq((card["stamp"]["placements"] as Array).size(), 24)
		assert_true(card["soul"].is_empty())
	assert_true(run.take_route(2, 0, 0, 0))
	var strip := run.block_strip_state()
	var stop: Dictionary = strip["stops"][0]
	assert_eq(int(stop["tier"]), int(DealClause.Tier.THREE))
	assert_eq(int((strip["stops"][1] as Dictionary)["tier"]), -1)
	assert_eq(int(strip["boss_sum"]), run.boss_die_sum(), "die Unterschrift hat den Stempel schon gelegt")
	var state := run.boss_die_state()
	assert_eq((state["faces"] as Array).size(), GameRun.BOSS_DIE_FACES)
	assert_gt(int(state["sum"]), 6)

func test_a_headless_run_over_three_blocks() -> void:
	for block in 3:
		var reward := _play_block(block % 3)
		assert_eq(reward.size(), 1, "Block %d zahlt einen Würfel" % (block + 1))
		var die := reward[0]
		var total := 0
		for f in GameRun.BOSS_DIE_FACES:
			assert_gt(die.faces[f], 0)
			total += die.faces[f]
		assert_gt(total, 6 + 5 * 2, "fünf Stempel liegen darauf")
		assert_true(Essence.is_valid_id(die.essence_id))
		assert_eq(run.pending_dice.size(), block + 1)
		assert_eq(run.boss_die.faces, [1, 1, 1, 1, 1, 1] as Array[int])
		assert_true(run.block_log.is_empty(), "das Block-Log leert mit dem Blockwechsel")

func test_a_factor_multiplies_and_a_pointer_lifts_its_neighbour() -> void:
	_offer(_stamp(BossStamp.LINIE3, [StampNet.value_cell(4), StampNet.factor_cell(3),
		BossStamp.pointer_cell(Vector2i(-1, 0))]))
	var stamp: BossStamp = run.route_offers[0][GameRun.CARD_STAMP]
	run.boss_die.faces[stamp.faces_for(0, 0, 0)[1]] = 5
	var faces := stamp.faces_for(0, 0, 0)
	var target := stamp.pointer_target(0, 0, 0, 2)
	assert_eq(target, faces[1], "der Pfeil der dritten Zelle zeigt zurück auf die zweite")
	assert_true(run.take_route(0, 0, 0, 0))
	assert_eq(run.boss_die.faces[faces[0]], 5, "Augen addieren")
	assert_eq(run.boss_die.faces[faces[1]], 15, "der Faktor verdreifacht")
	assert_eq(run.boss_die.faces[faces[2]], 1, "die Pfeil-Seite bleibt")

func test_a_pointer_lifts_a_lower_neighbour_only() -> void:
	_offer(_stamp(BossStamp.PAAR, [StampNet.value_cell(6), BossStamp.pointer_cell(Vector2i(-1, 0))]))
	var stamp: BossStamp = run.route_offers[0][GameRun.CARD_STAMP]
	var faces := stamp.faces_for(0, 0, 0)
	run.boss_die.faces[faces[1]] = 9
	var preview := run.stamp_preview(0, 0, 0, 0)
	assert_eq(int(preview["after"][faces[0]]["value"]), 9, "die Nachbarseite steigt auf 9")
	run.boss_die.faces[faces[1]] = 1
	preview = run.stamp_preview(0, 0, 0, 0)
	assert_eq(int(preview["after"][faces[0]]["value"]), 7, "1 hebt nichts")
	assert_eq(String(preview["fizzled"][0]["reason"]), BossStamp.FIZZLE_LOW)

func test_the_offer_dopes_only_with_an_undoped_material() -> void:
	assert_false(run.boss_has_undoped_material(), "der Rohling trägt kein Material")
	run.boss_die.set_face_material(2, DieMaterial.all()[0].id)
	assert_true(run.boss_has_undoped_material())
	run.boss_die.dope(2)
	assert_false(run.boss_has_undoped_material(), "schon veredelt zählt nicht")
