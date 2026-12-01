extends GutTest

## Jede Einheit hat ihren Platz, und die Summe der Einheiten ist der Gewinn.
func test_the_trays_carry_their_amount_as_units():
	var money := BetRewardBody.money(68)
	add_child_autofree(money)
	assert_eq(money.unit_count(), ChipStackView.split_greedy(68).size(), "je Chip eine Einheit")
	assert_eq(money.left(), 68)
	var energy := BetRewardBody.energy(3)
	add_child_autofree(energy)
	assert_eq(energy.unit_count(), 3)
	var luck := BetRewardBody.luck(5)
	add_child_autofree(luck)
	assert_eq(luck.unit_count(), 5)
	for tray: BetRewardBody in [money, energy, luck]:
		assert_almost_eq(tray.span.x, BetRewardBody.TRAY.x, 0.001, "das Tablett füllt den Plot")

## Das Digitalisieren leert das Tablett: die Anzeige steht auf 0, nichts leuchtet mehr.
func test_discharge_empties_the_tray():
	for tray: BetRewardBody in [BetRewardBody.money(23), BetRewardBody.energy(6), BetRewardBody.luck(2)]:
		add_child_autofree(tray)
		var time := tray.discharge()
		assert_gt(time, 0.0, "%s braucht Zeit" % tray.name)
		assert_lte(time, BetRewardBody.DRAIN_SPAN + 0.6, "aber nicht zu lange")
		await wait_seconds(time + 0.1)
		assert_eq(tray.left(), 0, "%s ist leer" % tray.name)
		assert_eq(tray._amount.text.right(1), "0", "die Anzeige steht auf 0")
		for unit: Dictionary in tray._units:
			if unit["move"] != null:
				assert_false((unit["move"] as Node3D).visible, "der Chip ist im Wandler")
			for node: Node3D in unit["lights"]:
				assert_false(node.visible, "das Licht ist aus")
		assert_eq(tray.discharge(), 0.0, "ein zweites Mal geschieht nichts")


## Karte und Modul stehen IN ihrem Sockel: die Mulde faßt die Hülle, oben ragt nur ein Teil.
func test_single_items_sit_in_their_seat():
	var card := Pack.tiered(Pack.by_type(Pack.TYPE_MATERIAL), Pack.TIER_KOLOSSAL, null)
	var trays: Array[BetRewardBody] = [
		BetRewardBody.card(card, Pack.shelf_of(card), Color.WHITE, 3.2, card.display_name),
		BetRewardBody.module(ComboPart.all()[0])]
	for tray in trays:
		add_child_autofree(tray)
		assert_eq(tray.unit_count(), 1, "%s trägt ein Stück" % tray.name)
		var item: Node3D = tray._units[0]["move"]
		var box := BetRewardBody.item_bounds(item)
		box.position += item.position
		assert_lt(box.position.y, BetRewardBody.DECK, "%s steckt im Deck" % tray.name)
		assert_lte(box.end.y, BetRewardBody.DECK + 1.15, "%s ragt höchstens zur Hälfte heraus" % tray.name)
		assert_lte(absf(box.position.x) , BetRewardBody.TRAY.x * 0.5, "%s bleibt im Tablett (quer)" % tray.name)
		assert_gte(box.position.z, BetRewardBody.ITEM_STORE_Z.x - 0.05, "%s liegt im Speicher" % tray.name)
		assert_lte(box.end.z, BetRewardBody.ITEM_STORE_Z.y + 0.05, "%s reicht nicht in den Wandler" % tray.name)
		var time := tray.discharge()
		await wait_seconds(time + 0.1)
		assert_false(item.visible, "%s ist digitalisiert" % tray.name)
