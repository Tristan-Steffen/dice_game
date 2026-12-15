extends GutTest
## Die HANDLUNGEN der Stationen (Plan docs/plan_stationen.md, Wellen 3 und 4): Vorschau,
## Ablehnungen, Kosten und die atomare Buchung über GameRun.station_book.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.owned_packs.clear()
	run.store_waiting.clear()
	run.pending_pack_choices.clear()
	run.active_side_bets.clear()
	run.money = 200
	run.energy = 5

func _stamp(shape: String, cell: Dictionary, charges := 1) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.of_offsets(BossStamp.SHAPES[shape], cell)
	pack.charges = charges
	pack.charges_max = charges
	var granted := run.grant_pack(pack)
	return granted

func _value(shape: String, value: int, charges := 1) -> Pack:
	return _stamp(shape, StampNet.value_cell(value), charges)

func _uids(packs: Array) -> Array:
	return packs.map(func(p: Pack) -> int: return p.pack_uid)

func _fill_store(count: int) -> void:
	for i in count:
		_value(BossStamp.PUNKT, 1)

# --- Ladestation ---------------------------------------------------------------------

func test_charger_adds_a_charge_for_two_energy() -> void:
	run.set_station(Station.CHARGER)
	var pack := _value(BossStamp.PAAR, 3, 1)
	var p := run.station_preview([pack.pack_uid])
	assert_true(bool(p["ok"]))
	assert_eq(int(p["energy"]), 2)
	var out := run.station_book([pack.pack_uid])
	assert_false(out.is_empty())
	assert_eq(run.energy, 3)
	assert_eq(run.pack_by_uid(pack.pack_uid).charges, 2)
	assert_eq(run.pack_by_uid(pack.pack_uid).charges_max, 2)
	assert_true(run.station_used_this_round)
	assert_true(run.pack_by_uid(pack.pack_uid).stamp.uniform())

func test_charger_refuses() -> void:
	run.set_station(Station.CHARGER)
	var full := _value(BossStamp.PUNKT, 2, 3)
	assert_eq(String(run.station_preview([full.pack_uid])["error"]), "max")
	var special := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	assert_eq(String(run.station_preview([special.pack_uid])["error"]), "sort")
	var soul := run.grant_pack(Pack.essence_card(Essence.all()[0].id))
	assert_eq(String(run.station_preview([soul.pack_uid])["error"]), "sort")
	var pack := _value(BossStamp.PUNKT, 2, 1)
	run.energy = 1
	assert_eq(String(run.station_preview([pack.pack_uid])["error"]), "energy")
	assert_true(run.station_book([pack.pack_uid]).is_empty(), "ungültig bucht nichts")
	assert_eq(run.energy, 1)
	assert_eq(pack.charges, 1)
	assert_eq(String(run.station_preview([])["error"]), "empty")

func test_once_per_round() -> void:
	run.set_station(Station.CHARGER)
	var a := _value(BossStamp.PUNKT, 2, 1)
	var b := _value(BossStamp.PUNKT, 2, 1)
	assert_false(run.station_book([a.pack_uid]).is_empty())
	assert_eq(String(run.station_preview([b.pack_uid])["error"]), "used")
	assert_true(run.station_book([b.pack_uid]).is_empty())
	run.station_used_this_round = false
	assert_true(bool(run.station_preview([b.pack_uid])["ok"]))

# --- Schredder -----------------------------------------------------------------------

func test_shredder_formula_and_cap() -> void:
	var p := Pack.number_pack()
	p.stamp = BossStamp.of_offsets(BossStamp.SHAPES[BossStamp.PUNKT], StampNet.value_cell(1))
	p.charges = 1
	assert_eq(GameRun.shred_energy(p), 1, "mindestens 1")
	p.stamp = BossStamp.of_offsets(BossStamp.SHAPES[BossStamp.T4], StampNet.value_cell(1))
	p.charges = 3
	assert_eq(GameRun.shred_energy(p), 4, "ceil(4 × 3 / 3)")
	p.stamp = BossStamp.of_offsets(BossStamp.SHAPES[BossStamp.LINIE3], StampNet.value_cell(1))
	p.charges = 2
	assert_eq(GameRun.shred_energy(p), 2, "ceil(6 / 3)")
	run.set_station(Station.SHREDDER)
	var big := _stamp(BossStamp.RING4, StampNet.value_cell(1), 3)
	run.energy = 0
	var preview := run.station_preview([big.pack_uid])
	assert_eq(int(preview["gain"]), run.energy_cap(), "gedeckelt")
	assert_eq(int(preview["money"]) + int(preview["energy"]), 0, "gratis")

