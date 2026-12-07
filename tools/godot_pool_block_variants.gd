extends SceneTree
## Entwürfe VORRAT in BLÖCKEN (2026-12-07): drei Fassungen, je im Spiel um die echten Würfel
## gebaut (Schlitten und Fassung versteckt, die Würfel längs der Reihe umgesetzt - das Spiel
## schreibt am Vorrat nur x und y). Der Grundriß des Lochs bleibt.
##   A · KASSETTE      Kasten je Block, Leuchtrinne, großes Nummernschild links, Teilung 2,40
##   B · SCHUBLADE     Schrank mit hohen Trennstegen, Schubladen-Front mit Leuchtstreifen, Teilung 2,40
##   C · LICHTSCHIENE  kein Kasten: sechs Würfel dicht auf einer Leuchtschiene, Teilung 2,10
## Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 5000 \
##     --script tools/godot_pool_block_variants.gd
## Bilder: E:/Generated Images/Fumble/vorrat_bloecke_2026-12-07/entwuerfe/

const OUT := "E:/Generated Images/Fumble/vorrat_bloecke_2026-12-07/entwuerfe/"
const VARIANTS := ["a_kassette", "b_schublade", "c_lichtschiene"]
const ROWS := 5
const COLS := 6
const ROW_PITCH := 2.94
const LANE_HALF := 8.79
const DIE := 1.92

var game: Node
var started := false
var step := 0
var wait := 0
var _cam: Camera3D
var _rig_cam: Camera3D
var _root: Node3D
var _variant := 0
var _palette := {}
var _dice_z: Array[float] = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + "%s_%s.png" % [VARIANTS[_variant], name])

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

# --- Werkzeug ---------------------------------------------------------------------------

func _row_x(r: int) -> float:
	return (float(ROWS - 1) * 0.5 - float(r)) * ROW_PITCH

func _state_color(r: int) -> Color:
	var key := PoolFeederSled.NAECHSTER if r == 0 else PoolFeederSled.DA
	return _palette.get(key, Color(0.15, 0.35, 0.75))

func _lit(c: Color) -> StandardMaterial3D:
	return StationParts.lit(c)

func _brass() -> Material:
	return StationParts.steel(PoolFeederSled.GOLD, 0.3)

func _box(host: Node3D, name: String, size: Vector3, at: Vector3, mat: Material) -> void:
	StationParts.box(host, name, size, at, mat)

## Rahmenring: außen outer, innen inner (x, z), Höhe von y0 bis y1.
func _ring(host: Node3D, name: String, center: Vector2, outer: Vector2, inner: Vector2, y0: float,
		y1: float, mat: Material) -> void:
	StationParts.swarm(host, name, StationParts.frame_boxes(center, outer, inner, (y0 + y1) * 0.5, y1 - y0), mat)

## Senkrechte Schrift, Blick nach -X (zum Betrachter).
func _front_label(host: Node3D, name: String, text: String, at: Vector3, height: float, color: Color) -> void:
	var node := StationParts.label(host, name, text, at, height, color)
	node.basis = Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))

## Die Würfel einer Reihe auf z-Mitten setzen.
func _place_dice(centers: Array[float]) -> void:
	_dice_z = centers
	_apply_dice()

func _apply_dice() -> void:
	var pool: DiceTrayView = game.get("pool_tray_view")
	for i in pool.slot_roots.size():
		var c := i % COLS
		if c < _dice_z.size():
			pool.slot_roots[i].position.z = _dice_z[c]

func _centers(pitch: float, mid: float) -> Array[float]:
	var out: Array[float] = []
	for c in COLS:
		out.append(mid + (float(c) - float(COLS - 1) * 0.5) * pitch)
	return out

## Der gemeinsame Rahmen um das Loch (ersetzt die Fassung, deren Pfeile die alte Teilung zeigen).
func _frame(host: Node3D, half: Vector2) -> void:
	var lac := MagazinTrayDress.lacquer()
	var steel := StationParts.steel(ChipFrameView.STEEL, 0.4)
	var outer := Vector2(half.x * 2.0 + 0.45 + 0.92, half.y * 2.0 + 0.9)
	var center := Vector2((0.92 - 0.45) * 0.5, 0.0)
	_ring(host, "Rahmen", center, outer, Vector2(half.x * 2.0 + 0.16, half.y * 2.0 + 0.16), 0.004, 0.24, lac)
	_ring(host, "Fase", Vector2.ZERO, Vector2(half.x * 2.0 + 0.16, half.y * 2.0 + 0.16), half * 2.0, 0.004, 0.27, steel)
	StationParts.label(host, "Titel", "VORRAT · 5 BLÖCKE × 6", Vector3(half.x + 0.5, 0.25, -half.y + 3.2), 0.3,
		PoolFeederFrame.SILK)

