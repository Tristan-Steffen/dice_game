extends GutTest
## ExpansionRig, erster Teil: Bestand, Angebote, Rollback, Backup, Bootloader, Overflow, Prognose.
## Jeder Patch einmal mit einem Normal- und einmal mit fünf legendären Exemplaren.

const LEG := Patch.Rarity.LEGENDARY
const COM := Patch.Rarity.COMMON
const FH := DiceScoring.FULL_HOUSE

func _rig(patch_id := "", n := 1, rarity := COM) -> ExpansionRig:
	var rig := ExpansionRig.new()
	if patch_id != "":
		rig.add(Patch.CATALOG[patch_id]["exp"])
		for i in n:
			assert_eq(rig.install_error(Patch.make(patch_id, rarity)), "")
			rig.install(Patch.make(patch_id, rarity))
	return rig

func _rig_on(expansion_id: String) -> ExpansionRig:
	var rig := ExpansionRig.new()
	rig.add(expansion_id)
	return rig

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _mult(steps: Array[Dictionary], patch_id: String) -> float:
	var total := 0.0
	for s in steps:
		if s["patch"] == patch_id:
			total += s["mult"]
	return total

func _base(steps: Array[Dictionary], patch_id: String) -> float:
	var total := 0.0
	for s in steps:
		if s["patch"] == patch_id:
			total += s["base"]
	return total

func _x(steps: Array[Dictionary], expansion_id: String) -> float:
	var x := 1.0
	for s in steps:
		if s["expansion"] == expansion_id:
			x *= s["x"]
	return x

func _money(entries: Array[Dictionary], patch_id: String) -> int:
	for e in entries:
		if e["patch"] == patch_id:
			return e["money"]
	return 0

# ------------------------------------------------------------ Bestand

func test_empty_rig_exits_early() -> void:
	var rig := ExpansionRig.new()
	assert_true(rig.is_empty())
	assert_eq(rig.hand_steps(FH, {"keeps": 4}).size(), 0)
	assert_eq(rig.final_steps(FH, {}).size(), 0)
	assert_eq(rig.shader_growth(FH, {"materials": ["gold"]}).size(), 0)
	assert_eq(rig.fumble_loss(), 0.5)
	assert_eq(rig.pot_loss(), ExpansionRig.FUMBLE_POT_LOSS)
	assert_eq(rig.fumble_keep_loss(4), ExpansionRig.FUMBLE_KEEP_LOSS)
	assert_eq(rig.deposit_bonus(), 0.0)
	assert_eq(rig.keep_income(), 0)
	assert_false(rig.pot_auto_keep())
	assert_eq(rig.credit_limit(), 0)
	assert_false(rig.rollback_ready())
	assert_eq(rig.roll_patches(3, _rng()).size(), 0)
	assert_eq(rig.begin_round({"money": -20}), {"forgiven": 0, "money": 0, "energy": 0, "pot_growth": 0.0})

func test_add_at_most_two_never_twice() -> void:
	var rig := ExpansionRig.new()
	assert_not_null(rig.add(Expansion.ROLLBACK))
	assert_null(rig.add(Expansion.ROLLBACK))
	rig.add(Expansion.BACKUP)
	assert_null(rig.add(Expansion.OVERFLOW))
	assert_eq(rig.owned.size(), 2)
	assert_eq(rig.offers({}, _rng()).size(), 0)

func test_install_slots_replace_and_firmware_once() -> void:
	var rig := _rig_on(Expansion.ROLLBACK)
	for i in 5:
		assert_null(rig.install(Patch.make(Patch.CRASHDUMP)))
	assert_eq(rig.copies(Patch.CRASHDUMP), 5)
	assert_ne(rig.install_error(Patch.make(Patch.DIFF)), "")
	assert_null(rig.install(Patch.make(Patch.DIFF)))
	var old := rig.install(Patch.make(Patch.UNDO), 2)
	assert_eq(old.id, Patch.CRASHDUMP)
	assert_true(rig.firmware(Patch.UNDO))
	assert_ne(rig.install_error(Patch.make(Patch.FORK), 3), "", "zweite Firmware")
	assert_eq(rig.install(Patch.make(Patch.FORK), 2).id, Patch.UNDO, "Firmware ersetzt Firmware")
	assert_false(rig.firmware(Patch.UNDO))
	assert_ne(rig.install_error(Patch.make(Patch.UPTIME)), "", "Expansion fehlt")
	assert_almost_eq(rig.sum(Patch.CRASHDUMP), 16.0, 0.001)

