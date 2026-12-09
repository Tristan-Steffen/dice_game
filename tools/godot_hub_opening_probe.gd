extends SceneTree
## Sichtprobe ÖFFNUNG IM HUB (docs/plan_oeffnung_im_hub.md, Welle 1): Würfel-Paket mit 2 und 6
## Optionen, Karten-Paket mit 3 und 5, die BLOCK-ANSICHT. Jeder Schritt wartet auf seinen
## Zustand, mißt und macht ein Bild. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 5000 \
##     --script tools/godot_hub_opening_probe.gd

const OUT := "E:/Generated Images/Fumble/oeffnung_im_hub_2026-12-08/"
## Nach erreichtem Zustand noch so viele Bilder (Würfel landen, Netze gehen auf).
const SETTLE := 90
const CAP := 900

var game: Node
var started := false
var step := 0
var wait := 0
var ready_at := -1

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _pcv() -> PackChoiceView:
	return game.get("pack_choice_view")

func _screen_px(at_px: Vector2, display: float) -> float:
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var at := screen.pixel_to_world(at_px)
	return cam.unproject_position(at).distance_to(
		cam.unproject_position(at + Vector3(0.0, 0.0, display / screen.pixels_per_world())))

func _measure(label: String) -> void:
	var pcv := _pcv()
	if pcv.mode() == PackChoiceView.MODE_NONE:
		print("MASS %s: keine Auslage" % label)
		return
	var net := pcv.net_rect(0)
	var ratio := _screen_px(pcv.global_position + net.get_center(), 100.0) / 100.0
	print("MASS %s: seite %s raster %s vertikal %s bucht %s sitz %s zelle %.1f display-px = %.1f bildschirm-px, display %s, wurfplatz %s" % [
		label, pcv.get_global_rect(), pcv.bay_grid(), pcv._layout_bays()["vertical"],
		pcv.bay_rect(0).size, pcv.slot_rect(0).size, pcv.net_cell(), pcv.net_cell() * ratio,
		pcv.part_rect("info").size, pcv.luck_px()])

## Deckt ein Würfel-Körper eine Netz-Zelle? Je Bucht die Zahl verdeckter Prüfpunkte (9 je Zelle).
func _occlusion(label: String) -> void:
	var pcv := _pcv()
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var hulls: Array[PackedVector2Array] = []
	var bodies: Array = (game.get("_block_view_ghosts") as Dictionary).values()
	if bodies.is_empty():
		bodies = game.get("_choice_bodies")
	for body: Variant in bodies:
		if not (body is Node3D) or not is_instance_valid(body):
			continue
		var points := PackedVector2Array()
		for mesh: Node in (body as Node3D).find_children("*", "MeshInstance3D", true, false):
			var mi := mesh as MeshInstance3D
			if not mi.is_visible_in_tree():
				continue
			var box := mi.get_aabb()
			for c in 8:
				points.append(cam.unproject_position(mi.global_transform * box.get_endpoint(c)))
		if points.size() >= 3:
			hulls.append(Geometry2D.convex_hull(points))
	var cell := pcv.net_cell()
	var total := 0
	var count := pcv.block_dice().size() if pcv.block_mode() else pcv.choice.option_count()
	for i in count:
		var net := pcv.net_rect(i)
		for face in 6:
			var at := pcv.global_position + net.position + DieNetView.cell_position(face, cell)
			for sx in 3:
				for sy in 3:
					var p := at + Vector2(cell * (0.15 + 0.35 * sx), cell * (0.15 + 0.35 * sy))
					var s := cam.unproject_position(screen.pixel_to_world(p))
					for hull in hulls:
						if Geometry2D.is_point_in_polygon(s, hull):
							total += 1
							break
	print("VERDECKT %s: %d Prüfpunkte (Körper %d)" % [label, total, hulls.size()])

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

