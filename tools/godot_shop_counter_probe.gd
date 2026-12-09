extends SceneTree
## Sichtprobe der THEKE (Regal + Schwarzmarkt) im echten Spiel: offen nach dem Kassieren,
## gemischt (gekauft, Nachschub unter dem Tor, ein Fach verkauft), Runde läuft (Tore zu),
## Übersicht. Druckt die gemessenen Rechtecke.
## Aufruf:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_shop_counter_probe.gd
## Bilder: E:/Generated Images/Fumble/laden_theke_spiel_2026-12-08/

const OUT := "E:/Generated Images/Fumble/laden_theke_spiel_2026-12-08/runde2/"

var game: Node
var frame := 0
var start := -1

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	# THEKE_PROJEKTOR=1 legt den Projektor ins Schubfach.
	GameRun.secret_projector_chance = 1.0 if OS.get_environment("THEKE_PROJEKTOR") == "1" else 0.0
	GameRun.secret_powerbank_chance = 0.0
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	var image := root.get_texture().get_image()
	image.save_png(OUT + name + ".png")
	var crop := image.get_region(Rect2i(340, 80, 600, 400))
	crop.resize(1200, 800, Image.INTERPOLATE_LANCZOS)
	crop.save_png(OUT + name + "_nah.png")
	print("SHOT ", name)

func _shop() -> ShopController:
	return game.get("charm_shop")

func _rig() -> CameraRig:
	return game.get("camera_rig")

func _report() -> void:
	var screen: TableScreen = game.get("table_screen")
	var market := screen.secret_shop_window
	var ppw := screen.pixels_per_world()
	print("COUNTER ", Rect2(market.position, market.size), " world ", market.size / ppw)
	print("CLUSTER ", screen.cluster_rect, " hub ", Rect2(screen.hub.position, screen.hub.size), " ppw ", ppw)
	for key: String in ["housing", "info", "charm_sign0", "charm0", "pack_sign0", "pack0",
			"leiste", "bay0", "nose0", "contacts"]:
		var r := screen.secret_part_px(key)
		print("PART ", key, " ", r, " world ", r.size / ppw)
	var shop := _shop()
	print("SELLING ", shop.selling if "selling" in shop else "?", " phase ", game.get("phase"))
	for seat in shop.place_count():
		print("PLACE ", seat, " ", shop.place_sign(seat))

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		if frame > 120 and not _rig().is_animating:
			start = frame
		return frame > 1450
	var run: GameRun = game.get("run")
	var t := frame - start
	match t:
		5:
			run.money = 300
			run.energy = run.energy_cap()
			game.set("phase", 5)  # Phase.SHOP
			_shop().open()
			_rig().zoom_to(CameraRig.Mode.SHOP)
		150:
			_report()
			_shot("1_offen")
		160:
			_shop().buy_charm(0)
			var market := (game.get("table_screen") as TableScreen).secret_shop_window
			market.buy_offer(0)
		260:
			_shop().press_key("key_restock")
		272:
			_shot("2_gemischt_nachschub_unterwegs")
		400:
			_report()
			_shot("3_gemischt")
		410:
			game.set("phase", 0)  # Phase.IDLE
			game.set("shop_reopen_allowed", false)
			game.set("round_committed", true)
		520:
			_report()
			_shot("4_runde_laeuft")
		530:
			var screen: TableScreen = game.get("table_screen")
			var t2 := screen.pixel_to_world(Vector2(TableScreen.RESOLUTION) * 0.5)
			var cam := Camera3D.new()
			cam.fov = 40.0
			cam.far = 2000.0
			root.add_child(cam)
			var forward := Vector3(0.2588, -0.9659, 0.0)
			cam.look_at_from_position(t2 - forward * 118.0, t2, Vector3(1, 0, 0))
			cam.current = true
		640:
			_shot("5_uebersicht")
		650:
			return true
	return false
