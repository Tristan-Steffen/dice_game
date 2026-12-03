extends SceneTree
## Sichtprobe LADESTREIFEN mit FASSUNG (der Vorrat sitzt): der freie Platz um das Pool-Loch
## (gemessen), dann Bilder: Laden weit (Werkstatt-Weitsicht), Pool-Station, ein gewählter Würfel
## auf dem Podest, ein Würfel-Paket mit Ersatz-Entwurf und angeheftetem Würfel, die Fassung nah,
## das Raster offen, die Runde gezurrt und vorgerückt. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 4000 \
##     --script tools/godot_pool_feeder_probe.gd
## Bilder: E:/Generated Images/Fumble/vorrat_fassung_spiel_2026-12-03/

const OUT := "E:/Generated Images/Fumble/vorrat_fassung_spiel_2026-12-03/"

var game: Node
var started := false
var step := 0
var wait := 0
var only_measure := false

func _initialize() -> void:
	only_measure = OS.get_cmdline_user_args().has("measure")
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _px_rect(screen: TableScreen, box: AABB) -> Rect2:
	var a := screen.world_to_pixel(box.position)
	var b := screen.world_to_pixel(box.end)
	return Rect2(a, Vector2.ZERO).expand(b)

func _inside(node: Node, ancestor: Node) -> bool:
	return ancestor != null and (node == ancestor or ancestor.is_ancestor_of(node))

## Alles, was über der Tischfläche steht oder ein Loch ist, als Display-Rechteck mit Namen.
func _obstacles(screen: TableScreen) -> Array:
	var out: Array = []
	for item in _raw_obstacles(screen):
		out.append([item[0], (item[1] as Rect2).abs()])
	return out

func _raw_obstacles(screen: TableScreen) -> Array:
	var out: Array = []
	for entry in screen.deck_furniture([]):
		out.append([String(entry[0]), entry[1]])
	var workshop: WorkshopView = screen.workshop_window
	for rect in workshop.hit_rects():
		out.append(["werkstatt", rect])
	out.append(["vorschau", workshop.preview_rect_px()])
	for slot in TableScreen.MAX_PITS:
		if slot != TableScreen.PIT_POOL and screen.pit_open(slot):
			out.append(["loch%d" % slot, screen.pit_rect(slot)])
	var pool: Node3D = game.get("pool_tray_view")
	var own: Node = game.get("pool_feeder_frame")
	for mesh: VisualInstance3D in game.find_children("*", "VisualInstance3D", true, false):
		if not mesh.is_visible_in_tree() or _inside(mesh, pool) or _inside(mesh, own):
			continue
		if mesh is Label3D or not (mesh is MeshInstance3D or mesh is MultiMeshInstance3D):
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		if box.size.x > 40.0 or box.size.z > 40.0 or box.end.y < 0.005 or box.position.y > 6.0:
			continue
		out.append([String(mesh.get_path()).get_slice("/", 3) + "/" + mesh.name, _px_rect(screen, box)])
	return out

