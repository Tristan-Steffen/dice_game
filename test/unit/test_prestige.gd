extends GutTest
## Prestige: Auszahlung, Buchung, Kauf, Startkosten und die Datei. Immer mit eigenem Pfad, nie die Datei des Spielers.

const PATH := "user://test_prestige_unit.cfg"
const L := GameRun.BITS_PER_LAMP

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func before_each() -> void:
	_clean()

func after_each() -> void:
	_clean()

func _clean() -> void:
	var dir := DirAccess.open("user://")
	for file in dir.get_files():
		if file.begins_with("test_prestige_unit."):
			dir.remove(file)

func _beside(extension: String) -> String:
	return PATH.get_basename() + "." + extension

func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _run(lamps: int, stages_won: int, step := 0, deals := 0) -> GameRun:
	var run := GameRun.new_run()
	run.stage = Stage.new(stages_won + 1)
	run.bits = lamps * L
	run.stages_won = stages_won
	run.bosses_beaten = stages_won / Stage.PER_QUARTER
	run.cost_step = step
	run.prestige_deals = deals
	return run

## Ein Lauf, der alle vier Bosse besiegt hat.
func _won(lamps: int, step := 0) -> GameRun:
	var run := _run(lamps, Stage.LAST_STAGE, step)
	run.stage.phase = Stage.Phase.WON
	return run

func _rich(points := 1.0e6) -> Prestige:
	var prestige := Prestige.new()
	prestige.points = points
	return prestige

# --- Auszahlung ---------------------------------------------------------------------

func test_payout_follows_the_lamps() -> void:
	for pair: Array in [[0, 0.0], [5, 3.0], [8, 7.0], [10, 10.0], [15, 23.0], [20, 40.0], [30, 90.0], [40, 160.0], [50, 250.0]]:
		assert_eq(Prestige.payout(pair[0], 0, 0), pair[1], "%d Lampen" % pair[0])
	for pair: Array in [[5, 4.0], [8, 9.0], [10, 14.0], [15, 32.0], [20, 56.0], [30, 126.0], [40, 224.0], [50, 350.0]]:
		assert_eq(Prestige.payout(pair[0], 1, 0), pair[1], "Stufe 1, %d Lampen" % pair[0])
	for pair: Array in [[5, 5.0], [8, 12.0], [10, 18.0], [15, 41.0], [20, 72.0], [30, 162.0], [40, 288.0], [50, 450.0]]:
		assert_eq(Prestige.payout(pair[0], 2, 0), pair[1], "Stufe 2, %d Lampen" % pair[0])

func test_step_and_deals_multiply_before_rounding() -> void:
	assert_eq(Prestige.payout(30, 0, 2), 203.0, "90 × 2,25 = 202,5")
	assert_eq(Prestige.payout(30, 2, 1), 243.0)
	assert_almost_eq(Prestige.step_bonus(2), 1.8, 1.0e-9)

func test_huge_numbers_stay_finite() -> void:
	assert_true(is_finite(Prestige.payout(1000000, 100000, 100000)))
	var prestige := _rich(Prestige.MAX_POINTS)
	prestige.book_run(_run(1000000, 3), false)
	assert_true(is_finite(prestige.points))

func test_only_the_very_first_run_has_a_minimum() -> void:
	assert_eq(Prestige.worth_of(_run(2, 2), false), 1.0)
	var prestige := Prestige.new()
	var receipt := prestige.book_run(_run(2, 2), false)
	assert_eq(receipt["total"], 4.0)
	assert_true(receipt["first"])
	receipt = prestige.book_run(_run(2, 2), false)
	assert_eq(receipt["total"], 1.0)
	assert_false(receipt["first"])
	assert_false(Prestige.new().book_run(_run(7, 2), false)["first"], "5 zahlt er schon selbst")
	receipt = Prestige.new().book_run(_run(9, 2), true)
	assert_eq(receipt["total"], 0.0, "aufgegeben gilt er nicht")
	assert_false(receipt["first"])

