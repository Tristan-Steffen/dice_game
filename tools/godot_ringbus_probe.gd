extends SceneTree
## Sichtprobe des RINGBUS (docs/plan_ringbus.md): leere und volle Grube, Einzahlung und Prägung im Lauf,
## Würfel darüber, Fumble. Meldet je Bild Körper, höchstes Stück und Ausreißer.
##   Godot --fixed-fps 60 --path . --resolution 1920x1080 --position 4000,2400 --quit-after 4000 \
##     --script tools/godot_ringbus_probe.gd
## Bilder: E:/Generated Images/Fumble/ringbus_spiel/

const OUT := "E:/Generated Images/Fumble/ringbus_spiel/"

var game: Node
var run: GameRun
var loot: PotLootBody
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _until(cond: Callable, limit := 900) -> void:
	for i in limit:
		if cond.call():
			return
		await process_frame
	print("PROBE zeitueberschreitung")

func _shot(file: String) -> void:
	root.get_texture().get_image().save_png(OUT + file + ".png")
	var top := -99.0
	var out := 0
	var down := 0
	var pieces: Dictionary = loot.get("_pieces")
	for key: String in pieces:
		for part: Dictionary in pieces[key]["parts"]:
			var node: Node3D = part["node"]
			if not part.has("body"):
				continue
			top = maxf(top, node.position.y)
			out += int(node.position.y < PotFloorBody.RING_Y - 0.4)
			down += int(bool(part["upright"]) and node.basis.y.y < 0.0)
	print("PROBE %s koerper=%d wach=%s hoechstes=%.2f unter_dem_boden=%d gesicht_unten=%d gems=%d bett=%.2f" % [file,
		loot.body_count(), loot.call("_awake"), top, out, down, Pot.count_of(run.pot.gems), (game.get("pot_floor") as PotFloorBody).floor_depth()])

func _goods(cards: int, modules: int, money: int, energy: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in cards:
		match i % 4:
			0: out.append({"kind": PotPrize.ITEM_STAMP, "tier": i % 3, "pack": Pack.material_pack(rng, i % 3)})
			1: out.append({"kind": PotPrize.ITEM_STAMP, "tier": (i / 4) % 4, "pack": Pack.number_pack(rng, (i / 4) % 4)})
			2: out.append({"kind": PotPrize.ITEM_SOUL, "tier": 2, "pack": Pack.essence_card(Essence.tradeable()[i % Essence.tradeable().size()].id)})
			3: out.append({"kind": PotPrize.ITEM_STAMP, "tier": 1, "pack": Pack.number_pack(rng, 1)})
	for i in modules:
		out.append({"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.pool(false)[i * 3 % ComboPart.pool(false).size()].instantiate()})
	for i in money:
		out.append(PotPrize.money_piece([1, 2, 3][i % 3]))
	for i in energy:
		out.append(PotPrize.energy_piece([1, 2][i % 2]))
	return out

func _fill(goods: Array[Dictionary], value: int) -> void:
	run.pot.clear_loot()
	for item in goods:
		run.pot.add_loot(item)
	run.pot.gems = Pot.split(value, rng)
	loot.clear()
	game.call("_pot_hard")
	await _wait(1.6)

func _play() -> void:
	rng.seed = 5
	await _wait(1.5)
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(1.0)
	run = game.get("run")
	loot = game.get("pot_loot")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(960, 1070))
	game.call("_zoom_to_mode", CameraRig.Mode.PIT)
	await _wait(CameraRig.ZOOM_DURATION + 0.3)
	await _fill([] as Array[Dictionary], 40)
	_shot("01_fast_leer")
	await _fill(_goods(2, 1, 1, 1), 900)
	_shot("02_wenig")
	await _fill(_goods(6, 2, 3, 2), 1900)
	_shot("03_mittel")
	# Im Lauf: eine Karte und eine Handvoll Gems.
	var item := _goods(1, 0, 0, 0)[0]
	run.pot.add_loot(item)
	var receipt := {"added": Pot.split(160, rng), "loot": item}
	for d: int in receipt["added"]:
		run.pot.gems[d] = int(run.pot.gems[d]) + int(receipt["added"][d])
	game.call("_play_pot_deposits", [receipt] as Array[Dictionary])
	await _wait(PotLootBody.MINT_TIME + 0.3)
	_shot("04_praegung_flug")
	await _wait(0.75)
	_shot("05_gems_laufen")
	await _wait(2.5)
	_shot("06_gelandet")
	# Fumble: die halben Gems und jedes zweite Stück.
	var lost := {}
	for d: int in Pot.DENOMS:
		lost[d] = int(run.pot.gems[d]) / 2
		run.pot.gems[d] = int(run.pot.gems[d]) - int(lost[d])
	run.pot.loot = run.pot.loot.filter(func(piece: Dictionary) -> bool: return run.pot.loot.find(piece) % 2 == 0)
	game.call("_play_pot_fumble", {"pot_lost": lost})
	await _wait(0.45)
	_shot("07_fumble")
	await _wait(2.5)
	_shot("08_nachgesackt")
	await _fill(_goods(20, 3, 8, 3), 6000)
	_shot("09_viel")
	run.pot.gems = Pot.split(40000, rng)
	game.call("_pot_hard")
	await _wait(0.5)
	_shot("10_uebervoll")
	run.pot.gems = Pot.split(1900, rng)
	game.call("_pot_hard")
	game.call("_on_throw_button_pressed")
	await _until(func() -> bool: return bool(game.get("has_rolled_current_hand")))
	await _wait(1.0)
	_shot("11_wuerfel")
	quit()