func test_shredder_destroys_and_pays_energy() -> void:
	run.set_station(Station.SHREDDER)
	run.energy = 0
	var pack := _value(BossStamp.LINIE3, 2, 2)
	var out := run.station_book([pack.pack_uid])
	assert_eq(int(out["gain"]), 2)
	assert_eq(run.energy, 2)
	assert_null(run.pack_by_uid(pack.pack_uid))
	assert_eq(out["consumed"], [pack.pack_uid] as Array[int])

# --- Kopierer ------------------------------------------------------------------------

func test_copier_makes_a_one_charge_copy() -> void:
	run.set_station(Station.COPIER)
	var pack := _value(BossStamp.T4, 3, 3)
	var p := run.station_preview([pack.pack_uid])
	assert_eq(int(p["money"]), 12, "mittel")
	var out := run.station_book([pack.pack_uid])
	var copy: Pack = out["result"]
	assert_ne(copy.pack_uid, pack.pack_uid)
	assert_eq(copy.charges, 1)
	assert_eq(run.money, 188)
	assert_eq(run.pack_by_uid(pack.pack_uid).charges, 3, "Original bleibt")
	assert_eq(copy.stamp.base_offsets(), pack.stamp.base_offsets())
	copy.stamp.cells[0]["cell"]["value"] = 99
	assert_eq(int(pack.stamp.cell_at(0)["value"]), 3, "tiefe Kopie")

func test_copier_prices_and_refusals() -> void:
	run.set_station(Station.COPIER)
	assert_eq(int(run.station_preview([_value(BossStamp.PAAR, 1).pack_uid])["money"]), 6)
	assert_eq(int(run.station_preview([_value(BossStamp.LINIE4, 1).pack_uid])["money"]), 20)
	var special := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	assert_true(bool(run.station_preview([special.pack_uid])["ok"]), "Sonder erlaubt")
	var soul := run.grant_pack(Pack.essence_card(Essence.all()[0].id))
	assert_eq(String(run.station_preview([soul.pack_uid])["error"]), "sort")
	run.money = 5
	assert_eq(String(run.station_preview([special.pack_uid])["error"]), "money")
	run.money = 100
	_fill_store(run.store_free())
	assert_eq(String(run.station_preview([special.pack_uid])["error"]), "store")
	assert_true(run.owned_packs.size() <= GameRun.STORE_CAPACITY)

# --- Wandler -------------------------------------------------------------------------

func test_converter_rolls_then_picks() -> void:
	run.set_station(Station.CONVERTER)
	var pack := _value(BossStamp.PAAR, 4, 2)
	assert_eq(int(run.station_preview([pack.pack_uid])["energy"]), 1)
	var roll := run.station_book([pack.pack_uid])
	assert_eq(run.energy, 4, "1 Energie beim Würfeln")
	assert_true(run.station_used_this_round, "zählt beim Würfeln")
	var options: Array = roll["options"]
	assert_eq(options.size(), 3)
	for o: Dictionary in options:
		assert_eq(StampNet.kind_of(o), StampNet.KIND_VALUE)
		assert_ne(int(o["value"]), 4)
	assert_eq(String(run.station_preview([pack.pack_uid])["error"]), "pick")
	var out := run.station_book([pack.pack_uid], {"option": 1})
	var after: Pack = out["result"]
	assert_eq(int(after.stamp.cell_at(0)["value"]), int(options[1]["value"]))
	assert_true(after.stamp.uniform())
	assert_eq(after.charges, 2)
	assert_eq(after.stamp.base_offsets(), pack.stamp.base_offsets())
	assert_eq(run.energy, 4, "wählen ist frei")
	assert_true(run.station_options.is_empty())

