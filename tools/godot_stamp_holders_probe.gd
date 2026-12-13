extends SceneTree
## Sichtprobe STEMPEL ÜBERALL (Welle 4): Theke mit drei Stempel-Paketen (drei Güten) samt
## Sichtfenster und einem losen Stempel im Schubfach, die Öffnung eines Royal-Pakets mit einer
## 4 × 4-Option (in der Fertigung und gewählt), der Wett-Tresen mit Stempel, das Brett nah und
## das Lager nah. Druckt die gemessenen Rechtecke. Aufruf:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_stamp_holders_probe.gd
## TEIL=B fährt Wette, Brett und Lager, sonst Theke und Öffnung.

const OUT := "E:/Generated Images/Fumble/stempel_halter_spiel_2026-12-13/"
const SETTLE := 30
const CAP := 240

var game: Node
var cam: Camera3D
var frame := 0
var start := -1
var step := 0
var wait := 0
var ready_at := -1
var uids: Array[int] = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	GameRun.secret_projector_chance = 0.0
	GameRun.secret_powerbank_chance = 0.0
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 0.3
	cam.far = 2000.0
	root.add_child(cam)

func _screen() -> TableScreen:
	return game.get("table_screen")

func _bench() -> PressBenchView:
	return _screen().press_bench

func _run() -> GameRun:
	return game.get("run")

func _shop() -> ShopController:
	return game.get("charm_shop")

func _rig() -> CameraRig:
	return game.get("camera_rig")

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("SHOT ", name)

func _look(target: Vector3, dir: Vector3, dist: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(target + dir.normalized() * dist, target, Vector3.RIGHT)
	cam.current = true

func _game_cam() -> void:
	cam.current = false
	var view := _rig().get_node_or_null("Camera3D") as Camera3D
	if view == null:
		for child in _rig().find_children("*", "Camera3D", true, false):
			view = child as Camera3D
	if view != null:
		view.current = true

func _px_world(px: Vector2) -> Vector3:
	return _screen().pixel_to_world(px)

func _royal_pack() -> CardPack:
	var card_pack := CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_ROYAL)
	var front := Pack.tiered(Pack.by_type(Pack.TYPE_NUMBER), Pack.TIER_KOLOSSAL)
	var tries := 0
	while front.stamp.shape_id != BossStamp.RING4 and tries < 200:
		front = Pack.tiered(Pack.by_type(Pack.TYPE_NUMBER), Pack.TIER_KOLOSSAL)
		tries += 1
	card_pack.front = front
	return card_pack

func _force_counter() -> void:
	var run := _run()
	run.money = 999
	run.energy = run.energy_cap()
	var list: Array[Resource] = [CardPack.make(CardPack.SORT_MATERIAL, CardPack.QUALITY_STANDARD),
		CardPack.make(CardPack.SORT_RUNE, CardPack.QUALITY_FINE), _royal_pack(), Pack.roll_special_pack()]
	(list[0] as CardPack).front_card()
	(list[1] as CardPack).front_card()
	var shop := _shop()
	shop.spread.packs = list
	var prices: Array[int] = []
	for pack in list:
		prices.append(ShopStock.pack_price(run, pack))
	shop.spread.pack_prices = prices
	var bought: Array[bool] = []
	bought.resize(list.size())
	bought.fill(false)
	shop.spread.pack_bought = bought
	shop._show()
	run.secret_stock[1] = run._secret_engraving_offer()
	game.call("_write_shop_packs")

func _measure_counter() -> void:
	var screen := _screen()
	var ppw := screen.pixels_per_world()
	print("PPW ", ppw, " Sichtfenster welt ", CardPackView.window_world())
	for key: String in ["pack0", "bay1"]:
		var r := screen.secret_part_px(key)
		print("PART ", key, " ", r, " welt ", r.size / ppw)
	var body: SecretShopBody = game.get("secret_body")
	var ware := body.ware(1)
	var stamp := SecretShopBody.stamp_of(ware)
	print("SCHUBFACH stempel ", stamp != null, " raster ", SecretShopBody.DRAWER_GRID,
		" = ", Vector2(SecretShopBody.DRAWER_GRID) * StampBody.default_cell(), " in ", SecretShopView.BAY_INNER)
	var cells: Dictionary = game.get("shop_pack_cells")
	for seat: int in cells:
		var node: Node3D = cells[seat]
		print("WANNE ", seat, " ", node.name, " pos ", node.global_position, " sichtbar ", node.is_visible_in_tree())
		var st := SecretShopBody.stamp_of(node)
		if st != null:
			print("  stempel pos ", st.global_position, " sichtbar ", st.is_visible_in_tree(), " zellen ", st.cell_count(), " gebaut ", st.cells_built(), " zustand ", st.state())

