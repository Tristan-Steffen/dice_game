extends GutTest
## Das Datenblatt des Expansion-Felds (RigTable.sheet): Maschine mit Patches, gestapelte Patches,
## Firmware, verschlossener Platz, lebender Zustand, Platzwahl.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0

func test_closed_place_names_its_stage_and_has_no_rows() -> void:
	var sheet := RigTable.sheet(run, 1)
	assert_eq(String(sheet["title"]), "Etappe 2")
	assert_true(bool(sheet["empty"]))
	assert_string_contains(String(sheet["rule"]), "Etappe 2 bringt die Wahl einer Expansion")
	assert_eq((sheet["rows"] as Array).size(), 0)
	assert_true(RigTable.sheet(run, 2).is_empty(), "es gibt nur zwei Plätze")
	assert_true(RigTable.sheet(null, 0).is_empty())

func test_owned_expansion_lists_five_slots_in_order_with_free_ones() -> void:
	run.rig.add(Expansion.SHADER)
	run.rig.install(Patch.make(Patch.SATURATION, Patch.Rarity.RARE))
	run.rig.install(Patch.make(Patch.PRIMER, Patch.Rarity.COMMON))
	var sheet := RigTable.sheet(run, 0, 1)
	assert_eq(String(sheet["title"]), "Shader")
	assert_eq(String(sheet["sub"]), "Expansion · 2 von 5 Plätzen")
	assert_eq(String(sheet["rule"]), Expansion.RULES[Expansion.SHADER])
	assert_eq(int(sheet["focus"]), 1, "die Kachel unter dem Zeiger")
	var rows: Array = sheet["rows"]
	assert_eq(rows.size(), Expansion.SLOTS)
	assert_eq(String(rows[0]["name"]), Patch.name_of(Patch.SATURATION))
	assert_eq(rows[0]["color"], Patch.rarity_color(Patch.Rarity.RARE), "der Name in seiner Seltenheit")
	assert_eq(String(rows[0]["effect"]), Patch.make(Patch.SATURATION, Patch.Rarity.RARE).text())
	assert_eq(String(rows[1]["name"]), Patch.name_of(Patch.PRIMER))
	for i in range(2, Expansion.SLOTS):
		assert_true(bool(rows[i]["empty"]))
		assert_eq(String(rows[i]["name"]), "frei")
	assert_eq(int(RigTable.sheet(run, 0)["focus"]), -1, "die Maschine selbst")

func test_stacked_patches_show_count_and_summed_effect() -> void:
	run.rig.add(Expansion.PROGNOSE)
	run.rig.install(Patch.make(Patch.MODEL_SIZE, Patch.Rarity.COMMON))
	run.rig.install(Patch.make(Patch.LEARNING_RATE, Patch.Rarity.RARE))
	run.rig.install(Patch.make(Patch.MODEL_SIZE, Patch.Rarity.EPIC))
	var rows: Array = RigTable.sheet(run, 0)["rows"]
	assert_eq(int(rows[0]["count"]), 2)
	var summed := Patch.text_for(Patch.MODEL_SIZE, run.rig.sum(Patch.MODEL_SIZE))
	assert_eq(String(rows[0]["effect"]), summed, "der erste trägt die Summe")
	assert_eq(String(rows[2]["effect"]), "zählt zu Platz 1", "der zweite verweist auf ihn")
	assert_eq(int(rows[1]["count"]), 1)

func test_firmware_row_is_marked_in_its_colour() -> void:
	run.rig.add(Expansion.ROLLBACK)
	run.rig.install(Patch.make(Patch.UNDO))
	var row: Dictionary = (RigTable.sheet(run, 0)["rows"] as Array)[0]
	assert_true(bool(row["firmware"]))
	assert_eq(String(row["tag"]), "Firmware")
	assert_eq(row["color"], ExpansionBody.FIRMWARE_COLOR)
	assert_eq(String(row["effect"]), Patch.make(Patch.UNDO).text())

func test_live_state_carries_call_and_debt_colours() -> void:
	run.rig.add(Expansion.PROGNOSE)
	run.rig.add(Expansion.OVERFLOW)
	var draft: Array[String] = [DiceScoring.FULL_HOUSE]
	assert_true(run.announce(draft))
	var live: Array = RigTable.sheet(run, 0)["live"]
	assert_false(live.is_empty())
	var factor := Patch.number(ExpansionRig.call_factor(DiceScoring.FULL_HOUSE))
	assert_eq(String(live[0]["text"]), "Ansage: %s ×%s" % [DiceScoring.label_for(DiceScoring.FULL_HOUSE), factor])
	assert_eq(live[0]["color"], RigTable.CALL_COLOR, "die Ansage in ihrer Farbe")
	run.money = -20
	var debt: Array = RigTable.sheet(run, 1)["live"]
	assert_string_contains(String(debt[0]["text"]), "−$20")
	assert_eq(debt[0]["color"], CasinoStyle.RED)
	for line: Dictionary in debt:
		assert_false(String(line["text"]).contains(Expansion.RULES[Expansion.OVERFLOW]), "die Regel steht nicht doppelt")

func test_headline_rides_along_for_the_slot_pick() -> void:
	run.rig.add(Expansion.BACKUP)
	assert_eq(String(RigTable.sheet(run, 0, -1, "WELCHER PATCH WEICHT?")["headline"]), "WELCHER PATCH WEICHT?")
	assert_eq(String(RigTable.sheet(run, 0)["headline"]), "")