func test_offers_respect_conditions() -> void:
	var rng := _rng(3)
	for i in 100:
		var rig := ExpansionRig.new()
		var offered := rig.offers({"materials": 0, "runes": 0, "retriggers": 0}, rng)
		assert_eq(offered.size(), ExpansionRig.OFFER_COUNT)
		for key in offered:
			assert_false([Expansion.SHADER, Expansion.RUNTIME, Expansion.RECURSION].has(key), key)
			assert_eq(offered.count(key), 1)
	var rig := ExpansionRig.new()
	rig.add(Expansion.ROLLBACK)
	var seen := {}
	for i in 300:
		for key in rig.offers({"materials": 1, "runes": 1, "retriggers": 1}, rng):
			assert_false(rig.has(key))
			seen[key] = true
	assert_eq(seen.size(), 8)
	var hs := _rig_on(Expansion.HOT_SWAP)
	assert_true(hs.expansion_offerable(Expansion.RECURSION, {}), "Hot-Swap ist eine Quelle erneuter Auslösungen")

func test_roll_patches_distribution_and_no_duplicate_pairs() -> void:
	var rig := _rig_on(Expansion.ROLLBACK)
	rig.add(Expansion.BACKUP)
	var rng := _rng(11)
	var tiers := [0, 0, 0, 0, 0, 0]
	var n := 0
	for i in 2000:
		var field := rig.roll_patches(3, rng)
		assert_eq(field.size(), 3)
		var pairs: Array[String] = []
		for p in field:
			assert_true([Expansion.ROLLBACK, Expansion.BACKUP].has(p.expansion))
			var pair := "%s:%d" % [p.id, p.rarity]
			assert_false(pairs.has(pair))
			pairs.append(pair)
			tiers[5 if p.is_firmware else p.rarity] += 1
			n += 1
	var want := [40, 28, 18, 10, 3, 1]
	for t in 6:
		assert_almost_eq(100.0 * tiers[t] / n, float(want[t]), 2.0, "Stufe %d" % t)

func test_boss_patches_rare_or_better_without_firmware() -> void:
	var rig := _rig_on(Expansion.ROLLBACK)
	rig.add(Expansion.BACKUP)
	var rng := _rng(17)
	var rarities := {}
	for i in 300:
		var offer := rig.roll_boss_patches(3, Patch.Rarity.RARE, rng)
		assert_eq(offer.size(), 3)
		var pairs: Array[String] = []
		for p in offer:
			assert_false(p.is_firmware)
			assert_true(p.rarity >= Patch.Rarity.RARE)
			assert_true(rig.has(p.expansion))
			var pair := "%s:%d" % [p.id, p.rarity]
			assert_false(pairs.has(pair))
			pairs.append(pair)
			rarities[p.rarity] = true
	assert_eq(rarities.size(), 3, "Selten, Episch und Legendär fallen alle")
	assert_eq(ExpansionRig.new().roll_boss_patches(3, Patch.Rarity.RARE, rng).size(), 0, "ohne Expansion keine Wahl")

func test_firmware_offered_only_without_firmware() -> void:
	var rig := _rig_on(Expansion.ROLLBACK)
	rig.add(Expansion.BACKUP)
	rig.install(Patch.make(Patch.UNDO))
	var rng := _rng(5)
	for i in 500:
		for p in rig.roll_patches(3, rng):
			if p.is_firmware:
				assert_eq(p.expansion, Expansion.BACKUP)
	var fw := rig.roll_firmware(3, rng)
	assert_eq(fw.size(), 2)
	for p in fw:
		assert_eq(p.expansion, Expansion.BACKUP)
	rig.install(Patch.make(Patch.LIVE_SYSTEM))
	assert_eq(rig.roll_firmware(3, rng).size(), 0)

