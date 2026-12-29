extends SceneTree
## Sichtprobe der WETT-FASSUNGEN neben der Grube (docs/plan_wetten_aus_dem_topf.md): vor dem Setzen, der
## Einsatz im Flug, laufend, gewonnen und verloren, nach der Auszahlung, ein Charm als Gewinn. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 5000 \
##     --script tools/godot_pot_bets_probe.gd
## Bilder: E:/Generated Images/Fumble/wett_fassungen_2026-12-22/

const OUT := "E:/Generated Images/Fumble/wett_fassungen_2026-12-22/"
var game: Node
var run: GameRun
var shots := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_go.call_deferred()

func _wait(s: float) -> void:
	await create_timer(s).timeout

func _shot(title: String) -> void:
	shots += 1
	root.get_texture().get_image().save_png("%s%02d_%s.png" % [OUT, shots, title])
	print("PROBE ", title)

func _bet(id: String) -> SideBet:
	for t: Dictionary in SideBet.TEMPLATES:
		if t["id"] == id:
			return SideBet._from_template(t, run.round_goal)
	return null

func _go() -> void:
	await _wait(2.0)
	game.call("_on_title_new_game")
	for i in 900:
		if not (game.get("title_view") as Control).visible:
			break
		await process_frame
	await _wait(1.0)
	run = game.get("run")
	var rig := game.get("camera_rig") as CameraRig
	rig.set_tilt_locked(true)
	var screen := game.get("table_screen") as TableScreen
	var panel := screen.side_bet_window
	run.pot.gems = Pot.split(420)
	run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": Pack.RARITY_RARE, "pack": Pack.material_pack(null, Pack.RARITY_RARE)})
	run.pot.add_loot(PotPrize.money_piece(1))
	game.call("_pot_hard")
	game.call("_open_side_bet_betting")
	var gem := _bet("big_hand")
	gem.stake_gem(Pack.RARITY_COMMON)
	gem.prize = PotPrize.money_piece(1)
	gem.prize_tier = Pack.RARITY_RARE
	var piece := _bet("chain_reaction")
	piece.stake_loot(run.pot.loot[0])
	piece.prize = PotPrize.powerbank_piece()
	piece.prize_tier = GameRun.POWERBANK_RARITY
	var clean := _bet("clean_run")
	clean.stake_gem(Pack.RARITY_COMMON)
	clean.prize = {"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack(null, 0)}
	panel.open_betting([gem, piece, clean] as Array[SideBet])
	game.call("_zoom_to_mode", CameraRig.Mode.PIT)
	await _wait(CameraRig.ZOOM_DURATION + 0.6)
	_shot("vor_dem_setzen")
	panel.place(1)
	await _wait(0.75)
	_shot("einsatz_fliegt")
	await _wait(0.45)
	_shot("einsatz_gelandet")
	await _wait(1.4)
	panel.place(0)
	await _wait(0.35)
	_shot("gems_als_licht")
	panel.place(2)
	await _wait(2.0)
	game.call("_close_side_bet_betting")
	game.set("round_best_hand_score", 120.0)
	game.set("round_combo_keys", {DiceScoring.SMALL_STRAIGHT: 1})
	game.call("_refresh_side_bet_panel")
	await _wait(0.5)
	_shot("alle_laufen")
	game.set_process(false)
	game.call("_show_bet_info", panel, 1)
	await _wait(0.2)
	_shot("auskunft")
	game.set_process(true)
	game.set("round_best_hand_score", 260.0)
	game.set("round_farkled", true)
	game.call("_refresh_side_bet_panel")
	await _wait(1.0)
	_shot("eine_gewonnen_eine_verloren")
	var won: Array = game.call("_resolve_side_bets", true)
	await _wait(1.0)
	_shot("abgerechnet")
	game.set("phase", game.Phase.PAYOUT)
	game.call("_play_bet_prizes", won)
	await _wait(BetSocketBody.LIFT_TIME + 0.35)
	_shot("gewinn_als_licht")
	await _wait(2.6)
	_shot("nach_der_auszahlung")
	print("PROBE Beute im Topf ", run.pot.loot.size(), " zurückgehalten ", (game.get("_bet_loot_held") as Array).size())
	game.set("phase", game.Phase.IDLE)
	(game.get("bet_sockets")[0] as BetSocketBody).seat({}, true)
	var charm := _bet("full_house")
	charm.stake_gem(Pack.RARITY_COMMON)
	charm.prize = {"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_LEGENDARY, "charm": Charm.chimney_sweep()}
	charm.prize_tier = Pack.RARITY_LEGENDARY
	var soul := _bet("small_fry")
	soul.stake_gem(Pack.RARITY_COMMON)
	soul.prize = PotPrize.energy_piece(3)
	var part := _bet("two_pair")
	part.stake_gem(Pack.RARITY_COMMON)
	part.prize = {"kind": PotPrize.ITEM_PART, "tier": Pack.RARITY_UNCOMMON, "part": ComboPart.all()[0]}
	run.pot.gems = Pot.split(5000)
	run.active_side_bets.clear()
	panel.open_betting([charm, soul, part] as Array[SideBet])
	for i in 3:
		panel.place(i)
	await _wait(2.6)
	_shot("charm_energie_modul")
	game.call("_zoom_to_mode", CameraRig.Mode.OVERVIEW)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)
	_shot("uebersicht")
	game.call("_zoom_to_mode", CameraRig.Mode.CHIPS)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)
	_shot("chips")
	quit()
