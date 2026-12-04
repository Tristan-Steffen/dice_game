extends SceneTree
## Sichtprobe der WALZE als LACK-ROTOR samt LESEKOPF-LEISTE im echten Spiel: Weitsicht,
## Nahsicht und Bilder mitten im Prägen. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 900 \
##     --script tools/godot_drum_rotor_probe.gd
## Bilder: E:/Generated Images/Fumble/walze_charakter_spiel_2026-12-04/

const OUT := "E:/Generated Images/Fumble/walze_charakter_spiel_2026-12-04/"
## Je Schritt: Bilder warten, dann Bild speichern (Name leer = keins), dann Aktion.
const STEPS := [
	[60, "", "seed"],
	[90, "1_weit", "close"],
	[30, "2_nah", "close2"],
	[30, "2b_nah_leer", "station"],
	[150, "3_station", "press_cam"],
	[20, "", "press"],
	[8, "4_praegen_auf", ""],
	[10, "5_praegen_liegend", ""],
	[14, "6_praegen_lesen", ""],
	[30, "7_praegen_spaet", ""],
	[90, "8_danach", ""],
]

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 0.5
	cam.far = 2000.0
	root.add_child(cam)

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000 or step >= STEPS.size():
		return step >= STEPS.size()
	wait += 1
	var entry: Array = STEPS[step]
	if wait < int(entry[0]):
		return false
	wait = 0
	if String(entry[1]) != "":
		root.get_texture().get_image().save_png(OUT + "%s.png" % entry[1])
	_act(String(entry[2]))
	step += 1
	return false

func _act(action: String) -> void:
	var run: GameRun = game.get("run")
	var screen: TableScreen = game.get("table_screen")
	var workshop: WorkshopView = screen.workshop_window
	var area := workshop.call("_global", workshop.slice_rect(0)) as Rect2
	area = area.merge(workshop.call("_global", workshop.slice_rect(5)) as Rect2)
	area = area.merge(workshop.slice_number_band_px())
	var t := screen.pixel_to_world(area.get_center())
	var forward := Vector3(0.2588, -0.9659, 0.0)
	cam.fov = 40.0
	match action:
		"seed":
			run.add_energy(20)
			run.buy_drum_slot()
			run.buy_drum_slot()
			for type: String in [Pack.TYPE_NUMBER, Pack.TYPE_DICE_MOD]:
				var got := run.grant_pack(Pack.tiered(Pack.by_type(type), Pack.TIER_NORMAL, null))
				workshop.call("_on_pack_pressed", got.pack_uid)
			workshop.choose_index(0)
			cam.look_at_from_position(t - forward * 34.0, t, Vector3(1, 0, 0))
			cam.current = true
		"close":
			var drum: DrumView = game.get("drum")
			for i in range(2, DrumView.SLICES):
				drum.spin_by(i, i - 1)
			var near := screen.pixel_to_world(
				(workshop.call("_global", workshop.slice_rect(1)) as Rect2).get_center())
			cam.fov = 30.0
			cam.look_at_from_position(near - Vector3(0.45, -0.89, 0.0).normalized() * 16.0,
				near, Vector3(1, 0, 0))
		"close2":
			var far := screen.pixel_to_world(
				(workshop.call("_global", workshop.slice_rect(3)) as Rect2).get_center())
			cam.fov = 30.0
			cam.look_at_from_position(far - Vector3(0.45, -0.89, 0.0).normalized() * 18.0,
				far, Vector3(1, 0, 0))
		"station":
			(game.get("camera_rig") as Camera3D).current = true
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP)
		"press_cam":
			cam.fov = 40.0
			cam.look_at_from_position(t - forward * 26.0, t, Vector3(1, 0, 0))
			cam.current = true
		"press":
			workshop.pull_lever()