func test_abolished_patches_leave_the_field() -> void:
	var rig := _rig_on(Expansion.BACKUP)
	rig.install(Patch.make(Patch.SNAPSHOT))
	assert_eq(rig.firmware_conflicts(Patch.LIVE_SYSTEM), [Patch.SNAPSHOT] as Array[String])
	rig.install(Patch.make(Patch.LIVE_SYSTEM))
	assert_false(rig.patch_offerable(Patch.SNAPSHOT))
	var rng := _rng(9)
	for i in 300:
		for p in rig.roll_patches(3, rng):
			assert_ne(p.id, Patch.SNAPSHOT)

# ------------------------------------------------------------ Rollback

func test_rollback_once_per_round_and_halves_pot() -> void:
	var rig := _rig_on(Expansion.ROLLBACK)
	rig.begin_round({})
	assert_true(rig.rollback_ready())
	var r := rig.use_rollback({"thrown_eyes": 10})
	assert_true(r["pot_halves"])
	assert_false(r["fork"])
	assert_false(rig.rollback_ready())
	assert_eq(rig.use_rollback({}), {})
	rig.begin_round({})
	assert_true(rig.rollback_ready())

func test_crashdump() -> void:
	for c in [[1, COM, 4.0], [5, LEG, 125.0]]:
		var rig := _rig(Patch.CRASHDUMP, c[0], c[1])
		rig.begin_round({})
		assert_almost_eq(rig.use_rollback({})["mult"], c[2], 0.001)
		assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.CRASHDUMP), c[2], 0.001)
		rig.begin_hand()
		assert_eq(_mult(rig.hand_steps(FH, {}), Patch.CRASHDUMP), 0.0)

func test_diff() -> void:
	for c in [[1, COM, 5.0], [5, LEG, 125.0]]:
		var rig := _rig(Patch.DIFF, c[0], c[1])
		rig.begin_round({})
		rig.use_rollback({"thrown_eyes": 10})
		assert_almost_eq(_base(rig.hand_steps(FH, {}), Patch.DIFF), c[2], 0.001)

func test_fallback() -> void:
	assert_almost_eq(_rig(Patch.FALLBACK).fumble_loss(), 0.48, 0.0001)
	assert_almost_eq(_rig(Patch.FALLBACK, 5, LEG).fumble_loss(), 0.0, 0.0001)

func test_versioning_banks_extra_rollbacks() -> void:
	var rig := _rig(Patch.VERSIONING)
	for i in 6:
		rig.begin_round({})
	assert_almost_eq(rig.version_percent(), 60.0, 0.001)
	assert_true(rig.explain(Expansion.ROLLBACK).has("Versionierung 60 %"))
	rig.use_rollback({})
	assert_false(rig.rollback_ready())
	var big := _rig(Patch.VERSIONING, 5, LEG)
	big.begin_round({})
	for i in 3:
		assert_true(big.rollback_ready(), "Rollback %d" % i)
		big.use_rollback({})
	assert_false(big.rollback_ready())
	big.begin_round({})
	assert_almost_eq(big.version_percent(), 200.0, 0.001, "Rest bleibt stehen")

func test_error_bounty() -> void:
	for c in [[1, COM, 2], [5, LEG, 60]]:
		var rig := _rig(Patch.ERROR_BOUNTY, c[0], c[1])
		rig.begin_round({})
		assert_eq(rig.use_rollback({})["money"], c[2])

func test_clean_run() -> void:
	for c in [[1, COM, 3], [5, LEG, 90]]:
		var rig := _rig(Patch.CLEAN_RUN, c[0], c[1])
		rig.begin_round({})
		assert_eq(_money(rig.end_round({}), Patch.CLEAN_RUN), c[2])
		rig.begin_round({})
		rig.use_rollback({})
		assert_eq(_money(rig.end_round({}), Patch.CLEAN_RUN), 0)

