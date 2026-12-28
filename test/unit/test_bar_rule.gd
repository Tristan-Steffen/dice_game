extends GutTest
## BarRule: Katalog, Stufen, Texte.

func test_five_groups_hold_the_whole_catalogue() -> void:
	assert_eq(BarRule.GROUPS.size(), 5)
	var seen := 0
	for group in BarRule.GROUPS:
		var ids := BarRule.ids_of(group)
		assert_gt(ids.size(), 0, group)
		seen += ids.size()
	assert_eq(seen, BarRule.all().size())
	assert_null(BarRule.make("gibt es nicht"))

func test_every_step_has_a_mark_and_one_sentence() -> void:
	for id in BarRule.ids():
		for step in BarRule.step_count(id):
			var rule := BarRule.make(id, step)
			assert_eq(rule.step, step)
			for text: String in [rule.display_name, rule.mark(), rule.text()]:
				assert_ne(text, "", id)
				assert_false(text.contains("{"), text)
			assert_true(rule.text().ends_with("."), rule.text())
			if rule.value() > 0:
				assert_string_contains(rule.mark(), str(rule.value()))

func test_the_steps_tighten_and_end() -> void:
	var want := {BarRule.FLAT: [8, 6, 4], BarRule.STEEP: [3, 4, 5], BarRule.NARROW: [5, 4, 3], BarRule.FULL_COUNT: [5, 6],
		BarRule.REGULAR: [1, 2, 3], BarRule.SWIFT: [2, 1, 0], BarRule.DARING: [1, 2]}
	for id: String in want:
		var rule := BarRule.make(id)
		var values := [rule.value()]
		while rule.can_tighten():
			var next := rule.tightened()
			assert_ne(next, rule, "die alte bleibt, wie sie ist")
			rule = next
			values.append(rule.value())
		assert_eq(values, want[id], id)
	for id in BarRule.ids():
		if not want.has(id):
			assert_false(BarRule.make(id).can_tighten(), id)

func test_the_marks_are_short() -> void:
	assert_eq(BarRule.make(BarRule.FLAT, 2).mark(), "≤ 4")
	assert_eq(BarRule.make(BarRule.STEEP).mark(), "≥ 3")
	assert_eq(BarRule.make(BarRule.TILTED_FLOOR).mark(), "ungerade")
	assert_eq(BarRule.make(BarRule.FRESH).mark(), "1. Einsatz")
	assert_eq(BarRule.make(BarRule.SWIFT, 1).text(), "Höchstens 1 Neuwurf.")
