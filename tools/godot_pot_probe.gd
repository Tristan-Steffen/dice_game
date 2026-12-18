extends SceneTree
## Sichtprobe des TOPFS unter dem Glasboden am echten Tisch (Grubenkamera) samt Messung. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 9000 \
##     --script tools/godot_pot_probe.gd [-- base]
## „base“ mißt nur die Grube ohne Topf. Bilder: E:/Generated Images/Fumble/topf_godot_2026-12-17/

const OUT := "E:/Generated Images/Fumble/topf_godot_2026-12-17/"

var game: Node
var pot: Node
var step := 0
var wait := 0
var t0 := 0
var base := false
var tag := ""
var samples: Array[Vector3] = []
var shots_done: Dictionary = {}
var _packs: Array = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	base = OS.get_cmdline_user_args().has("base")
	tag = "base_" if base else ""
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	_packs = Pack.all_engraving_packs()

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s%s%s.png" % [OUT, tag, name])
	print("PROBE bild ", name)

## Mittelt Render-CPU und -GPU über 90 Bilder (mittlere 60 %).
func _measure(name: String, frames := 90) -> bool:
	var rid := root.get_viewport_rid()
	samples.append(Vector3(RenderingServer.viewport_get_measured_render_time_cpu(rid),
		RenderingServer.viewport_get_measured_render_time_gpu(rid), 0.0))
	if samples.size() < frames:
		return false
	samples.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var mid := samples.slice(int(samples.size() * 0.2), int(samples.size() * 0.8))
	var sum := Vector3.ZERO
	for s in mid:
		sum += s
	sum /= float(mid.size())
	var shown: int = pot.call("shown_count") if pot != null and not base else 0
	print("PROBE messung %s | stuecke %d | render cpu %.2f ms | gpu %.2f ms" % [name, shown, sum.x, sum.y])
	samples.clear()
	return true

## Sekunden seit Schrittbeginn.
func _since() -> float:
	return float(Time.get_ticks_msec() - t0) / 1000.0

func _at(name: String, sec: float) -> void:
	if not shots_done.has(name) and _since() >= sec:
		shots_done[name] = true
		_shot(name)

func _next() -> void:
	step += 1
	wait = 0
	t0 = Time.get_ticks_msec()

const MITTE := {"money": 186, "energy": 9, "coins": 3, "stamps": 2, "parts": 1}
const VOLL := {"money": 14820, "energy": 61, "coins": 22, "stamps": 9, "parts": 9}

func _state(spec: Dictionary) -> Dictionary:
	var stamps: Array = []
	for i in int(spec.get("stamps", 0)):
		stamps.append(_packs[i % _packs.size()])
	var parts: Array = []
	var all := ComboPart.all()
	for i in int(spec.get("parts", 0)):
		parts.append(all[i % all.size()].id)
	return {"money": int(spec.get("money", 0)), "energy": int(spec.get("energy", 0)),
		"coins": int(spec.get("coins", 0)), "stamps": stamps, "parts": parts}

## Zeigt den Stand über den EINEN Abgleich des Spiels (_pot_shown); Reihe und Taste kommen aus dem Lauf.
func _show(spec: Dictionary, _streak: float, _steps: int, _idle: bool, hard := true) -> void:
	if base:
		return
	var st := _state(spec)
	game.set("_pot_shown", st)
	if hard:
		pot.call("seat", st, true)

func _seat(st: Dictionary) -> void:
	game.set("_pot_shown", st)
	pot.call("seat", st, true)

func _mount() -> void:
	pot = game.find_child("PotFloor", true, false)

