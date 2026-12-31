extends SceneTree
## Sichtprobe der Prestige-Karte, der Ende-Karte, des Menüs mit AUFGEBEN und der Angebots-Seite, mit erfundenen Ständen.
## Die Szene liest user://: APPDATA vorher auf einen leeren Ordner setzen, sonst sind es die Dateien des Spielers. Aufruf:
##   APPDATA=<leer> Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1500 --script tools/godot_prestige_probe.gd
## Bilder: E:/Generated Images/Fumble/Prestige/

const OUT := "E:/Generated Images/Fumble/Prestige/"

var game: Node
var hub: HubView
var title: TitleView
var offer_view: OfferView

func _initialize() -> void:
	Prestige.ENABLED = true  # vor dem Bau: die Karten des Titels stehen danach fest
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _shot(name: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("PROBE bild ", name)

func _prestige(points: float, levels := {}, open := 0, step := 0) -> Prestige:
	var prestige := Prestige.new()
	prestige.points = points
	prestige.levels = levels
	for s in open:
		prestige.cleared[s] = true
		prestige.best[s] = 43 - s * 9
	prestige.step = step
	prestige.start_set = StartSet.EVEN if prestige.level_of(Upgrade.START_SET) > 0 else StartSet.NORMAL
	return prestige

func _payout(level: int, step: int, deals: int, more := {}) -> Dictionary:
	var out := {"level": level, "step": step, "deals": deals, "base": Prestige.level_worth(level), "step_bonus": Prestige.step_bonus(step),
		"deal_bonus": Prestige.deal_bonus(deals), "total": Prestige.payout(level, step, deals), "best": false, "given_up": false, "first": false, "choices": 0}
	out.merge(more, true)
	return out

func _card(id: String, gives: String, takes := "", more := {}) -> Dictionary:
	var out := {"id": id, "gives": gives, "takes": takes, "essence": "", "needs_charm": false, "needs_block": false, "pack": null}
	out.merge(more, true)
	return out

## Zeigt auf eine Stelle der Seite, wie es ein weitergereichtes Ereignis täte.
func _point(page: Control, at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = page.get_global_rect().position + at
	motion.global_position = motion.position
	(game.get("table_screen") as TableScreen).push_input(motion)

func _play() -> void:
	await create_timer(2.0).timeout
	hub = (game.get("table_screen") as TableScreen).hub
	title = game.get("title_view")
	await _prestige_cards()
	await _end_cards()
	await _menu()
	await _offers()
	print("PROBE fertig")
	quit()

func _prestige_cards() -> void:
	title.show_prestige()
	var view := title.prestige_view
	view.set_state(PrestigeView.state_of(_prestige(6.0)))
	await _shot("1_prestige_arm")
	var full := {}
	for id in Upgrade.ids():
		full[id] = Upgrade.max_level(id)
	view.set_state(PrestigeView.state_of(_prestige(18460.0, full, 3, 1)))
	_point(view, (PrestigeView.plan_of(view.size)["rows"][0] as Rect2).get_center())
	await _shot("2_prestige_reich")
	var some := {Upgrade.PROJECTOR: 1, Upgrade.STAMP_VALUE: 1, Upgrade.START_SET: 1}
	for key in ComboRows.keys_of(3):
		some[Upgrade.combo(key)] = 3
	view.set_state(PrestigeView.state_of(_prestige(237.0, some, 2, 2)))
	for tab in PrestigeView.TABS:
		view.show_tab(tab)
		await _shot("2_prestige_" + tab)
	_point(view, (PrestigeView.plan_of(view.size)["steps"] as Rect2).get_center())
	await _shot("3_prestige_startkosten")

func _end_cards() -> void:
	var run: GameRun = game.get("run")
	var state := run.stage_state()
	state["lost_reason"] = Stage.LOST_NO_GOAL
	title.show_game_over(state, 184200.0, _payout(29, 0, 0))
	await _shot("4_ende_schlicht")
	title.show_game_over(state, 9.4e9, _payout(43, 2, 2, {"best": true}))
	await _shot("5_ende_mit_boni")
	title.show_game_over(state, 640.0, _payout(2, 0, 0, {"total": Prestige.FIRST_PAYOUT, "first": true}))
	await _shot("6_ende_mindestens")
	title.show_game_over(state, 640.0, _payout(4, 0, 0, {"total": 0.0, "given_up": true}))
	await _shot("7_ende_aufgegeben")
	title.clear_game_over()

func _menu() -> void:
	title.set_resumable(true)
	title.set_give_up(true, 38.0)
	title.show_card(TitleView.Card.MENU)
	await _shot("8_menue_aufgeben")
	title.give_up_button.pressed.emit()
	await _shot("9_aufgeben_rueckfrage")
	title.set_give_up(true, 0.0)
	await _shot("10_aufgeben_ohne_ziel")

func _offers() -> void:
	offer_view = OfferView.new()
	offer_view.visible = false
	hub.attach_panel(offer_view)
	hub.fade_page_in(offer_view)
	(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.HUB)
	await create_timer(1.6).timeout
	var stamp := Pack.new()
	stamp.display_name = "Gold"
	stamp.description = "Kritet beim Werten"
	var context := {"blocks": [true, true, false, true, true]}
	offer_view.set_offer({"kind": RunOffer.AHEAD, "lead": 8, "shift": 4, "goal": 20, "goal_after": 24, "cards": [
		_card(RunOffer.ESSENCE, "Legendäre Essenz: Quintessenz", "", {"essence": Essence.QUINTESSENCE}),
		_card(RunOffer.PROJECTOR, "1 Projektor"), _card(RunOffer.PRESTIGE, "Prestige ×1,5")]}, context)
	_point(offer_view, (OfferView.plan_of(offer_view.size, 3, true)["cards"][0] as Rect2).get_center())
	await _shot("11_angebot_vorsprung")
	offer_view.set_offer({"kind": RunOffer.ON_TRACK, "lead": 3, "shift": 0, "goal": 20, "goal_after": 20, "cards": [
		_card(RunOffer.SWAP_PROJECTOR_ESSENCE, "Legendäre Essenz: Gammablitz", "1 Projektor", {"essence": Essence.GAMMA_BURST, "needs_charm": true}),
		_card(RunOffer.SWAP_BLOCK_PROJECTOR, "1 Projektor", "1 Block", {"needs_block": true}),
		_card(RunOffer.SWAP_ENERGY_STAMP, "Legendärer Material-Stempel", "Die ganze Energie (14)", {"pack": stamp})]}, context)
	await _shot("12_angebot_im_plan")
	offer_view.set_offer({"kind": RunOffer.BEHIND, "lead": -4, "shift": -3, "goal": 20, "goal_after": 17, "cards": [
		_card(RunOffer.RELIEF_PROJECTOR, "Ziel 20 → 17", "1 Projektor", {"needs_charm": true}),
		_card(RunOffer.RELIEF_BLOCK, "Ziel 20 → 17", "1 Block", {"needs_block": true})]}, context)
	await _shot("13_angebot_rueckstand")
	offer_view.take_buttons[1].pressed.emit()
	await _shot("14_block_wahl")
	offer_view.block_buttons[1].pressed.emit()
	await _shot("15_block_gewaehlt")
