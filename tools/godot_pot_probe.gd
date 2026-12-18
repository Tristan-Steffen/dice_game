extends SceneTree
## Sichtprobe des TOPFS mit Kristallen am echten Tisch (Grubenkamera) samt Messung. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 6000 \
##     --script tools/godot_pot_probe.gd
## Zeigt: Einzahlen aller vier Sorten, einen Fumble, die Entscheidungs-Karte, NEHMEN, STEHEN LASSEN
## bei ×2,5, einen vollen Topf spät im Lauf, Hub und Zielbalken.
## Bilder: E:/Generated Images/Fumble/topf_kristalle_2026-12-18/

const OUT := "E:/Generated Images/Fumble/topf_kristalle_2026-12-18/"

var game: Node
var pot: PotFloorBody
var run: GameRun
var step := 0
var wait := 0
var t0 := 0
var samples: Array[Vector3] = []
var shots_done: Dictionary = {}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s%s.png" % [OUT, name])
	print("PROBE bild ", name)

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
	print("PROBE messung %s | kristalle %d | render cpu %.2f ms | gpu %.2f ms" % [name, pot.shown_count(), sum.x, sum.y])
	samples.clear()
	return true

## Spielzeit seit Schrittbeginn (das Tempo der Einstellungen skaliert die Zeremonien).
func _since() -> float:
	return float(Time.get_ticks_msec() - t0) / 1000.0 * Engine.time_scale

func _at(name: String, sec: float) -> void:
	if not shots_done.has(name) and _since() >= sec:
		shots_done[name] = true
		_shot(name)

func _next() -> void:
	step += 1
	wait = 0
	t0 = Time.get_ticks_msec()

## Bucht eine Einzahlung der Sorte und läßt sie fallen (wie scene_root nach dem Nehmen einer Hand).
func _deposit(ware: String, number: int) -> void:
	run.pot.next_ware = ware
	var receipt := run.pot.deposit(number, run.pot.factor())
	print("PROBE einzahlung ", receipt)
	var list: Array[Dictionary] = [receipt]
	game.call("_play_pot_deposits", list)

func _fill(money: int, energy: int, coin: int, goods: int) -> void:
	run.pot.crystals = {Pot.WARE_MONEY: money, Pot.WARE_ENERGY: energy, Pot.WARE_COIN: coin, Pot.WARE_GOODS: goods}
	game.call("_pot_hard")

func _card() -> PotDecisionView:
	return game.get("pot_decision_view")

func _process(_delta: float) -> bool:
	wait += 1
	match step:
		0:
			if wait > 150:
				game.call("_on_title_new_game")
				_next()
		1:
			if wait > 120:
				run = game.get("run")
				pot = game.find_child("PotFloor", true, false)
				game.call("_zoom_to_mode", CameraRig.Mode.PIT)
				_fill(0, 0, 0, 0)
				_next()
		2:
			if wait == 90:
				_shot("01_leer")
				_deposit(Pot.WARE_MONEY, 1)
				t0 = Time.get_ticks_msec()
			if wait > 90:
				_at("02_geld_faellt", 0.35)
				if _since() > 1.4:
					_shot("03_geld_liegt")
					_deposit(Pot.WARE_ENERGY, 2)
					_next()
		3:
			_at("04_energie_faellt", 0.35)
			if _since() > 1.4:
				_deposit(Pot.WARE_COIN, 3)
				_next()
		4:
			_at("05_muenze_faellt", 0.35)
			if _since() > 1.4:
				_deposit(Pot.WARE_GOODS, 4)
				_next()
		5:
			_at("06_ware_faellt", 0.35)
			if _since() > 1.6:
				_shot("07_vier_sorten")
				# Fumble: die Hälfte zerspringt.
				var lost := run.pot.shatter(0.5)
				game.call("_play_pot_fumble", {"pot_lost": lost})
				_next()
		6:
			_at("08_fumble_a", 0.1)
			_at("09_fumble_b", 0.25)
			_at("10_fumble_c", 0.5)
			if _since() > 1.8:
				_shot("11_fumble_ende")
				_fill(38, 9, 21, 17)
				run.pot_decision_pending = true
				game.call("_open_pot_decision")
				_next()
		7:
			if wait == 40:
				_shot("12_karte")
				_card().close()
				game.call("_book_pot_take")
				t0 = Time.get_ticks_msec()
			if wait > 40:
				_at("13_nehmen_gehoben", 0.7)
				_at("14_nehmen_stuecke", 1.3)
				_at("15_nehmen_licht", 1.55)
				if _since() > 2.8:
					_shot("16_nehmen_rest")
					# Genommene Module zwängen sonst den Einbau-Rahmen über die Kamera.
					run.pending_parts.clear()
					_fill(70, 24, 9, 30)
					run.pot.keeps = 3
					run.pot_decision_pending = true
					game.call("_open_pot_decision")
					_next()
		8:
			if wait == 40:
				_shot("17_karte_faktor_2_5")
				_card().close()
				var receipt := run.keep_pot()
				game.call("_play_pot_keep", receipt)
				t0 = Time.get_ticks_msec()
			if wait > 40:
				_at("18_stehen_lassen_puls", 0.45)
				if _since() > 1.5:
					# Spät im Lauf: ein voller Topf bei ×3.
					run.round_number = 18
					_fill(1460, 520, 260, 210)
					run.pot.next_ware = Pot.WARE_ENERGY
					_next()
		9:
			if wait == 60:
				_shot("19_voller_topf")
			if wait > 60 and _measure("voll_ohne_wuerfel"):
				run.pot_decision_pending = true
				game.call("_open_pot_decision")
				_next()
		10:
			if wait == 40:
				_shot("20_karte_voll")
				_card().close()
				run.pot_decision_pending = false
				game.call("_zoom_to_mode", CameraRig.Mode.HUB)
			if wait == 160:
				_shot("21_hub_topf")
				print("PROBE tempo ", Engine.time_scale)
				return true
	return false
