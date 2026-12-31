extends GutTest
## Tests der Bank-Entladung (Auszahlung der Etappe): die neue pit_hub_strip wird
## verlegt, bank_comet feuert zwei Halb-Kometen mit korrekter, achsenparalleler
## Route (Balken -> Grube -> Hub).

func _screen() -> TableScreen:
	var ts: TableScreen = add_child_autofree(TableScreen.new())
	# Layout wie im Spiel: Balken oben, Grube mittig, Hub unten.
	var pit := Rect2(Vector2(1840, 1350), Vector2(1000, 460))
	ts.place_stage_bars(pit, 1068.0)
	ts.place_combo_cluster(Vector2(700, 1500))
	ts.place_hub(Vector2(2340, 2500), Vector2(1068, 1250))
	ts.place_pit_window(pit, 60.0)
	ts.place_pit_counters(pit.grow(64.0))  # daran hängt die Gesamtzahl
	ts.link_score_strips()
	return ts

func test_pit_hub_strip_is_linked() -> void:
	var ts := _screen()
	assert_not_null(ts.pit_hub_strip)
	assert_true(ts.pit_hub_strip.strip_path.size() >= 2, "Bank-Leiste ist verlegt")

func test_pit_hub_strip_runs_pit_bottom_to_hub_top() -> void:
	var ts := _screen()
	var path := ts.pit_hub_strip.strip_path
	var pit_bottom := ts.pit_window.position.y + ts.pit_window.size.y
	var hub_top := ts.hub.position.y
	# Erste Kante an der Grube-Unterkante, letzte an der Hub-Oberkante.
	assert_almost_eq(path[0].y, pit_bottom, 1.0, "Start = Grube-Unterkante")
	assert_almost_eq(path[path.size() - 1].y, hub_top, 1.0, "Ende = Hub-Oberkante")

func test_bank_comet_returns_positive_travel_and_spawns_two_pulses() -> void:
	var ts := _screen()
	var before := _count_pulses(ts)
	var travel: float = ts.bank_comet(StageBarsView.SEGMENT_FILLS[1])
	assert_gt(travel, 0.0, "Laufzeit > 0")
	assert_eq(_count_pulses(ts) - before, 2, "zwei Halb-Kometen (links + rechts)")

func test_bank_route_is_axis_parallel() -> void:
	var ts := _screen()
	var path: PackedVector2Array = ts._bank_route(false)
	assert_true(path.size() >= 6, "mehrgliedrige Route")
	for i in path.size() - 1:
		var d := path[i + 1] - path[i]
		assert_true(is_zero_approx(d.x) or is_zero_approx(d.y),
			"Segment %d achsenparallel" % i)

func test_bank_route_touches_goal_bar_pit_and_hub() -> void:
	var ts := _screen()
	var left: PackedVector2Array = ts._bank_route(false)
	var right: PackedVector2Array = ts._bank_route(true)
	var gb := ts.bar_center(1)
	# Start am Zielbalken, Ende an der Hub-Oberkante.
	assert_almost_eq(left[0].x, gb.x, 1.0, "Start x = Zielbalken-Mitte")
	assert_almost_eq(left[0].y, gb.y, 1.0, "Start y = Zielbalken-Mitte")
	assert_almost_eq(left[left.size() - 1].y, ts.hub.position.y, 1.0, "Ende an Hub-Oberkante")
	# Linke Route berührt die linke Grubenkante, rechte die rechte.
	assert_almost_eq(_min_x(left), ts.pit_window.position.x, 1.0, "linke Route an linker Grubenkante")
	assert_almost_eq(_max_x(right), ts.pit_window.position.x + ts.pit_window.size.x, 1.0,
		"rechte Route an rechter Grubenkante")

## Jeder Balken schickt sein Licht von sich aus zum Hub.
func test_every_bar_banks_from_its_own_place() -> void:
	var ts := _screen()
	for i in Stage.BAR_COUNT:
		var path: PackedVector2Array = ts._bank_route(true, i)
		assert_almost_eq(path[0], ts.bar_center(i), Vector2.ONE)
		assert_gt(ts.bank_comet(Color.WHITE, i), 0.0)

## Der Weg der Punkte: aus der Grubenzahl achsenparallel in Balken i, die Laufzeit kommt zurück.
func test_the_assign_comet_runs_from_the_pit_into_bar_i() -> void:
	var ts := _screen()
	for i in Stage.BAR_COUNT:
		var path := ts.assign_route(i)
		assert_almost_eq(path[0], ts.pit_total.center(), Vector2.ONE)
		assert_almost_eq(path[path.size() - 1], ts.bar_center(i), Vector2.ONE)
		for k in path.size() - 1:
			var d := path[k + 1] - path[k]
			assert_true(is_zero_approx(d.x) or is_zero_approx(d.y), "Balken %d, Stück %d" % [i, k])
		var before := _count_pulses(ts)
		ts.ask_pit_total(StageText.pit_card({"phase": "bars"}, 270.0), 270.0)
		assert_true(ts.pit_total.visible)
		assert_gt(ts.assign_comet(i), 0.0)
		assert_eq(_count_pulses(ts) - before, 1)
		assert_false(ts.pit_total.visible, "die Zahl ist Licht geworden")

func test_without_bars_there_is_no_route() -> void:
	var ts: TableScreen = add_child_autofree(TableScreen.new())
	assert_eq(ts.assign_comet(0), 0.0)
	assert_eq(ts.bank_comet(Color.WHITE), 0.0)

func _count_pulses(ts: TableScreen) -> int:
	var n := 0
	for c in ts.get_children():
		if c is TracePulseView:
			n += 1
	return n

func _min_x(path: PackedVector2Array) -> float:
	var m := INF
	for p in path:
		m = minf(m, p.x)
	return m

func _max_x(path: PackedVector2Array) -> float:
	var m := -INF
	for p in path:
		m = maxf(m, p.x)
	return m