func test_undo_firmware() -> void:
	var rig := _rig(Patch.UNDO)
	rig.install(Patch.make(Patch.CRASHDUMP))
	rig.begin_round({})
	assert_eq(rig.fumble_loss(), 1.0)
	assert_true(rig.undo_ready())
	var free := rig.use_undo()
	assert_eq(free["mult"], 0.0)
	assert_false(rig.undo_ready())
	rig.begin_hand()
	var fumble := rig.use_undo(true, {})
	assert_eq(fumble["mult"], 4.0, "Undo eines Fumbles zählt wie ein Rollback")
	assert_true(rig.rollback_ready(), "Undo gilt zuerst, der Rollback der Runde bleibt")
	assert_eq(_money(rig.end_round({}), Patch.CLEAN_RUN), 0)

func test_fork_firmware() -> void:
	var rig := _rig(Patch.FORK)
	rig.begin_round({})
	assert_true(rig.use_rollback({})["fork"])

# ------------------------------------------------------------ Backup

func _v(patch_id: String, rarity := COM) -> float:
	return float(Patch.CATALOG[patch_id]["values"][rarity])

func test_backup_base_rules() -> void:
	var rig := _rig_on(Expansion.BACKUP)
	assert_eq(rig.pot_loss(), ExpansionRig.BACKUP_POT_LOSS)
	assert_eq(rig.fumble_keep_loss(3), 0, "der Faktor sinkt nicht")
	assert_eq(rig.take_bonus(), 0.0)
	assert_eq(rig.pot_locked(), "")
	assert_eq(rig.pot_locked(true), "")
	assert_false(rig.pot_auto_keep())

func test_increment() -> void:
	assert_almost_eq(_rig(Patch.INCREMENT).deposit_bonus(), _v(Patch.INCREMENT) / 100.0, 0.0001)
	assert_almost_eq(_rig(Patch.INCREMENT, 5, LEG).deposit_bonus(), 5 * _v(Patch.INCREMENT, LEG) / 100.0, 0.0001)

func test_redundancy() -> void:
	assert_almost_eq(_rig(Patch.REDUNDANCY).pot_loss(), 0.23, 0.0001)
	assert_almost_eq(_rig(Patch.REDUNDANCY, 5, LEG).pot_loss(), 0.0, 0.0001)

func test_archive() -> void:
	assert_almost_eq(_rig(Patch.ARCHIVE).begin_round({"pot_filled": true})["pot_growth"], 0.02, 0.0001)
	assert_almost_eq(_rig(Patch.ARCHIVE, 5, LEG).begin_round({"pot_filled": true})["pot_growth"], 0.5, 0.0001)
	assert_eq(_rig(Patch.ARCHIVE).begin_round({"pot_filled": false})["pot_growth"], 0.0)

func test_release() -> void:
	assert_almost_eq(_mult(_rig(Patch.RELEASE).hand_steps(FH, {"keeps": 4}), Patch.RELEASE), 4 * _v(Patch.RELEASE), 0.001)
	assert_almost_eq(_mult(_rig(Patch.RELEASE, 5, LEG).hand_steps(FH, {"keeps": 4}), Patch.RELEASE),
		20 * _v(Patch.RELEASE, LEG), 0.001)
	assert_eq(_rig(Patch.RELEASE).hand_steps(FH, {"keeps": 0}).size(), 0, "bei ×1 nichts")

func test_maintenance() -> void:
	assert_eq(_rig(Patch.MAINTENANCE).keep_income(), 2)
	assert_eq(_rig(Patch.MAINTENANCE, 5, LEG).keep_income(), 60)
	assert_eq(_money(_rig(Patch.MAINTENANCE).end_round({}), Patch.MAINTENANCE), 0, "nicht mehr am Rundenende")

func test_snapshot() -> void:
	assert_almost_eq(_rig(Patch.SNAPSHOT).take_bonus(), _v(Patch.SNAPSHOT) / 100.0, 0.0001)
	assert_almost_eq(_rig(Patch.SNAPSHOT, 5, LEG).take_bonus(), 5 * _v(Patch.SNAPSHOT, LEG) / 100.0, 0.0001)