func _measure() -> void:
	var screen: TableScreen = game.get("table_screen")
	var hole: Rect2 = game.get("_pool_row_px")
	var ppw := screen.pixels_per_world()
	print("MASS ppw %.3f loch %s = %.2f x %.2f Welt" % [ppw, hole, hole.size.x / ppw, hole.size.y / ppw])
	var best := {"links": [INF, ""], "rechts": [INF, ""], "oben": [INF, ""], "unten": [INF, ""]}
	for item in _obstacles(screen):
		var r: Rect2 = item[1]
		if r.size.x <= 0.5 and r.size.y <= 0.5:
			continue
		if r.size.x > 2.0 and r.size.y > 2.0 and r.intersects(hole.grow(-1.0)):
			continue
		var band_y := r.position.y < hole.end.y and r.end.y > hole.position.y
		var band_x := r.position.x < hole.end.x and r.end.x > hole.position.x
		if band_y and r.end.x <= hole.position.x + 1.0:
			_keep(best, "links", hole.position.x - r.end.x, item[0])
		if band_y and r.position.x >= hole.end.x - 1.0:
			_keep(best, "rechts", r.position.x - hole.end.x, item[0])
		if band_x and r.end.y <= hole.position.y + 1.0:
			_keep(best, "oben", hole.position.y - r.end.y, item[0])
		if band_x and r.position.y >= hole.end.y - 1.0:
			_keep(best, "unten", r.position.y - hole.end.y, item[0])
	for side: String in best:
		var gap: float = best[side][0]
		print("MASS frei %s %.1f px = %.2f Welt (%s)" % [side, gap, gap / ppw, best[side][1]])
	# Die Licht-Adern im Band über dem Loch (Segmente als Rechtecke).
	var band := Rect2(hole.position.x - 40.0, hole.position.y - 120.0, hole.size.x + 80.0, 120.0)
	for strip: LedStripView in screen.find_children("*", "LedStripView", true, false):
		var paths: Array[PackedVector2Array] = [strip.strip_path, strip.branch_path]
		paths.append_array(strip.rail_paths)
		for path in paths:
			for i in path.size() - 1:
				var seg := Rect2(path[i], Vector2.ZERO).expand(path[i + 1]).grow(8.0)
				if seg.intersects(band):
					print("MASS ader %s %s -> %s (drawn %s)" % [strip.name, path[i], path[i + 1], strip.drawn])
	var graben: Rect2 = screen.workshop_window.drum_pit_rect()
	print("MASS graben %s, Abstand unter dem Loch %.2f Welt" % [graben, (graben.position.y - hole.end.y) / ppw])
	var shaft: LiftShaftView = game.get("pool_shaft")
	if shaft != null:
		print("MASS hohlraum hinten %.2f vorn %.2f" % [shaft.cavity_span(1.0), shaft.cavity_span(-1.0)])

func _keep(best: Dictionary, side: String, gap: float, what: String) -> void:
	if gap < float(best[side][0]):
		best[side] = [gap, what]

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("BILD ", name)

## Ragt ein Teil der Fassung in fremdes Möbel? Jedes Teil als Display-Rechteck gegen alles andere.
func _check_frame() -> void:
	var screen: TableScreen = game.get("table_screen")
	var frame: Node3D = game.get("pool_feeder_frame")
	if frame == null:
		print("MASS keine Fassung")
		return
	var ppw := screen.pixels_per_world()
	var hits := 0
	var whole := Rect2()
	var first := true
	for mesh: VisualInstance3D in frame.find_children("*", "VisualInstance3D", true, false):
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		var r := _px_rect(screen, box)
		whole = r if first else whole.merge(r)
		first = false
		for item in _obstacles(screen):
			var other: Rect2 = item[1]
			if other.size.x > 1.0 and other.size.y > 1.0 and r.intersects(other.grow(-0.5)):
				hits += 1
				print("MASS UEBERLAPP %s mit %s (%s gegen %s)" % [mesh.name, item[0], r, other])
	var hole: Rect2 = game.get("_pool_row_px")
	print("MASS fassung %s, ueber das Loch: links %.2f rechts %.2f oben %.2f unten %.2f Welt, Treffer %d" % [
		whole, (hole.position.x - whole.position.x) / ppw, (whole.end.x - hole.end.x) / ppw,
		(hole.position.y - whole.position.y) / ppw, (whole.end.y - hole.end.y) / ppw, hits])

## Bildschirm-Höhe einer Ziffer (em) an einem Label3D.
func _label_px(label: Label3D) -> float:
	var cam := root.get_viewport().get_camera_3d()
	var at := label.global_position
	return cam.unproject_position(at).distance_to(cam.unproject_position(at + Vector3(label.pixel_size * label.font_size, 0, 0)))

func _numbers(tag: String) -> void:
	var sled: PoolFeederSled = game.get("pool_feeder_sled")
	var frame: PoolFeederFrame = game.get("pool_feeder_frame")
	if sled == null or frame == null:
		return
	print("MASS %s kachel-nummer Sitz1 %.1f px, Sitz2 %.1f, Sitz13 %.1f, Sitz14 %.1f, zaehler %.1f px, zaehler zeigt %s" % [
		tag, _label_px(sled.number(0)), _label_px(sled.number(1)), _label_px(sled.number(12)),
		_label_px(sled.number(13)), _label_px(frame.get_node("Zaehler")), frame.count_shown()])