func _process(_delta: float) -> bool:
	wait += 1
	match step:
		0:
			if wait > 150:
				game.call("_on_title_new_game")
				_next()
		1:
			if wait > 120:
				_next()
		2:
			if wait > 60:
				game.call("_zoom_to_mode", CameraRig.Mode.PIT)
				_mount()
				_next()
		3:
			if wait == 100:
				_shot("01_leer")
				_show({"money": 3}, 1.2, 1, true)
			if wait == 130:
				_shot("02_klein")
				_show(MITTE, 2.4, 7, true)
			if wait == 160:
				_shot("03_mittel")
				_show(VOLL, 3.0, 10, true)
			if wait == 190:
				_shot("04_voll")
				if not base:
					_show({}, 1.0, 0, true)
				_next()
		4:
			if _measure("0_ohne_wuerfel"):
				if not base:
					_seat(pot.get_script().call("sample_state", 60))
				_next()
		5:
			if wait > 10 and _measure("60_ohne_wuerfel"):
				if not base:
					_seat(pot.get_script().call("sample_state", 250))
				_next()
		6:
			if wait > 10 and _measure("250_ohne_wuerfel"):
				if not base:
					_seat({})
				game.call("_on_throw_button_pressed")
				_next()
		7:
			if wait > 330:
				if not base:
					pot.call("set_dim", 1.0)
				_next()
		8:
			if wait > 40 and _measure("0_mit_wuerfeln"):
				if not base:
					_seat(pot.get_script().call("sample_state", 60))
				_next()
		9:
			if wait > 10 and _measure("60_mit_wuerfeln"):
				if not base:
					_seat(pot.get_script().call("sample_state", 250))
				_next()
		10:
			if wait > 10 and _measure("250_mit_wuerfeln"):
				if base:
					return true
				_show(VOLL, 3.0, 10, false)
				_next()
		11:
			if wait == 30:
				_shot("05_voll_wuerfel")
				_show(MITTE, 2.4, 7, false)
			if wait == 60:
				_shot("06_mittel_wuerfel")
				# Zwei Überladungen: erst buchen (seat), dann zwei Schübe.
				var more := MITTE.duplicate()
				more["money"] = 186 + 31
				more["energy"] = 12
				more["coins"] = 5
				_show(more, 2.4, 7, false, false)
				pot.call("drop", {"money": 7, "energy": 3})
				pot.call("drop", {"money": 24, "coins": 2})
				_next()
		12:
			_at("07_einzahlen_a", 0.2)
			_at("08_einzahlen_b", 0.55)
			_at("09_einzahlen_c", 0.85)
			if _since() > 1.8:
				# Backup: der Topf halbiert sich, eine Klappe.
				_show({"money": 108, "energy": 6, "coins": 2, "stamps": 1, "parts": 1}, 1.0, 0, false, false)
				pot.call("spill", true)
				_next()
		13:
			_at("10_halb_a", 0.35)
			_at("11_halb_b", 0.7)
			_at("12_halb_c", 1.5)
			if _since() > 2.4:
				_shot("13_halb_ende")
				_show(MITTE, 2.4, 7, false)
				_next()
		14:
			if wait == 10:
				_show({}, 1.0, 0, false, false)
				pot.call("spill", false)
				t0 = Time.get_ticks_msec()
			if wait > 10:
				_at("14_fumble_a", 0.35)
				_at("15_fumble_b", 0.7)
				if _since() > 2.4:
					_shot("16_fumble_ende")
					_show(MITTE, 2.4, 7, true)
					game.call("_on_take_button_pressed")
					_next()
		15:
			if wait > 420 and game.get("phase") == 0:
				pot.call("set_dim", 0.0)
				_show(MITTE, 2.4, 7, true)
				_next()
		16:
			if wait == 60:
				_shot("17_zwischen_haenden")
				_show({}, 1.6, 3, true, false)
				pot.call("cash_out")
				t0 = Time.get_ticks_msec()
			if wait > 60:
				_at("18_auszahlen_a", 0.3)
				_at("19_auszahlen_b", 0.9)
				_at("20_auszahlen_c", 1.3)
				if _since() > 2.6:
					_shot("21_auszahlen_ende")
					return true
	return false