func test_cold_storage() -> void:
	var rig := _rig(Patch.COLD_STORAGE)
	assert_eq(rig.pot_loss(), 0.0)
	assert_eq(rig.fumble_keep_loss(3), 3, "der Faktor fällt auf ×1")
	assert_ne(rig.pot_locked(), "", "Nehmen nur nach einem Boss")
	assert_true(rig.pot_auto_keep())
	assert_eq(rig.pot_locked(true), "")
	assert_false(rig.pot_auto_keep(true))
	assert_false(rig.patch_offerable(Patch.REDUNDANCY))
	rig.add(Expansion.ROLLBACK)
	rig.begin_round({})
	assert_false(rig.use_rollback({})["pot_halves"])

func test_live_system() -> void:
	var rig := _rig(Patch.LIVE_SYSTEM)
	assert_ne(rig.pot_locked(true), "", "nie genommen, auch nicht nach dem Boss")
	assert_true(rig.pot_auto_keep(true))
	assert_true(rig.pot_clears_on_leg())
	assert_almost_eq(_x(rig.final_steps(FH, {"crystals": 50}), Expansion.BACKUP),
		1.0 + Patch.LIVE_PER_CRYSTAL / 100.0 * 50.0, 0.0001)
	assert_true(Patch.text_for(Patch.LIVE_SYSTEM, 0.0).contains(Patch.number(Patch.LIVE_PER_CRYSTAL) + " %"),
		"der Text nennt die Zahl")
	assert_false(rig.patch_offerable(Patch.SNAPSHOT))

# ------------------------------------------------------------ Bootloader

func _boot(patch_id := "", n := 1, rarity := COM) -> ExpansionRig:
	var rig := _rig(patch_id, n, rarity) if patch_id != "" else _rig_on(Expansion.BOOTLOADER)
	rig.begin_round({})
	return rig

func test_bootloader_first_hand_scores_nothing_then_passes_mult() -> void:
	var rig := _boot()
	assert_eq(_x(rig.final_steps(FH, {}), Expansion.BOOTLOADER), 0.0)
	rig.note_hand(FH, 100.0, 10.0)
	assert_eq(rig.final_steps(FH, {}).size(), 0)
	assert_almost_eq(_mult(rig.hand_steps(DiceScoring.TWO_KIND, {}), ""), 10.0, 0.001)
	rig.begin_round({})
	assert_eq(_x(rig.final_steps(FH, {}), Expansion.BOOTLOADER), 0.0, "jede Runde von vorn")

func test_quickstart() -> void:
	assert_almost_eq(_x(_boot(Patch.QUICKSTART).final_steps(FH, {}), Expansion.BOOTLOADER), 0.08, 0.0001)
	assert_almost_eq(_x(_boot(Patch.QUICKSTART, 5, LEG).final_steps(FH, {}), Expansion.BOOTLOADER), 2.5, 0.0001)

func test_clock_rate() -> void:
	for c in [[1, COM, 0.4], [5, LEG, 12.5]]:
		var rig := _boot(Patch.CLOCK_RATE, c[0], c[1])
		rig.note_hand(FH, 100.0, 10.0)
		assert_eq(_mult(rig.hand_steps(DiceScoring.TWO_KIND, {}), Patch.CLOCK_RATE), 0.0)
		rig.note_hand(DiceScoring.TWO_KIND, 20.0, 12.0)
		assert_almost_eq(_mult(rig.hand_steps(DiceScoring.TWO_KIND, {}), Patch.CLOCK_RATE), c[2], 0.001)

func test_driver() -> void:
	for c in [[1, COM, 10.0], [5, LEG, 300.0]]:
		var rig := _boot(Patch.DRIVER, c[0], c[1])
		rig.note_hand(FH, 100.0, 10.0)
		assert_almost_eq(_base(rig.hand_steps(DiceScoring.TWO_KIND, {}), Patch.DRIVER), c[2], 0.001)

func test_signature() -> void:
	for c in [[1, COM, 2.5], [5, LEG, 75.0]]:
		var rig := _boot(Patch.SIGNATURE, c[0], c[1])
		rig.note_hand(FH, 100.0, 10.0)
		assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.SIGNATURE), c[2], 0.001)
		assert_eq(_mult(rig.hand_steps(DiceScoring.TWO_KIND, {}), Patch.SIGNATURE), 0.0)

