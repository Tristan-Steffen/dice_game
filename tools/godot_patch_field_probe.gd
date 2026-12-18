extends SceneTree
## Sichtprobe des PATCH-FELDS (EIN Platz) und der Stations-Münzen im echten Spiel: Regal zu, keine
## Expansion, ein Patch samt Wirkung, Hover, Kauf mit Flug, verkauft, volle Expansion samt Tausch,
## Schulden mit Rabattcode; danach Münze, Wahl, offene Station, „KEIN ZIEL“. Aufruf:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 3600 \
##     --script tools/godot_patch_field_probe.gd
## Bilder: E:/Generated Images/Fumble/anpassung_2026-12-18/regeln/patchfeld/

const OUT := "E:/Generated Images/Fumble/anpassung_2026-12-18/regeln/patchfeld/"

var game: Node
var frame := 0
var start := -1
var t := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String, crop := Rect2i()) -> void:
	var image := root.get_texture().get_image()
	image.save_png(OUT + name + ".png")
	if crop.size.x > 0:
		var part := image.get_region(crop)
		part.resize(crop.size.x * 2, crop.size.y * 2, Image.INTERPOLATE_LANCZOS)
		part.save_png(OUT + name + "_nah.png")
	print("SHOT ", name)

func _shop() -> ShopController:
	return game.get("charm_shop")

func _rig() -> CameraRig:
	return game.get("camera_rig")

func _run() -> GameRun:
	return game.get("run")

## Der Zeiger über einem Display-Pixel des Tisches (über die echte Kamera).
func _hover_px(px: Vector2) -> void:
	var screen: TableScreen = game.get("table_screen")
	var world := screen.pixel_to_world(px) + Vector3.UP * SecretShopBody.DECK
	var cam := root.get_viewport().get_camera_3d()
	root.warp_mouse(cam.unproject_position(world))

func _patches(list: Array) -> void:
	var shop := _shop()
	shop.spread.patches.clear()
	shop.spread.patch_prices.clear()
	shop.spread.patch_sold = false
	for p: Patch in list:
		shop.spread.patches.append(p)
		shop.spread.patch_prices.append(ShopStock.patch_price(_run(), p))
	shop.set("_vitrine_grade", ShopController.GRADE_RISE)
	shop.call("_show")

