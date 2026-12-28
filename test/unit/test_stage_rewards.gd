extends GutTest
## StageRewards: Arten, Stücke, Seltenheit, Doppel, Regeln und ihr Biß-Filter.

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

func _ids(rules: Array) -> Array:
	return rules.map(func(rule: BarRule) -> String: return rule.id)

func _groups(rules: Array) -> Array:
	return rules.map(func(rule: BarRule) -> String: return rule.group)

func _slot(kind: String, big := false) -> Dictionary:
	return {"kind": kind, "big": big, "money": StageRewards.BIG_MONEY if big else 0}

## So viele Abschnitte sind an den Seiten voll.
func _sides(amount: int, rarity: int) -> void:
	run.stage.bars[Stage.AMOUNT]["total"] = amount
	run.stage.bars[Stage.RARITY]["total"] = rarity

func _kinds(slots: Array) -> Array:
	return slots.map(func(slot: Dictionary) -> String: return slot["kind"])

# --- Arten ---

func test_a_run_shows_different_kinds_and_ends_with_the_big_one() -> void:
	for i in 15:
		before_each()
		run.begin_stage(_rng(i))
		for runs in 3:
			var slots: Array = run.stage.bars[Stage.CENTER]["kinds"]
			assert_eq(slots.size(), 3 + runs)
			var kinds := {}
			for k in slots.size():
				kinds[slots[k]["kind"]] = true
				assert_eq([slots[k]["big"], slots[k]["money"]], [true, 20] if k == slots.size() - 1 else [false, 0])
				assert_true(PotPrize.KIND_NAMES.has(slots[k]["kind"]))
				if runs == 0 or k < slots.size() - 1:
					assert_false(StageRewards.FIXED_KINDS.has(slots[k]["kind"]), "fest nur groß, ab dem zweiten Durchgang")
			assert_eq(kinds.size(), slots.size(), "verschieden")
			run.pot.clear_loot()
			run.stage.bars[Stage.CENTER]["next"] = [] as Array[BarRule]
			run.stage.assign(Stage.CENTER, 1.0e9)
			run.stage.set_kinds(StageRewards.roll_kinds(run, run.stage, _rng(i)))

func test_the_later_big_section_may_be_a_projector_or_a_powerbank() -> void:
	run.begin_stage(_rng())
	run.stage.bars[Stage.CENTER]["runs"] = 1
	var seen := {}
	for i in 80:
		seen[StageRewards.roll_kinds(run, run.stage, _rng(i)).back()["kind"]] = true
	for kind in StageRewards.FIXED_KINDS:
		assert_true(seen.has(kind), kind)
	run.projectors = GameRun.MAX_PROJECTORS
	for i in 80:
		assert_ne(StageRewards.roll_kinds(run, run.stage, _rng(i)).back()["kind"], PotPrize.ITEM_PROJECTOR, "kein Port frei")

func test_kinds_with_room_come_first() -> void:
	run.begin_stage(_rng())
	run.energy = run.energy_cap()
	while run.owned_charms.size() < run.charm_capacity():
		run.owned_charms.append(Charm.high_flyer())
	for i in 40:
		var kinds := _kinds(StageRewards.roll_kinds(run, run.stage, _rng(i)))
		assert_false(kinds.has(PotPrize.ITEM_CHARM) or kinds.has(PotPrize.ITEM_ENERGY), str(kinds))

func test_a_long_run_repeats_kinds() -> void:
	run.begin_stage(_rng())
	run.stage.bars[Stage.CENTER]["sections"] = 9
	var kinds := {}
	var slots := StageRewards.roll_kinds(run, run.stage, _rng())
	for kind: String in _kinds(slots):
		kinds[kind] = true
	assert_eq([slots.size(), kinds.size()], [9, 6])

# --- Seltenheit und Inhalt ---

func test_the_ladder_matches_the_shown_odds() -> void:
	var rng := _rng()
	for filled in [0, 5]:
		var hits := [0, 0, 0, 0]
		for i in 8000:
			hits[StageRewards.roll_tier(Stage.rise_at(filled), Pack.RARITY_COMMON, rng)] += 1
		var odds := Stage.odds_at(filled)
		for tier in Pack.RARITIES:
			assert_almost_eq(hits[tier] / 8000.0, float(odds[tier]), 0.02)