func test_converter_material_and_rune_options() -> void:
	run.set_station(Station.CONVERTER)
	var mat := DieMaterial.all()[0].id
	var pack := _stamp(BossStamp.PAAR, StampNet.material_cell(mat))
	var options: Array = run.station_book([pack.pack_uid])["options"]
	assert_eq(options.size(), 3)
	for o: Dictionary in options:
		assert_eq(StampNet.kind_of(o), StampNet.KIND_MATERIAL)
		assert_ne(String(o["id"]), mat)
	run.station_used_this_round = false
	run.clear_station_options()
	var rune := Rune.all()[0].id
	var r := _stamp(BossStamp.PUNKT, StampNet.rune_cell(rune))
	var rune_options: Array = run.station_book([r.pack_uid])["options"]
	assert_eq(rune_options.size(), 2, "die beiden anderen Runen")
	for o: Dictionary in rune_options:
		assert_ne(String(o["id"]), rune)

func test_round_start_clears_converter_options() -> void:
	run.set_station(Station.CONVERTER)
	var pack := _value(BossStamp.PUNKT, 3)
	run.station_book([pack.pack_uid])
	assert_false(run.station_options.is_empty())
	run.apply_round_start_charms()
	assert_true(run.station_options.is_empty())

# --- Verschmelzer --------------------------------------------------------------------

func test_fuser_three_small_numbers_make_a_middle() -> void:
	run.set_station(Station.FUSER)
	var a := _value(BossStamp.PAAR, 2, 1)
	var b := _value(BossStamp.PUNKT, 3, 3)
	var c := _value(BossStamp.LINIE3, 1, 2)
	var uids := _uids([a, b, c])
	assert_true(bool(run.station_preview(uids)["ok"]))
	var out := run.station_book(uids)
	var fused: Pack = out["result"]
	assert_eq(fused.stamp.klass(), BossStamp.CLASS_MITTEL)
	assert_eq(fused.charges, 3)
	assert_true(fused.stamp.uniform())
	assert_eq(int(fused.stamp.cell_at(0)["value"]), BossStamp.card_value(4 + 3 + 3, fused.stamp.size()))
	assert_eq(run.owned_packs.size(), 1)
	assert_not_null(run.pack_by_uid(fused.pack_uid))

func test_fuser_material_takes_the_first_and_big_stays_big() -> void:
	run.set_station(Station.FUSER)
	var mats := DieMaterial.all()
	var a := _stamp(BossStamp.LINIE4, StampNet.material_cell(mats[1].id))
	var b := _stamp(BossStamp.PUNKT, StampNet.material_cell(mats[2].id))
	var c := _stamp(BossStamp.PUNKT, StampNet.material_cell(mats[3].id))
	var fused: Pack = run.station_book(_uids([a, b, c]))["result"]
	assert_eq(fused.stamp.klass(), BossStamp.CLASS_GROSS)
	assert_eq(String(fused.stamp.cell_at(0)["id"]), mats[1].id)

func test_fuser_refusals() -> void:
	run.set_station(Station.FUSER)
	var a := _value(BossStamp.PUNKT, 1)
	var b := _value(BossStamp.PUNKT, 1)
	assert_eq(String(run.station_preview(_uids([a, b]) + [-1])["error"]), "empty")
	var m := _stamp(BossStamp.PUNKT, StampNet.material_cell(DieMaterial.all()[0].id))
	assert_eq(String(run.station_preview(_uids([a, b, m]))["error"]), "mixed")
	var special := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	assert_eq(String(run.station_preview(_uids([a, b, special]))["error"]), "sort")

# --- Umpräger ------------------------------------------------------------------------

func test_reshaper_moves_the_effect_onto_the_form() -> void:
	run.set_station(Station.RESHAPER)
	var donor := _value(BossStamp.LINIE3, 4, 1)
	var form := _value(BossStamp.PAAR, 1, 3)
	var p := run.station_preview(_uids([donor, form]))
	assert_eq(int(p["money"]), 4, "(2 Zellen)²")
	var after: Pack = run.station_book(_uids([donor, form]))["result"]
	assert_eq(after.pack_uid, form.pack_uid)
	assert_eq(int(after.stamp.cell_at(0)["value"]), 6, "Budget 12 / 2 Zellen")
	assert_eq(after.charges, 3, "die Form behält ihre Ladungen")
	assert_null(run.pack_by_uid(donor.pack_uid), "der Spender ist verbraucht")
	assert_true(after.stamp.uniform())

