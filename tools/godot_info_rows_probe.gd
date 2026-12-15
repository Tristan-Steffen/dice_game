extends SceneTree
## Sichtprobe: der Info-Schirm in ZEILEN (Seite, Würfel, Vergleich, Text) und die Bucht jeder
## Station, so hoch wie das Lager.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 6000 \
##     --script tools/godot_info_rows_probe.gd

const OUT := "E:/Generated Images/Fumble/info_zeilen_2026-12-15/"

var game: Node
var cam: Camera3D
var started := false
var frame := 0
var uids: Array[int] = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.far = 2000.0
	cam.fov = 34.0
	root.add_child(cam)

func _look(rect: Rect2, dist: float) -> void:
	var screen: TableScreen = game.get("table_screen")
	var at := screen.pixel_to_world(rect.get_center())
	cam.look_at_from_position(at + Vector3(-0.2, 1.0, 0.0).normalized() * dist, at, Vector3.RIGHT)
	cam.current = true

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _face(def: DieDefinition, face: int, value: int, material: String, level: int, runes: Array) -> void:
	def.faces[face] = value
	def.set_face_material(face, material)
	def.levels[face] = level
	for i in runes.size():
		def.set_rune(face, runes[i], i, 2)

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12500:
		return false
	frame += 1
	var screen: TableScreen = game.get("table_screen")
	var workshop: WorkshopView = screen.workshop_window
	var bench: PressBenchView = workshop.bench
	var run: GameRun = game.get("run")
	var die := run.owned_pool[2]
	if frame == 1:
		var path: PathMapView = game.get("path_map")
		if path.visible:
			path.select(run.path_reachable()[0])
			path.sign_node()
		for i in 3:
			uids.append(run.grant_pack(Pack.number_pack()).pack_uid)
		die.essence_id = Essence.VACUUM
		_face(die, 0, 1154, DieMaterial.GLASS, 1, [Rune.ECHO])
		_face(die, 1, 560, DieMaterial.AMBER, 2, [Rune.SHIELD, Rune.ECHO, Rune.HARVEST])
		_face(die, 2, 7, DieMaterial.GOLD, 2, [Rune.HARVEST])
		_face(die, 3, 8, DieMaterial.BONE, 2, [])
		game.call("_go_to_bench_block", 0)
	if frame == 200:
		workshop.editing_locked = false
		run.set_station(Station.SOULFORGE)
	if frame == 320:
		game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
	if frame == 400:
		game.set_process(false)
		bench.show_die_info(die, 0)
	if frame == 410:
		_shot("0_werkstatt")
		_look(bench.info_rect(), 26.0)
	if frame >= 420 and frame < 600 and frame % 10 == 0:
		var k := (frame - 420) / 10
		var souls := Essence.all()
		if k > 0:
			_shot("info_%02d" % (k - 1))
		if k >= 1 and k <= 5:
			bench.show_die_info(die, k)
		elif k >= 6 and k <= 10:
			die.essence_id = souls[(k * 5) % souls.size()].id
			bench.show_die_info(die.instantiate())
		elif k == 11:
			die.essence_id = ""
			bench.show_die_info(die.instantiate())
		elif k == 12:
			die.essence_id = Essence.ARGON
			var after := die.instantiate()
			after.essence_id = souls[7].id
			bench.show_soul_compare(die, after, "Ersetzt Argon")
		elif k == 13:
			bench.show_text_info({"title": "Umpräger", "sub": "Station",
				"body": "Die Wirkung eines Stempels geht auf die Form eines anderen.", "action": "Klick: ausführen"})
		elif k == 14:
			frame = 600
	if frame == 601:
		print("MASS Info %s Bucht %s Lager %s" % [bench.info_rect(), workshop.station_rect_global(),
			workshop.drum_frame["store"]])
		game.set_process(true)
		_look(workshop.station_rect_global(), 24.0)
	if frame > 601:
		var step := (frame - 602) / 220
		var at := (frame - 602) % 220
		if step >= Station.IDS.size():
			print("PROBE fertig")
			return true
		var id := Station.IDS[step]
		if at == 0:
			workshop.editing_locked = false
			run.set_station(id)
		if at == 100:
			workshop.editing_locked = false
			var view := workshop.station_view()
			if view.slot_count() > 0:
				view.arm(0)
				for i in view.slot_count():
					workshop.slot_pack(uids[i])
		if at == 219:
			_shot("station_" + id)
	return false