## Steht die Seite mit dieser Art und Zahl, und ist gewählt werden dürfen?
func _shows(mode: String, count: int) -> bool:
	var pcv := _pcv()
	if pcv.mode() != mode or not bool(game.call("_auslage_page_shown")):
		return false
	if (game.get("camera_rig") as CameraRig).is_animating:
		return false
	if mode == PackChoiceView.MODE_BLOCK:
		return pcv.block_dice().size() == count
	return pcv.choice.option_count() == count and pcv.choosing()

func _closed() -> bool:
	return _pcv().mode() == PackChoiceView.MODE_NONE and not (game.get("camera_rig") as CameraRig).is_animating

func _steps() -> Array:
	var run: GameRun = game.get("run")
	var pcv := _pcv()
	var card := func(sort: String, size: int) -> void:
		pcv.confirmed.emit([])
		run.purchase_card_pack(CardPack.make(sort, size), 0)
	return [
		["1_wuerfel_2", func() -> void: run.purchase_dice_pack(DicePack.make(DicePack.SORT_NORMAL, 2), 0),
			func() -> bool: return _shows(PackChoiceView.MODE_DICE, 2)],
		["2_wuerfel_6", func() -> void:
			pcv.confirmed.emit([])
			run.purchase_dice_pack(DicePack.make(DicePack.SORT_SOUL, 6, DicePack.QUALITY_FINE), 0),
			func() -> bool: return _shows(PackChoiceView.MODE_DICE, 6)],
		["3_wuerfel_6_hover", func() -> void: pcv._on_slot_hover(2, true),
			func() -> bool: return true],
		["4_karten_3", func() -> void:
			pcv._on_slot_hover(2, false)
			card.call(CardPack.SORT_NUMBER, CardPack.SIZE_SMALL),
			func() -> bool: return _shows(PackChoiceView.MODE_CARDS, 3)],
		["5_karten_5", func() -> void: card.call(CardPack.SORT_MATERIAL, CardPack.SIZE_LARGE),
			func() -> bool: return _shows(PackChoiceView.MODE_CARDS, 5)],
		["6_karten_5_hover", func() -> void: pcv._on_slot_hover(1, true),
			func() -> bool: return true],
		["7_nach_der_oeffnung", func() -> void:
			pcv._on_slot_hover(1, false)
			pcv.confirmed.emit([]),
			_closed],
		["8_block", func() -> void: game.call("_open_block_view", 0),
			func() -> bool: return _shows(PackChoiceView.MODE_BLOCK, 6)],
		["9_werkstatt_ruhe", func() -> void:
			game.call("_close_block_view_hard")
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true),
			func() -> bool:
				var cam: CameraRig = game.get("camera_rig")
				return _closed() and cam.mode == CameraRig.Mode.WORKSHOP and not cam.is_animating],
	]

## Das Maß des INFO-SCHIRMS der Werkstatt (Display- und Bildschirm-px).
func _measure_info() -> void:
	var info: Rect2 = game.get("_info_rect")
	var ratio := _screen_px(info.get_center(), 100.0) / 100.0
	print("MASS info: %s (%.1f × %.1f display-px = %.1f × %.1f bildschirm-px)" % [info,
		info.size.x, info.size.y, info.size.x * ratio, info.size.y * ratio])

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	# Erst wenn der Titel fort ist: davor baut "Neues Spiel" den Lauf noch neu.
	if ms < 12500 or bool(game.call("_hub_page_blocked")):
		return false
	var steps := _steps()
	if step >= steps.size():
		return true
	var entry: Array = steps[step]
	var name := String(entry[0])
	if wait == 0:
		(entry[1] as Callable).call()
		ready_at = -1
	wait += 1
	if ready_at < 0 and ((entry[2] as Callable).call() or wait > CAP):
		ready_at = wait
		if wait > CAP:
			print("ZEITÜBERSCHREITUNG %s" % name)
	if ready_at >= 0 and wait - ready_at >= SETTLE:
		_measure(name)
		_measure_info()
		if _pcv().mode() == PackChoiceView.MODE_DICE or _pcv().mode() == PackChoiceView.MODE_BLOCK:
			_occlusion(name)
		_shot(name)
		step += 1
		wait = 0
	return false
