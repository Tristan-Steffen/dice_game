extends SceneTree
## Sichtprobe der Karte vor dem Lauf, der Ende-Karten und des Menüs mit AUFGEBEN, mit erfundenen Ständen. Aufruf (Ordner nach --):
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1500 --script tools/godot_prestige_probe.gd -- hub
## Bilder: E:/Generated Images/Fumble/tear_off_bau/<Ordner>/. Mit „prestige“ als zweitem Wort die geparkte Fassung.

var out := "E:/Generated Images/Fumble/tear_off_bau/hub/"

var game: Node
var hub: HubView
var title: TitleView

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = "E:/Generated Images/Fumble/tear_off_bau/%s/" % args[0]
	Prestige.ENABLED = args.size() > 1 and args[1] == "prestige"  # vor dem Bau: die Karten des Titels stehen danach fest
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/scene_root.gd").prestige_path = "user://probe_prestige.cfg"  # nie die Datei des Spielers
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _shot(name: String) -> void:
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out + name + ".png")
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

func _payout(lamps: int, step: int, deals: int, more := {}) -> Dictionary:
	var base := lamps * lamps / Prestige.LAMP_DIVISOR
	var receipt := {"bits": lamps * 16 + 5, "step": step, "deals": deals, "base": base, "step_bonus": Prestige.step_bonus(step), "deal_bonus": Prestige.deal_bonus(deals),
		"total": ceilf(base * Prestige.step_bonus(step) * Prestige.deal_bonus(deals)) if Prestige.ENABLED else 0.0, "best": false, "step_best": 1010, "step_won": false,
		"given_up": false, "first": false, "won": false, "bosses": 2, "choices": 0, "ways": [CharmWay.JOKER_CRIT, CharmWay.TROUT_TRIGGER] as Array[String]}
	receipt.merge(more, true)
	return receipt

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
	if Prestige.ENABLED:
		await _prestige_cards()
	else:
		await _new_run_cards()
	await _end_cards()
	await _menu()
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
	await _shot("3_prestige_stufe")

func _new_run_cards() -> void:
	title.show_prestige()
	title.prestige_view.set_state(PrestigeView.state_of(_prestige(0.0)))
	await _shot("t1_neuer_lauf_erster")
	title.prestige_view.set_state(PrestigeView.state_of(_prestige(0.0, {}, 2, 1)))
	await _shot("t2_neuer_lauf_stufe_2")

func _end_cards() -> void:
	var lost := StageFixture.state(9, 31 * 16 + 5, {"phase": "lost", "lost_reason": "boss"})
	title.show_game_over(lost, 184200.0, _payout(31, 0, 0))
	await _shot("t4_ende_verloren")
	title.show_game_over(StageFixture.won(), 9.4e9, _payout(70, 2, 2, {"best": true, "won": true, "bosses": 4, "step_best": 1125, "step_won": true}))
	await _shot("t5_ende_gewonnen")
	title.show_game_over(StageFixture.early(), 640.0, _payout(1, 0, 0, {"total": 0.0, "given_up": true, "bosses": 0, "ways": [] as Array[String]}))
	await _shot("t7_ende_aufgegeben")
	title.clear_game_over()

func _menu() -> void:
	title.set_resumable(true)
	title.set_give_up(true, 38.0)
	title.show_card(TitleView.Card.MENU)
	await _shot("t8_menue_aufgeben")
	title.give_up_button.pressed.emit()
	await _shot("t9_aufgeben_rueckfrage")
	title.set_give_up(true, 0.0)
	await _shot("t10_aufgeben_ohne_boss")
