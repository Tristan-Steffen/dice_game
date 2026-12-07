extends SceneTree
## Sichtprobe AUSLAGE, RUNDE 3 (docs/archive/plan_werkstatt_auslage.md, Abschnitt 8): Würfel-Paket mit
## 2 und 6 Optionen in Ruhe und überfahren, Karten-Paket mit 3 bis 6, die BLOCK-ANSICHT in
## Ruhe und mit überfahrener Ziffer, Nahaufnahmen des Schilds, drei Bilder der Fahrt hinab um
## den Bus-Stich und der Kamera-Rahmen. Jeder Schritt wartet auf seinen Zustand. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 12000 \
##     --script tools/godot_auslage_probe.gd

const OUT := "E:/Generated Images/Fumble/werkstatt_auslage_2026-12-06/runde3/"
const SERIES_EVERY := 5
const SERIES_SHOTS := 3
## Nach erreichtem Zustand noch so viele Bilder (Würfel landen, Netze gehen auf).
const SETTLE := 150
const CAP := 1500

var game: Node
var started := false
var step := 0
var wait := 0
var ready_at := -1
var series := -1
var series_name := ""
var series_started := false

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
		return
	var net := pcv.net_rect(0)
	var center := pcv.global_position + net.get_center()
	var ratio := _screen_px(center, 100.0) / 100.0
	print("MASS %s: zone %s raster %s vertikal %s bucht %s sitz %s zelle %.1f display-px = %.1f bildschirm-px, display %s" % [
		label, pcv.get_global_rect().size, pcv.bay_grid(), pcv._layout_bays()["vertical"],
		pcv.bay_rect(0).size, pcv.slot_rect(0).size, pcv.net_cell(), pcv.net_cell() * ratio,
		pcv.part_rect("info").size])
	if pcv.mode() != PackChoiceView.MODE_BLOCK:
		var area: Rect2 = pcv._frame_rects()["area"]
		for n in range(2, 7):
			var lay := PackChoiceView.bay_layout(area, pcv.seat_size(), n, pcv._unit(), 0.0)
			print("MASS %s: bei %d Optionen raster %s vertikal %s zelle %.1f display-px = %.1f bildschirm-px" % [
				label, n, lay["grid"], lay["vertical"], float(lay["cell"]), float(lay["cell"]) * ratio])
	var pool: Rect2 = (game.call("_deck_glass_rect") as Rect2).abs()
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var top_mid := Vector2(pool.get_center().x, pool.position.y)
	var highest := INF
	var tray: Node = game.get("pool_tray_view")
	if tray != null:
		for mesh: Node in tray.find_children("*", "MeshInstance3D", true, false):
			var mi := mesh as MeshInstance3D
			if mi.is_visible_in_tree():
				var box := mi.get_aabb()
				for c in 8:
					highest = minf(highest, cam.unproject_position(mi.global_transform * box.get_endpoint(c)).y)
	print("MASS %s: kamera vorrat-oberkante tisch y %.1f, auf hoehe 2 y %.1f, hoechster vorrats-punkt y %.1f" % [
		label, cam.unproject_position(screen.pixel_to_world(top_mid)).y,
		cam.unproject_position(screen.pixel_to_world(top_mid) + Vector3.UP * 2.0).y, highest])
	var shown := pcv.info_view()
	if shown != null and String(shown.name) == "Tafel":
		var head := shown.get_node("Titel") as Label
		var body := shown.get_node_or_null("Zeilen") as Label
		print("MASS %s: tafel titel %d px, zeilen %d px (display-px; bildschirm ×%.2f)" % [label,
			head.get_theme_font_size("font_size"),
			body.get_theme_font_size("font_size") if body != null else 0, ratio])

## Das Schild der Kopfleiste, ausgeschnitten und dreifach vergrößert.
func _plate_shot(name: String) -> void:
	var pcv := _pcv()
	var screen: TableScreen = game.get("table_screen")
	var cam := root.get_viewport().get_camera_3d()
	var plate := pcv.part_rect("plate_name")
	plate.position += pcv.global_position
	var a := cam.unproject_position(screen.pixel_to_world(plate.position))
	var b := cam.unproject_position(screen.pixel_to_world(plate.end))
	var box := Rect2(a, Vector2.ZERO).expand(b)
	box = box.grow_individual(box.size.x * 0.8, 12.0, 12.0, 12.0)
	var image := root.get_texture().get_image()
	box = box.intersection(Rect2(Vector2.ZERO, Vector2(image.get_size())))
	if box.size.x < 4.0 or box.size.y < 4.0:
		return
	var crop := image.get_region(Rect2i(box))
	crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_LANCZOS)
	crop.save_png(OUT + name + ".png")

## Deckt ein Würfel-Körper eine Netz-Zelle? Je Bucht die Zahl verdeckter Prüfpunkte (9 je Zelle).
func _occlusion() -> void:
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
		var hidden := 0
		for face in 6:
			var at := pcv.global_position + net.position + DieNetView.cell_position(face, cell)
			for sx in 3:
				for sy in 3:
					var p := at + Vector2(cell * (0.15 + 0.35 * sx), cell * (0.15 + 0.35 * sy))
					var s := cam.unproject_position(screen.pixel_to_world(p))
					for hull in hulls:
						if Geometry2D.is_point_in_polygon(s, hull):
							hidden += 1
							break
		total += hidden
		print("VERDECKT Bucht %d: %d von 54 Prüfpunkten" % [i, hidden])
	print("VERDECKT gesamt: %d (Würfel-Körper %d)" % [total, hulls.size()])

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _riding() -> bool:
	return bool(game.call("_zone_riding"))

