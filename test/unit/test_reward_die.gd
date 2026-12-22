extends GutTest
## Der garantierte Essenz-Zug (Boss-Prämie ohne gezeigte Essenz): Unikat-Sperre und
## Schwarzmarkt-Sperre gelten weiter.

func test_an_owned_unique_is_never_offered_again() -> void:
	# Die Garantie hebelt den Unikat-Ausschluss nicht aus - sie überspringt nur
	# den Chancen-Wurf.
	var unique_id := ""
	for essence in Essence.all():
		if essence.unique and not essence.secret:
			unique_id = essence.id
			break
	assert_ne(unique_id, "", "es gibt handelbare Unikate")
	var owned: Array[String] = [unique_id]
	for _i in 300:
		assert_ne(DiceOffer.roll_essence(owned, true, true), unique_id,
			"ein besessenes Unikat fällt nicht noch einmal")

func test_the_guarantee_never_offers_a_secret_soul() -> void:
	for _i in 80:
		var essence := Essence.by_id(DiceOffer.roll_essence([], true, true))
		assert_false(essence != null and essence.secret,
			"Schwarzmarkt-Essenzen liegen nie im normalen Handel")

func test_the_guarantee_falls_back_rather_than_leaving_a_die_soulless() -> void:
	# Alle Unikate bereits im Besitz: es muss trotzdem eine Essenz herauskommen.
	var owned: Array[String] = []
	for essence in Essence.all():
		if essence.unique:
			owned.append(essence.id)
	for _i in 40:
		assert_ne(DiceOffer.roll_essence(owned, true, true), "", "lieber ein Nicht-Unikat als gar keine Essenz")
