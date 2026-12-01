extends SceneTree
## Sichtprobe der ZAHLEN am Wett-Chip (2026-12-01), eigene Szene ohne scene_root: je Plot das
## Einsatz-Modul mit seinem Preis und das Gewinn-Tablett mit seiner Menge. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 300 \
##     --script tools/godot_bet_numbers_probe.gd
## Bild: E:/Generated Images/Fumble/wetten_gewinn_2026-12-01/zahlen.png

const OUT := "E:/Generated Images/Fumble/wetten_gewinn_2026-12-01/"
const PITCH := 5.07

var wait := 0
var built := false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.01, 0.07, 0.045)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	var low := Vector3(0.5, -0.866, 0.0)
	var at := Vector3(-0.6, 0.0, -1.4)
	cam.look_at_from_position(at - low * 23.0, at, Vector3(1, 0, 0))
	cam.current = true

func _build() -> void:
	var stakes := ["$9", "$16", "1 Große Zahlen-Karte"]
	var tints := [Color(0.47, 1.0, 0.75), Color(0.47, 1.0, 0.75), Color(1, 1, 1)]
	var trays: Array[BetRewardBody] = [BetRewardBody.money(168), BetRewardBody.energy(6), BetRewardBody.luck(11)]
	for i in 3:
		var x := (1.0 - float(i)) * PITCH
		var chip := BetChipBody.new()
		root.add_child(chip)
		chip.setup(Vector3(x, 0, 0), Vector2(9.0, 4.3))
		chip.set_state(Color("#8be9fd"), 0.4)
		chip.set_stake(stakes[i], tints[i])
		root.add_child(trays[i])
		trays[i].position = Vector3(x, 0.02, 0)

func _process(_delta: float) -> bool:
	wait += 1
	if not built and wait > 10:
		built = true
		_build()
	if wait > 60:
		root.get_texture().get_image().save_png(OUT + "zahlen.png")
		return true
	return false