## Ruhehöhe, Park-Tiefe und die Hübe, in Welt.
func _heights() -> void:
	var pool: DiceTrayView = game.get("pool_tray_view")
	var shaft: LiftShaftView = game.get("pool_shaft")
	print("MASS ruhe %.3f oberseite %.3f park %.3f hub %.3f entwurf %.3f" % [pool.rest_height(),
		pool.rest_height() + DiceTrayView.DIE_SCALE, game.call("_pool_park_depth"),
		_const("POOL_PIN_LIFT"), _const("ASSIGN_HOVER")])
	if shaft != null:
		print("MASS schacht tiefe %.3f park_y %.3f, Würfel-Oberseite im Park %.3f" % [shaft.depth,
			shaft.park_y(), pool.global_position.y + pool.rest_height() + DiceTrayView.DIE_SCALE])

func _const(name: String) -> float:
	return float((game.get_script() as Script).get_script_constant_map().get(name, -1.0))

var _cam: Camera3D
var _rig_cam: Camera3D

## Eine eigene Kamera nah am Vorrat (nur zum Nachsehen): Blick von at auf die Lochmitte + look.
func _detail(at: Vector3, look := Vector3.ZERO) -> void:
	var frame: Node3D = game.get("pool_feeder_frame")
	if _rig_cam == null:
		_rig_cam = root.get_viewport().get_camera_3d()
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 40.0
		game.add_child(_cam)
	var center := frame.global_position + look
	_cam.global_position = center + at
	_cam.look_at(center, Vector3.UP)
	_cam.current = true

func _rig_view() -> void:
	if _rig_cam != null:
		_rig_cam.current = true

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	wait += 1
	if wait < 90:
		return false
	wait = 0
	var rig := game.get("camera_rig") as CameraRig
	var screen: TableScreen = game.get("table_screen")
	var workshop: WorkshopView = screen.workshop_window
	var run: GameRun = game.get("run")
	var pcv: PackChoiceView = game.get("pack_choice_view")
	match step:
		0:
			_measure()
			_check_frame()
			_heights()
			if only_measure:
				return true
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP)
		1:
			_shot("1_laden_weit")
			_numbers("weit")
			game.call("_zoom_to_mode", CameraRig.Mode.POOL)
		2:
			_shot("2_pool_station")
			_numbers("pool")
			workshop.choose_index(8)
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP)
		3:
			_shot("3_podest")
			var sled: PoolFeederSled = game.get("pool_feeder_sled")
			print("MASS podest zustaende %s" % [sled.get("_states")])
			workshop.clear_choice()
			game.call("_zoom_to_mode", CameraRig.Mode.POOL)
		4:
			run.money += 100
			run.purchase_dice_pack(DicePack.roll_shop(), 0)
		5, 6, 7:
			pass
		8:
			print("MASS oeffnung zuordnen %s stufe %d" % [pcv.assigning(), pcv.stage()])
			pcv.assign(0, 3, "Platz 4")
			game.call("_toggle_pool_pin", run.owned_pool[22])
		9:
			var pool: DiceTrayView = game.get("pool_tray_view")
			print("MASS angeheftet y %.3f nachbar %.3f, entwurf %s" % [pool.slot_roots[22].position.y,
				pool.slot_roots[21].position.y, pcv.assignments()])
			_shot("4_entwurf_und_heftung")
			_detail(Vector3(-11.0, 12.0, 0.0), Vector3(2.0, 0.0, 0.0))
		10:
			_shot("5_entwurf_nah")
			_rig_view()
			pcv.confirmed.emit([])
		11:
			_detail(Vector3(-19.0, 14.0, 0.0))
		12:
			_shot("6_fassung_schraeg")
			_detail(Vector3(-4.5, 4.2, 0.0), Vector3(-5.88, 0.0, -4.41))
		13:
			_shot("7_fassung_nah")
			_detail(Vector3(-0.3, 26.0, 0.0))
		14:
			_shot("7b_fassung_oben")
			_rig_view()
			game.call("_zoom_to_mode", CameraRig.Mode.POOL)
		15:
			game.call("_open_deck_glass", true)
		16:
			_shot("8_raster")
			game.call("_close_deck_glass")
		17:
			game.call("_commit_round")
			rig.zoom_to(CameraRig.Mode.POOL)
		18:
			_shot("9_runde_gezurrt")
			_heights()
			game.set("next_draw_index", 9)
			game.call("_refresh_deck_trays")
		19:
			_shot("10_runde_vorgerueckt")
			_numbers("runde")
			_detail(Vector3(-6.0, 7.5, 2.5))
		20:
			_shot("11_detail_runde")
		_:
			return true
	step += 1
	return false
