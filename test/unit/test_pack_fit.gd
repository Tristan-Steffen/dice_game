extends GutTest
## PackFit: was die Optionen eines Pakets für DIESEN Lauf bedeuten.

func test_acetylene_counts_all_modules() -> void:
	var run := GameRun.new_run()
	var card := Pack.essence_card(Essence.ACETYLENE)
	assert_eq(PackFit.note(run, card), "Noch kein Modul gesteckt")
	for home: Vector2i in [Vector2i(0, 0), Vector2i(4, 1), Vector2i(4, 3)]:
		run.combo_parts[home.x] = run.parts_of(home.x)
		run.combo_parts[home.x][home.y] = ComboPart.relay()
	assert_eq(PackFit.note(run, card), "Trifft das Licht alle: +30 Basis")

func test_materials_count_their_faces() -> void:
	var run := GameRun.new_run()
	var card := Pack.material_stamp_pack(DieMaterial.GOLD, 1)
	assert_eq(PackFit.note(run, card), "Liegt noch auf keiner Seite")
	run.owned_pool[0].materials[0] = DieMaterial.GOLD
	assert_eq(PackFit.note(run, card), "Liegt schon auf 1 Seite")
	run.owned_pool[0].materials[1] = DieMaterial.GOLD
	run.owned_pool[1].materials[1] = DieMaterial.GOLD
	assert_eq(PackFit.note(run, card), "Liegt schon auf 3 Seiten")
	assert_eq(PackFit.note(run, Pack.essence_card(Essence.CYANIDE)), "Bester Würfel: 2 Gold-Seiten")

func test_essences_name_their_twins_and_the_bare_dice() -> void:
	var run := GameRun.new_run()
	run.money = 999
	var neon := Pack.essence_card(Essence.NEON)
	assert_eq(PackFit.note(run, neon), "")
	run.owned_pool[0].essence_id = Essence.NEON
	run.owned_pool[1].essence_id = Essence.NEON
	assert_eq(PackFit.note(run, neon), "Schon in 2 Würfeln")
	assert_eq(PackFit.note(run, Pack.essence_card(Essence.SOLAR_WIND)), "Bester Block: 2 mit Essenz")
	var choice := run.purchase_card_pack(CardPack.make(CardPack.SORT_SOUL), 1)
	assert_eq(PackFit.stock(run, choice), "%d von %d Würfeln tragen noch keine Essenz." % [run.owned_pool.size() - 2, run.owned_pool.size()])
	assert_eq(PackFit.notes(run, choice).size(), choice.option_count())
	assert_eq(PackFit.stock(run, run.purchase_card_pack(CardPack.make(CardPack.SORT_NUMBER), 1)), "")
