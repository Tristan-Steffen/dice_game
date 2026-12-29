extends GutTest
## StageRewards: Arten, Stücke, Seltenheit, Menge, Regeln der Bosse und ihr Biß-Filter.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _pool(faces: Array) -> void:
	var pool: Array[DieDefinition] = []
	for i in GameRun.POOL_SIZE:
		var die := DieDefinition.standard()
		die.faces.assign(faces)
		pool.append(die)
	run.owned_pool = pool

func _slot(kind: String, big := false, bonus := 0) -> Dictionary:
	return {"kind": kind, "big": big, "count": StageRewards.BIG_COUNT if big else 1, "bonus": bonus}

## So oft war der Balken rechts voll.
func _rarity(runs: int) -> void:
	run.stage.bars[Stage.RARITY]["runs"] = runs

func _kinds(slots: Array) -> Array:
	return slots.map(func(slot: Dictionary) -> String: return slot["kind"])

# --- Arten ---

func test_a_level_ends_with_the_big_one() -> void:
	for i in 10:
		before_each()
		run.begin_stage(_rng(i))
		for level in 11:
			var slots: Array = run.stage.bars[Stage.CENTER]["kinds"]
			assert_eq(slots.size(), Stage.sections_of(Stage.CENTER, level))
			for k in slots.size():
				var big := k == slots.size() - 1
				assert_eq([slots[k]["big"], slots[k]["count"], slots[k]["bonus"]], [big, 2 if big else 1, 0])
				assert_true(StageRewards.KIND_WEIGHTS.has(slots[k]["kind"]))
			Drive.fill(run, Stage.CENTER, _rng(i))

func test_the_kinds_follow_their_weights_and_repeat() -> void:
	run.begin_stage(_rng())
	var rng := _rng()
	var hits := {}
	var repeats := 0
	for i in 1500:
		var kinds := _kinds(StageRewards.roll_kinds(run, run.stage, rng))
		for kind: String in kinds:
			hits[kind] = int(hits.get(kind, 0)) + 1
		repeats += int(kinds[0] == kinds[1])
	for kind: String in StageRewards.KIND_WEIGHTS:
		assert_almost_eq(int(hits[kind]) / 3000.0, StageRewards.KIND_WEIGHTS[kind] / 100.0, 0.03, kind)
	assert_eq(hits.size(), StageRewards.KIND_WEIGHTS.size())
	assert_gt(repeats, 0)

func test_only_kinds_with_room_lie_out() -> void:
	run.begin_stage(_rng())
	run.energy = run.energy_cap()
	for i in run.free_socket_count():
		run.stash_part(ComboPart.amplifier_tube())  # ohne Stufen, also ohne Zwilling
	for essence in Essence.tradeable():
		run.pot.add_loot({"kind": PotPrize.ITEM_SOUL, "tier": Pack.RARITY_LEGENDARY, "pack": Pack.essence_card(essence.id)})
	for i in 40:
		for kind: String in _kinds(StageRewards.roll_kinds(run, run.stage, _rng(i))):
			assert_true(kind in [PotPrize.ITEM_STAMP, PotPrize.ITEM_MONEY], kind)

## Ein Platz für Energie: nur EIN Abschnitt kündigt sie an.
func test_announced_kinds_share_the_room() -> void:
	run.begin_stage(_rng())
	run.stage.bars[Stage.CENTER]["sections"] = Stage.MAX_SECTIONS
	run.energy = run.energy_cap() - 1
	var seen := 0
	for i in 60:
		var count := _kinds(StageRewards.roll_kinds(run, run.stage, _rng(i))).count(PotPrize.ITEM_ENERGY)
		assert_lte(count, 1)
		seen += count
	assert_gt(seen, 0)

# --- Seltenheit und Inhalt ---

func test_the_roll_matches_the_shown_odds() -> void:
	var rng := _rng()
	for filled in [0, 3, 20]:
		for from: int in [Pack.RARITY_COMMON, StageRewards.BIG_TIER]:
			var hits := [0, 0, 0, 0, 0]
			for i in 8000:
				hits[StageRewards.roll_tier(Stage.ratio_at(filled), from, rng)] += 1
			var odds := Stage.odds_at(filled, from)
			for tier in Pack.RARITIES:
				assert_almost_eq(hits[tier] / 8000.0, float(odds[tier]), 0.02)

func test_every_kind_gives_its_own_piece() -> void:
	for kind: String in StageRewards.KIND_WEIGHTS:
		for i in 12:
			before_each()
			Drive.begin(run)
			_rarity(4)
			var pieces := StageRewards.roll_pieces(run, run.stage, _slot(kind), _rng(i))
			assert_eq(pieces.size(), 1)
			assert_eq(String(pieces[0]["item"]["kind"]), kind)
			assert_false(pieces[0]["extra"])
			assert_ne(PotPrize.item_name(pieces[0]["item"]), "")
	assert_eq(StageRewards.roll_pieces(run, run.stage, {}), [], "ein leerer Platz zahlt nichts")