func test_standby() -> void:
	assert_eq(_money(_boot(Patch.STANDBY).end_round({"blocks_left": 3}), Patch.STANDBY), 6)
	assert_eq(_money(_boot(Patch.STANDBY, 5, LEG).end_round({"blocks_left": 3}), Patch.STANDBY), 180)

func test_continuous_passes_own_mult_only() -> void:
	var rig := _boot(Patch.CONTINUOUS)
	rig.note_hand(FH, 100.0, 10.0)
	assert_eq(rig.final_steps(FH, {}).size(), 0, "nur die erste Hand bleibt ohne Punkte")
	rig.note_hand(DiceScoring.TWO_KIND, 30.0, 15.0)
	assert_almost_eq(_mult(rig.hand_steps(DiceScoring.TWO_KIND, {}), ""), 15.0, 0.001, "10 + eigener Mult 5")

# ------------------------------------------------------------ Overflow

func test_overflow_forgives_twenty_percent() -> void:
	var rig := _rig_on(Expansion.OVERFLOW)
	assert_eq(rig.credit_limit(), 50)
	var r := rig.begin_round({"money": -50})
	assert_eq(r["forgiven"], 10)
	assert_eq(r["money"], 0)
	assert_eq(rig.begin_round({"money": -33})["forgiven"], 7)
	assert_true(rig.explain(Expansion.OVERFLOW, {"money": -35}).has("Schulden −$35 / −$50"))

func test_address_space() -> void:
	assert_eq(_rig(Patch.ADDRESS_SPACE).credit_limit(), 60)
	assert_eq(_rig(Patch.ADDRESS_SPACE, 5, LEG).credit_limit(), 350)

func test_underflow() -> void:
	assert_eq(_rig(Patch.UNDERFLOW).begin_round({"money": -50})["forgiven"], 13)
	var r := _rig(Patch.UNDERFLOW, 5, LEG).begin_round({"money": -50})
	assert_eq(r["forgiven"], 50)
	assert_eq(r["money"], 35)
	var rig := _rig(Patch.UNDERFLOW, 3, LEG)
	rig.install(Patch.make(Patch.ADDRESS_SPACE, LEG))
	rig.install(Patch.make(Patch.ADDRESS_SPACE, LEG))
	var plan := rig.begin_round({"money": -170})
	assert_eq(plan["forgiven"] + plan["money"], 187, "Beispiel des Plans")

func test_uptime() -> void:
	for c in [[1, COM, 2.0], [5, LEG, 60.0]]:
		var rig := _rig(Patch.UPTIME, c[0], c[1])
		rig.begin_round({"money": -10})
		rig.begin_round({"money": -10})
		assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.UPTIME), c[2], 0.001)
		rig.begin_round({"money": 0})
		assert_eq(_mult(rig.hand_steps(FH, {}), Patch.UPTIME), 0.0)

func test_discount_code() -> void:
	assert_almost_eq(_rig(Patch.DISCOUNT_CODE).shop_price_factor(-10), 0.97, 0.0001)
	assert_almost_eq(_rig(Patch.DISCOUNT_CODE, 5, LEG).shop_price_factor(-10), 0.25, 0.0001)
	assert_eq(_rig(Patch.DISCOUNT_CODE, 5, LEG).shop_price_factor(5), 1.0)

func test_rebooking_collects_fractions() -> void:
	var rig := _rig(Patch.REBOOKING)
	var energy := 0
	for i in 20:
		energy += rig.begin_round({"money": -50})["energy"]
	assert_eq(energy, 1, "20 × $10 × 0,5 %")
	var big := _rig(Patch.REBOOKING, 5, LEG)
	assert_eq(big.begin_round({"money": -50})["energy"], 1)
	assert_eq(big.begin_round({"money": -50})["energy"], 2)

func test_wraparound_once_per_leg() -> void:
	var rig := _rig(Patch.WRAPAROUND)
	assert_eq(rig.apply_wraparound(-49), -49)
	assert_eq(rig.apply_wraparound(-50), 50)
	assert_eq(rig.apply_wraparound(-50), -50)
	rig.new_leg()
	assert_true(rig.wraparound_ready(-50))

