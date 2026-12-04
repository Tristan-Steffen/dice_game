class_name DrumView
extends Node3D
## Die WALZE der Werkstatt als LACK-ROTOR (Spieler-Wahl 2026-12-04, docs/plan_walze_lack_rotor.md):
## sechs SCHEIBEN entlang Welt-Z (Bild-links → Bild-rechts), Scheibe 1 links. Jede ist ein
## Vierkant aus Klavierlack um diese Achse, gemessen an der KURZEN Kartenseite, auf allen
## vier Seiten dieselbe flache Mulde mit Roségold-Einlage; die SORTE sagt allein die
## LICHTKANTE an der vorderen Oberkante ihrer Seite. Belegt liegt die Seite ihrer Sorte
## oben, leer die Mulde (EMPTY_ANGLE 0). Die Scheibe trägt keinen Klick. Die Leseköpfe
## wohnen in der LESEKOPF-LEISTE darüber (DrumReaderBar) und tauchen nur beim Prägen auf.

const SLICES := 6
## Eine Vierteldrehung dauert so lange.
const QUARTER_TIME := 0.25
## Leer liegt die Mulde oben (Spieler-Wunsch) - keine Scheibe steht mehr auf Kante.
const EMPTY_ANGLE := 0.0
## Die Scheibe ist so lang wie ihre Teilung mal diesem Anteil - länger als die Karte.
const SLICE_SHARE := 0.97
## Luft der Mulde um die Karte (Welt).
const WELL_AIR := 0.012
## Die runden Längskanten: Radius je Kante (0,2 bei Kante 3,88), nie breiter als der Holm.
const EDGE_ROUND := 0.052
const EDGE_SEGMENTS := 8
const LACQUER_SHADER := preload("res://assets/shaders/drum_lacquer.gdshader")
const GROUND := Color(0.018, 0.019, 0.024)
const GROUND_EMPTY := Color(0.03, 0.075, 0.09)
## Die LICHTKANTE: belegt hell, die übrigen Seiten sehr schwach, leer schwach cyan.
const EDGE_ON := 0.92
const EDGE_IDLE := 0.1
const EDGE_EMPTY := 0.35
const EDGE_FLASH := 1.6
const EMPTY_TINT := Color(0.38, 0.88, 1.0)
const LOCKED_TINT := Color(1.0, 0.62, 0.2)
const WINDOW_EMPTY := 0.3
const WINDOW_LOCKED := 0.28
const INLAY_WIDE := 0.022
## Distanzscheiben und Achse in Stahl, die Scheibe mit feinem cyan Saum.
const SPACER_SHARE := 0.53
const SPACER_SEAM := Color(0.3, 0.75, 0.85)
const AXLE_SHARE := 0.12
const BEARING_SHARE := 0.22
const STEEL := Color(0.5, 0.52, 0.57)
## Eine GESPERRTE Scheibe (noch nicht freigeschaltet) liegt flach und dunkel unter ihrer
## HAUBE; die nächste käufliche nennt darauf ihren Preis.
const LOCKED_ANGLE := 0.0
const HOOD_SHADER := preload("res://assets/shaders/drum_hood.gdshader")
const HOOD_HEIGHT := 0.07
const HOOD_LIFT := 0.012
const HOOD_SHARE := 0.96
const HOOD_BAND := 0.22
const HOOD_SLIDE_TIME := 0.45
const HOOD_FLAT := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
const HOOD_TEXT := Color(0.62, 0.65, 0.72)
const HOOD_PRICE_OFF := Color(0.75, 0.42, 0.38)
const HOOD_PRICE_ON := Color(0.45, 1.5, 1.7)
const HOOD_WORD_SHARE := 0.11
const HOOD_PRICE_SHARE := 0.3
## Hinter der nächsten: ruhig, dunkel, "GESPERRT" klein und gedämpft.
const HOOD_CALM_WORD_SHARE := 0.075
const HOOD_CALM_TEXT := Color(0.3, 0.32, 0.37)
## STROMLOS (die Prägung der Runde ist verbraucht): Lichtkanten auf diesen Anteil.
const POWER_OFF := 0.08
const POWER_TIME := 0.5
## Die Fahrten der Leseköpfe beim Prägen.
const HEAD_RISE_TIME := 0.3
const HEAD_LAY_TIME := 0.18
const HEAD_SINK_TIME := 0.3

## Der STROM der Übertragung läuft über die Scheiben von 1 nach rechts: eine additive
## Ebene in Kartengröße, knapp über der liegenden Karte.
const LIGHT_COLOR := Color(0.55, 0.91, 0.99)
const LIGHT_ALPHA := 0.30
const LIGHT_ENERGY := 1.25
const LIGHT_RISE := DataCellView.DEPTH * PackDrawerView.CASSETTE_SCALE + 0.02
## Der Blitz einer Scheibe, wenn sie verriegelt.
const FLASH_TIME := 0.3

