extends GutTest
## Das LICHT der Pyramide: welche Bänder und Platten eine Quelle trifft, daß es Ebene für Ebene fällt und daß der harte
## Weg den Endzustand hinstellt.

var falls: ComboFallsView
var rows: Array[ComboRowView] = []

func before_each() -> void:
	rows.clear()
	for row in ComboRows.ROWS:
		var view := ComboRowView.new()
		add_child_autofree(view)
		view.setup(row)
		rows.append(view)
	falls = ComboFallsView.new()
	add_child_autofree(falls)
	falls.setup(rows)

func _light(key: String) -> float:
	return rows[ComboRows.row_of(key)].light(key)

func test_every_fall_has_its_band() -> void:
	var count := 0
	for from: String in ComboRows.FALLS:
		for to: String in ComboRows.FALLS[from]:
			count += 1
			assert_eq(falls.band(from, to), Vector2.ZERO, "%s → %s ruht dunkel" % [from, to])
	assert_eq(falls.band_count(), count)

func test_bands_fill_the_gap_between_their_plates_and_never_cross() -> void:
	var by_gap := {}
	for from: String in ComboRows.FALLS:
		for to: String in ComboRows.FALLS[from]:
			var q := ComboFallsView.span_of(from, to)
			var top := ComboRowView.plate_rect(ComboRows.home_of(from).x, ComboRows.home_of(from).y)
			var low := ComboRowView.plate_rect(ComboRows.home_of(to).x, ComboRows.home_of(to).y)
			assert_true(q[0] >= top.position.x and q[1] <= top.end.x, "%s: an seiner Kante" % from)
			assert_true(q[2] >= low.position.x and q[3] <= low.end.x, "%s: an seiner Kante" % to)
			assert_almost_eq(q[5] - q[4], ComboRowView.FALL, 0.001, "eine Ebene tief")
			by_gap.get_or_add(ComboRows.row_of(from), []).append(q)
	for gap: int in by_gap:
		var bands: Array = by_gap[gap]
		bands.sort_custom(func(a: PackedFloat32Array, b: PackedFloat32Array) -> bool: return a[0] < b[0])
		for i in range(1, bands.size()):
			assert_true(bands[i - 1][1] <= bands[i][0] and bands[i - 1][3] <= bands[i][2], "Ebene %d, Band %d" % [gap, i])

func test_the_hard_way_lights_the_whole_part_below() -> void:
	falls.seat(DiceScoring.FULL_HOUSE, ComboFallsView.ALL, ComboFallsView.FULL, true)
	var lit := ComboRows.lit_from(DiceScoring.FULL_HOUSE)
	for key in ComboRows.ORDER:
		assert_eq(falls.lit(key), lit.has(key), key)
		var want := 0.0 if not lit.has(key) else (1.0 if key == DiceScoring.FULL_HOUSE else ComboFallsView.BELOW)
		assert_almost_eq(_light(key), want, 0.001, key)
	for from: String in ComboRows.FALLS:
		for to: String in ComboRows.FALLS[from]:
			assert_eq(falls.band(from, to), Vector2.ONE if lit.has(from) and lit.has(to) else Vector2.ZERO)
	assert_false(falls.is_processing(), "nichts läuft mehr")

func test_the_light_falls_level_by_level() -> void:
	falls.seat(DiceScoring.SIX_KIND, 0)
	await wait_seconds(0.3)
	assert_almost_eq(_light(DiceScoring.SIX_KIND), 1.0, 0.001)
	assert_eq(_light(DiceScoring.FIVE_KIND), 0.0, "tiefer ist es noch nicht")
	falls.seat(DiceScoring.SIX_KIND)
	await wait_frames(3)
	assert_eq(_light(DiceScoring.TWO_KIND), 0.0, "das Ziel steht, der Weg läuft noch")
	assert_true(falls.lit(DiceScoring.TWO_KIND))
	await wait_seconds(1.6)
	for key in ComboRows.ORDER:
		assert_gt(_light(key), 0.0, key)

func test_the_light_goes_out_again() -> void:
	falls.seat(DiceScoring.SIX_KIND, ComboFallsView.ALL, ComboFallsView.SOFT, true)
	assert_almost_eq(_light(DiceScoring.SIX_KIND), ComboFallsView.SOFT, 0.001)
	falls.seat("")
	await wait_seconds(0.5)
	for key in ComboRows.ORDER:
		assert_eq(_light(key), 0.0, key)
		assert_eq(rows[ComboRows.row_of(key)].shade(key), 0.0)

func test_what_the_light_misses_steps_back() -> void:
	falls.seat(DiceScoring.TWO_KIND, ComboFallsView.ALL, ComboFallsView.FULL, true)
	assert_eq(rows[0].shade(DiceScoring.SIX_KIND), 1.0)
	assert_eq(rows[4].shade(DiceScoring.TWO_KIND), 0.0)