func test_giving_up_pays_from_the_first_boss_on() -> void:
	assert_eq(Prestige.worth_of(_run(40, 2), true), 0.0)
	assert_eq(Prestige.worth_of(_run(20, 3), true), 40.0)
	assert_eq(Prestige.worth_of(null, true), 0.0)
	assert_eq(Prestige.worth_of(GameRun.new_run(), false), 0.0, "ohne Etappe keine Lampe")

func test_a_run_is_booked_once() -> void:
	var prestige := Prestige.new()
	var run := _run(30, 9, 1, 1)
	var receipt := prestige.book_run(run, false)
	assert_eq([receipt["bits"], receipt["bosses"]], [30 * L, 3])
	assert_eq(receipt["step"], 1)
	assert_eq(receipt["deals"], 1)
	assert_eq(receipt["base"], 90.0)
	assert_almost_eq(float(receipt["step_bonus"]), 1.4, 1.0e-9)
	assert_eq(receipt["deal_bonus"], 1.5)
	assert_eq(receipt["total"], 189.0)
	assert_true(receipt["best"])
	assert_false(receipt["given_up"])
	assert_true(run.prestige_paid)
	assert_eq(prestige.points, receipt["total"])
	assert_eq(prestige.runs, 1)
	assert_eq(prestige.book_run(run, true), {})
	assert_eq(prestige.points, receipt["total"])
	assert_eq(prestige.runs, 1)
	assert_eq(prestige.book_run(null, false), {})

func test_best_is_kept_per_step() -> void:
	var prestige := Prestige.new()
	assert_true(prestige.book_run(_run(12, 3), false)["best"])
	assert_false(prestige.book_run(_run(12, 3), false)["best"], "gleich ist kein Rekord")
	assert_true(prestige.book_run(_run(5, 3, 1), false)["best"])
	assert_false(prestige.book_run(_run(4, 3), false)["best"])
	assert_eq(prestige.best, {0: 12 * L, 1: 5 * L})

func test_the_record_counts_every_bit() -> void:
	var prestige := Prestige.new()
	prestige.book_run(_run(12, 3), false)
	var run := _run(12, 3)
	run.bits += 1
	assert_true(prestige.book_run(run, false)["best"])
	assert_eq(prestige.record_of(0), {"bits": 12 * L + 1, "won": false})

func test_a_win_stands_before_every_loss() -> void:
	var prestige := Prestige.new()
	prestige.book_run(_run(70, 11), false)
	var receipt := prestige.book_run(_won(50), false)
	assert_eq([receipt["best"], receipt["step_best"], receipt["step_won"], receipt["won"]], [true, 50 * L, true, true], "ein Sieg mit weniger Bits")
	receipt = prestige.book_run(_run(90, 11), false)
	assert_eq([receipt["best"], receipt["step_best"], receipt["step_won"], receipt["won"]], [false, 50 * L, true, false], "keine Niederlage löst ihn ab")
	assert_false(prestige.book_run(_won(50), false)["best"], "gleich ist kein Rekord")
	receipt = prestige.book_run(_won(58), false)
	assert_eq([receipt["best"], receipt["step_best"], receipt["bosses"]], [true, 58 * L, Stage.QUARTERS])
	prestige.book_run(_run(12, 3, 1), false)
	assert_eq(prestige.records(), {0: {"bits": 58 * L, "won": true}, 1: {"bits": 12 * L, "won": false}})
	assert_eq(prestige.record_of(2), {"bits": 0, "won": false})

func test_a_win_is_booked_once() -> void:
	var prestige := Prestige.new()
	var run := _won(50)
	assert_true(prestige.book_run(run, false)["won"])
	assert_eq(prestige.book_run(run, true), {}, "auch nicht beim Schließen des Fensters")
	assert_eq([prestige.runs, prestige.wins], [1, {0: 50 * L}])

# --- Stufe --------------------------------------------------------------------