func _shows(mode: String, count: int) -> bool:
	var pcv := _pcv()
	if pcv.mode() != mode or not pcv.visible:
		return false
	return (pcv.block_dice().size() if mode == PackChoiceView.MODE_BLOCK
		else pcv.choice.option_count()) == count and not _riding()

## Steht die Kamera an der Werkstatt? Sonst fährt sie hin (eine Fahrt nach der anderen).
func _at_workshop() -> bool:
	var camera: CameraRig = game.get("camera_rig")
	if camera.is_animating:
		return false
	if camera.mode != CameraRig.Mode.WORKSHOP or not (game.get("_choice_home") as Dictionary).is_empty():
		game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
		return false
	return true

## Die Zone ist wieder Werkstatt, und die Kamera steht dort.
func _home_again() -> bool:
	return not _riding() and not bool(game.get("_zone_swapped")) and _at_workshop()

## Die Schritte: Name, Handlung, Bedingung (danach SETTLE Bilder), Bildfolge ja/nein.
func _steps() -> Array:
	var run: GameRun = game.get("run")
	var pcv := _pcv()
	var card := func(sort: String, size: int) -> void:
		pcv.confirmed.emit([])
		run.purchase_card_pack(CardPack.make(sort, size), 0)
	return [
		["1_werkstatt_vorher", func() -> void: pass, _at_workshop, false],
		["fahrt_hinab", func() -> void: run.purchase_dice_pack(DicePack.make(DicePack.SORT_NORMAL, 2), 0),
			func() -> bool: return true, true],
		["2_wuerfel_2_ruhe", func() -> void: pass,
			func() -> bool: return _shows(PackChoiceView.MODE_DICE, 2), false],
		["3_wuerfel_2_hover", func() -> void: pcv._on_slot_hover(0, true),
			func() -> bool: return true, false],
		["4_wuerfel_6_ruhe", func() -> void:
			pcv._on_slot_hover(0, false)
			pcv.confirmed.emit([])
			run.purchase_dice_pack(DicePack.make(DicePack.SORT_SOUL, 6, DicePack.QUALITY_FINE), 0),
			func() -> bool: return _shows(PackChoiceView.MODE_DICE, 6), false],
		["5_wuerfel_6_hover", func() -> void: pcv._on_slot_hover(2, true),
			func() -> bool: return true, false],
		["6_karten_3", func() -> void:
			pcv._on_slot_hover(2, false)
			card.call(CardPack.SORT_NUMBER, CardPack.SIZE_SMALL),
			func() -> bool: return _shows(PackChoiceView.MODE_CARDS, 3), false],
		["7_karten_4", func() -> void: card.call(CardPack.SORT_RUNE, CardPack.SIZE_NORMAL),
			func() -> bool: return _shows(PackChoiceView.MODE_CARDS, 4), false],
		["8_karten_5", func() -> void: card.call(CardPack.SORT_MATERIAL, CardPack.SIZE_LARGE),
			func() -> bool: return _shows(PackChoiceView.MODE_CARDS, 5), false],
		["9_karten_6", func() -> void: card.call(CardPack.SORT_NUMBER, CardPack.SIZE_HUGE),
			func() -> bool: return _shows(PackChoiceView.MODE_CARDS, 6), false],
		["10_werkstatt_nachher", func() -> void: pcv.confirmed.emit([]),
			func() -> bool: return _home_again(), false],
		["11_block_ruhe", func() -> void: game.call("_open_block_view", 0),
			func() -> bool: return _shows(PackChoiceView.MODE_BLOCK, 6), false],
		["12_block_ziffer", func() -> void:
			var best := BlockCardView.best_digit(pcv.block_dice())
			pcv.set_hover_digit(best if best >= 0 else 1),
			func() -> bool: return true, false],
		["13_werkstatt_ende", func() -> void:
			pcv.set_hover_digit(-1)
			game.call("_close_block_view"),
			func() -> bool: return _home_again(), false],
	]

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	var steps := _steps()
	if step >= steps.size():
		return true
	var entry: Array = steps[step]
	var name := String(entry[0])
	if wait == 0:
		(entry[1] as Callable).call()
		ready_at = -1
		series = 0 if bool(entry[3]) else -1
		series_started = false
	wait += 1
	if series >= 0:
		# Die Bildfolge beginnt mit dem ersten Bild der Fahrt.
		if not series_started and (_riding() or wait > CAP):
			series_started = true
		if series_started:
			if series % SERIES_EVERY == 0:
				_shot("%s_%02d" % [name, series / SERIES_EVERY])
			series += 1
			if series >= SERIES_SHOTS * SERIES_EVERY:
				step += 1
				wait = 0
		return false
	if ready_at < 0 and ((entry[2] as Callable).call() or wait > CAP):
		ready_at = wait
		if wait > CAP:
			print("ZEITÜBERSCHREITUNG %s" % name)
	if ready_at >= 0 and wait - ready_at >= SETTLE:
		_measure(name)
		_shot(name)
		var hovering := name.ends_with("hover") or name.ends_with("ziffer")
		if _pcv().mode() != PackChoiceView.MODE_NONE and not hovering:
			_plate_shot("schild_" + name)
		step += 1
		wait = 0
	return false
