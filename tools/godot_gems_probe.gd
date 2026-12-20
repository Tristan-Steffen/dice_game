extends SceneTree
## Sichtprobe der GEMS am echten Tisch (Grubenkamera): ein kleiner Topf aus wenigen Händen, ein Topf mit
## etwa 3000 Gems aus echten Stückelungen, eine fallende Einzahlung, ein verschmolzener Riesentopf und
## prismatische 5000er. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 900 --script tools/godot_gems_probe.gd
## Bilder: E:/Generated Images/Fumble/gems_build_2026-12-20/

const OUT := "E:/Generated Images/Fumble/gems_build_2026-12-20/"

var game: Node
var run: GameRun
var shots := 0
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed = 20261220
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

func _shot(name: String) -> void:
	shots += 1
	root.get_texture().get_image().save_png("%s%02d_%s.png" % [OUT, shots, name])
	print("PROBE bild %02d_%s" % [shots, name])

func _until(cond: Callable, limit := 3000) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung")
	return false

## Füllt den Topf mit echten Händen (r = Vielfache des Ziels) und legt ihn hart.
func _hands(ratios: Array) -> void:
	run.pot.gems = Pot.empty_gems()
	for r: float in ratios:
		run.pot.deposit_value(Pot.hand_value(r, 1.0, run.pot.factor(), rng.randf_range(0.9, 1.1)), rng)
	_hard()

func _hard() -> void:
	var t0 := Time.get_ticks_usec()
	game.call("_pot_hard")
	var floor := game.get("pot_floor") as PotFloorBody
	print("PROBE topf wert=%d stücke=%d gebacken=%d spitze=%.2f harter weg %.1f ms" % [run.pot.value(), run.pot.total(),
		floor.baked_count(), floor.pile_peak(), float(Time.get_ticks_usec() - t0) / 1000.0])

func _play() -> void:
	await _wait(2.5)
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(2.0)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	game.set("probe_pointer", Vector2(640, 715))
	game.call("_zoom_to_mode", CameraRig.Mode.PIT)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)
	_hands([2.0, 10.0, 10.0, 40.0])
	await _frames(20)
	_shot("vier_haende")
	var ratios: Array = []
	while true:
		ratios.append(pow(10.0, rng.randf_range(0.3, 4.0)))
		var pieces := 0
		for r: float in ratios:
			pieces += Pot.count_of(Pot.split(Pot.hand_value(r, 1.0, 2.0), rng))
		if pieces >= 3000:
			break
	run.pot.keeps = 2
	_hands(ratios)
	await _frames(20)
	_shot("haufen_3000")
	var receipt := run.pay_hand_gems(float(run.effective_goal()) * 10.0, rng)
	print("PROBE einzahlung ", receipt["value"], " stücke ", Pot.count_of(receipt["added"]))
	game.call("_play_pot_deposits", [receipt] as Array[Dictionary])
	await _wait(0.9)
	_shot("einzahlung_faellt")
	await _wait(3.5)
	_shot("einzahlung_liegt")
	var t0 := Time.get_ticks_usec()
	var frames := 0
	while frames < 30:
		await process_frame
		frames += 1
	print("PROBE ruhe 30 bilder in %.1f ms" % (float(Time.get_ticks_usec() - t0) / 1000.0))
	run.pot.gems = Pot.split(200000, rng)
	var before := run.pot.total()
	run.pot.fuse()
	print("PROBE verschmolzen %d -> %d stücke, wert %d" % [before, run.pot.total(), run.pot.value()])
	_hard()
	await _frames(20)
	_shot("verschmolzen_10000")
	run.pot.gems = Pot.split(900, rng)
	run.pot.gems[5000] = 3
	_hard()
	await _frames(20)
	_shot("prismatisch")
	var cam := game.get("camera_rig") as CameraRig
	var floor := game.get("pot_floor") as PotFloorBody
	var aim := floor.to_global(Vector3(0.0, -PotFloorBody.BOWL_DEPTH, 0.0))
	cam.frame_rect(aim, Vector2(3.0, 4.5), 1.0)
	await _wait(1.2)
	_shot("prismatisch_nah")
	quit()
