extends SceneTree
## Sichtprobe ESSENZ im echten Spiel: Lager, Prägebank mit Ampullen, das Einlaufen in Schritten, die Pakete an der
## Theke und ihre Öffnung im Hub.
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_essenz_probe.gd [-- theke]
## Bilder: E:/Generated Images/Fumble/essenz_spiel_2026-12-22/

const OUT := "E:/Generated Images/Fumble/essenz_spiel_2026-12-22/"
const STOCK := [Essence.NEON, Essence.CHERENKOV, Essence.SOLAR_WIND, Essence.AURORA, Essence.ACETYLENE,
	Essence.BLACK_LIGHT]

var game: Node
var frame := 0
var start := -1
var skip := 0
var uids: Array[int] = []
var theke := OS.get_cmdline_user_args().has("theke")

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	seed(7)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _open_shop(run: GameRun, shop: ShopController, rig: CameraRig) -> void:
	run.money = 300
	game.set("phase", 5)  # Phase.SHOP
	shop.open()
	rig.zoom_to(CameraRig.Mode.SHOP)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	var rig: CameraRig = game.get("camera_rig")
	if start < 0:
		if frame > 120 and not rig.is_animating:
			start = frame
		return false
	var run: GameRun = game.get("run")
	var screen: TableScreen = game.get("table_screen")
	var bench := screen.press_bench
	var shop: ShopController = game.get("charm_shop")
	match frame - start + skip:
		5:
			for k in [0, 2, 3, 5]:
				run.owned_pool[k].set_essence([Essence.NEON, "", Essence.SOLAR_WIND, Essence.AURORA, "", Essence.BLACK_LIGHT][k])
			for id: String in STOCK:
				uids.append(run.grant_pack(Pack.essence_card(id)).pack_uid)
			for pack: Pack in [Pack.number_pack(), Pack.material_pack()]:
				run.grant_pack(pack)
			if theke:
				_open_shop(run, shop, rig)
				skip = 415
			else:
				game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
		170:
			_shot("1_werkstatt")
			screen.workshop_window.slot_pack(uids[1])
		240:
			bench.pick_up(uids[1])
			bench.hover_at(bench.soul_rect(1).get_center())
		260:
			_shot("2_essenz_ueber_wuerfel")
			bench.click(bench.soul_rect(1).get_center())
			bench.hover_at(Vector2(-1e9, -1e9))
		280:
			_shot("3_angeheftet")
			bench.request_press()
			print("PLAN ", bench.plan().size(), " '", bench.error_text(), "' laeuft ", bench.ceremony_running())
		290, 302, 314, 330, 350:
			_shot("4_laeuft_%d" % (frame - start))
		420:
			if not theke:
				_shot("5_danach")
				return true
		500:
			for seat in 4:
				shop.packs[seat] = CardPack.make(CardPack.SORT_SOUL, seat)
				shop.pack_prices[seat] = 5
				shop.pack_bought[seat] = false
				game.call("_restock_shop_seat", seat, false)
		560, 680:
			_shot("6_theke_%d" % (frame - start + skip))
		682:
			shop.buy_pack(3)
		900:
			_shot("7_oeffnung")
			return true
	return false