func _report() -> void:
	var shop := _shop()
	for k in SecretShopView.PATCHES:
		print("PATCH ", k, " ", shop.patch_sign(k))
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var plate := shop.patch_plate_rects()[0]
	var a := cam.unproject_position(screen.pixel_to_world(plate.position) + Vector3.UP * SecretShopBody.DECK)
	var b := cam.unproject_position(screen.pixel_to_world(plate.end) + Vector3.UP * SecretShopBody.DECK)
	var ppw := absf(b.x - a.x) / (plate.size.x / screen.pixels_per_world())
	print("PATCH0 PLATE ON SCREEN ", a, " .. ", b, " px/world ", ppw)
	var body: ShopPlaceBody = (game.get("shop_patch_bodies") as Dictionary).get(0)
	if body != null:
		for label in body.find_children("*", "Label3D", true, false):
			var l := label as Label3D
			print("  SIGN '", l.text, "' Schrift ", snappedf(l.pixel_size * l.font_size * ppw, 0.1), " px")

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		if frame > 120 and not _rig().is_animating:
			start = frame
		return frame > 3500
	t = frame - start
	var run := _run()
	match t:
		5:
			run.money = 300
			_rig().zoom_to(CameraRig.Mode.SHOP)
		120:
			_shot("1_regal_zu", Rect2i(800, 60, 400, 420))
		130:
			game.set("phase", 5)  # Phase.SHOP
			_shop().open()
		260:
			_report()
			_shot("2_keine_expansion", Rect2i(800, 60, 400, 420))
		270:
			run.rig.add(Expansion.ROLLBACK)
			run.rig.add(Expansion.OVERFLOW)
			_patches([Patch.make(Patch.VERSIONING, 2)])
		400:
			_report()
			_shot("3_ein_patch", Rect2i(800, 60, 400, 420))
			game.set("_secret_info_src", {"kind": "patch", "index": 0})
			game.set("_secret_info_until", 1e9)
		440:
			_shot("4_hover", Rect2i(800, 60, 400, 420))
			_patches([Patch.make(Patch.firmware_for(Expansion.ROLLBACK)[0])])
		470:
			_report()
			_shot("4b_firmware", Rect2i(800, 60, 400, 420))
			_patches([Patch.make(Patch.VERSIONING, 2)])
			game.set("_secret_info_src", {})
			game.set("_secret_info_until", 0.0)
			game.call("_on_shop_patch_pressed", 0)
		482:
			_shot("5a_flug_start")
		494:
			_shot("5a2_flug")
		500:
			_shot("5_flug")
		540:
			_shot("5b_flug_spaet")
		640:
			_shot("6_angedockt")
		760:
			_shot("7_verkauft", Rect2i(800, 60, 400, 420))
			# Rollback voll: der nächste Kauf fragt nach dem Platz.
			var e := run.rig.get_expansion(Expansion.ROLLBACK)
			for s in Expansion.SLOTS:
				if e.slots[s] == null:
					run.rig.install(Patch.make(Patch.CRASHDUMP, s % 5))
			run.expansions_changed.emit()
			_patches([Patch.make(Patch.DIFF, 4)])
		900:
			_shot("8_voll_angebot", Rect2i(800, 60, 400, 420))
			game.call("_on_shop_patch_pressed", 0)
		1020:
			_shot("9_wahl_am_feld")
			var pick: Dictionary = game.get("_slot_pick")
			pick["result"] = 1
		1060:
			_shot("10_tausch_flug")
		1120:
			_shot("10b_tausch_bruch")
		1300:
			_shot("11_zurueck", Rect2i(800, 60, 400, 420))
			# Schulden mit Rabattcode.
			run.rig.install(Patch.make(Patch.DISCOUNT_CODE, 4))
			run.money = -23
			run.money_changed.emit(run.money)
			_patches([Patch.make(Patch.ADDRESS_SPACE, 0)])
		1440:
			root.warp_mouse(Vector2(20, 700))
		1460:
			_report()
			_shot("12_schulden", Rect2i(800, 60, 400, 420))
		1470:
			run.money = 300
			run.money_changed.emit(run.money)
			game.set("phase", 0)
			run.station_coins = 2
			for i in 4:
				var pack := Pack.number_pack()
				pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)])
				pack.charges = 1
				pack.charges_max = 1
				run.grant_pack(pack)
			run.station_changed.emit()
			_rig().zoom_to(CameraRig.Mode.WORKSHOP)
		1620:
			_shot("13_station_muenzen")
			game.call("_on_station_coin")
		1628:
			_shot("14_muenze_flug")
		1636:
			_shot("14b_muenze_flug")
		1648:
			_shot("14c_muenze_schlitz")
		1760:
			print("OFFERS ", run.station_offers)
			_shot("15_wahl")
			if not run.station_offers.is_empty():
				game.call("_on_station_chosen", run.station_offers[0])
		1900:
			_shot("16_station_offen")
			run.station = ""
			run.station_coins = 2
			run.station_changed.emit()
			# Ohne Stempel und ohne Seelen hat keine Station ein Ziel.
			var uids: Array[int] = []
			for pack in run.owned_packs:
				uids.append(pack.pack_uid)
			run.call("_station_remove", uids)
			run.packs_changed.emit()
			for def: DieDefinition in run.owned_pool:
				if def != null:
					def.essence_id = ""
			run.pool_changed.emit()
		2050:
			print("HAS TARGET ", game.call("_station_has_target"), " coins ", run.station_coins)
			_shot("17_kein_ziel")
		2060:
			return true
	return false
