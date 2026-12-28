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
	return {"kind": kind, "big": big, "count": StageRewards.BIG_COUNT if big else 1}

## So oft waren die Seiten voll.
func _sides(amount: int, rarity: int) -> void:
	run.stage.bars[Stage.AMOUNT]["total"] = amount
	run.stage.bars[Stage.RARITY]["total"] = rarity

func _kinds(slots: Array) -> Array:
	return slots.map(func(slot: Dictionary) -> String: return slot["kind"])

# --- Arten ---

func test_a_run_ends_with_the_big_one() -> void:
	for i in 15:
		before_each()
		run.begin_stage(_rng(i))
		for size: int in [3, 4, 5, 5]:
			var slots: Array = run.stage.bars[Stage.CENTER]["kinds"]
			assert_eq(slots.size(), size)
			for k in size:
				assert_eq([slots[k]["big"], slots[k]["count"]], [true, 2] if k == size - 1 else [false, 1])
				assert_true(StageRewards.KIND_WEIGHTS.has(slots[k]["kind"]))
			run.stage.bars[Stage.CENTER]["next"] = [] as Array[BarRule]
			run.stage.assign(Stage.CENTER, 1.0e9)
			run.stage.set_kinds(StageRewards.roll_kinds(run, run.stage, _rng(i)))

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
		assert_almost_eq(int(hits[kind]) / 4500.0, StageRewards.KIND_WEIGHTS[kind] / 100.0, 0.03, kind)
	assert_eq(hits.size(), StageRewards.KIND_WEIGHTS.size())
	assert_gt(repeats, 0)

func test_only_kinds_with_room_lie_out() -> void:
	run.begin_stage(_rng())
	run.energy = run.energy_cap()
	for i in run.free_socket_count():
		run.stash_part(ComboPart.amplifier_tube())  # ohne Stufen, also ohne Zwilling
	for essence in Essence.tradeable():
		run.pot.add_loot({"kind": PotPrize.ITEM_SOUL, "tier": 3, "pack": Pack.essence_card(essence.id)})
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

func test_the_ladder_matches_the_shown_odds() -> void:
	var rng := _rng()
	for filled in [0, 3]:
		var hits := [0, 0, 0, 0]
		for i in 8000:
			hits[StageRewards.roll_tier(Stage.rise_at(filled), Pack.RARITY_COMMON, rng)] += 1
		var odds := Stage.odds_at(filled)
		for tier in Pack.RARITIES:
			assert_almost_eq(hits[tier] / 8000.0, float(odds[tier]), 0.02)

func test_every_kind_gives_its_own_piece() -> void:
	for kind: String in StageRewards.KIND_WEIGHTS:
		for i in 12:
			before_each()
			Drive.begin(run)
			_sides(0, 4)
			var pieces := StageRewards.roll_pieces(run, run.stage, _slot(kind), _rng(i))
			assert_eq(pieces.size(), 1)
			assert_eq(String(pieces[0]["item"]["kind"]), kind)
			assert_false(pieces[0]["extra"])
			assert_ne(PotPrize.item_name(pieces[0]["item"]), "")
	assert_eq(StageRewards.roll_pieces(run, run.stage, {}), [], "ein leerer Platz zahlt nichts")

func test_a_missing_rarity_falls_to_the_next_lower_one() -> void:
	assert_eq(StageRewards._tiers_from(Pack.RARITY_EPIC), [2, 1, 0, 3] as Array[int])
	assert_eq(StageRewards._tiers_from(Pack.RARITY_COMMON), [0, 1, 2, 3] as Array[int])
	for space: int in [2, 1]:
		run.energy = run.energy_cap() - space
		# p so klein, daß jede Treppe steht: groß heißt selten, auch wenn der Platz knapp ist.
		assert_eq(int(StageRewards._earn(PotPrize.ITEM_ENERGY, true, 0.0, PotPrize.room_of(run), _rng())["tier"]), Pack.RARITY_RARE)
	var epic: Dictionary = StageRewards._piece(PotPrize.ITEM_CHARM, Pack.RARITY_EPIC, 1, PotPrize.room_of(run), true, _rng())
	assert_eq((epic["charm"] as Charm).rarity, Charm.RARITY_EPIC)

