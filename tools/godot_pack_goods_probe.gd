extends SceneTree
## Sichtprobe der PAKET-WAREN (PackGoodsBody, Plan docs/plan_paket_magazin.md) im echten Spiel: ein Blatt
## mit jeder Sorte in jeder Seltenheit und zwei Auslagen der Theke, Kauf eines Sonder- und eines Modul-Pakets, die Bank.
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 1200 \
##     --script tools/godot_pack_goods_probe.gd
## Bilder: E:/Generated Images/Fumble/paket_waren_2026-12-21/

const OUT := "E:/Generated Images/Fumble/paket_waren_2026-12-21/"
const SHELVES := [["zahlen", "material", "seelen", "module"], ["zahlen", "sonder", "seelen", "module"]]
const RARITIES := [[0, 1, 2, 3], [4, 3, 1, 1]]

var game: Node
var frame := 0
var start := -1
var sheet: SubViewport
var strip: Image

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	seed(7)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _build_sheet() -> void:
	var at := Vector3(0, 120, 0)
	StationParts.box(game, "Boden", Vector3(60, 0.2, 80), at - Vector3.UP * 0.1, StationParts.lit(Color(0.02, 0.022, 0.03)))
	for row in Pack.RARITIES.size():
		for i in PackGoodsBody.KINDS.size():
			var body := PackGoodsBody.new()
			game.add_child(body)
			body.setup(PackGoodsBody.KINDS[i], row)
			body.global_position = at + Vector3((2.0 - row) * 5.3, 0, (i - 2.0) * 6.2)
	sheet = SubViewport.new()
	sheet.size = Vector2i(1500, 1000)
	sheet.world_3d = root.world_3d
	sheet.msaa_3d = Viewport.MSAA_4X
	sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sheet)
	var cam := Camera3D.new()
	cam.fov = 21.0
	cam.near = 0.5
	cam.far = 200.0
	sheet.add_child(cam)
	cam.look_at_from_position(at + Vector3(-26, 54, 0), at, Vector3(1, 0, 0))
	cam.current = true

## Legt feste Pakete über den echten Weg aus: der Laden meldet sie, scene_root stellt sie.
func _stock(shelf: int) -> void:
	var shop: ShopController = game.get("charm_shop")
	var run: GameRun = game.get("run")
	for seat in SHELVES[shelf].size():
		var kind: String = SHELVES[shelf][seat]
		var rarity: int = RARITIES[shelf][seat]
		shop.packs[seat] = ModulePack.make(rarity) if kind == PackGoodsBody.KIND_MODULE \
			else CardPack.make(PackGoodsBody.KIND_OF_SORT.find_key(kind), rarity)
		shop.pack_prices[seat] = ShopStock.pack_price(run, shop.packs[seat])
		shop.pack_bought[seat] = false
		game.call("_restock_shop_seat", seat, false)

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _keep(shelf: int) -> void:
	var image := root.get_texture().get_image()
	image.save_png(OUT + "theke_%d.png" % (shelf + 1))
	image.convert(Image.FORMAT_RGB8)
	var crop := image.get_region(Rect2i(340, 340, 600, 135))
	crop.resize(1500, 338, Image.INTERPOLATE_LANCZOS)
	if strip == null:
		strip = Image.create_empty(1500, 686, false, Image.FORMAT_RGB8)
	strip.blit_rect(crop, Rect2i(0, 0, 1500, 338), Vector2i(0, shelf * 348))

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	var rig: CameraRig = game.get("camera_rig")
	if start < 0:
		if frame > 120 and not rig.is_animating:
			start = frame
		return false
	var shop: ShopController = game.get("charm_shop")
	match frame - start:
		5:
			(game.get("run") as GameRun).money = 300
			game.set("phase", 5)  # Phase.SHOP
			shop.open()
			rig.zoom_to(CameraRig.Mode.SHOP)
			_build_sheet()
		14:
			sheet.get_texture().get_image().save_png(OUT + "blatt.png")
			sheet.queue_free()
		120:
			_stock(0)
		140:
			_keep(0)
			_stock(1)
		160:
			_keep(1)
			strip.save_png(OUT + "theke_nah.png")
			shop.buy_pack(1)
		185:
			_shot("kauf_flug")
		300:
			_shot("kauf_wahl")
			var run: GameRun = game.get("run")
			run.confirm_pack_choice(run.current_pack_choice(), [0])
			game.call("_sync_pack_choice")
		400:
			rig.zoom_to(CameraRig.Mode.SHOP)
		460:
			shop.buy_pack(3)
		530:
			_shot("modul_offen_1")
		545:
			_shot("modul_offen_2")
		640:
			_shot("modul_offen_3")
			var run: GameRun = game.get("run")
			while not run.pending_parts.is_empty():
				run.discard_pending_part(0)
		700:
			rig.zoom_to(CameraRig.Mode.BANK)
		800:
			_shot("bank")
			var packs := game.find_child("Pakete", true, false) as Node3D
			var box := AABB()
			for mesh: MeshInstance3D in packs.find_children("*", "MeshInstance3D", true, false) + ([packs] if packs is MeshInstance3D else []):
				var part := mesh.global_transform * mesh.get_aabb()
				box = part if box.size == Vector3.ZERO else box.merge(part)
			var cam := Camera3D.new()
			cam.far = 2000.0
			root.add_child(cam)
			cam.look_at_from_position(box.get_center() + Vector3(-box.size.length() * 0.75, box.size.length() * 0.75, 0.0), box.get_center())
			cam.make_current()
		804:
			_shot("bank_nah")
			print("FERTIG")
			return true
	return false