var _pivots: Array[Node3D] = []
## Ziel-Winkel je Scheibe - der Endzustand, nicht der gerade gezeigte.
var _target: Array[float] = []
var _tweens: Array[Tween] = []
## Je Scheibe je Seite (Sorten-Rang) Lichtkante und Grund.
var _edges: Array = []
var _grounds: Array = []
var _flash: Array[float] = []
var _flashes: Array[Tween] = []
## Je Scheibe der Rang der belegten Seite (-1 = leer).
var _rank: Array[int] = []
## Je Scheibe: um wie viel der Spieler die LEERE Scheibe weitergedreht hat (ganze Viertel).
var _free: Array[float] = []
var _locked: Array[bool] = []
var _lock_known := false
var _hoods: Array[Node3D] = []
var _hood_tweens: Array[Tween] = []
var _hood_key := ""
var _powered := true
var _power := 1.0
var _power_tween: Tween
var _side := 1.0
var _pitch := 1.0
var _light: Node3D
var _light_plane: MeshInstance3D
var _light_material: StandardMaterial3D
var _light_ride: Tween
var _bar: DrumReaderBar

## Stellt die Walze auf: je Scheibe ihre Mitte AUF dem Glas (Welt, Y = 0), die Kante des
## Vierkants (Welt-X und -Y) und die Teilung längs der Achse (Welt-Z).
func setup(centers: Array[Vector3], side: float, pitch: float) -> void:
	if _same_geometry(centers, side, pitch):
		return  # dieselben Maße bauen nichts neu - das Licht samt Reiter bleibt
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_pivots.clear()
	_target.clear()
	_tweens.clear()
	_edges.clear()
	_grounds.clear()
	_flash.clear()
	_flashes.clear()
	_rank.clear()
	_free.clear()
	_locked.clear()
	_lock_known = false
	_hoods.clear()
	_hood_tweens.clear()
	_hood_key = ""
	_light = null
	_light_ride = null
	_bar = null
	_side = side
	_pitch = pitch
	var lacquer := ShaderMaterial.new()
	lacquer.shader = LACQUER_SHADER
	var length := pitch * SLICE_SHARE
	var body := _body_mesh(side, length)
	for i in centers.size():
		var pivot := Node3D.new()
		pivot.name = "Scheibe%d" % (i + 1)
		add_child(pivot)
		pivot.global_position = centers[i] + Vector3.DOWN * side * 0.5
		_build_slice(pivot, body, lacquer, side, length)
		_pivots.append(pivot)
		_rank.append(-1)
		_target.append(EMPTY_ANGLE)
		_free.append(0.0)
		_locked.append(false)
		_flash.append(0.0)
		_hoods.append(_build_hood(i, centers[i], side, length))
		_hood_tweens.append(null)
		_tweens.append(null)
		_flashes.append(null)
		pivot.rotation.z = EMPTY_ANGLE
		_write_faces(i)
	_build_spacers(centers, side, pitch)
	_ensure_light()

func _same_geometry(centers: Array[Vector3], side: float, pitch: float) -> bool:
	if centers.size() != _pivots.size() or not is_equal_approx(side, _side) \
			or not is_equal_approx(pitch, _pitch):
		return false
	for i in centers.size():
		if not top_point(i).is_equal_approx(centers[i]):
			return false
	return true

## Der Winkel, unter dem die Seite der Sorte rank oben liegt.
static func face_angle(rank: int) -> float:
	return float(posmod(rank, 4)) * PI * 0.5

## Der Winkel für eine Scheibe: belegt die Seite ihrer Sorte, leer die Mulde oben.
static func angle_for(pack: Pack) -> float:
	return EMPTY_ANGLE if pack == null else face_angle(Pack.shelf_rank(pack))

## Der EINE Schreiber: packs[i] liegt auf Scheibe i (null = leer). Endzustand zuerst,
## die Drehung ist nur die Fahrt dorthin; ein gleicher Stand fährt nichts.
func seat(packs: Array) -> void:
	for i in _pivots.size():
		var pack: Pack = packs[i] if i < packs.size() else null
		var rank := -1 if pack == null else Pack.shelf_rank(pack)
		var want := _rest_angle(i) if pack == null else angle_for(pack)
		if is_equal_approx(_target[i], want) and rank == _rank[i]:
			continue
		_set_rank(i, rank)
		if is_equal_approx(_target[i], want) and is_zero_approx(_free[i]):
			continue
		_target[i] = want
		_drop_spin(i)
		_turn(i, want)

## Wie seat, aber ohne Fahrt.
func seat_hard(packs: Array) -> void:
	for i in _pivots.size():
		var pack: Pack = packs[i] if i < packs.size() else null
		_target[i] = _rest_angle(i) if pack == null else angle_for(pack)
		_set_rank(i, -1 if pack == null else Pack.shelf_rank(pack))
		_free[i] = 0.0
		_kill(i)
		_pivots[i].rotation.z = _target[i]

func rank_of(index: int) -> int:
	return _rank[index] if index >= 0 and index < _rank.size() else -1