func test_every_kind_gives_its_own_piece() -> void:
	for kind in StageRewards.SECTION_KINDS:
		for i in 12:
			before_each()
			Drive.begin(run)
			_sides(0, 8)
			var pieces := StageRewards.roll_pieces(run, run.stage, _slot(kind), _rng(i))
			assert_eq(pieces.size(), 1)
			assert_eq(String(pieces[0]["item"]["kind"]), kind)
			assert_false(pieces[0]["extra"])
			assert_ne(PotPrize.item_name(pieces[0]["item"]), "")
	assert_eq(StageRewards.roll_pieces(run, run.stage, {}), [], "ein leerer Platz zahlt nichts")

func test_a_missing_rarity_falls_to_the_next_lower_one() -> void:
	assert_eq(StageRewards._tiers_from(Pack.RARITY_EPIC), [2, 1, 0, 3] as Array[int])
	assert_eq(StageRewards._tiers_from(Pack.RARITY_COMMON), [0, 1, 2, 3] as Array[int])
	var room := PotPrize.room_of(run)
	for i in 10:
		# p so klein, daß jede Treppe steht: groß heißt selten.
		var item := StageRewards._earn(PotPrize.ITEM_CHARM, true, 0.0, room.duplicate(true), _rng(i))
		assert_eq(int(item["tier"]), Pack.RARITY_RARE)
	assert_eq(StageRewards._piece(PotPrize.ITEM_CHARM, Pack.RARITY_EPIC, 1, room, true, _rng()), {}, "epische Charms gibt es nicht")

func test_the_big_section_starts_rare_and_brings_chips() -> void:
	for i in 30:
		before_each()
		Drive.begin(run)
		var pieces := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_PART, true), _rng(i))
		assert_eq(pieces.size(), 2)
		var part: ComboPart = pieces[0]["item"]["part"]
		assert_gte(int(pieces[0]["item"]["tier"]), Pack.RARITY_RARE)
		if part.has_levels():
			assert_eq(part.level, StageRewards.BIG_PART_LEVEL)
		assert_eq([pieces[1]["item"]["kind"], int(pieces[1]["item"]["amount"])], [PotPrize.ITEM_MONEY, StageRewards.BIG_MONEY])

func test_the_fixed_kinds_ignore_the_dice() -> void:
	Drive.begin(run)
	_sides(0, 40)
	for i in 8:
		assert_eq(int(StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_PROJECTOR, true), _rng(i))[0]["item"]["tier"]), Pack.RARITY_EPIC)
		assert_eq(int(StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_POWERBANK, true), _rng(i))[0]["item"]["tier"]), GameRun.POWERBANK_RARITY)

# --- Menge ---

func test_the_amount_doubles_every_piece_on_its_own() -> void:
	Drive.begin(run)
	_sides(4, 0)
	var pieces := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_STAMP, true), _rng())
	assert_eq(pieces.map(func(piece: Dictionary) -> bool: return piece["extra"]), [false, true, false, true], "bei 100 % kommt alles doppelt")
	assert_eq(pieces.map(func(piece: Dictionary) -> String: return piece["item"]["kind"]),
		[PotPrize.ITEM_STAMP, PotPrize.ITEM_STAMP, PotPrize.ITEM_MONEY, PotPrize.ITEM_MONEY])
	assert_not_same(pieces[0]["item"]["pack"], pieces[1]["item"]["pack"], "eigener Wurf, eigenes Exemplar")
	var hits := 0
	var rng := _rng()
	_sides(1, 0)
	for i in 2000:
		hits += StageRewards._copies(run.stage.amount_chance(), rng) - 1
	assert_almost_eq(hits / 2000.0, 0.25, 0.03)
	_sides(6, 0)
	var counts := {}
	for i in 100:
		counts[StageRewards._copies(run.stage.amount_chance(), rng)] = true
	assert_true(counts.size() == 2 and counts.has(2) and counts.has(3), "über 100 % ein drittes nach Glück")