func test_a_missing_rarity_falls_to_the_next_lower_one() -> void:
	assert_eq(StageRewards._tiers_from(Pack.RARITY_EPIC), [3, 2, 1, 0, 4] as Array[int])
	assert_eq(StageRewards._tiers_from(Pack.RARITY_COMMON), [0, 1, 2, 3, 4] as Array[int])
	for space: int in [2, 1]:
		run.energy = run.energy_cap() - space
		# q = 0, nichts steigt: groß heißt selten, auch wenn der Platz knapp ist.
		assert_eq(int(StageRewards._earn(PotPrize.ITEM_ENERGY, true, 0.0, PotPrize.room_of(run), _rng())["tier"]), Pack.RARITY_RARE)
	var epic: Dictionary = StageRewards._piece(PotPrize.ITEM_CHARM, Pack.RARITY_EPIC, 1, PotPrize.room_of(run), true, _rng())
	assert_eq((epic["charm"] as Charm).rarity, Charm.RARITY_EPIC)

func test_the_big_section_pays_two_rare_pieces_each_on_its_own() -> void:
	var differ := false
	for i in 30:
		before_each()
		Drive.begin(run)
		_rarity(6)
		var pieces := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_PART, true), _rng(i))
		assert_eq(pieces.map(func(piece: Dictionary) -> bool: return piece["extra"]), [false, false])
		for piece in pieces:
			var part: ComboPart = piece["item"]["part"]
			assert_gte(int(piece["item"]["tier"]), Pack.RARITY_RARE)
			if part.has_levels():
				assert_eq(part.level, StageRewards.BIG_PART_LEVEL)
		differ = differ or pieces[0]["item"]["tier"] != pieces[1]["item"]["tier"]
	assert_true(differ, "jedes würfelt für sich")

# --- Menge ---

func test_the_bonus_comes_after_the_ground_pieces() -> void:
	Drive.begin(run)
	for big: bool in [false, true]:
		var pieces := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_STAMP, big, 2), _rng())
		assert_eq(pieces.map(func(piece: Dictionary) -> bool: return piece["extra"]), [false, false, true, true] if big else [false, true, true])
		assert_not_same(pieces[-1]["item"]["pack"], pieces[-2]["item"]["pack"], "eigener Wurf, eigenes Exemplar")
		for piece in pieces:
			assert_gte(int(piece["item"]["tier"]), Pack.RARITY_RARE if big else Pack.RARITY_COMMON)

func test_all_pieces_of_a_section_share_the_room() -> void:
	Drive.begin(run)
	for i in 30:
		var souls := {}
		for piece in StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_SOUL, true, 2), _rng(i)):
			souls[(piece["item"]["pack"] as Pack).essence_id] = true
		assert_eq(souls.size(), 4)

func test_a_receipt_over_several_levels_respects_the_room() -> void:
	for i in 20:
		before_each()
		Drive.begin(run)
		run.stage.set_kinds([_slot(PotPrize.ITEM_SOUL, false, 1), _slot(PotPrize.ITEM_SOUL, true)] as Array[Dictionary])
		var lay := func() -> Array[Dictionary]:
			return [_slot(PotPrize.ITEM_SOUL), _slot(PotPrize.ITEM_MONEY, true)] as Array[Dictionary]
		var receipt := run._settle_receipt(run.stage.assign(Stage.CENTER, 500.0 + 300.0, {}, lay), _rng(i))
		assert_eq(receipt["pieces"].map(func(piece: Dictionary) -> Array: return [piece["step"], piece["section"]]),
			[[0, 0], [0, 0], [0, 1], [0, 1], [1, 0]])
		var souls := {}
		for item in run.pot.loot:
			souls[(item["pack"] as Pack).essence_id] = true
		assert_eq(souls.size(), 5, "keine Essenz zweimal")

## Was eine Hand über viele Level ankündigt, teilt sich den Platz: Energie nur, so weit sie in den Speicher paßt.
func test_the_levels_of_one_hand_share_the_announced_room() -> void:
	for i in 10:
		before_each()
		run.begin_stage(_rng(i))
		run.energy = run.energy_cap() - 2
		run.stage.set_kinds([_slot(PotPrize.ITEM_MONEY), _slot(PotPrize.ITEM_MONEY, true)] as Array[Dictionary])
		var receipt := run._settle_receipt(run.stage.assign(Stage.CENTER, 30000.0, {}, run._layer(_rng(i))), _rng(i))
		assert_gt(int(receipt["level_after"]), 15)
		var announced := 0
		for step: Dictionary in receipt["steps"]:
			announced += _kinds(step["view"]["kinds"]).count(PotPrize.ITEM_ENERGY)
		assert_lte(announced, 2)

