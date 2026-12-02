extends SceneTree
## Sichtprobe des LABORS mit eigenem Arbeitsbereich je Station (2026-12-02): je Station bereit,
## laufend und fertig an der Labor-Station, dazu die Übersicht.
## Aufruf:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_labor_bench_probe.gd
## Bilder: E:/Generated Images/Fumble/labor_arbeitsbereiche_2026-12-02/spiel/*.png

const OUT := "E:/Generated Images/Fumble/labor_arbeitsbereiche_2026-12-02/spiel/"
const STEP := 60

var game: Node
var frame := 0
var start := -1

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("SHOT ", name)

func _rig() -> CameraRig:
	return game.get("camera_rig")

## Stellt die Station frisch hin und füllt, was sie als Einsatz braucht.
func _ready_station(run: GameRun, station: String) -> void:
	run.labor_job = null
	run.labor_station = station
	run.energy = run.energy_cap()
	run.luck_die.faces = [2, 2, 2, 2, 2, 2] as Array[int]
	run.labor_changed.emit()

func _inputs(run: GameRun, station: String) -> Dictionary:
	match station:
		Labor.SEELE:
			run.owned_pool[0].essence_id = Essence.all()[3].id
			run.owned_pool[1].essence_id = Essence.all()[5].id
			return {"dice": [0, 1]}
		Labor.CHARM:
			if run.owned_charms.is_empty():
				run._grant_charm(run._secret_charm_offer()[GameRun.OFFER_ITEM])
			return {"charm": 0}
		Labor.MODUL:
			var key: String = DiceScoring.HAND_PRIORITY[2]
			if run.parts_of(key)[1] == null:
				run.stash_part(ComboPart.roll_secret())
				run.install_pending_part(key, 1)
			return {"part": {"key": key, "slot": 1}}
	var uids: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for pack in [Pack.number_pack(rng), Pack.multiplier_pack(rng), Pack.material_pack(rng), Pack.number_pack(rng)]:
		uids.append(run.grant_pack(pack).pack_uid)
	return {"packs": uids}

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		if frame > 120 and not _rig().is_animating:
			start = frame
		return frame > 1450
	var t := frame - start
	var run: GameRun = game.get("run")
	if t == 5:
		run.stress_tests_passed = 1
		run.open_labor()
		_ready_station(run, Labor.SEELE)
	if t == 50:
		_shot("uebersicht")
		_rig().zoom_to(CameraRig.Mode.LABOR)
	var slot := t - 130
	if slot < 0:
		return false
	var index := slot / (STEP * 3)
	if index >= Labor.STATIONS.size():
		return true
	var station: String = Labor.STATIONS[index]
	match slot % (STEP * 3):
		0:
			_ready_station(run, station)
		50:
			_shot(station + "_1_bereit")
			print("START ", station, " ", run.start_labor_job(_inputs(run, station)))
			run.labor_job.tick()
			run.labor_changed.emit()
			var body: LaborBody = game.get("labor_body")
			body.settle_hard()
		110:
			if station == Labor.KARTEN:
				var body: LaborBody = game.get("labor_body")
				body.set_hover_face(0)
		115:
			_shot(station + "_2_laeuft")
			while not run.labor_job.done:
				run.labor_job.tick()
			run.labor_changed.emit()
		170:
			_shot(station + "_3_fertig")
	return false