func test_a_step_opens_with_a_win() -> void:
	var prestige := Prestige.new()
	assert_eq(prestige.open_steps(), 0)
	prestige.book_run(_run(90, 11), false)
	assert_eq(prestige.open_steps(), 0, "nur der Sieg zählt, weder Bits noch Bosse")
	prestige.book_run(_won(50), false)
	assert_eq(prestige.open_steps(), 1)
	assert_false(prestige.choose_step(2))
	assert_false(prestige.choose_step(-1))
	assert_true(prestige.choose_step(1))
	assert_eq(prestige.step, 1)
	prestige.book_run(_won(51, 1), false)
	assert_eq(prestige.open_steps(), 2)
	assert_eq(prestige.step, 1, "die letzte Wahl bleibt")

# --- Kauf ---------------------------------------------------------------------------

func test_buying_takes_the_price_and_refunding_returns_it() -> void:
	var prestige := _rich(300.0)
	watch_signals(prestige)
	assert_true(prestige.buy(Upgrade.RESTOCK))
	assert_true(prestige.buy(Upgrade.RESTOCK))
	assert_true(prestige.buy(Upgrade.PROJECTOR))
	assert_eq(prestige.points, 185.0, "15 + 40 + 60")
	assert_eq(prestige.paid, {Upgrade.RESTOCK: 55.0, Upgrade.PROJECTOR: 60.0})
	assert_false(prestige.buy(Upgrade.PROJECTOR), "250 fehlen")
	assert_false(prestige.buy(Upgrade.RESTOCK), "schon fertig")
	assert_false(prestige.buy("fremd"))
	assert_signal_emit_count(prestige, "changed", 3)
	assert_eq(prestige.refund_all(), 115.0)
	assert_eq(prestige.points, 300.0)
	assert_eq(prestige.levels, {})
	assert_eq(prestige.refund_all(), 0.0)

func test_the_refund_is_what_was_paid_not_what_it_costs() -> void:
	var prestige := _rich(10.0)
	prestige.levels = {Upgrade.PROJECTOR: 1}
	prestige.paid = {Upgrade.PROJECTOR: 7.0}
	assert_true(prestige.save(PATH))
	assert_eq(Prestige.load_saved(PATH).refund_all(), 7.0)

func test_the_row_crit_waits_for_its_three() -> void:
	var prestige := _rich()
	var crit := Upgrade.row_crit(3)
	for id in Upgrade.needs(crit):
		assert_false(prestige.can_buy(crit))
		for i in 3:
			assert_true(prestige.buy(id))
	assert_true(prestige.buy(crit))

func test_a_start_set_needs_its_upgrade() -> void:
	var prestige := _rich()
	assert_false(prestige.choose_start_set(StartSet.EVEN))
	prestige.buy(Upgrade.START_SET)
	assert_false(prestige.choose_start_set("fremd"))
	assert_true(prestige.choose_start_set(StartSet.EVEN))
	assert_true(prestige.save(PATH))
	assert_eq(Prestige.load_saved(PATH).start_set, StartSet.EVEN)
	prestige.refund_all()
	assert_eq(prestige.start_set, StartSet.NORMAL)

# --- Datei --------------------------------------------------------------------------

func _filled() -> Prestige:
	var prestige := _rich(1.5e20)
	prestige.levels = {Upgrade.PROJECTOR: 2, Upgrade.STAMP_VALUE: 1}
	prestige.paid = {Upgrade.PROJECTOR: 310.0, Upgrade.STAMP_VALUE: 15.0}
	prestige.paths = {"charm:house_joker": 2, "essence:krypton": 1}
	prestige.promised = ["charm:house_joker"]
	prestige.best = {0: 33, 2: 12}
	prestige.wins = {0: 31}
	prestige.cleared = {0: true, 1: true}
	prestige.step = 2
	prestige.runs = 7
	return prestige