func _measure_opening() -> void:
	var view: PackChoiceView = game.get("pack_choice_view")
	var ppw := _screen().pixels_per_world()
	print("SEITE ", view.page_rect_px(), " fläche ", view.lineup_area_px(), " passt ", view.bays_fit())
	for i in 3:
		var bay := view.bay_rect(i)
		var grid := view.grid_rect(i)
		print("BUCHT %d %s raster %s (%.2f welt) schild '%s'" % [i, bay, grid, grid.size.x / ppw,
			view.bay_label(i).replace("\n", " / ")])
	var bodies: Array = game.get("_choice_bodies")
	for body in bodies:
		var stamp := body as StampBody
		if stamp != null:
			print("  stempel zellen %d gebaut %d fertigung %s" % [stamp.cell_count(), stamp.cells_built(),
				stamp.fabricating()])

func _grant_cards() -> void:
	var shapes := [BossStamp.LINIE3, BossStamp.WINKEL3, BossStamp.PUNKT, BossStamp.PAAR]
	var sorts := [1, 2, 0, 1]
	for i in shapes.size():
		var pack: Pack
		match sorts[i]:
			1: pack = Pack.material_pack()
			2: pack = Pack.dice_mod_pack()
			_: pack = Pack.number_pack()
		var template: Array = pack.stamp.cells if pack.stamp != null else []
		var cells: Array = []
		for k in (BossStamp.SHAPES[shapes[i]] as Array).size():
			cells.append(StampNet.value_cell(3 + i) if template.is_empty() or sorts[i] == 0 else template[0]["cell"])
		pack.stamp = BossStamp.make(shapes[i], cells)
		pack.charges = 2
		pack.charges_max = 3
		uids.append(_run().grant_pack(pack).pack_uid)

func _over(col: int, row: int) -> Vector2:
	return _bench().board_cell_rect(Vector2i(col, row)).get_center()

func _dock_board(i: int, col: int, row: int) -> void:
	var workshop: WorkshopView = _screen().workshop_window
	workshop.slot_pack(uids[i])
	_bench().hover_at(_over(col, row))
	_bench().click(_over(col, row))