func _set_rank(index: int, rank: int) -> void:
	if _rank[index] == rank:
		return
	_rank[index] = rank
	_write_faces(index)

# --- Das freie Drehen der leeren Scheibe -------------------------------------------------------

func side() -> float:
	return _side

## Nur eine LEERE Scheibe läßt sich von Hand drehen - reine Anzeige, die Mulde oben bleibt ihre Ruhe.
func spinnable(index: int) -> bool:
	return index >= 0 and index < _pivots.size() and _rank[index] == -1 \
		and not _locked[index] and is_equal_approx(_target[index], EMPTY_ANGLE)

## Leer liegt eine Scheibe mit der Mulde oben - gesperrt ebenso, unter ihrer Haube.
func _rest_angle(index: int) -> float:
	return LOCKED_ANGLE if _locked[index] else EMPTY_ANGLE

## Der EINE Schreiber der Sperre: die ersten open Scheiben sind frei, der Rest liegt unter
## Hauben; price ist der Energie-Preis der nächsten (<= 0 = keiner), payable färbt ihn.
## Idempotent, je Bild gefragt. Eine frei gewordene Haube fährt nach hinten unter den Tisch.
func set_lock_state(open: int, price := 0, payable := false) -> void:
	var hard := not _lock_known or not is_inside_tree()
	_lock_known = true
	for i in _pivots.size():
		var locked := i >= open
		if _locked[i] != locked:
			_locked[i] = locked
			_write_faces(i)
			_ride_hood(i, locked, hard)
			if _rank[i] < 0:
				_free[i] = 0.0
				_target[i] = _rest_angle(i)
				if hard:
					_kill(i)
					_pivots[i].rotation.z = _target[i]
				else:
					_turn(i, _target[i])
	var key := "%d:%d:%s" % [open, price, payable]
	if key == _hood_key:
		return
	_hood_key = key
	for i in _hoods.size():
		var next := i == open and price > 0
		var word: Label3D = _hoods[i].get_node("Wort")
		var tag: Label3D = _hoods[i].get_node("Preis")
		word.text = "FREISCHALTEN" if next else "GESPERRT"
		word.position.x = -_side * 0.2 if next else 0.0
		word.pixel_size = _side * (HOOD_WORD_SHARE if next else HOOD_CALM_WORD_SHARE) / 64.0
		word.modulate = HOOD_TEXT if next else HOOD_CALM_TEXT
		tag.visible = next
		tag.text = "%d ⚡" % price
		tag.modulate = HOOD_PRICE_ON if payable else HOOD_PRICE_OFF
		var plate: MeshInstance3D = _hoods[i].get_node("Platte")
		(plate.material_override as ShaderMaterial).set_shader_parameter("hazard",
			1.0 if next else 0.0)

func hood_shown(index: int) -> bool:
	return index >= 0 and index < _hoods.size() and _hoods[index].visible

## Trägt die Haube die Warnschraffur (nur die nächste käufliche)?
func hood_warns(index: int) -> bool:
	if index < 0 or index >= _hoods.size():
		return false
	var plate: MeshInstance3D = _hoods[index].get_node("Platte")
	return float((plate.material_override as ShaderMaterial).get_shader_parameter("hazard")) > 0.5

func hood_word(index: int) -> Label3D:
	return _hoods[index].get_node("Wort") if index >= 0 and index < _hoods.size() else null

func hood_price_text(index: int) -> String:
	if index < 0 or index >= _hoods.size():
		return ""
	var tag: Label3D = _hoods[index].get_node("Preis")
	return tag.text if tag.visible else ""

func _build_hood(index: int, center: Vector3, side: float, length: float) -> Node3D:
	var hood := Node3D.new()
	hood.name = "Haube%d" % (index + 1)
	hood.visible = false
	add_child(hood)
	hood.global_position = center + Vector3.UP * HOOD_LIFT
	hood.set_meta(&"home", hood.position)
	var half := Vector2(side, length) * HOOD_SHARE * 0.5
	var plate := MeshInstance3D.new()
	plate.name = "Platte"
	var box := BoxMesh.new()
	box.size = Vector3(half.x * 2.0, HOOD_HEIGHT, half.y * 2.0)
	plate.mesh = box
	plate.position.y = HOOD_HEIGHT * 0.5
	var material := ShaderMaterial.new()
	material.shader = HOOD_SHADER
	material.set_shader_parameter("half_size", half)
	material.set_shader_parameter("band", side * HOOD_BAND * 0.5)
	material.set_shader_parameter("stripe", side * 0.09)
	plate.material_override = material
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hood.add_child(plate)
	_hood_label(hood, "Wort", side * HOOD_WORD_SHARE, HOOD_TEXT)
	var tag := _hood_label(hood, "Preis", side * HOOD_PRICE_SHARE, HOOD_PRICE_OFF)
	tag.position.x = side * 0.1
	return hood