func test_absolute_interest() -> void:
	var rig := _rig(Patch.ABSOLUTE)
	assert_eq(rig.begin_round({"money": 100})["money"], 20)
	assert_eq(rig.begin_round({"money": 1000})["money"], 30, "höchstens bis $150")
	assert_eq(_rig_on(Expansion.OVERFLOW).begin_round({"money": 100})["money"], 0)

# ------------------------------------------------------------ Prognose

func _call(patch_id := "", n := 1, rarity := COM, key := FH) -> ExpansionRig:
	var rig := _rig(patch_id, n, rarity) if patch_id != "" else _rig_on(Expansion.PROGNOSE)
	rig.begin_round({})
	assert_true(rig.call_pending())
	assert_true(rig.set_calls([key]))
	assert_false(rig.call_pending())
	return rig

func test_prognose_factors() -> void:
	var rig := _call()
	assert_eq(rig.call_needed(), 1)
	assert_eq(_x(rig.final_steps(FH, {}), Expansion.PROGNOSE), 3.0)
	assert_eq(_x(rig.final_steps(DiceScoring.TWO_KIND, {}), Expansion.PROGNOSE), 0.5)
	assert_eq(_x(rig.final_steps(DiceScoring.SIX_KIND, {}), Expansion.PROGNOSE), 0.5)
	assert_eq(_x(rig.final_steps(DiceScoring.NO_HAND, {}), Expansion.PROGNOSE), 0.5)
	assert_eq(ExpansionRig.call_factor(DiceScoring.TWO_KIND), 2.0)
	assert_eq(ExpansionRig.call_factor(DiceScoring.THREE_KIND), 2.0)
	assert_eq(ExpansionRig.call_factor(DiceScoring.SMALL_STRAIGHT), 3.0)
	assert_eq(ExpansionRig.call_factor(DiceScoring.DOUBLE_THREE_KIND), 3.0)
	assert_eq(ExpansionRig.call_factor(DiceScoring.FOUR_KIND_AND_PAIR), 5.0)
	assert_eq(ExpansionRig.call_factor(DiceScoring.SIX_KIND), 5.0)
	assert_false(rig.set_calls([FH, FH]))
	rig.begin_round({})
	assert_true(rig.call_pending(), "jede Runde neu")
	assert_true(_rig_on(Expansion.PROGNOSE).explain(Expansion.PROGNOSE).has("Ansage fehlt."))
	assert_true(_call().explain(Expansion.PROGNOSE).has("Ansage: Full House"))

func test_model_size() -> void:
	assert_almost_eq(_x(_call(Patch.MODEL_SIZE).final_steps(FH, {}), Expansion.PROGNOSE), 3.25, 0.0001)
	assert_almost_eq(_x(_call(Patch.MODEL_SIZE, 5, LEG).final_steps(FH, {}), Expansion.PROGNOSE), 10.5, 0.0001)

func test_fault_tolerance() -> void:
	assert_almost_eq(_x(_call(Patch.FAULT_TOLERANCE).final_steps(DiceScoring.TWO_KIND, {}), Expansion.PROGNOSE), 0.54, 0.0001)
	assert_almost_eq(_x(_call(Patch.FAULT_TOLERANCE, 5, LEG).final_steps(DiceScoring.TWO_KIND, {}), Expansion.PROGNOSE), 1.5, 0.0001)

func test_overshoot() -> void:
	assert_almost_eq(_x(_call(Patch.OVERSHOOT).final_steps(DiceScoring.SIX_KIND, {}), Expansion.PROGNOSE), 0.55, 0.0001)
	assert_almost_eq(_x(_call(Patch.OVERSHOOT, 5, LEG).final_steps(DiceScoring.SIX_KIND, {}), Expansion.PROGNOSE), 2.0, 0.0001)
	assert_almost_eq(_x(_call(Patch.OVERSHOOT, 5, LEG).final_steps(DiceScoring.TWO_KIND, {}), Expansion.PROGNOSE), 0.5, 0.0001)