func _build(index: int) -> void:
	var pool: DiceTrayView = game.get("pool_tray_view")
	var frame: PoolFeederFrame = game.get("pool_feeder_frame")
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	_root.name = "Entwurf"
	pool.add_child(_root)
	_frame(_root, frame.half)
	match index:
		0: _build_kassette()
		1: _build_schublade()
		2: _build_lichtschiene()

# --- A · KASSETTE -----------------------------------------------------------------------

func _build_kassette() -> void:
	var pitch := 2.40
	var plate_w := 3.0
	var dice_from := -LANE_HALF + plate_w + 0.25
	var mid := (dice_from + LANE_HALF) * 0.5
	_place_dice(_centers(pitch, mid))
	var lac := MagazinTrayDress.lacquer()
	var epoxy := _lit(PoolFeederSled.EPOXY)
	var depth := 2.6
	for r in ROWS:
		var node := Node3D.new()
		node.position.x = _row_x(r)
		_root.add_child(node)
		var col := _state_color(r)
		_box(node, "Platte", Vector3(depth, 0.066, LANE_HALF * 2.0), Vector3(0, 0.037, 0), lac)
		_ring(node, "Wand", Vector2.ZERO, Vector2(depth - 0.01, LANE_HALF * 2.0 - 0.01),
			Vector2(depth - 0.17, LANE_HALF * 2.0 - 0.17), 0.07, 0.55, lac)
		_ring(node, "Kante", Vector2.ZERO, Vector2(depth - 0.03, LANE_HALF * 2.0 - 0.03),
			Vector2(depth - 0.15, LANE_HALF * 2.0 - 0.15), 0.55, 0.575, _lit(col))
		# Trennwand zwischen Schild und Würfeln.
		_box(node, "Steg", Vector3(depth - 0.18, 0.48, 0.08), Vector3(0, 0.31, dice_from - 0.12), lac)
		# Leuchtrinne unter den sechs Würfeln.
		var run := LANE_HALF - 0.1 - dice_from
		_box(node, "Rinne", Vector3(2.1, 0.012, run), Vector3(0, 0.08, dice_from + run * 0.5), _lit(col * 0.45))
		for z in _dice_z:
			_ring(node, "Sitz", Vector2(0, z), Vector2(2.18, 2.18), Vector2(2.0, 2.0), 0.071, 0.11, _brass())
		# Nummernschild: Glasblock mit großer Ziffer.
		var pz := -LANE_HALF + 0.1 + plate_w * 0.5 - 0.05
		_box(node, "Schild", Vector3(depth - 0.4, 0.3, plate_w - 0.3), Vector3(0, 0.22, pz), epoxy)
		_ring(node, "SchildRand", Vector2(0, pz), Vector2(depth - 0.36, plate_w - 0.26),
			Vector2(depth - 0.5, plate_w - 0.4), 0.07, 0.4, _brass())
		StationParts.label(node, "Block", "BLOCK", Vector3(0.68, 0.38, pz), 0.3, col)
		StationParts.label(node, "Nr", str(r + 1), Vector3(-0.22, 0.38, pz), 1.35, col)

# --- B · SCHUBLADE ----------------------------------------------------------------------