func test_a_state_survives_the_file() -> void:
	assert_true(_filled().save(PATH))
	assert_false(FileAccess.file_exists(_beside("tmp")))
	var read := Prestige.load_saved(PATH)
	assert_eq(read.points, 1.5e20)
	assert_eq(read.levels, {Upgrade.PROJECTOR: 2, Upgrade.STAMP_VALUE: 1})
	assert_eq(read.paid, {Upgrade.PROJECTOR: 310.0, Upgrade.STAMP_VALUE: 15.0})
	assert_eq(read.paths, {"charm:house_joker": 2, "essence:krypton": 1})
	assert_eq(read.promised, ["charm:house_joker"] as Array[String])
	assert_eq(read.best, {0: 33, 2: 12})
	assert_eq(read.wins, {0: 31})
	assert_eq(read.open_steps(), 2)
	assert_eq(read.step, 2)
	assert_eq(read.runs, 7)

## Version 1 kommt mit Punkten statt der alten Aufwertungen an, alles andere bleibt.
func test_wiping_leaves_the_state_of_the_first_start() -> void:
	var prestige := _filled()
	assert_true(prestige.save(PATH))
	watch_signals(prestige)
	prestige.wipe()
	assert_signal_emit_count(prestige, "changed", 1)
	var blank := Prestige.new()._config().encode_to_text()
	assert_eq(prestige._config().encode_to_text(), blank)
	assert_true(prestige.save(PATH))
	assert_eq(Prestige.load_saved(PATH)._config().encode_to_text(), blank, "auch auf der Platte")

func test_version_one_is_refunded_and_taken_over() -> void:
	_write(PATH, "[prestige]\nversion=1\npoints=20.0\nlevels={\"charm_mult\": 3, \"parts\": 1, \"stamps\": 99, \"projector\": 2}\n"
		+ "step=1\nbest={0: 33}\ncleared=[0]\nruns=9\n")
	var read := Prestige.load_saved(PATH)
	assert_eq(read.points, 20.0 + 48.0 + 5.0 + 321.0 + 550.0, "Stempel höchstens fünf")
	assert_eq(read.levels, {})
	assert_eq(read.refund_all(), 0.0)
	assert_eq([read.best, read.cleared, read.step, read.runs], [{}, {0: true}, 1, 9], "alte Bestwerte zählten Level, nicht Bits")
	assert_eq([read.wins, read.open_steps(), read.record_of(0)], [{}, 1, {"bits": 0, "won": false}], "ohne Siege, die freie Stufe bleibt")
	assert_true(read.save(PATH))
	assert_eq(Prestige.load_saved(PATH).points, 944.0, "nur einmal")

func test_version_two_keeps_everything_but_the_records() -> void:
	_write(PATH, "[prestige]\nversion=2\npoints=20.0\nlevels={\"projector\": 2}\npaid={\"projector\": 310.0}\n"
		+ "step=1\nbest={0: 58}\nwins={0: 58}\ncleared=[0]\nruns=9\n")
	var read := Prestige.load_saved(PATH)
	assert_eq([read.best, read.wins, read.records()], [{}, {}, {}])
	assert_eq([read.points, read.levels, read.open_steps(), read.step, read.runs], [20.0, {Upgrade.PROJECTOR: 2}, 1, 1, 9])

func test_no_file_is_an_empty_state() -> void:
	var read := Prestige.load_saved(PATH)
	assert_eq(read.points, 0.0)
	assert_eq(read.levels, {})
	assert_eq(read.open_steps(), 0)

func test_the_previous_state_is_the_backup() -> void:
	_rich(10.0).save(PATH)
	_rich(20.0).save(PATH)
	assert_eq(Prestige.load_saved(PATH).points, 20.0)
	assert_eq(Prestige.load_saved(_beside("bak")).points, 10.0)
	DirAccess.remove_absolute(PATH)
	assert_eq(Prestige.load_saved(PATH).points, 10.0, "ohne Datei gilt die Sicherung")

func test_a_broken_file_is_set_aside() -> void:
	_rich(10.0).save(PATH)
	_rich(20.0).save(PATH)
	_write(PATH, "[prestige]\nversion=1\npoints=§§§")
	assert_eq(Prestige.load_saved(PATH).points, 10.0)
	assert_engine_error("parse error")
	assert_false(FileAccess.file_exists(PATH))
	assert_true(FileAccess.get_file_as_string(_beside("defekt")).contains("§§§"))
	_write(PATH, "")
	assert_eq(Prestige.load_saved(PATH).points, 10.0, "leer ist auch kaputt")
	assert_true(FileAccess.get_file_as_string(_beside("defekt")).contains("§§§"), "die erste bleibt")
	assert_true(FileAccess.file_exists(_beside("defekt2")))

