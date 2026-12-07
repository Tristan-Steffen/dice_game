extends SceneTree
## Spielprobe der BLOCK-Regeln am echten Tisch: Hand 1 würfelt zweimal neu und nimmt,
## Hand 2 würfelt alles neu bis zum Fumble, Hand 3 nimmt sofort. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2500 \
##     --script tools/godot_block_round_probe.gd
## Bilder: E:/Generated Images/Fumble/hand_band_2026-12-07/

const OUT := "E:/Generated Images/Fumble/hand_band_2026-12-07/"

var game: Node
var started := false
var signed := false
var wait := 0
var shots := 0
var pool_before: Array = []
var last_hand := -1
var rerolls := 0
var calm := 0
var declared := false
var declared_shot := false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	shots += 1
	root.get_texture().get_image().save_png("%s%02d_%s.png" % [OUT, shots, name])

func _ids(defs: Array) -> String:
	var run := game.get("run") as GameRun
	var out: Array = []
	for d in defs:
		out.append(run.owned_pool.find(d))
	return str(out)

func _state(tag: String) -> void:
	var dice: Variant = game.get("dice")
	print("PROBE %s | hand %d | aktiv %s | werte %s | cursor %d block %d | abgelegt %d | punkte %d | fumbles %d" % [
		tag, game.get("hands_taken_this_round"), _ids(game.get("active_kinds")),
		str(dice.values), game.get("next_draw_index"), game.get("next_block"),
		(game.get("discarded_this_round") as Array).size(), game.get("hand_total"),
		(game.get("run") as GameRun).round_fumbles if "round_fumbles" in game.get("run") else -1])

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if (game.get("title_view") as Control).visible:
		calm = 0
		return false
	calm += 1
	if calm < 120:
		return false
	Engine.time_scale = 2.5
	var run := game.get("run") as GameRun
	if not signed:
		if game.get("phase") != 0 or run.route_offers.is_empty():
			return false
		signed = true
		var head := run.owned_pool[0]
		print("PROBE blocktausch ", game.call("_swap_block_rows", 0, 2), " sitz ", run.owned_pool.find(head),
			" zurueck ", game.call("_swap_block_rows", 2, 0), " sitz ", run.owned_pool.find(head))
		pool_before = run.owned_pool.duplicate()
		var stamp: BossStamp = run.route_offers[0].get(GameRun.CARD_STAMP)
		var done := false
		for face in 6:
			for turns in 4:
				if not done and not stamp.faces_for(face, 0, turns).is_empty():
					done = true
					game.call("_on_deal_signed", 0, face, 0, turns)
		game.call("_zoom_to_mode", CameraRig.Mode.PIT)
		print("PROBE bloecke ", game.get("round_block_sizes"), " pending ", game.get("route_pending"), " done ", done)
		return false
	if game.get("phase") != 0:
		wait = 0
		if game.get("phase") >= 4:
			_state("RUNDENENDE")
			_shot("rundenende")
			print("PROBE pool unveraendert: ", run.owned_pool == pool_before)
			return true
		return false
	wait += 1
	if wait < 220:
		return false
	wait = 0
	var hand: int = game.get("hands_taken_this_round") + run.round_fumbles
	if hand != last_hand:
		last_hand = hand
		rerolls = 0
	var dice: Variant = game.get("dice")
	if not game.get("has_rolled_current_hand"):
		if game.call("_remaining_in_pool") <= 0 or hand >= 3:
			_state("ENDE")
			_shot("ende")
			print("PROBE pool unveraendert: ", run.owned_pool == pool_before)
			return true
		_state("WURF")
		print("PROBE pending %s committed %s rest %d offers %d" % [game.get("route_pending"), game.get("round_committed"), game.call("_remaining_in_pool"), run.route_offers.size()])
		game.call("_on_throw_button_pressed")
		return false
	_state("LIEGT")
	var options: Array = game.call("_pit_options")
	var keys: Array = []
	for o in options:
		keys.append("%s=%d" % [o["key"], o["score"]])
	print("PROBE optionen ", keys, " | zeile: ", (game.get("hand_label") as Label).text)
	if options.size() > 1 and not declared:
		declared = true
		var low: Dictionary = options[options.size() - 1]
		print("PROBE ansage ", low["key"], " -> ", game.call("_declare_combo", low["key"]),
			" auswahl ", dice.selected, " erwartet ", low["participating"])
		return false
	if declared and not declared_shot:
		declared_shot = true
		_shot("ansage")
	_shot("liegt_hand%d_wurf%d" % [hand, rerolls])
	if hand == 0 and rerolls < 2:
		rerolls += 1
		game.call("_on_throw_button_pressed")
	elif hand == 1 and rerolls < 8:
		rerolls += 1
		dice.clear_selection()
		game.call("_on_throw_button_pressed")
	else:
		game.call("_on_take_button_pressed")
	return false