func test_doubles_share_the_room() -> void:
	Drive.begin(run)
	_sides(4, 0)
	for i in 30:
		run.pot.clear_loot()
		var souls := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_SOUL), _rng(i))
		assert_ne((souls[0]["item"]["pack"] as Pack).essence_id, (souls[1]["item"]["pack"] as Pack).essence_id)
		var charms := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_CHARM), _rng(i))
		assert_ne((charms[0]["item"]["charm"] as Charm).id, (charms[1]["item"]["charm"] as Charm).id)

func test_a_receipt_over_several_sections_respects_the_room() -> void:
	for i in 20:
		before_each()
		Drive.begin(run)
		_sides(4, 3)
		var slots: Array[Dictionary] = [_slot(PotPrize.ITEM_SOUL), _slot(PotPrize.ITEM_SOUL), _slot(PotPrize.ITEM_SOUL)]
		run.stage.set_kinds(slots)
		var receipt := run._settle_receipt(run.stage.assign(Stage.CENTER, 450.0), _rng(i))
		assert_eq(receipt["pieces"].map(func(piece: Dictionary) -> int: return piece["section"]), [0, 0, 1, 1])
		var souls := {}
		for item in run.pot.loot:
			souls[(item["pack"] as Pack).essence_id] = true
		assert_eq(souls.size(), 4, "keine Essenz zweimal")

func test_without_room_the_kind_stays() -> void:
	Drive.begin(run)
	run.projectors = run.owned_charms.size()
	var item: Dictionary = StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_CHARM), _rng())[0]["item"]
	assert_eq(String(item["kind"]), PotPrize.ITEM_CHARM)

func test_one_piece_of_a_given_rarity() -> void:
	for tier in Pack.RARITIES:
		for i in 20:
			assert_eq(int(StageRewards.roll_piece(run, tier, _rng(i))["tier"]), tier)

# --- Regeln ---

func test_the_options_lie_out_from_the_start() -> void:
	for i in 20:
		before_each()
		run.begin_stage(_rng(i))
		for bar in Stage.BAR_COUNT:
			var next: Array = run.stage.bars[bar]["next"]
			assert_eq(next.size(), 2)
			assert_ne(next[0].group, next[1].group, "zwei Gruppen")
			assert_eq(run.stage.bars[bar]["rules"], [])

## Regeln der Gruppe BLOCK liegen an der Mitte erst aus, wenn sie nur noch die Zugabe treffen.
func test_no_block_rule_stands_between_the_centre_and_the_goal() -> void:
	var early := {}
	var late := {}
	for i in 20:
		before_each()
		run.stage_number = 3
		run.stages_won = 2
		var rng := _rng(i)
		run.begin_stage(rng)
		assert_eq(run.stage.quota, 2)
		for group in _groups(run.stage.bars[Stage.CENTER]["next"]):
			early[group] = true
		Drive.fill(run, Stage.CENTER, rng)
		run.choose_rule(Stage.CENTER, 0, rng)
		for group in _groups(run.stage.bars[Stage.CENTER]["next"]):
			late[group] = true
	assert_false(early.has(BarRule.GROUP_BLOCK))
	assert_true(late.has(BarRule.GROUP_BLOCK), "nach dem zweiten Durchgang steht das Ziel")

func test_five_runs_bring_five_groups_then_a_rule_tightens() -> void:
	for i in 8:
		before_each()
		var rng := _rng(i)
		run.begin_stage(rng)
		for n in 5:
			Drive.fill(run, 0, rng)
			run.choose_rule(0, n % 2, rng)
		var rules: Array = run.stage.bars[0]["rules"].duplicate()
		var groups := {}
		for group in _groups(rules):
			groups[group] = true
		assert_eq(groups.size(), 5, str(_ids(rules)))
		for option: BarRule in run.stage.bars[0]["next"]:
			var old := run.stage.rule_of(0, option.id)
			assert_not_null(old, "es bleibt bei seinen Regeln")
			assert_eq(option.step, old.step + 1)