func test_reshaper_material_passes_and_price_caps() -> void:
	run.set_station(Station.RESHAPER)
	var mat := DieMaterial.all()[2].id
	var donor := _stamp(BossStamp.PUNKT, StampNet.material_cell(mat))
	var form := _value(BossStamp.RING4, 1)
	assert_eq(int(run.station_preview(_uids([donor, form]))["money"]), 64)
	var after: Pack = run.station_book(_uids([donor, form]))["result"]
	assert_eq(String(after.stamp.cell_at(0)["id"]), mat)
	assert_eq(after.stamp.size(), 12)

func test_reshaper_refuses_special_donor_and_form() -> void:
	run.set_station(Station.RESHAPER)
	var special := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	var plain := _value(BossStamp.PAAR, 2)
	assert_eq(String(run.station_preview(_uids([special, plain]))["error"]), "donor")
	assert_eq(String(run.station_preview(_uids([plain, special]))["error"]), "form")
	var soul := run.grant_pack(Pack.essence_card(Essence.all()[0].id))
	assert_eq(String(run.station_preview(_uids([plain, soul]))["error"]), "form")

# --- Formfräse -----------------------------------------------------------------------

func test_mill_adds_and_removes_a_cell() -> void:
	run.set_station(Station.MILL)
	var pack := _value(BossStamp.PAAR, 3, 2)
	assert_eq(String(run.station_preview([pack.pack_uid])["error"]), "cell")
	var spot: Vector2i = pack.stamp.add_spots()[0]
	var p := run.station_preview([pack.pack_uid], {"cell": spot, "add": true})
	assert_eq(int(p["money"]), 9, "(3 Zellen)²")
	var after: Pack = run.station_book([pack.pack_uid], {"cell": spot, "add": true})["result"]
	assert_eq(after.stamp.size(), 3)
	assert_eq(int(after.stamp.cell_at(0)["value"]), 2, "Budget 6 bleibt, neu verteilt")
	assert_eq(after.charges, 2)
	assert_eq(Pack.stamp_line(after).is_empty(), false)
	run.station_used_this_round = false
	var cut: Vector2i = after.stamp.remove_spots()[0]
	var p2 := run.station_preview([after.pack_uid], {"cell": cut, "add": false})
	assert_eq(int(p2["money"]), 0, "abnehmen ist frei")
	var smaller: Pack = run.station_book([after.pack_uid], {"cell": cut, "add": false})["result"]
	assert_eq(smaller.stamp.size(), 2)
	assert_eq(int(smaller.stamp.cell_at(0)["value"]), 3)

func test_mill_never_removes_the_last_cell_or_disconnects() -> void:
	var single := BossStamp.of_offsets(BossStamp.SHAPES[BossStamp.PUNKT], StampNet.value_cell(1))
	assert_true(single.remove_spots().is_empty())
	var line := BossStamp.of_offsets(BossStamp.SHAPES[BossStamp.LINIE3], StampNet.value_cell(1))
	assert_false(line.remove_spots().has(Vector2i(1, 0)), "die Mitte trennt")
	for shape: String in BossStamp.SHAPES:
		var stamp := BossStamp.of_offsets(BossStamp.SHAPES[shape], StampNet.value_cell(1))
		for cut in stamp.remove_spots():
			var rest: Array = stamp.base_offsets()
			rest.erase(cut)
			assert_true(BossStamp.connected(rest), shape)
		for add in stamp.add_spots():
			var more: Array = stamp.base_offsets()
			more.append(add)
			assert_true(BossStamp.connected(more), shape)
			var box := BossStamp.box_of(more)
			assert_true(box.x <= 4 and box.y <= 4, shape)

func test_mill_custom_shape_tolerated() -> void:
	run.set_station(Station.MILL)
	var pack := _value(BossStamp.T4, 2)
	var spot := Vector2i(0, 1)
	assert_true(pack.stamp.add_spots().has(spot))
	var after: Pack = run.station_book([pack.pack_uid], {"cell": spot, "add": true})["result"]
	assert_ne(Pack.stamp_line(after), "")
	assert_true(after.stamp.klass() in BossStamp.CLASS_ORDER)

func test_mill_refuses_special() -> void:
	run.set_station(Station.MILL)
	var special := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	assert_eq(String(run.station_preview([special.pack_uid], {"cell": Vector2i(1, 0)})["error"]), "sort")
