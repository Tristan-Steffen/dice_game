extends GutTest
## Die Würfel-Vorlagen (DiceOffer.make_die): der Augen-Rahmen jeder Vorlage. Verkauft
## werden Würfel nicht mehr; die Vorlagen tragen Simulator und Debug-Würfel.

## Sucht eine Vorlage nach style_id (siehe DiceOffer.TEMPLATES).
func _template(style_id: String) -> Dictionary:
	for t in DiceOffer.TEMPLATES:
		if t["style_id"] == style_id:
			return t
	return {}

func _sample_die(style_id: String) -> DieDefinition:
	return DiceOffer.make_die(_template(style_id))

func test_every_template_makes_a_six_sided_special_die():
	for t: Dictionary in DiceOffer.TEMPLATES:
		var die := DiceOffer.make_die(t)
		assert_eq(die.faces.size(), 6)
		assert_eq(die.style_id, t["style_id"])
		assert_ne(die.style_id, "normal")
		assert_eq(die.essence_id, "", "eine Vorlage bringt keine Essenz")

func test_even_bundle_has_two_dice_with_only_even_faces():
	var t := _template("even")
	assert_eq(t["count"], 2, "Gerade Würfel bündelt zwei Würfel")
	var die := _sample_die("even")
	assert_not_null(die)
	for value in die.faces:
		assert_eq(value % 2, 0, "nur gerade Augen (2/4/6)")

func test_low_bundle_has_three_dice_all_below_three():
	var t := _template("low")
	assert_eq(t["count"], 3, "Niedrige Serie bündelt drei Würfel")
	var die := _sample_die("low")
	assert_not_null(die)
	for value in die.faces:
		assert_lt(value, 3, "alle Augen unter 3 (1/2)")

func test_power_die_is_a_single_high_value_die():
	var t := _template("power")
	assert_eq(t["count"], 1, "Kraftwürfel ist ein einzelner Würfel")
	var die := _sample_die("power")
	assert_not_null(die)
	for value in die.faces:
		assert_between(value, 3, 6, "nur hohe Augen (3..6)")

func test_pasch_die_has_at_least_three_equal_faces():
	var die := _sample_die("pasch")
	assert_not_null(die)
	var counts := {}
	for value in die.faces:
		counts[value] = counts.get(value, 0) + 1
	var best := 0
	for c in counts.values():
		best = maxi(best, c)
	assert_gte(best, 3, "mindestens drei gleiche Seiten (garantierter Pasch)")