func test_the_draw_never_breaks_however_long_the_bar_runs() -> void:
	for i in 3:
		before_each()
		var rng := _rng(i)
		run.begin_stage(rng)
		for n in 25:
			for bar in Stage.BAR_COUNT:
				run.stage.set_kinds([] as Array[Dictionary])  # hier zählen nur die Regeln
				run._settle_receipt(run.stage.assign(bar, 1.0e18), rng)
				while run.rule_choice() >= 0:
					assert_not_null(run.choose_rule(run.rule_choice(), 0, rng))
		for bar in run.stage.bars:
			assert_between((bar["rules"] as Array).size(), 1, 5)

func test_a_pip_rule_must_bite_but_not_forbid() -> void:
	Drive.begin(run)
	var sight := StageRewards._sight(run)
	var flat := StageRewards._first_biting(BarRule.make(BarRule.FLAT), [], sight)
	assert_eq(flat.value(), 4, "bei Einsern bis Sechsern kostet erst „über 4“ etwas")
	assert_eq(StageRewards._first_biting(BarRule.make(BarRule.STEEP), [], sight).value(), 3)
	_pool([2, 2, 4, 4, 6, 6])
	sight = StageRewards._sight(run)
	assert_null(StageRewards._first_biting(BarRule.make(BarRule.TILTED_FLOOR), [], sight), "sie verböte alles")
	assert_null(StageRewards._first_biting(BarRule.make(BarRule.BALANCED_SCALES), [], sight), "sie kostet nichts")

func test_the_filter_sees_all_rules_together() -> void:
	Drive.begin(run)
	_pool([1, 1, 1, 5, 5, 5])
	var narrow := [BarRule.make(BarRule.NARROW, 2)]
	assert_true(StageRewards._bites(BarRule.make(BarRule.SWIFT), narrow, StageRewards._sight(run)))
	# Je Würfel eigene Ziffern über 4: allein die Einser bilden dort noch Paare.
	for block in run.block_count():
		var dice := run.block_dice(block)
		for k in dice.size():
			dice[k].faces.assign([1, 1, 1, 4 + k, 4 + k, 4 + k])
	var sight := StageRewards._sight(run)
	assert_true(StageRewards._bites(BarRule.make(BarRule.FULL_COUNT), [], sight))
	assert_true(StageRewards._bites(BarRule.make(BarRule.FLAT, 2), [], sight))
	assert_true(StageRewards._bites(BarRule.make(BarRule.STEEP), [], sight), "sechs verschiedene Ziffern sind eine Straße")
	assert_false(StageRewards._bites(BarRule.make(BarRule.STEEP), narrow, sight), "drei verschiedene sind nichts")

func test_the_filter_wants_a_block_that_can_still_play() -> void:
	Drive.begin(run)
	for k in run.block_count():
		run.block_uses[k] = 1
	var sight := StageRewards._sight(run)
	assert_false(StageRewards._bites(BarRule.make(BarRule.FRESH), [], sight), "kein Block ist mehr frisch")
	assert_true(StageRewards._bites(BarRule.make(BarRule.ROTATION), [], sight))
	run.block_uses.fill(0)
	assert_true(StageRewards.roll_rules(run, run.stage, 0, _rng()).is_empty())

func test_the_reachable_combinations_respect_every_rule() -> void:
	Drive.begin(run)
	_pool([1, 1, 1, 1, 1, 1])
	var block: Dictionary = StageRewards._sight(run)["blocks"][0]
	assert_true(StageRewards._block_can_score(block, [], []))
	assert_false(StageRewards._block_can_score(block, [BarRule.make(BarRule.TILTED_FLOOR), BarRule.make(BarRule.STEEP)], []))
	assert_false(StageRewards._block_can_score(block, [BarRule.make(BarRule.REGULAR, 2), BarRule.make(BarRule.NARROW, 2)],
		[DiceScoring.TWO_KIND, DiceScoring.THREE_KIND] as Array[String]), "drei Würfel, Paar und Drilling gesperrt")