func test_a_truncated_file_counts_as_broken() -> void:
	_filled().save(PATH)
	var text := FileAccess.get_file_as_string(PATH)
	_write(PATH, text.substr(0, text.find("runs=")))
	assert_eq(Prestige.load_saved(PATH).points, 0.0)
	assert_true(FileAccess.file_exists(_beside("defekt")))

func test_saving_over_a_broken_file_keeps_it_and_the_backup() -> void:
	_rich(10.0).save(PATH)
	_rich(20.0).save(PATH)
	_write(PATH, "kaputt")
	assert_true(_rich(30.0).save(PATH))
	assert_eq(Prestige.load_saved(PATH).points, 30.0)
	assert_eq(Prestige.load_saved(_beside("bak")).points, 10.0)
	assert_eq(FileAccess.get_file_as_string(_beside("defekt")), "kaputt")

func test_everything_read_is_checked() -> void:
	_write(PATH, "[prestige]\nversion=3\npoints=nan\nlevels={\"projector\": 99, \"restock\": -3, \"fremd\": 4, \"insurance\": \"viel\"}\n"
		+ "paid={\"projector\": inf, \"restock\": 9.0, \"fremd\": 5.0}\nstart_set=\"even\"\n"
		+ "paths={\"charm:house_joker\": 99, \"charm:fremd\": 2, \"part:relay\": -1, 4: 1}\npromised=[\"charm:fremd\", 3, \"part:relay\", \"part:relay\"]\n"
		+ "choice_seed=\"x\"\nremixed=5\nchoice_level=-3\nchoice_points=nan\n"
		+ "step=50\nbest={0: 12, -1: 5, \"x\": 3, 1: inf, 2: \"y\"}\nwins={0: 51, -1: 5, \"x\": 3, 1: 0, 2: nan, 3: \"y\"}\ncleared=[0, -4, \"z\", 1.5]\nruns=-2\n")
	var read := Prestige.load_saved(PATH)
	assert_eq(read.points, 0.0)
	assert_eq(read.levels, {Upgrade.PROJECTOR: 3})
	assert_eq(read.paid.keys(), [Upgrade.PROJECTOR])
	assert_eq(read.start_set, StartSet.NORMAL, "nicht gekauft")
	assert_eq(read.paths, {"charm:house_joker": 4})
	assert_eq(read.promised, ["part:relay"] as Array[String])
	assert_eq([read.choice_seed, read.remixed, read.choice_level, read.choice_points], [0, false, 0, 0.0])
	assert_eq(read.step, 1, "höchstens die offene Stufe")
	assert_eq(read.best[0], 12)
	assert_false(read.best.has(-1) or read.best.has("x") or read.best.has(2))
	assert_eq(read.wins, {0: 51})
	assert_eq(read.cleared, {0: true})
	assert_eq(read.runs, 0)
	assert_true(is_finite(read.refund_all()))
	for version in [1, 2, 3]:
		_write(PATH, "[prestige]\nversion=%d\npoints=inf\nlevels=[1]\npaid=2\npaths=[]\nchoices={}\npromised=1\nbest=3\nwins=[2]\ncleared=\"a\"\nruns=1\n" % version)
		read = Prestige.load_saved(PATH)
		assert_true(is_finite(read.points))
		assert_eq(read.levels, {})
		assert_eq(read.choices_open(), 0)

func _entry(key: String, from: int, to: int) -> Dictionary:
	return {"key": key, "role": RunChoices.HELPER, "hands": 4, "share": 0.5, "from": from, "to": to}