func test_learning_rate() -> void:
	for c in [[1, COM, 2.0], [5, LEG, 60.0]]:
		var rig := _call(Patch.LEARNING_RATE, c[0], c[1])
		assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.LEARNING_RATE), c[2], 0.001)
		rig.note_hand(FH, 10.0, 2.0)
		assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.LEARNING_RATE), c[2] * 2, 0.001)
		assert_eq(_mult(rig.hand_steps(DiceScoring.TWO_KIND, {}), Patch.LEARNING_RATE), 0.0)
		rig.note_hand(DiceScoring.TWO_KIND, 10.0, 2.0)
		assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.LEARNING_RATE), c[2], 0.001, "Fehlschuß bricht die Folge")

func test_training_data() -> void:
	for c in [[1, COM, 0.5], [5, LEG, 15.0]]:
		var rig := _call(Patch.TRAINING_DATA, c[0], c[1])
		assert_eq(_mult(rig.hand_steps(FH, {}), Patch.TRAINING_DATA), 0.0)
		rig.note_hand(FH, 10.0, 2.0)
		rig.note_hand(FH, 10.0, 2.0)
		rig.end_round({})
		rig.begin_round({})
		assert_almost_eq(_mult(rig.hand_steps(DiceScoring.TWO_KIND, {}), Patch.TRAINING_DATA), c[2], 0.001)
		rig.end_round({})
		assert_eq(rig.training_rounds, 1, "Runde ohne Treffer zählt nicht")

func test_reward() -> void:
	assert_eq(_call(Patch.REWARD).note_hand(FH, 1.0, 1.0)["money"], 1)
	assert_eq(_call(Patch.REWARD, 5, LEG).note_hand(FH, 1.0, 1.0)["money"], 25)
	assert_eq(_call(Patch.REWARD).note_hand(DiceScoring.TWO_KIND, 1.0, 1.0)["money"], 0)

func test_autopilot() -> void:
	var rig := _rig(Patch.AUTOPILOT)
	rig.begin_round({}, _rng(4))
	assert_eq(rig.call_needed(), 0)
	assert_false(rig.call_pending())
	var low := DiceScoring.HAND_PRIORITY.find(DiceScoring.SMALL_STRAIGHT)
	for block in 5:
		var call := rig.autopilot_call(block)
		assert_true(DiceScoring.HAND_PRIORITY.find(call) <= low, call)
		assert_eq(_x(rig.final_steps(call, {"block": block}), Expansion.PROGNOSE), 25.0)
	var miss := DiceScoring.TWO_KIND
	assert_eq(rig.final_steps(miss, {"block": 0}).size(), 0, "daneben zählt voll")
	assert_false(rig.patch_offerable(Patch.FAULT_TOLERANCE))

func test_ensemble() -> void:
	var rig := _rig(Patch.ENSEMBLE)
	rig.begin_round({})
	assert_eq(rig.call_needed(), 3)
	assert_false(rig.set_calls([FH]))
	assert_true(rig.set_calls([FH, DiceScoring.TWO_KIND, DiceScoring.SIX_KIND]))
	assert_eq(_x(rig.final_steps(FH, {}), Expansion.PROGNOSE), 6.0)
	rig.note_hand(FH, 1.0, 1.0)
	assert_eq(_x(rig.final_steps(FH, {}), Expansion.PROGNOSE), 0.0, "jede nur einmal")
	assert_eq(_x(rig.final_steps(DiceScoring.THREE_KIND, {}), Expansion.PROGNOSE), 0.0)
	assert_eq(_x(rig.final_steps(DiceScoring.TWO_KIND, {}), Expansion.PROGNOSE), 4.0)
	assert_false(rig.patch_offerable(Patch.OVERSHOOT))

# ------------------------------------------------------------ Tooltip

func test_explain_sums_copies() -> void:
	var rig := _rig(Patch.CRASHDUMP, 2)
	rig.begin_round({})
	var lines := rig.explain(Expansion.ROLLBACK)
	assert_eq(lines[0], Expansion.RULES[Expansion.ROLLBACK])
	assert_true(lines.has("Rollback bereit."))
	assert_true(lines.has("2× Crashdump: Zurückgerollte Hand: +8 Mult."), str(lines))
	var fw := _rig(Patch.UNDO)
	assert_true(fw.explain(fw.get_expansion(Expansion.ROLLBACK)).has("Firmware Undo: " + Patch.make(Patch.UNDO).text()))
