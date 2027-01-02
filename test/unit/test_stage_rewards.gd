extends GutTest
## StageRewards: Art und Seltenheit je Reihe, der Inhalt beim Abriß, der Platz dafür.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

# --- Die Zeichen einer Reihe ---

func test_the_kinds_follow_their_weights_and_repeat() -> void:
	assert_eq(StageRewards.KIND_WEIGHTS.values().reduce(func(a: int, b: int) -> int: return a + b), 100)
	assert_false(StageRewards.KIND_WEIGHTS.has(PotPrize.ITEM_MONEY), "Geld zahlen die Lampen")
	var rng := _rng()
	var hits := {}
	var repeats := 0
	for i in 1500:
		var row := StageRewards.roll_row(2, 0, rng)
		assert_eq(row.size(), 2)
		for prize in row:
			hits[prize["kind"]] = int(hits.get(prize["kind"], 0)) + 1
		repeats += int(row[0]["kind"] == row[1]["kind"])
	for kind: String in StageRewards.KIND_WEIGHTS:
		assert_almost_eq(int(hits[kind]) / 3000.0, StageRewards.KIND_WEIGHTS[kind] / 100.0, 0.03, kind)
	assert_eq(hits.size(), StageRewards.KIND_WEIGHTS.size())
	assert_gt(repeats, 0)

func test_a_row_follows_the_shown_odds() -> void:
	var rng := _rng()
	for rise in [0, 5, 20]:
		var hits := [0, 0, 0, 0, 0]
		for i in 3000:
			for prize in StageRewards.roll_row(2, rise, rng):
				hits[int(prize["tier"])] += 1
		var odds := Stage.odds_at(rise)
		for tier in Pack.RARITIES:
			assert_almost_eq(hits[tier] / 6000.0, float(odds[tier]), 0.02)

func test_a_roll_from_a_floor_follows_the_shown_odds() -> void:
	var rng := _rng()
	for rise in [0, 20]:
		for from: int in [Pack.RARITY_COMMON, Pack.RARITY_RARE]:
			var hits := [0, 0, 0, 0, 0]
			for i in 8000:
				hits[StageRewards.roll_tier(Stage.ratio_at(rise), from, rng)] += 1
			var odds := Stage.odds_at(rise, from)
			for tier in Pack.RARITIES:
				assert_almost_eq(hits[tier] / 8000.0, float(odds[tier]), 0.02)
	assert_eq(StageRewards.roll_tier(0.0, Pack.RARITY_EPIC, rng), Pack.RARITY_EPIC, "q = 0: nichts steigt")

## Die Reihen hängen im Spiel mit den Chancen ihres Viertels und ihrer Höhe.
func test_the_tower_lays_every_row_with_its_pieces() -> void:
	for stage: int in [2, 4]:
		for choice in 3:
			before_each()
			Drive.skip_to(run, stage)
			assert_true(run.choose_width(choice))
			run.begin_stage(_rng(choice))
			assert_eq(run.stage.tower.rows.size(), BitTower.AHEAD)
			for row in run.stage.tower.rows:
				assert_eq((row["prizes"] as Array).size(), Stage.PIECES[choice])
				for prize: Dictionary in row["prizes"]:
					assert_true(StageRewards.KIND_WEIGHTS.has(prize["kind"]))

# --- Der Inhalt beim Abriß ---

func test_a_sign_keeps_its_kind_and_rarity() -> void:
	for kind: String in StageRewards.KIND_WEIGHTS:
		for tier in Pack.RARITIES:
			for i in 6:
				before_each()
				var item := StageRewards.roll_item({"kind": kind, "tier": tier}, PotPrize.room_of(run), _rng(i))
				assert_eq([item["kind"], int(item["tier"])], [kind, tier])
				assert_ne(PotPrize.item_name(item), "")
				match kind:
					PotPrize.ITEM_STAMP:
						assert_eq((item["pack"] as Pack).rarity, tier)
					PotPrize.ITEM_PART:
						assert_eq((item["part"] as ComboPart).rarity, Pack.RARITY_KEYS[tier])
					PotPrize.ITEM_SOUL:
						assert_eq(int(Essence.by_id((item["pack"] as Pack).essence_id).rarity), tier)

func test_without_room_the_sign_still_holds() -> void:
	run.energy = run.energy_cap()
	for i in run.free_socket_count():
		run.stash_part(ComboPart.amplifier_tube())  # ohne Stufen, also ohne Zwilling
	for essence in Essence.tradeable():
		run.pot.add_loot({"kind": PotPrize.ITEM_SOUL, "tier": int(essence.rarity), "pack": Pack.essence_card(essence.id)})
	for kind: String in StageRewards.KIND_WEIGHTS:
		for tier in Pack.RARITIES:
			var item := StageRewards.roll_item({"kind": kind, "tier": tier}, PotPrize.room_of(run), _rng(tier))
			assert_eq([item["kind"], int(item["tier"])], [kind, tier])

## Alle Stücke einer Hand teilen sich den Platz: keine Essenz zweimal, solange es andere gibt.
func test_the_rows_of_one_hand_share_the_room() -> void:
	for i in 20:
		before_each()
		Drive.begin(run)
		for n in 3:
			run.stage.tower.rows[n]["prizes"] = [{"kind": PotPrize.ITEM_SOUL, "tier": Pack.RARITY_COMMON}]
		var receipt: Dictionary = Drive.hand(run, pow(2.0, 23), DiceScoring.TWO_KIND, _rng(i))["pours"][0]
		assert_eq(receipt["torn"], 3)
		var souls := {}
		for item in run.pot.loot:
			souls[(item["pack"] as Pack).essence_id] = true
		assert_eq([run.pot.loot.size(), souls.size()], [3, 3])

func test_one_piece_of_a_given_rarity() -> void:
	for tier in Pack.RARITIES:
		for i in 20:
			assert_eq(int(StageRewards.roll_piece(run, tier, _rng(i))["tier"]), tier)