func _hood_label(hood: Node3D, part: String, height: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = part
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.shaded = false
	label.transform = Transform3D(HOOD_FLAT, Vector3.UP * (HOOD_HEIGHT + 0.01))
	hood.add_child(label)
	return label

## Endzustand zuerst: die Haube steht oder ist fort; frei geworden gleitet sie nach hinten
## (Welt +X) knapp unter die Anzeige.
func _ride_hood(index: int, locked: bool, hard: bool) -> void:
	var hood := _hoods[index]
	_kill_tween(_hood_tweens[index])
	_hood_tweens[index] = null
	var home: Vector3 = hood.get_meta(&"home")
	hood.position = home
	hood.visible = locked
	if locked or hard:
		return
	hood.visible = true
	var away := home + Vector3(_side * 1.05, -(HOOD_HEIGHT + HOOD_LIFT * 2.0), 0.0)
	var tween := hood.create_tween()
	_hood_tweens[index] = tween
	tween.tween_property(hood, "position:y", away.y, HOOD_SLIDE_TIME * 0.2)
	tween.tween_property(hood, "position:x", away.x, HOOD_SLIDE_TIME * 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		hood.visible = false
		hood.position = home)


func locked(index: int) -> bool:
	return index >= 0 and index < _locked.size() and _locked[index]

# --- STROM: nach der Prägung der Runde steht die Walze dunkel ---------------------------------

func powered() -> bool:
	return _powered

## Der EINE Schreiber des Stroms. Aus: die Lichtkanten dimmen. Idempotent, je Bild gefragt.
func set_powered(on: bool, hard := false) -> void:
	if _powered == on:
		return
	_powered = on
	_kill_tween(_power_tween)
	_power_tween = null
	var want := 1.0 if on else POWER_OFF
	if hard or not is_inside_tree():
		_write_power(want)
		return
	_power_tween = create_tween()
	_power_tween.tween_method(_write_power, _power, want, POWER_TIME)

func _write_power(share: float) -> void:
	_power = share
	for i in _pivots.size():
		_write_faces(i)

## Die Farbe einer Seite: ihre Sortenfarbe.
static func rank_tint(rank: int) -> Color:
	return PackDrawerView.COLORS.get(Pack.SHELF_ORDER[posmod(rank, 4)], Color.WHITE)

## Die Lichtkante der Seite rank auf Scheibe index (die Farbe ist das Licht).
func edge_color(index: int, rank: int) -> Color:
	return ((_edges[index] as Array)[rank] as StandardMaterial3D).albedo_color

func ground_color(index: int, rank: int) -> Color:
	return ((_grounds[index] as Array)[rank] as StandardMaterial3D).albedo_color

## Der EINE Schreiber des Lichts einer Scheibe: Lichtkanten, Grund und ihr Fenster in der
## Leiste, aus Rang, Sperre, Strom und Blitz.
func _write_faces(index: int) -> void:
	if index < 0 or index >= _edges.size():
		return
	var rank := _rank[index]
	var empty := rank < 0 and not _locked[index]
	for face in 4:
		var tint := EMPTY_TINT if empty else rank_tint(face)
		var energy := 0.0
		if not _locked[index]:
			if empty:
				energy = EDGE_EMPTY
			else:
				energy = EDGE_ON if face == rank else EDGE_IDLE
			energy = energy * _power + (_flash[index] * EDGE_FLASH if face == rank else 0.0)
		((_edges[index] as Array)[face] as StandardMaterial3D).albedo_color = _lit(tint, energy)
		((_grounds[index] as Array)[face] as StandardMaterial3D).albedo_color = \
			GROUND_EMPTY if empty else GROUND
	if _bar == null:
		return
	var window := Color.BLACK
	if _locked[index]:
		window = _lit(LOCKED_TINT, WINDOW_LOCKED)
	elif rank < 0:
		window = _lit(EMPTY_TINT, WINDOW_EMPTY * _power)
	else:
		window = _lit(rank_tint(rank), EDGE_ON * _power + _flash[index])
	_bar.set_window(index, window)

## Das Rad: um ganze Viertel weiter.
func spin_by(index: int, quarters: int) -> void:
	if not spinnable(index) or quarters == 0:
		return
	_free[index] += float(quarters) * PI * 0.5
	_turn(index, EMPTY_ANGLE + _free[index])

## Der Zug: die Scheibe folgt dem Zeiger um diesen Winkel.
func spin_drag(index: int, angle: float) -> void:
	if not spinnable(index):
		return
	_kill(index)
	_pivots[index].rotation.z += angle

## Losgelassen rastet sie auf der nächsten Kante ein.
func spin_release(index: int) -> void:
	if not spinnable(index):
		return
	_free[index] = snappedf(_pivots[index].rotation.z - EMPTY_ANGLE, PI * 0.5)
	_turn(index, EMPTY_ANGLE + _free[index])

## Vor einer Fahrt der Scheibe: der Hand-Versatz ist fort, und sie dreht den kurzen Weg.
func _drop_spin(index: int) -> void:
	_free[index] = 0.0
	var pivot := _pivots[index]
	pivot.rotation.z = _target[index] + wrapf(pivot.rotation.z - _target[index], -PI, PI)

func target_angle(index: int) -> float:
	return _target[index] if index >= 0 and index < _target.size() else EMPTY_ANGLE

func shown_angle(index: int) -> float:
	return _pivots[index].rotation.z if index >= 0 and index < _pivots.size() else EMPTY_ANGLE

func turning(index: int) -> bool:
	return index >= 0 and index < _tweens.size() and _tweens[index] != null \
		and _tweens[index].is_valid() and _tweens[index].is_running()


## Wo eine Karte auf Scheibe index liegt: ihre Mitte auf der Oberseite (Y = 0).
func top_point(index: int) -> Vector3:
	if index < 0 or index >= _pivots.size():
		return global_position
	return _pivots[index].global_position + Vector3.UP * _side * 0.5

## Wo die Karte auf Scheibe index liegt: in der Halterung ihrer Mulde.
func seat_point(index: int) -> Vector3:
	return top_point(index) - Vector3.UP * card_sink(_side)


# --- DIE ÜBERTRAGUNG ----------------------------------------------------------

## Wo der Strom über Scheibe index steht; hinter der letzten eine Teilung weiter
## (Bild-rechts = Welt +Z).
func light_stop(index: int) -> Vector3:
	if _pivots.is_empty():
		return global_position
	var last := _pivots.size() - 1
	var at := top_point(mini(index, last))
	if index > last:
		at += Vector3(0.0, 0.0, _pitch * float(index - last))
	return at + Vector3.UP * LIGHT_RISE

## Das Ende der Walze auf dem Glas: die Kammer-seitige Stirn hinter der letzten Scheibe.
func end_point() -> Vector3:
	if _pivots.is_empty():
		return global_position
	return top_point(_pivots.size() - 1) + Vector3(0.0, 0.0, _pitch * 0.5)

func light_on(accent: Color) -> void:
	_ensure_light()
	_light_material.albedo_color = Color(accent.r * LIGHT_ENERGY,
		accent.g * LIGHT_ENERGY, accent.b * LIGHT_ENERGY, LIGHT_ALPHA)
	_light.visible = true
	light_hard(light_stop(0) - Vector3(0.0, 0.0, _pitch))

## Die Ebene fährt auf einen Weltpunkt; bei time <= 0 steht sie sofort dort.
func light_to(point: Vector3, time: float) -> void:
	_ensure_light()
	if time <= 0.0:
		light_hard(point)
		return
	_kill_tween(_light_ride)
	_light_ride = create_tween()
	_light_ride.tween_property(_light, "global_position", point, time)
	_light_ride.tween_callback(func() -> void: light_hard(point))

func light_hard(point: Vector3) -> void:
	_ensure_light()
	_kill_tween(_light_ride)
	_light.global_position = point

## Der EINE Aufräum-Pfad des Lichts.
func light_off() -> void:
	_kill_tween(_light_ride)
	if _light != null and is_instance_valid(_light):
		_light.visible = false

## Ein Reiter auf der Strom-Ebene (das LICHT-NETZ) fährt mit ihr.
func attach_to_light(rider: Node3D) -> void:
	_ensure_light()
	if rider.get_parent() == _light:
		return
	if rider.get_parent() != null:
		rider.get_parent().remove_child(rider)
	_light.add_child(rider)


## Die Scheibe index blitzt auf (sie verriegelt): ihre Lichtkante und ihr Fenster.
func flash(index: int) -> void:
	if index < 0 or index >= _pivots.size():
		return
	_kill_tween(_flashes[index])
	_flashes[index] = null
	if not is_inside_tree():
		return
	var tween := create_tween()
	_flashes[index] = tween
	tween.tween_method(func(share: float) -> void:
		_flash[index] = share
		_write_faces(index), 1.0, 0.0, FLASH_TIME)

func flash_share(index: int) -> float:
	return _flash[index] if index >= 0 and index < _flash.size() else 0.0

# --- DIE LESEKOPF-LEISTE ---------------------------------------------------------------------

## Stellt die Leiste ins Band der Nummern: center = ihre Mitte auf dem Glas, half = halbe
## Ausdehnung (Welt-X quer, Welt-Z längs). Idempotent; nach setup zu rufen.
func setup_bar(center: Vector3, half: Vector2) -> void:
	if _pivots.is_empty():
		return
	if _bar == null or not is_instance_valid(_bar):
		_bar = DrumReaderBar.new()
		_bar.name = "Leseleiste"
		add_child(_bar)
	_bar.global_position = Vector3(center.x, 0.0, center.z)
	var zs: Array[float] = []
	for i in _pivots.size():
		zs.append(top_point(i).z - center.z)
	var across := _side / (1.0 + WorkshopView.DRUM_SIDE_AIR)
	var card_len := _pitch * SLICE_SHARE / (1.0 + WorkshopView.DRUM_AIR)
	# Das Scharnier sitzt im Schlitz der Leiste; der Arm reicht aufs hintere Drittel der Karte.
	var hinge_x := center.x - half.x + DrumReaderBar.SLOT_INSET + DrumReaderBar.SLOT_WIDTH * 0.5
	var reach := hinge_x - (top_point(0).x + across / 6.0)
	_bar.setup(half, zs, maxf(reach, DrumReaderBar.BLADE_REACH), card_len * 0.55,
		LIGHT_RISE + 0.01)
	for i in _pivots.size():
		_write_faces(i)

func reader_bar() -> DrumReaderBar:
	return _bar if _bar != null and is_instance_valid(_bar) else null

func head_state(index: int) -> int:
	return reader_bar().head_state(index) if reader_bar() != null else DrumReaderBar.HEAD_SUNK

## VOR-TAKT: die Köpfe aller belegten Scheiben steigen aus der Leiste, die LED schwach in
## der Sortenfarbe. Leere und gesperrte bleiben versenkt.
func raise_heads(time := HEAD_RISE_TIME) -> void:
	var bar := reader_bar()
	if bar == null:
		return
	for i in _pivots.size():
		if _rank[i] < 0 or _locked[i]:
			continue
		bar.set_tint(i, rank_tint(_rank[i]))
		bar.drive(i, DrumReaderBar.HEAD_UP, time)

## Die Scheibe verriegelt: ihr Kopf klappt flach auf die Karte, die LED hell.
func lay_head(index: int, time := HEAD_LAY_TIME) -> void:
	var bar := reader_bar()
	if bar == null or index < 0 or index >= _pivots.size() or _rank[index] < 0:
		return
	bar.set_tint(index, rank_tint(_rank[index]))
	bar.drive(index, DrumReaderBar.HEAD_READ, time)

## Der Strom ist da: der Kopf liest und richtet sich wieder auf.
func read_head(index: int) -> void:
	var bar := reader_bar()
	if bar != null and index >= 0 and index < _pivots.size() \
			and bar.head_state(index) != DrumReaderBar.HEAD_SUNK:
		bar.read(index)

## Alle Köpfe versinken in die Leiste.
func sink_heads(time := HEAD_SINK_TIME) -> void:
	var bar := reader_bar()
	if bar == null:
		return
	for i in bar.heads():
		bar.drive(i, DrumReaderBar.HEAD_SUNK, time)

## Der harte Weg: alle Köpfe versenkt und unsichtbar.
func heads_hard() -> void:
	if reader_bar() != null:
		_bar.settle_hard()

func _ensure_light() -> void:
	if _light != null and is_instance_valid(_light):
		return
	_light = Node3D.new()
	_light.name = "Light"
	_light.visible = false
	add_child(_light)
	_light_material = StandardMaterial3D.new()
	_light_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_light_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_light_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_light_material.render_priority = DataCellView.PRIORITY_NET
	_light_material.albedo_color = Color(LIGHT_COLOR.r * LIGHT_ENERGY,
		LIGHT_COLOR.g * LIGHT_ENERGY, LIGHT_COLOR.b * LIGHT_ENERGY, LIGHT_ALPHA)
	_light_plane = MeshInstance3D.new()
	_light_plane.name = "Plane"
	var quad := QuadMesh.new()
	# Quer die kurze Kartenseite (Welt-X), längs die Scheibenlänge (Welt-Z).
	quad.size = Vector2(_side / (1.0 + WorkshopView.DRUM_SIDE_AIR),
		_pitch * SLICE_SHARE / (1.0 + WorkshopView.DRUM_AIR))
	_light_plane.mesh = quad
	_light_plane.material_override = _light_material
	_light_plane.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_light_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.add_child(_light_plane)

func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()

func _turn(index: int, want: float) -> void:
	_kill(index)
	var pivot := _pivots[index]
	if not pivot.is_inside_tree():
		pivot.rotation.z = want
		return
	var from := pivot.rotation.z
	var time := QUARTER_TIME * absf(want - from) / (PI * 0.5)
	if time <= 0.001:
		pivot.rotation.z = want
		return
	var tween := pivot.create_tween()
	tween.tween_property(pivot, "rotation:z", want, time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tweens[index] = tween

func _kill(index: int) -> void:
	if _tweens[index] != null and _tweens[index].is_valid():
		_tweens[index].kill()
	_tweens[index] = null


# --- Der KÖRPER ------------------------------------------------------------------------------

## So tief ist die Mulde - und so breit ihre Wand längs der Kanten: tiefer brächen die
## Mulden zweier Nachbarseiten an der Kante ineinander.
static func well_depth(side: float) -> float:
	return (side - side / (1.0 + WorkshopView.DRUM_SIDE_AIR)) * 0.5 - WELL_AIR

## So tief liegt die Unterseite der Karte unter der Seite: wie im Magazin um PROUD über
## dem Muldenboden.
static func card_sink(side: float) -> float:
	return well_depth(side) - ShelfStackView.PROUD

## Der Radius der runden Längskanten - er bleibt im Holm neben der Mulde.
static func edge_radius(side: float) -> float:
	return minf(side * EDGE_ROUND, well_depth(side) * 0.85)

## Wie lang die Mulde längs ist: die Karte samt Luft.
static func well_length(length: float) -> float:
	return length / (1.0 + WorkshopView.DRUM_AIR) + WELL_AIR * 2.0

## Der Lack-Vierkant als EIN Netz: runde Längskanten, in der Mitte je Seite die Mulde,
## an den Enden der volle Querschnitt (er ist die Stirnwand der Mulden).
func _body_mesh(side: float, length: float) -> ArrayMesh:
	var r := edge_radius(side)
	var w := well_depth(side)
	var wx := side * 0.5 - w
	var lw := minf(well_length(length), length - 0.02)
	var full := _profile(side, r, w, wx, false)
	var notched := _profile(side, r, w, wx, true)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_extrude(tool, full, -length * 0.5, -lw * 0.5, true, true)
	_extrude(tool, notched, -lw * 0.5, lw * 0.5, false, false)
	_extrude(tool, full, lw * 0.5, length * 0.5, true, true)
	return tool.commit()

## Der Querschnitt gegen den Uhrzeigersinn: je Ecke ein Viertelkreis, je Seite gerade oder
## mit Mulde. Einträge [Punkt, Normale, glatt].
static func _profile(side: float, r: float, w: float, wx: float, notched: bool) -> Array:
	var points: Array = []
	var c := side * 0.5 - r
	for k in 4:
		var turn := Transform2D(float(k) * PI * 0.5, Vector2.ZERO)
		for j in EDGE_SEGMENTS + 1:
			var a := float(j) / float(EDGE_SEGMENTS) * PI * 0.5
			var n := Vector2(cos(a), sin(a))
			points.append([turn * (Vector2(c, c) + n * r), turn.basis_xform(n), true])
		if notched:
			for p: Vector2 in [Vector2(wx, side * 0.5), Vector2(wx, side * 0.5 - w),
					Vector2(-wx, side * 0.5 - w), Vector2(-wx, side * 0.5)]:
				points.append([turn * p, turn.basis_xform(Vector2.UP), false])
	return points

## Wände des Querschnitts von z0 bis z1, auf Wunsch mit Deckeln (Fächer um die Mitte).
static func _extrude(tool: SurfaceTool, profile: Array, z0: float, z1: float,
		cap0: bool, cap1: bool) -> void:
	var count := profile.size()
	for i in count:
		var a: Array = profile[i]
		var b: Array = profile[(i + 1) % count]
		var pa: Vector2 = a[0]
		var pb: Vector2 = b[0]
		if pa.is_equal_approx(pb):
			continue
		var edge := (pb - pa).normalized()
		var flat := Vector2(edge.y, -edge.x)
		var smooth: bool = a[2] and b[2]
		var na: Vector2 = a[1] if smooth else flat
		var nb: Vector2 = b[1] if smooth else flat
		var va := [Vector3(pa.x, pa.y, z0), Vector3(pb.x, pb.y, z0), Vector3(pb.x, pb.y, z1),
			Vector3(pa.x, pa.y, z1)]
		var ns := [Vector3(na.x, na.y, 0.0), Vector3(nb.x, nb.y, 0.0), Vector3(nb.x, nb.y, 0.0),
			Vector3(na.x, na.y, 0.0)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			tool.set_normal(ns[k])
			tool.add_vertex(va[k])
	for cap: Array in [[cap0, z0, -1.0], [cap1, z1, 1.0]]:
		if not cap[0]:
			continue
		var z: float = cap[1]
		var facing: float = cap[2]
		for i in count:
			var pa: Vector2 = (profile[i] as Array)[0]
			var pb: Vector2 = (profile[(i + 1) % count] as Array)[0]
			var tri := [Vector3(0.0, 0.0, z), Vector3(pa.x, pa.y, z), Vector3(pb.x, pb.y, z)]
			var order: Array = [0, 1, 2] if facing < 0.0 else [0, 2, 1]
			for k: int in order:
				tool.set_normal(Vector3(0.0, 0.0, facing))
				tool.add_vertex(tri[k])

## Eine Scheibe: der Lack-Körper und je Seite Grund, Einlage und Lichtkante - Seite k
## liegt oben bei face_angle(k).
func _build_slice(pivot: Node3D, body: ArrayMesh, lacquer: Material, side: float,
		length: float) -> void:
	var node := MeshInstance3D.new()
	node.name = "Koerper"
	node.mesh = body
	node.material_override = lacquer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(node)
	var r := edge_radius(side)
	var w := well_depth(side)
	var wx := side * 0.5 - w
	var lw := minf(well_length(length), length - 0.02)
	var top := side * 0.5
	var rose := DataCellView.neutral_material("Rose")
	var edges: Array = []
	var grounds: Array = []
	for rank in 4:
		var face := Node3D.new()
		face.name = "Seite%d" % rank
		# Rückwärts gedreht: die Pivot-Drehung um face_angle bringt sie nach oben.
		face.basis = Basis(Vector3.BACK, -face_angle(rank))
		pivot.add_child(face)
		var ground := StationParts.lit(GROUND)
		TableProps.box(face, "Grund", Vector3(wx * 2.0 - 0.004, 0.004, lw - 0.004),
			Vector3(0.0, top - w + 0.002, 0.0), ground)
		grounds.append(ground)
		_build_inlay(face, rose, top, wx, w - r, lw, (length - lw) * 0.5)
		# Die Lichtkante sitzt auf der vorderen oberen Rundung (Bild-unten, Welt -X).
		var dir := Vector2(-1.0, 1.0).normalized()
		var at := Vector2(-(top - r), top - r) + dir * (r - 0.014)
		var edge := StationParts.lit(Color.BLACK)
		var strip := TableProps.box(face, "Lichtkante",
			Vector3(minf(r * 0.9, 0.12), 0.036, lw * 0.92), Vector3(at.x, at.y, 0.0), edge)
		strip.basis = Basis(Vector3.BACK, PI * 0.25)
		edges.append(edge)
	_edges.append(edges)
	_grounds.append(grounds)

## Die Roségold-Einlage rings um die Mulde, flach auf der Seite.
func _build_inlay(face: Node3D, material: Material, top: float, wx: float, rim: float,
		lw: float, end: float) -> void:
	var wide := clampf(rim - 0.008, 0.008, INLAY_WIDE)
	var reach := lw * 0.5 + minf(end * 0.55, 0.12)
	var x_in := wx + 0.004
	var rects: Array[Rect2] = [
		Rect2(Vector2(x_in, -reach), Vector2(wide, reach * 2.0)),
		Rect2(Vector2(-x_in - wide, -reach), Vector2(wide, reach * 2.0)),
		Rect2(Vector2(-x_in - wide, reach - INLAY_WIDE), Vector2((x_in + wide) * 2.0, INLAY_WIDE)),
		Rect2(Vector2(-x_in - wide, -reach), Vector2((x_in + wide) * 2.0, INLAY_WIDE))]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var y := top + 0.002
	for rect in rects:
		var a := Vector3(rect.position.x, y, rect.position.y)
		var b := Vector3(rect.end.x, y, rect.position.y)
		var c := Vector3(rect.end.x, y, rect.end.y)
		var d := Vector3(rect.position.x, y, rect.end.y)
		for v: Vector3 in [a, b, c, a, c, d]:
			tool.add_vertex(v)
	var node := MeshInstance3D.new()
	node.name = "Einlage"
	node.mesh = tool.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(node)

## Zwischen den Scheiben je eine Stahl-Distanzscheibe mit cyan Saum, an den Enden die
## blanke Achse im Lager.
func _build_spacers(centers: Array[Vector3], side: float, pitch: float) -> void:
	if centers.is_empty():
		return
	var steel := StationParts.steel(STEEL, 0.5)
	var seam := StationParts.lit(SPACER_SEAM)
	var gap := pitch * (1.0 - SLICE_SHARE)
	var axis_y := -side * 0.5
	for i in range(1, centers.size()):
		var mid := (centers[i - 1] + centers[i]) * 0.5 + Vector3.UP * axis_y
		_disc(self, "Distanz%d" % i, side * SPACER_SHARE, gap * 0.9, mid, steel)
		_disc(self, "Saum%d" % i, side * SPACER_SHARE + 0.012, minf(gap * 0.3, 0.04), mid, seam)
	var last := centers.size() - 1
	var stub := pitch * (1.0 - SLICE_SHARE) * 0.5
	for end: Array in [[centers[0], -1.0], [centers[last], 1.0]]:
		var at: Vector3 = end[0] + Vector3.UP * axis_y
		var dir: float = end[1]
		var face_z := at.z + dir * pitch * SLICE_SHARE * 0.5
		var wall_z := at.z + dir * pitch * 0.5
		_disc(self, "Achse%s" % ("L" if dir < 0.0 else "R"), side * AXLE_SHARE,
			absf(wall_z - face_z) + stub, Vector3(at.x, at.y, (face_z + wall_z) * 0.5), steel)
		_disc(self, "Lager%s" % ("L" if dir < 0.0 else "R"), side * BEARING_SHARE, 0.05,
			Vector3(at.x, at.y, wall_z - dir * 0.025), steel)

func _disc(host: Node3D, part: String, radius: float, thick: float, at: Vector3,
		material: Material) -> void:
	var node := StationParts.cyl(host, part, radius, maxf(thick, 0.005), at, material, 40)
	node.rotation.x = PI * 0.5

static func _lit(tint: Color, energy: float) -> Color:
	return Color(tint.r * energy, tint.g * energy, tint.b * energy, 1.0)