func test_malformed_choices_are_dropped() -> void:
	var saved := _rich()
	saved.paths = {"charm:ladybug": 2, "charm:horseshoe": 4}
	saved.choices = [
		{"cards": [_entry("charm:fremd", 0, 1), _entry("charm:ladybug", 0, 2)], "done": 1, "spare": []},
		{"cards": [_entry("charm:fremd", 0, 1)], "done": 0, "spare": []},
		{"cards": [_entry("charm:ladybug", 0, 9), _entry("charm:horseshoe", 3, 4), {"key": 3}, 7], "done": -1, "spare": "x"},
		{"cards": [_entry("charm:ladybug", 2, 3)], "done": 5},
		{"cards": "x", "done": -1},
		{"done": -1},
	]
	assert_true(saved.save(PATH))
	var read := Prestige.load_saved(PATH)
	assert_eq(read.choices.size(), 2)
	assert_eq(read.choices[0], {"cards": [_entry("charm:ladybug", 0, 2)], "done": 0, "spare": [], "mark": -1})
	assert_eq(read.choices[1], {"cards": [_entry("charm:ladybug", 2, 3)], "done": -1, "spare": [], "mark": -1}, "offen: immer der nächste Schritt")
	assert_eq(read.current_choice(), 1)

## Wege sind seit dem alten Katalog kürzer geworden: ein Zylinder auf Schritt 2 ist heute Meister.
func test_steps_of_an_older_catalogue_are_clamped() -> void:
	var saved := _rich()
	saved.paths = {"charm:top_hat": 2, "charm:eight_knot": 1, "charm:echo_chamber": 1, "charm:rabbits_foot": 2, "charm:anchor": 1}
	saved.promised = ["charm:anchor", "charm:top_hat"] as Array[String]
	saved.choices = [
		{"cards": [_entry("charm:top_hat", 2, 3), _entry("charm:anchor", 0, 2), _entry("charm:echo_chamber", 1, 2)], "done": -1,
			"spare": [_entry("charm:anchor", 0, 2), _entry("charm:pencil_stub", 0, 2)], "mark": 10},
		{"cards": [_entry("charm:anchor", 0, 2), _entry("charm:echo_chamber", 0, 1)], "done": 1, "spare": [], "mark": 30},
		{"cards": [_entry("charm:anchor", 0, 2)], "done": -1, "spare": [], "mark": 60}] as Array[Dictionary]
	assert_true(saved.save(PATH))
	var read := Prestige.load_saved(PATH)
	assert_eq(read.paths, {"charm:top_hat": 1, "charm:eight_knot": 1, "charm:echo_chamber": 1, "charm:rabbits_foot": 2})
	assert_true(ItemPath.mastered(read.paths, "charm:top_hat"))
	assert_eq(read.promised, ["charm:top_hat"] as Array[String])
	assert_eq(read.choices.size(), 2, "eine Wahl ohne gültige Karte entfällt")
	assert_eq(read.choices[0], {"cards": [_entry("charm:echo_chamber", 1, 2)], "done": -1, "spare": [_entry("charm:pencil_stub", 0, 1)], "mark": 10})
	assert_eq(read.choices[1], {"cards": [_entry("charm:echo_chamber", 0, 1)], "done": 0, "spare": [], "mark": 30})
	assert_true(read.take_choice(0))
	assert_eq(read.paths["charm:echo_chamber"], 2)
	assert_eq(RunChoiceView.state_of(read)["cards"], [])

## Eine neuere Fassung wird gelesen, soweit bekannt, aber nie überschrieben.
func test_a_newer_file_is_left_alone() -> void:
	var text := "[prestige]\nversion=4\npoints=77.0\nneu=5\n"
	_write(PATH, text)
	var read := Prestige.load_saved(PATH)
	assert_eq(read.points, 77.0)
	assert_false(read.save(PATH))
	assert_eq(FileAccess.get_file_as_string(PATH), text)
	assert_false(FileAccess.file_exists(_beside("bak")))

func test_a_failed_save_reports_it() -> void:
	assert_false(_rich().save("user://test_prestige_gibt_es_nicht/unit.cfg"))
