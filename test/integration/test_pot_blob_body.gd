extends GutTest
## Das LICHT des Topfs: Kugel nach Wert (gedeckelt), Funken nach Stufen, Teilen in Lichter je Bündel,
## Zerfall; idempotentes seat, harter Weg = Endzustand.

func _blob() -> PotBlobBody:
	var blob := PotBlobBody.new()
	add_child_autofree(blob)
	blob.setup()
	return blob

func _run_out(blob: PotBlobBody, limit := 3.0) -> void:
	var t := 0.0
	while blob.animating() and t < limit:
		blob.tick(1.0 / 30.0)
		t += 1.0 / 30.0

func _glow(value: int, crystals := {}) -> Dictionary:
	return {"mode": PotBlobBody.MODE_GLOW, "value": value, "crystals": crystals}

func test_radius_grows_with_the_value_but_is_capped() -> void:
	assert_almost_eq(PotBlobBody.radius_for(0), PotBlobBody.RADIUS_MIN, 0.001)
	assert_gt(PotBlobBody.radius_for(200), PotBlobBody.radius_for(20))
	assert_almost_eq(PotBlobBody.radius_for(1000000), PotBlobBody.RADIUS_MAX, 0.001)

func test_sparks_follow_the_tiers() -> void:
	var rich := PotBlobBody.spark_counts({Pot.TIER_PLAIN: 40, Pot.TIER_RARE: 5, Pot.TIER_JACKPOT: 2})
	assert_eq(int(rich[Pot.TIER_RARE]), 5, "ein goldener je seltenem Kristall")
	assert_eq(int(rich[Pot.TIER_JACKPOT]), 6, "drei pinke je Hauptgewinn")
	assert_gt(int(rich[Pot.TIER_PLAIN]), 0)
	var huge := PotBlobBody.spark_counts({Pot.TIER_PLAIN: 4000, Pot.TIER_RARE: 500, Pot.TIER_JACKPOT: 90})
	assert_lte(int(huge[Pot.TIER_PLAIN]) + int(huge[Pot.TIER_RARE]) + int(huge[Pot.TIER_JACKPOT]), PotBlobBody.MAX_SPARKS)
	var pink := PotBlobBody.spark_tint(Pot.TIER_JACKPOT)
	assert_true(pink.r > pink.g * 1.5 and pink.b > pink.g, "Hauptgewinn-Funken sind pink")
	var gold := PotBlobBody.spark_tint(Pot.TIER_RARE)
	assert_true(gold.r > gold.b * 2.0, "seltene sind gold")
	var blob := _blob()
	blob.seat(_glow(90, {Pot.TIER_PLAIN: 40, Pot.TIER_RARE: 5, Pot.TIER_JACKPOT: 2}), true)
	assert_eq(blob.spark_count(Pot.TIER_JACKPOT), 6)
	assert_eq(blob.spark_count(Pot.TIER_RARE), 5)

func test_glow_appears_and_hard_starts_where_soft_ends() -> void:
	var soft := _blob()
	var hard := _blob()
	assert_false(soft.visible, "aus steht nichts")
	soft.seat(_glow(120, {Pot.TIER_PLAIN: 90, Pot.TIER_RARE: 10}))
	assert_true(soft.animating())
	_run_out(soft)
	hard.seat(_glow(120, {Pot.TIER_PLAIN: 90, Pot.TIER_RARE: 10}), true)
	assert_true(soft.core_visible())
	assert_almost_eq(soft.core_scale(), hard.core_scale(), soft.radius() * PotBlobBody.PULSE_DEPTH * 2.0 + 0.01)
	assert_almost_eq(hard.core_scale(), hard.radius(), hard.radius() * PotBlobBody.PULSE_DEPTH + 0.01)
	assert_gt(hard.spark_count(), 0)

func test_seat_is_idempotent() -> void:
	var blob := _blob()
	blob.seat(_glow(50), true)
	blob.seat(_glow(50))
	assert_false(blob.animating(), "derselbe Zustand fährt nichts")

func test_split_sends_one_light_per_bundle_to_its_card() -> void:
	var blob := _blob()
	blob.seat(_glow(80, {Pot.TIER_PLAIN: 80}), true)
	var targets: Array = [blob.global_position + Vector3(0, -3, -6), blob.global_position + Vector3(0, -3, 0),
		blob.global_position + Vector3(0, -3, 6)]
	blob.seat({"mode": PotBlobBody.MODE_SPLIT, "value": 80, "crystals": {}, "targets": targets})
	blob.tick(PotBlobBody.SPLIT_TIME * 0.5)
	assert_eq(blob.light_points().size(), 3, "ein Licht je Bündel")
	blob.tick(PotBlobBody.SPLIT_TIME * 0.5 - 0.02)
	var points := blob.light_points()
	for i in points.size():
		assert_lt(points[i].distance_to(targets[i]), 0.5, "Licht %d steht an seiner Karte" % i)
	_run_out(blob)
	assert_eq(blob.light_points().size(), 0, "gelandet verlöschen sie")
	assert_false(blob.core_visible(), "der Kern ist aufgeteilt")

func test_burst_fades_at_its_point_and_off_hides() -> void:
	var blob := _blob()
	blob.seat(_glow(30, {Pot.TIER_PLAIN: 30}), true)
	blob.seat({"mode": PotBlobBody.MODE_BURST, "value": 30, "at": blob.global_position + Vector3(0, 0, 4)})
	blob.tick(0.1)
	assert_true(blob.core_visible())
	_run_out(blob)
	assert_false(blob.core_visible(), "zerfallen")
	blob.seat({"mode": PotBlobBody.MODE_OFF}, true)
	assert_false(blob.visible)

func test_settle_hard_ends_a_split() -> void:
	var blob := _blob()
	blob.seat(_glow(60), true)
	blob.seat({"mode": PotBlobBody.MODE_SPLIT, "value": 60, "targets": [blob.global_position + Vector3.RIGHT]})
	blob.tick(0.1)
	blob.settle_hard()
	assert_false(blob.animating())
	assert_eq(blob.light_points().size(), 0)
