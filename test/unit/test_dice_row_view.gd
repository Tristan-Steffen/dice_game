extends GutTest
## Die gemeinsamen Würfel-Helfer (DiceRowView).

func test_eye_total_sums_faces():
	assert_eq(DiceRowView.eye_total(DieDefinition.standard()), 21)
	assert_eq(DiceRowView.eye_total(DieDefinition.fixed(4, "Vier")), 24)