func test_without_room_the_kind_stays() -> void:
	Drive.begin(run)
	run.energy = run.energy_cap()
	var item: Dictionary = StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_ENERGY), _rng())[0]["item"]
	assert_eq(String(item["kind"]), PotPrize.ITEM_ENERGY)

func test_one_piece_of_a_given_rarity() -> void:
	for tier in Pack.RARITIES:
		for i in 20:
			assert_eq(int(StageRewards.roll_piece(run, tier, _rng(i))["tier"]), tier)

# --- Regel des Bosses ---

func test_every_boss_brings_a_new_rule_until_all_were_there() -> void:
	for i in 6:
		before_each()
		run.boss_rules_seen.clear()
		var seen := {}
		var last := ""
		for boss in range(1, 12):
			run._roll_boss_rule(boss, _rng(i * 100 + boss))
			assert_false(seen.has(run.boss_rule.id), "Boss %d" % boss)
			seen[run.boss_rule.id] = true
		for boss in range(12, 40):
			last = run.boss_rule.id
			run._roll_boss_rule(boss, _rng(i * 100 + boss))
			assert_ne(run.boss_rule.id, last, "nie zweimal hintereinander")

func test_the_rule_sharpens_with_its_boss() -> void:
	var sight := StageRewards._sight(run)
	for boss in range(1, 5):
		assert_eq(StageRewards._biting(BarRule.SWIFT, boss - 1, sight).step, mini(boss - 1, 2))
		assert_eq(StageRewards._biting(BarRule.DARING, boss - 1, sight).step, mini(boss - 1, 1))
	assert_eq(StageRewards._biting(BarRule.FLAT, 0, sight).value(), 4, "bei Einsern bis Sechsern kostet erst „über 4“ etwas")
	assert_eq(StageRewards._biting(BarRule.STEEP, 0, sight).value(), 3)
	_pool([1, 1, 3, 3, 4, 4])
	assert_eq(StageRewards._biting(BarRule.STEEP, 2, StageRewards._sight(run)).value(), 4, "über 5 bliebe nichts: eine Stufe milder")

func test_the_first_boss_never_takes_a_block_rule() -> void:
	var late := false
	for i in 80:
		run.boss_rules_seen.clear()
		assert_ne(StageRewards.roll_boss_rule(run, 1, _rng(i)).group, BarRule.GROUP_BLOCK)
		late = late or StageRewards.roll_boss_rule(run, 2, _rng(i)).group == BarRule.GROUP_BLOCK
	assert_true(late)

func test_a_pip_rule_must_bite_but_not_forbid() -> void:
	_pool([2, 2, 4, 4, 6, 6])
	var sight := StageRewards._sight(run)
	assert_null(StageRewards._biting(BarRule.TILTED_FLOOR, 0, sight), "sie verböte alles")
	assert_null(StageRewards._biting(BarRule.BALANCED_SCALES, 0, sight), "sie kostet nichts")

func test_the_filter_wants_a_block_that_can_still_score() -> void:
	# Je Würfel eine eigene Ziffer über 1: allein die Einser bilden dort Paare.
	for block in run.block_count():
		var dice := run.block_dice(block)
		for k in dice.size():
			dice[k].faces.assign([1, 1, 1, 2 + 2 * k, 2 + 2 * k, 2 + 2 * k])
	var sight := StageRewards._sight(run)
	assert_true(StageRewards._bites(BarRule.make(BarRule.TILTED_FLOOR), sight))
	for k in run.owned_pool.size():
		run.owned_pool[k].faces.assign([1, 1, 1, 2, 2, 2] if k % 6 == 0 else [2, 2, 2, 4, 4, 4])
	assert_false(StageRewards._bites(BarRule.make(BarRule.TILTED_FLOOR), StageRewards._sight(run)))

func test_the_reachable_combinations_respect_the_rule() -> void:
	_pool([1, 1, 1, 1, 1, 1])
	var block: Array = StageRewards._sight(run)["blocks"][0]
	assert_true(StageRewards._block_can_score(block, BarRule.make(BarRule.NARROW, 2), []))
	assert_false(StageRewards._block_can_score(block, BarRule.make(BarRule.STEEP), []))
	assert_true(StageRewards._block_can_score(block, BarRule.make(BarRule.FULL_COUNT, 1), []))
	assert_false(StageRewards._block_can_score(block.slice(0, 5), BarRule.make(BarRule.FULL_COUNT, 1), []))
	assert_false(StageRewards._block_can_score(block.slice(0, 2), BarRule.make(BarRule.REGULAR), [DiceScoring.TWO_KIND] as Array[String]))
