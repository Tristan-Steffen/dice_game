extends GutTest
## Der BESTAND im Hub (LoadoutView): was der Spieler hat, solange er an der Theke auf einen Charm oder Patch zeigt.

const STAGE := Vector2(540, 720)

func _seat(data: Dictionary) -> LoadoutView:
	var view := LoadoutView.new()
	add_child_autofree(view)
	view.unit_px = 10.3
	view.size = STAGE
	view.seat(data)
	return view

func test_every_owned_charm_stands_with_its_effect() -> void:
	var run := GameRun.new_run()
	run.owned_charms.clear()
	for charm in Charm.all().slice(0, GameRun.MAX_PROJECTORS):
		run.owned_charms.append(charm)
	var view := _seat(LoadoutView.charms(run))
	assert_true(view.visible)
	assert_eq(view.card_rects().size(), GameRun.MAX_PROJECTORS)
	for charm in run.owned_charms:
		assert_string_contains(view.plain_text(), charm.display_name)
		if CharmWay.has(charm.id):
			assert_string_contains(view.plain_text(), "%s %s" % [charm.display_name, PathText.MASTER_OPEN + PathText.MASTER_OPEN])
	assert_lte(view.card_rects().back().end.y, STAGE.y + 0.5, "auch ein volles Dock paßt auf die Bühne")

## Der schlimmste Fall: zehn Meister mit den längsten Sätzen.
func test_ten_mastered_charms_with_long_texts_fit() -> void:
	var run := GameRun.new_run()
	for key in ItemPath.keys(ItemPath.CHARM):
		run.paths[key] = ItemPath.last(key)
	PathText.paths = run.paths
	var all := Charm.all().filter(func(charm: Charm) -> bool: return ItemPath.has(ItemPath.charm(charm.id)))
	all.sort_custom(func(a: Charm, b: Charm) -> bool: return PathText.plain_charm(a).length() > PathText.plain_charm(b).length())
	run.owned_charms.assign(all.slice(0, GameRun.MAX_PROJECTORS))
	var view := _seat(LoadoutView.charms(run))
	PathText.paths = {}
	assert_lte(view.card_rects().back().end.y, STAGE.y + 0.5)
	gut.p("Schrift %d" % view.font_px())
	assert_gt(view.font_px(), 11)

## Zehn Ausbauten mit den längsten Sätzen; der gemeinte Charm steht golden.
func test_ten_upgraded_charms_fit_and_the_meant_one_is_lit() -> void:
	var run := GameRun.new_run()
	var ways := CharmWay.CATALOG.keys()
	ways.sort_custom(func(a: String, b: String) -> bool: return CharmWay.text(a).length() > CharmWay.text(b).length())
	run.owned_charms.clear()
	for way: String in ways.slice(0, GameRun.MAX_PROJECTORS):
		run.owned_charms.append(Charm.with_way(way))
	var data := LoadoutView.charms(run, 3)
	assert_eq(data["cards"].map(func(c: Dictionary) -> bool: return c["lit"]).find(true), 3)
	assert_false(LoadoutView.charms(run)["cards"].any(func(c: Dictionary) -> bool: return c["lit"]), "sonst keiner")
	var view := _seat(data)
	assert_lte(view.card_rects().back().end.y, STAGE.y + 0.5)
	assert_string_contains(view.plain_text(), PathText.MASTER)
	assert_gt(view.font_px(), 11)

func test_an_empty_dock_says_so_and_nothing_hovered_hides_it() -> void:
	var run := GameRun.new_run()
	run.owned_charms.clear()
	var view := _seat(LoadoutView.charms(run))
	assert_string_contains(view.plain_text(), LoadoutView.CHARMS_EMPTY)
	view.seat({})
	assert_false(view.visible)

func test_expansions_show_rule_patches_and_the_meant_one() -> void:
	var run := GameRun.new_run()
	var ids: Array[String] = []
	for e in Expansion.all().slice(0, ExpansionRig.MAX_OWNED):
		ids.append(e.id)
		run.rig.add(e.id)
	var patch_id := Patch.ids_for(ids[1])[0]
	run.rig.install(Patch.make(patch_id))
	run.rig.install(Patch.make(patch_id))
	var data := LoadoutView.expansions(run, ids[1])
	assert_false(bool(data["cards"][0]["lit"]))
	assert_true(bool(data["cards"][1]["lit"]))
	assert_eq((data["cards"][1]["rows"] as Array).size(), 1, "gleiche Patches teilen eine Zeile")
	var view := _seat(data)
	assert_string_contains(view.plain_text(), Patch.name_of(patch_id) + " ×2")
	assert_string_contains(view.plain_text(), Expansion.name_of(ids[0]))
	assert_lte(view.card_rects().back().end.y, STAGE.y + 0.5)

func test_the_hub_swaps_its_stage_for_the_loadout_and_back() -> void:
	var hub := HubView.new()
	add_child_autofree(hub)
	hub.size = Vector2(1030, 1210)
	hub.layout()
	await wait_process_frames(2)
	var run := GameRun.new_run()
	hub.set_loadout(LoadoutView.charms(run), 500.0)
	assert_true(hub.loadout.visible)
	assert_eq(hub.home.veiled, true)
	assert_almost_eq(hub.loadout.size.x, 500.0, 0.01)
	assert_true(hub.money_label.is_visible_in_tree(), "das Geld bleibt stehen")
	hub.set_loadout({})
	assert_false(hub.loadout.visible)
	assert_eq(hub.home.veiled, false)