func _build_schublade() -> void:
	var pitch := 2.40
	var mid := 1.2
	_place_dice(_centers(pitch, mid))
	var lac := MagazinTrayDress.lacquer()
	var steel := StationParts.steel(ChipFrameView.STEEL, 0.4)
	var felt := _lit(Color(0.03, 0.035, 0.045))
	var frame: PoolFeederFrame = game.get("pool_feeder_frame")
	var half: Vector2 = frame.half
	# Schrank: Trennstege zwischen den Schubladen, voll hoch, mit Stahl-Deckleiste.
	for k in ROWS + 1:
		var x := _row_x(0) + ROW_PITCH * 0.5 - float(k) * ROW_PITCH
		x = clampf(x, -half.x + 0.17, half.x - 0.17)
		_box(_root, "Steg%d" % k, Vector3(0.32, 0.95, LANE_HALF * 2.0), Vector3(x, 0.475, 0), lac)
		_box(_root, "Leiste%d" % k, Vector3(0.34, 0.03, LANE_HALF * 2.0), Vector3(x, 0.965, 0), steel)
	for r in ROWS:
		var node := Node3D.new()
		node.position.x = _row_x(r)
		_root.add_child(node)
		var col := _state_color(r)
		var inner := ROW_PITCH - 0.34
		_box(node, "Boden", Vector3(inner, 0.06, LANE_HALF * 2.0), Vector3(0, 0.03, 0), felt)
		for z in _dice_z:
			_ring(node, "Mulde", Vector2(0, z), Vector2(2.2, 2.2), Vector2(2.0, 2.0), 0.06, 0.2, lac)
		# Front der Schublade: hohe Blende vorn (-X) mit Leuchtstreifen und Griff.
		var fx := -inner * 0.5 + 0.09
		_box(node, "Blende", Vector3(0.16, 0.8, LANE_HALF * 2.0 - 0.1), Vector3(fx, 0.46, 0), lac)
		_box(node, "Streifen", Vector3(0.02, 0.09, LANE_HALF * 2.0 - 0.6), Vector3(fx - 0.09, 0.78, 0.1), _lit(col))
		_front_label(node, "Text", "BLOCK %d" % (r + 1), Vector3(fx - 0.095, 0.42, -LANE_HALF + 2.0), 0.42, col)
		_box(node, "Griff", Vector3(0.12, 0.12, 2.2), Vector3(fx - 0.14, 0.45, 2.6), _brass())
		# Seitliches Schild auf dem Schrankboden links.
		StationParts.label(node, "Nr", str(r + 1), Vector3(0.1, 0.07, -LANE_HALF + 1.4), 1.2, col)

# --- C · LICHTSCHIENE -------------------------------------------------------------------

func _build_lichtschiene() -> void:
	var pitch := 2.10
	var mid := 1.55
	_place_dice(_centers(pitch, mid))
	var steel := StationParts.steel(ChipFrameView.STEEL, 0.4)
	var frame: PoolFeederFrame = game.get("pool_feeder_frame")
	var half: Vector2 = frame.half
	_box(_root, "Grund", Vector3(half.x * 2.0, 0.02, half.y * 2.0), Vector3(0, 0.01, 0), _lit(Color(0.012, 0.014, 0.018)))
	for r in ROWS:
		var node := Node3D.new()
		node.position.x = _row_x(r)
		_root.add_child(node)
		var col := _state_color(r)
		var from := _dice_z[0] - DIE * 0.5 - 0.35
		var to := _dice_z[COLS - 1] + DIE * 0.5 + 0.35
		var run := to - from
		# Die Schiene: Stahlbett, darin der Leuchtkern.
		_box(node, "Bett", Vector3(2.3, 0.05, run), Vector3(0, 0.045, from + run * 0.5), steel)
		_box(node, "Kern", Vector3(1.6, 0.025, run - 0.2), Vector3(0, 0.08, from + run * 0.5), _lit(col * 0.8))
		for z in [from - 0.12, to + 0.12]:
			_box(node, "Kappe", Vector3(2.4, 0.4, 0.24), Vector3(0, 0.2, z), _brass())
		# Großes Ziffernfeld links vor der Schiene.
		var pz := (-LANE_HALF + from - 0.24) * 0.5
		_ring(node, "Feld", Vector2(0, pz), Vector2(2.3, 2.3), Vector2(2.1, 2.1), 0.02, 0.06, _lit(col * 0.6))
		StationParts.label(node, "Nr", str(r + 1), Vector3(-0.05, 0.07, pz), 1.6, col)

# --- Ablauf -----------------------------------------------------------------------------

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	var sled: Node3D = game.get("pool_feeder_sled")
	var frame: Node3D = game.get("pool_feeder_frame")
	if sled != null:
		sled.visible = _root == null
	if frame != null:
		frame.visible = _root == null
	if _root != null:
		_apply_dice()
	wait += 1
	if wait < 60:
		return false
	wait = 0
	if _palette.is_empty():
		_palette = game.call("_pool_feeder_palette")
	var k := step % 5
	_variant = step / 5
	if _variant >= VARIANTS.size():
		return true
	match k:
		0:
			_rig_view()
			_build(_variant)
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP)
		1:
			_shot("1_werkstatt_weit")
			game.call("_zoom_to_mode", CameraRig.Mode.POOL)
		2:
			_shot("2_pool_station")
			_detail(Vector3(-0.3, 26.0, 0.0))
		3:
			_shot("3_oben")
			_detail(Vector3(-14.0, 11.0, 0.0))
		4:
			_shot("4_schraeg")
			_rig_view()
	step += 1
	return false
