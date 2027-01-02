extends GutTest
## UsageMeter: der Anteil jedes Dings an den Punkten einer Hand; Messen ändert weder Lauf noch Zufall.

const Pyramid := preload("res://test/pyramid_fixture.gd")
const PAIR := DiceScoring.TWO_KIND

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _s(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _measure(charms: Array, dice: Array, layout := {}, ctx := {}, key := PAIR) -> UsageMeter:
	var meter := UsageMeter.new()
	var total := DiceScoring.score_category(key, _d(dice), _s(charms), false, _s([]), layout, ctx)
	meter.measure(key, _d(dice), _s(charms), _s([]), layout, ctx, total)
	return meter

func _share(meter: UsageMeter, key: String) -> float:
	assert_true(meter.entries.has(key), key)
	return meter.entries[key]["share"]

func test_a_charm_without_points_has_no_share() -> void:
	var meter := _measure([Charm.INTEREST_PENNY, Charm.HOUSE_JOKER], [2, 2])
	assert_eq(meter.entries["charm:interest_penny"], {"hands": 1, "share": 0.0})
	assert_almost_eq(_share(meter, "charm:house_joker"), 4.0 / (DiceScoring.mult_for(PAIR) + 4.0), 0.0001)

func test_a_hand_measured_aside_counts_like_one_measured_here() -> void:
	var meter := _measure([Charm.HOUSE_JOKER], [2, 2])
	var share := _share(meter, "charm:house_joker")
	meter.absorb(_measure([Charm.HOUSE_JOKER], [2, 2]))
	meter.absorb(_measure([Charm.INTEREST_PENNY], [2, 2]))
	assert_eq(meter.entries["charm:house_joker"]["hands"], 2)
	assert_almost_eq(_share(meter, "charm:house_joker"), share * 2.0, 0.0001)
	assert_eq(meter.entries["charm:interest_penny"]["hands"], 1)

func test_only_what_can_still_rise_is_measured() -> void:
	var ctx := {DiceScoring.CTX_PATHS: {"charm:house_joker": ItemPath.last("charm:house_joker")}}
	assert_eq(_measure([Charm.HOUSE_JOKER, Charm.GOLDSMITH], [2, 2], {}, ctx).entries, {})

func test_copies_count_once_and_together() -> void:
	var meter := _measure([Charm.HOUSE_JOKER, Charm.HOUSE_JOKER], [2, 2])
	assert_eq(meter.entries["charm:house_joker"]["hands"], 1)
	assert_almost_eq(_share(meter, "charm:house_joker"), 8.0 / (DiceScoring.mult_for(PAIR) + 8.0), 0.0001)

func test_what_makes_the_combination_carries_it_whole() -> void:
	assert_eq(_share(_measure([Charm.PENCIL_STUB], [2, 3]), "charm:pencil_stub"), 1.0)

func test_every_lit_module_is_measured() -> void:
	var layout := Pyramid.layout({DiceScoring.FULL_HOUSE: ComboPart.solder_joint(), DiceScoring.THREE_KIND: ComboPart.series_resistor(),
		DiceScoring.TWO_PAIR: ComboPart.coin_validator(), PAIR: ComboPart.relay()})
	var meter := _measure([], [2, 2, 2, 3, 3], layout, {}, DiceScoring.FULL_HOUSE)
	assert_gt(_share(meter, "part:solder_joint"), 0.0)
	assert_gt(_share(meter, "part:series_resistor"), 0.0)
	assert_eq(_share(meter, "part:coin_validator"), 0.0)
	assert_false(meter.entries.has("part:relay"), "auf das Paar fällt kein Licht")
	assert_eq(_measure([], [2, 2], layout).entries.keys(), ["part:relay"])

func test_an_essence_counts_only_on_a_scored_die() -> void:
	var ctx := {DiceScoring.CTX_ESSENCES: {0: Essence.HALOGEN, 2: Essence.ARGON}}
	var meter := _measure([], [2, 2, 5], {}, ctx)
	assert_almost_eq(_share(meter, "essence:halogen"), 5.0 / (DiceScoring.mult_for(PAIR) + 5.0), 0.0001)
	assert_false(meter.entries.has("essence:argon"), "der ungewertete Würfel wirkt nicht")

func test_empty_and_endless_hands_are_skipped() -> void:
	var meter := UsageMeter.new()
	for total: float in [0.0, INF]:
		meter.measure(PAIR, _d([2, 2]), _s([Charm.HOUSE_JOKER]), _s([]), {}, {}, total)
	assert_eq(meter.entries, {})

func test_a_whole_run_measures_and_stays_untouched() -> void:
	var run := GameRun.new()
	run.owned_pool.assign([DieDefinition.standard()])
	run.owned_charms.assign([Charm.house_joker(), Charm.rabbits_foot()])
	run.combo_parts = Pyramid.layout({DiceScoring.SIX_KIND: ComboPart.relay(), PAIR: ComboPart.counter_part()})
	run.owned_pool[0].essence_id = Essence.HELIUM
	var ctx := run.charm_score_ctx()
	ctx[DiceScoring.CTX_ESSENCES] = {0: Essence.HELIUM}
	var ctx_before := ctx.duplicate(true)
	var state := func() -> Array:
		return [run.money, run.energy, ComboPartEffects.part_at(run.combo_parts, PAIR).counter, run.owned_pool[0].faces, run.charm_ids(), run.path_paid]
	var before: Array = (state.call() as Array).duplicate(true)
	seed(7)
	var next := randi()
	seed(7)
	run.measure_hand(PAIR, _d([6, 6]), _s(["", ""]), ctx, 100.0)
	assert_eq(randi(), next, "der Zufall steht still")
	assert_eq(state.call(), before)
	assert_eq(ctx, ctx_before)
	for key: String in ["charm:house_joker", "charm:rabbits_foot", "part:relay", "part:counter", "essence:helium"]:
		assert_true(run.usage.seen.has(key), key)
	assert_false(run.usage.entries.has("part:relay"), "die Spitze lag im Dunkeln")

func test_worst_hand_time() -> void:
	var charms := _s([Charm.HOUSE_JOKER, Charm.RABBITS_FOOT, Charm.ECHO_CHAMBER, Charm.FRONT_RUNNER, Charm.METRONOME, Charm.STROBE,
		Charm.BROADBAND, Charm.HIGH_STACKER, Charm.SMALL_FRY, Charm.LUCKY_CIGARETTES])
	var by_key := {}
	var made: Array[ComboPart] = [ComboPart.relay(), ComboPart.output_stage(), ComboPart.solder_joint(), ComboPart.series_resistor(), ComboPart.counter_part()]
	for index in ComboRows.SLOTS:
		by_key[ComboRows.ORDER[index]] = made[index % made.size()].instantiate()
	var layout := Pyramid.layout(by_key)
	var ctx := {DiceScoring.CTX_ESSENCES: {0: Essence.ARGON, 1: Essence.HALOGEN, 2: Essence.HELIUM, 3: Essence.SOLAR_WIND, 4: Essence.XENON, 5: Essence.OZONE},
		DiceScoring.CTX_PATHS: {"charm:rabbits_foot": 2, "charm:echo_chamber": 2}}
	var dice := _d([6, 6, 6, 6, 6, 6])
	var mats := _s([DieMaterial.QUARTZ, DieMaterial.RUBY, DieMaterial.BONE, DieMaterial.GLASS, DieMaterial.AMBER, DieMaterial.QUARTZ])
	var start := Time.get_ticks_usec()
	var total := DiceScoring.score_category(DiceScoring.SIX_KIND, dice, charms, false, mats, layout, ctx)
	gut.p("eine Wertung: %.1f ms, %d Zündungen" % [(Time.get_ticks_usec() - start) / 1000.0,
		ScoreBreakdown.build(DiceScoring.SIX_KIND, dice, charms, false, mats, layout, ctx)["triggers"]])
	var meter := UsageMeter.new()
	start = Time.get_ticks_usec()
	meter.measure(DiceScoring.SIX_KIND, dice, charms, mats, layout, ctx, total)
	gut.p("UsageMeter, 10 Charms, 12 Module, 6 Essenzen: %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	assert_eq(meter.entries.size(), 14)