func _steps() -> Array:
	return [
		["1_theke", func() -> void:
			game.set("phase", 5)
			_shop().open()
			_force_counter()
			_rig().zoom_to(CameraRig.Mode.SHOP),
			func() -> bool:
				if game.get("phase") != 5:
					print("  phase zurückgesetzt: ", game.get("phase"))
					game.set("phase", 5)
				if _rig().mode != CameraRig.Mode.SHOP and not _rig().is_animating:
					_rig().zoom_to(CameraRig.Mode.SHOP)
				return _rig().mode == CameraRig.Mode.SHOP and not _rig().is_animating],
		["2_theke_nah", func() -> void:
			_measure_counter()
			var r := _screen().secret_part_px("pack2")
			_look(_px_world(r.get_center()) + Vector3(-1.5, 0, 0), Vector3(-0.6, 1.0, 0.3), 22.0, 30.0),
			func() -> bool: return true],
		["3_schubfach_nah", func() -> void:
			var cells: Dictionary = game.get("shop_pack_cells")
			var root3: Node3D = cells.get(3)
			if root3 != null:
				var st := SecretShopBody.stamp_of(root3)
				print("SONDER root scale ", root3.global_transform.basis.get_scale(), " stempel scale ",
					st.global_transform.basis.get_scale() if st != null else Vector3.ZERO)
				for child in root3.find_children("*", "VisualInstance3D", true, false):
					var v := child as VisualInstance3D
					print("  teil ", v.name, " sichtbar ", v.is_visible_in_tree(), " aabb ", v.get_aabb().size, " lagen ", v.layers)
			var r := _screen().secret_part_px("bay1")
			_look(_px_world(r.get_center()), Vector3(-0.45, 1.0, 0.0), 22.0, 30.0),
			func() -> bool: return true],
		["4_oeffnung_fertigung", func() -> void:
			_game_cam()
			_shop().buy_pack(2),
			func() -> bool:
				var bodies: Array = game.get("_choice_bodies")
				for body in bodies:
					var stamp := body as StampBody
					if stamp != null and stamp.fabricating() and stamp.fab_share() > 0.3:
						return true
				return false],
		["5_oeffnung_gewaehlt", func() -> void:
			pass,
			func() -> bool:
				var view: PackChoiceView = game.get("pack_choice_view")
				if view.choosing() and view.selected_index() < 0:
					view.toggle(0)
					_measure_opening()
				return view.choosing() and view.selected_index() == 0],
		["6_wette", func() -> void:
			var view: PackChoiceView = game.get("pack_choice_view")
			if view.choosing():
				view._on_take_pressed()
			var panel: SideBetPanel = game.call("_side_bet_panel")
			if panel != null and not panel.offers.is_empty():
				var bet: SideBet = panel.offers[0]
				bet.payout_kind = SideBet.Payout.PACKS
				bet.reward_pack_type = Pack.TYPE_MATERIAL
				bet._fixed_card = null
			_rig().zoom_to(CameraRig.Mode.SIDE_BETS),
			func() -> bool: return _rig().mode == CameraRig.Mode.SIDE_BETS and not _rig().is_animating],
		["6b_wette_nah", func() -> void:
			var panel: SideBetPanel = game.call("_side_bet_panel")
			var rects := panel.counter_rects()
			for r in rects:
				print("WETT-PLOT ", r, " welt ", r.size / _screen().pixels_per_world())
			# Gewinn-Stapel wie auf dem Tresen: ein Stempel (Einzelwette), drei (zusammengelegt).
			var counts := [1, 3, 2]
			for k in rects.size():
				var packs: Array[Pack] = []
				for n in counts[k % counts.size()]:
					packs.append(Pack.tiered(Pack.by_type([Pack.TYPE_NUMBER, Pack.TYPE_MATERIAL,
						Pack.TYPE_DICE_MOD][n % 3]), Pack.TIER_NORMAL))
				var stack := BetCardStack.new()
				game.add_child(stack)
				var span := rects[k].size.x / _screen().pixels_per_world()
				stack.setup(packs, span)
				stack.seat_hard(_px_world(rects[k].get_center()) + Vector3.UP * 0.02)
				print("STAPEL %d: %d Stempel, nebeneinander %s, spanne %.2f" % [k, packs.size(),
					stack.side_by_side(), span])
			var mid := (rects[0].get_center() + rects[rects.size() - 1].get_center()) * 0.5
			_look(_px_world(mid), Vector3(-0.35, 1.0, 0.0), 16.0, 34.0),
			func() -> bool: return true],
		["7_brett_nah", func() -> void:
			game.set("phase", 0)
			_shop().close()
			game.call("_go_to_bench_block", 0)
			_grant_cards()
			_dock_board(1, 2, 3)
			_dock_board(0, 1, 1)
			(_screen().workshop_window as WorkshopView).slot_pack(uids[2])
			_bench().hover_at(_over(5, 0))
			_look(_screen().pixel_to_world(_bench().board_rect().get_center()), Vector3(-0.35, 1.0, 0.0), 26.0, 34.0),
			func() -> bool: return _bench().laid().size() >= 2],
		["8_lager_nah", func() -> void:
			print("BRETT fehler '%s' liegt %d" % [_bench().error_text(), _bench().laid().size()])
			for entry in _bench().laid():
				print("  liegt ", entry["seat"], " ", entry["cells"], " ", Pack.stamp_line(_run().pack_by_uid(int(entry["uid"]))))
			for slot in 6:
				print("  spalte %d geändert %s" % [slot, _bench().changed_faces(slot)])
			_bench().drop_held()
			var workshop: WorkshopView = _screen().workshop_window
			var r := workshop.store_rect_global()
			_look(_px_world(r.get_center()), Vector3(-0.35, 1.0, 0.0), 30.0, 34.0),
			func() -> bool: return true],
	]

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		if frame > 120 and not _rig().is_animating:
			start = frame
			if OS.get_environment("TEIL") == "B":
				step = 5
		return false
	var steps := _steps()
	if step >= steps.size() or (step >= 5 and OS.get_environment("TEIL") != "B"):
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
	var settle := 2 if name == "4_oeffnung_fertigung" else (200 if name == "7_brett_nah" else SETTLE)
	if ready_at >= 0 and wait - ready_at >= settle:
		_shot(name)
		step += 1
		wait = 0
	return false