func test_the_big_section_pays_two_rare_pieces_each_on_its_own() -> void:
	var differ := false
	for i in 30:
		before_each()
		Drive.begin(run)
		_sides(0, 2)
		var pieces := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_PART, true), _rng(i))
		assert_eq(pieces.map(func(piece: Dictionary) -> bool: return piece["extra"]), [false, false])
		for piece in pieces:
			var part: ComboPart = piece["item"]["part"]
			assert_gte(int(piece["item"]["tier"]), Pack.RARITY_RARE)
			if part.has_levels():
				assert_eq(part.level, StageRewards.BIG_PART_LEVEL)
		differ = differ or pieces[0]["item"]["tier"] != pieces[1]["item"]["tier"]
	assert_true(differ, "jedes steigt für sich auf")

# --- Menge ---

func test_the_amount_doubles_every_piece_on_its_own() -> void:
	Drive.begin(run)
	_sides(2, 0)
	var pieces := StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_STAMP, true), _rng())
	assert_eq(pieces.map(func(piece: Dictionary) -> bool: return piece["extra"]), [false, true, false, true], "bei 100 % kommt alles doppelt")
	assert_not_same(pieces[0]["item"]["pack"], pieces[1]["item"]["pack"], "eigener Wurf, eigenes Exemplar")
	var hits := 0
	var rng := _rng()
	_sides(1, 0)
	for i in 2000:
		hits += StageRewards._copies(run.stage.amount_chance(), rng) - 1
	assert_almost_eq(hits / 2000.0, 0.5, 0.04)
	var sizes := {}
	for i in 60:
		sizes[StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_STAMP, true), rng).size()] = true
	assert_true(sizes.has(2) and sizes.has(3) and sizes.has(4), "jedes Grundstück würfelt sein Doppel selbst")
	_sides(3, 0)
	var counts := {}
	for i in 100:
		counts[StageRewards._copies(run.stage.amount_chance(), rng)] = true
	assert_true(counts.size() == 2 and counts.has(2) and counts.has(3), "über 100 % ein drittes nach Glück")

func test_all_pieces_of_a_section_share_the_room() -> void:
	Drive.begin(run)
	_sides(2, 0)
	for i in 30:
		run.pot.clear_loot()
		var souls := {}
		for piece in StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_SOUL, true), _rng(i)):
			souls[(piece["item"]["pack"] as Pack).essence_id] = true
		assert_eq(souls.size(), 4)

func test_a_receipt_over_several_sections_respects_the_room() -> void:
	for i in 20:
		before_each()
		Drive.begin(run)
		_sides(2, 2)
		var slots: Array[Dictionary] = [_slot(PotPrize.ITEM_SOUL), _slot(PotPrize.ITEM_SOUL), _slot(PotPrize.ITEM_SOUL)]
		run.stage.set_kinds(slots)
		var receipt := run._settle_receipt(run.stage.assign(Stage.CENTER, 550.0), _rng(i))
		assert_eq(receipt["pieces"].map(func(piece: Dictionary) -> int: return piece["section"]), [0, 0, 1, 1])
		var souls := {}
		for item in run.pot.loot:
			souls[(item["pack"] as Pack).essence_id] = true
		assert_eq(souls.size(), 4, "keine Essenz zweimal")

func test_without_room_the_kind_stays() -> void:
	Drive.begin(run)
	run.energy = run.energy_cap()
	var item: Dictionary = StageRewards.roll_pieces(run, run.stage, _slot(PotPrize.ITEM_ENERGY), _rng())[0]["item"]
	assert_eq(String(item["kind"]), PotPrize.ITEM_ENERGY)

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
