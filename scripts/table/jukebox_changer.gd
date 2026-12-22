class_name JukeboxChanger
extends Node3D
## Der PLATTENWECHSLER der Jukebox (2026-12-04): ein Portalkran aus der Rosette, ein Teleskop-Mast
## und ein Greifer, der die Platte an ihrer VORDERKANTE hält. Die Kippachse läuft durch den Griff
## und die Plattenmitte (entlang OUT): so kippt die Platte, ohne daß der Schwerpunkt wandert.
## Ablauf: Tonarm hebt und schwenkt aus, Teller läuft aus, Platte hoch über den Teller, aufrecht
## kippen, in der Ebene ihres Trommel-Platzes nach vorn, absenken; Trommel dreht; die neue kommt
## denselben Weg zurück, der Teller läuft an, die Nadel senkt sich - erst dann spielt der Song.

signal needle_down(slot: int)
## Ein Klang des Wechslers (Name in der SfxBank, Tonhöhe).
signal sound(sfx: StringName, pitch: float)

## Lage und Maß des Krans (lokal, Einheiten der Jukebox).
const RAIL_HEIGHT := 10.6
const RAIL_BACK := -8.3
const RAIL_FRONT := 8.9
const RAIL_SIZE := Vector2(0.38, 0.46)
const TROLLEY := Vector3(1.0, 0.72, 0.82)
const MAST_SECTIONS := 4
const MAST_LENGTH := 2.6
const MAST_RADIUS := 0.17
## Greifer: Backe ab der Plattenkante nach vorn, dahinter das Handgelenk, darüber der Mast.
const JAW_LENGTH := 0.42
const JAW_OPEN := 0.3
const WRIST_RADIUS := 0.24
const WRIST_LENGTH := 0.36
## Höhen: flach gleitet die Platte über die Trommel, gekippt wird erst über ihrem Platz
## (so hoch, daß sie die Nachbarn nicht streift); der leere Greifer wartet über der Trommel.
const GLIDE_HEIGHT := 7.2
const DRUM_CLEAR := 6.3
const PARK_R := -4.5
## Tonarm: Hub der Lift-Bank, und er schwenkt so weit, daß die Platte frei an ihm vorbeisteigt.
const CUE_LIFT := 0.3
const ARM_CLEAR := 0.15
## Rillenbereich der Platte (Anteile des Radius, wie im Shader: Einlauf außen, Auslauf am Etikett).
const GROOVE_OUT := 0.95
const GROOVE_IN := 0.42
## Teller-Drehzahl (rad/s).
const SPIN := 1.6
## Alle Zeiten einer Fahrt laufen über diesen Faktor.
const TEMPO := 0.42

const REST := {"r": PARK_R, "h": 0.0, "tilt": 0.0, "open": 1.0, "swing": 0.0, "cue": 0.0,
	"speed": 0.0, "drum": 0.0}

var _drum: Node3D
var _record: Node3D
var _records: Array[Node3D] = []
var _discs: Array[MeshInstance3D] = []
var _playing_disc: MeshInstance3D
var _write_disc: Callable
## _places[song] = Platz in der Trommel (leer = der Reihe nach).
var _places: Array[int] = []

var _ring := Vector3.ZERO
## Der Wechselplatz liegt Bild-rechts (ROW): dort fährt der Kran quer durchs Bild, und die
## Platte sinkt mit der Fläche zur Kamera in ihren Platz. Die Trommel dreht ihn dorthin.
var _dir := JukeboxView.ROW
var _drum_offset := PI * 0.5
var _tilt_sign := 1.0
var _radius := 2.4
var _platter_h := 6.06
var _slot_r := 5.2
var _slot_h := 2.8
var _park_h := 10.0

var _trolley: Node3D
var _mast: Array[MeshInstance3D] = []
var _wrist: Node3D
var _jaw: Node3D
var _arm: Node3D
var _arm_pivot := Vector3.ZERO
var _arm_angle := 0.0
var _arm_rest := Vector3.ZERO
var _arm_reach := 1.0
## Wie weit der Song ist (0..1): die Nadel läuft von der Einlaufrille nach innen zur Auslaufrille.
var _progress := 0.0
var _carrier: MeshInstance3D

var _s := REST.duplicate()
var _from := {}
var _steps: Array[Dictionary] = []
var _step_t := 0.0
## Wer die Platte hält: auf dem Teller liegt `_on_platter`, im Greifer `_held` (sonst -1).
var _on_platter := -1
var _held := -1
var _grab_basis := Basis.IDENTITY
var _wanted := -1
var _plan_new := -1
var _spin_angle := 0.0
var _spinning := false

func setup(drum: Node3D, record: Node3D, records: Array[Node3D], discs: Array[MeshInstance3D],
		playing_disc: MeshInstance3D, write_disc: Callable) -> void:
	_drum = drum
	_record = record
	_records = records
	_discs = discs
	_playing_disc = playing_disc
	_write_disc = write_disc
	if _drum == null or _playing_disc == null:
		return
	_ring = _local(_drum.global_position)
	_ring.y = 0.0
	_radius = (_playing_disc.mesh as CylinderMesh).top_radius * _playing_disc.global_basis.get_scale().x
	_platter_h = _local(_playing_disc.global_position).y
	var front := _front_disc()
	if front != null:
		_drum.rotation.y = _drum_offset
		if (_local(front.global_position) - _ring).dot(_dir) < 0.0:
			_drum_offset = -_drum_offset
			_drum.rotation.y = _drum_offset
		var at := _local(front.global_position)
		_slot_r = (at - _ring).dot(_dir)
		_slot_h = at.y
		_drum.rotation.y = 0.0
	_park_h = RAIL_HEIGHT - RAIL_SIZE.y * 0.5 - MAST_LENGTH
	_s["h"] = _park_h
	_build_crane()
	_build_arm()
	_build_carrier()
	_apply()

## Neue Verteilung der Songs auf die Plätze (records und discs nach Song geordnet).
func set_places(records: Array[Node3D], discs: Array[MeshInstance3D], places: Array[int]) -> void:
	_records = records
	_discs = discs
	_places = places
	_s["drum"] = _drum_target(_on_platter, _s["drum"])
	_apply()

func _local(p: Vector3) -> Vector3:
	return to_local(p)

## Platz 0: bei Trommelwinkel 0 steht er vorn, um `_drum_offset` gedreht am Wechselplatz.
func _front_disc() -> MeshInstance3D:
	return _discs[0] if not _discs.is_empty() else null

#region Bau
func _box(node_name: String, size: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _cyl(node_name: String, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Basis mit X = OUT (längs der Schiene), Y = oben, Z = quer.
func _rail_basis() -> Basis:
	return Basis(_dir, Vector3.UP, _dir.cross(Vector3.UP))

func _at(r: float, h: float) -> Vector3:
	return _ring + _dir * r + Vector3.UP * h

func _build_crane() -> void:
	var chrome := JukeboxView.material_for("Chrom")
	var gold := JukeboxView.material_for("Tisch_Gold")
	var dark := JukeboxView.material_for("")
	var rail := _box("Schiene", Vector3(RAIL_FRONT - RAIL_BACK, RAIL_SIZE.y, RAIL_SIZE.x), dark)
	rail.transform = Transform3D(_rail_basis(), _at((RAIL_FRONT + RAIL_BACK) * 0.5, RAIL_HEIGHT))
	add_child(rail)
	for k in 2:
		var lip := _box("Lauf%d" % k, Vector3(RAIL_FRONT - RAIL_BACK, 0.06, 0.06), gold)
		var side := (RAIL_SIZE.x * 0.5 + 0.03) * (1.0 if k == 0 else -1.0)
		lip.transform = Transform3D(_rail_basis(),
			_at((RAIL_FRONT + RAIL_BACK) * 0.5, RAIL_HEIGHT - RAIL_SIZE.y * 0.5 + 0.06) \
			+ _rail_basis().z * side)
		add_child(lip)
	var cap := _box("Endkappe", Vector3(0.3, RAIL_SIZE.y + 0.2, RAIL_SIZE.x + 0.2), gold)
	cap.transform = Transform3D(_rail_basis(), _at(RAIL_FRONT, RAIL_HEIGHT))
	add_child(cap)
	var mount := _cyl("Lager", 0.7, 0.5, gold)
	mount.transform = Transform3D(Basis(Vector3.UP, _dir, -_dir.cross(Vector3.UP)) \
		.orthonormalized(), _at(RAIL_BACK, RAIL_HEIGHT))
	add_child(mount)
	_trolley = Node3D.new()
	_trolley.name = "Laufkatze"
	add_child(_trolley)
	var cart := _box("Wagen", TROLLEY, chrome)
	cart.basis = _rail_basis()
	_trolley.add_child(cart)
	for k in MAST_SECTIONS:
		var tube := _cyl("Mast%d" % k, MAST_RADIUS * (1.0 - 0.2 * k), MAST_LENGTH,
			chrome if k % 2 == 0 else gold)
		add_child(tube)
		_mast.append(tube)
	_wrist = Node3D.new()
	_wrist.name = "Handgelenk"
	add_child(_wrist)
	var hub := _cyl("Gelenk", WRIST_RADIUS, WRIST_LENGTH, gold)
	hub.basis = Basis(Vector3.UP, _dir, -_dir.cross(Vector3.UP)).orthonormalized()
	_wrist.add_child(hub)
	_jaw = Node3D.new()
	_jaw.name = "Greifer"
	add_child(_jaw)
	# Zwei Backen über und unter der Kante; sie kippen mit der Platte.
	for k in 2:
		var pad := _box("Backe%d" % k, Vector3(JAW_LENGTH, 0.1, 0.62), chrome)
		pad.position = Vector3(JAW_LENGTH * 0.5 - 0.12, 0.09 * (1.0 if k == 0 else -1.0), 0.0)
		_jaw.add_child(pad)
	var spine := _box("Ruecken", Vector3(0.12, 0.3, 0.62), dark)
	spine.position = Vector3(JAW_LENGTH - 0.12, 0.0, 0.0)
	_jaw.add_child(spine)

## Der Tonarm am Lager des Modells (Blender: Lager bei out·0,5 + side·0,5, Spitze bei
## −out·0,15 + side·0,35, Spieler 4-fach) - er liegt mit der Nadel auf der Platte.
func _build_arm() -> void:
	var spieler := _record.get_parent() as Node3D if _record != null else null
	if spieler == null:
		return
	var s := spieler.global_basis.get_scale().x
	var out := Vector2(1, 1).normalized()
	var side := Vector2(-1, 1).normalized()
	var pivot_b := out * 0.5 + side * 0.5
	var tip_b := -out * 0.15 + side * 0.35
	var base := _local(spieler.global_position)
	_arm_pivot = base + JukeboxView.from_blender(Vector3(pivot_b.x, pivot_b.y, 0.47)) * s
	var tip := base + JukeboxView.from_blender(Vector3(tip_b.x, tip_b.y, 0.41)) * s
	_arm = Node3D.new()
	_arm.name = "Tonarm"
	_arm.position = _arm_pivot
	add_child(_arm)
	var d := tip - _arm_pivot
	var rod := _cyl("Rohr", 0.014 * s, d.length(), JukeboxView.material_for("Chrom"))
	var y := d.normalized()
	var x := y.cross(Vector3.UP).normalized()
	rod.transform = Transform3D(Basis(x, y, x.cross(y)), d * 0.5)
	_arm.add_child(rod)
	var shell := _box("Kopf", Vector3(0.3, 0.14, 0.18), JukeboxView.material_for("Tisch_Gold"))
	var flat := Vector3(d.x, 0.0, d.z).normalized()
	shell.transform = Transform3D(Basis(flat, Vector3.UP, flat.cross(Vector3.UP)), d)
	_arm.add_child(shell)
	_arm_rest = flat
	_arm_reach = Vector3(d.x, 0.0, d.z).length()
	_arm_angle = _swing_angle(flat)

## Schwenk, bis der ganze Arm außerhalb des Platten-Kreises liegt (die Platte steigt senkrecht).
func _swing_angle(flat: Vector3) -> float:
	var away := Vector3(_arm_pivot.x - _ring.x, 0.0, _arm_pivot.z - _ring.z).normalized()
	var sign_ := 1.0 if flat.rotated(Vector3.UP, 0.01).dot(away) > flat.dot(away) else -1.0
	for deg in range(0, 181):
		var a := deg_to_rad(float(deg)) * sign_
		if flat.rotated(Vector3.UP, a).dot(away) >= ARM_CLEAR:
			return a
	return PI * sign_

func _build_carrier() -> void:
	_carrier = MeshInstance3D.new()
	_carrier.name = "Wechselplatte"
	_carrier.mesh = _playing_disc.mesh
	_carrier.material_override = JukeboxLight.share((_playing_disc.material_override as ShaderMaterial).duplicate())
	(_carrier.material_override as ShaderMaterial).set_shader_parameter("spot", 0.0)
	_carrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carrier.visible = false
	add_child(_carrier)
#endregion

#region Ablauf
## Der Fortschritt des laufenden Songs; während eines Wechsels hält die Nadel ihre Lage.
func set_progress(share: float) -> void:
	if not busy():
		_progress = clampf(share, 0.0, 1.0)

## Schwenk des Tonarms (gegen seine Modell-Lage), bei dem die Nadel auf Radius r liegt.
func _arm_angle_at(r: float) -> float:
	var pivot := Vector3(_arm_pivot.x - _ring.x, 0.0, _arm_pivot.z - _ring.z)
	var dist := pivot.length()
	var to_center := -pivot / dist
	var cos_a := clampf((dist * dist + _arm_reach * _arm_reach - r * r) / (2.0 * dist * _arm_reach), -1.0, 1.0)
	var side := signf(to_center.cross(_arm_rest).y)
	var dir := to_center.rotated(Vector3.UP, side * acos(cos_a))
	return _arm_rest.signed_angle_to(dir, Vector3.UP)

## Die Nadel-Lage zum Fortschritt: Rillen von `GROOVE_OUT` bis `GROOVE_IN` des Radius.
func needle_angle() -> float:
	return _arm_angle_at(_radius * lerpf(GROOVE_OUT, GROOVE_IN, _progress))

## Den Song auf den Teller holen; hart = sofort im Endzustand (auch eine laufende Fahrt).
func request(slot: int, hard := false) -> void:
	_wanted = slot
	if hard or not is_inside_tree():
		settle()
		return
	if _steps.is_empty() and slot != _on_platter:
		_plan(_on_platter, slot)

func busy() -> bool:
	return not _steps.is_empty()

func on_platter() -> int:
	return _on_platter

func held() -> int:
	return _held

func set_spinning(on: bool) -> void:
	_spinning = on

## Der Endzustand ohne Fahrt: Platte auf dem Teller, Kran geparkt, Tonarm unten.
func settle() -> void:
	while not _steps.is_empty():
		var step: Dictionary = _steps.pop_front()
		for key: String in step["to"]:
			_s[key] = step["to"][key]
		_fire(step["event"])
	_from = {}
	if _held >= 0:
		_records[_held].visible = true
		_held = -1
	if _wanted != _on_platter:
		if _on_platter >= 0:
			_records[_on_platter].visible = true
		_s["drum"] = _drum_target(_wanted, _s["drum"])
		_on_platter = _wanted
		if _wanted >= 0:
			_records[_wanted].visible = false
			_write_disc.call(_playing_disc, _wanted)
	_record.visible = _on_platter >= 0
	var on := _on_platter >= 0
	_s.merge({"r": PARK_R, "h": _park_h, "tilt": 0.0, "open": 1.0, "swing": 0.0 if on else 1.0,
		"cue": 0.0, "speed": SPIN if on else 0.0}, true)
	_apply()
	if on:
		needle_down.emit(_on_platter)

func _drum_target(slot: int, from: float) -> float:
	if slot < 0:
		return from
	return from + wrapf(drum_angle_for(slot) - from, -PI, PI)

## Trommelwinkel, bei dem Platz `slot` am Wechselplatz steht.
func drum_angle_for(slot: int) -> float:
	var place := _places[slot] if slot < _places.size() else slot
	return wrapf(-TAU * float(place) / JukeboxView.SLOTS + _drum_offset, -PI, PI)

func drum_angle() -> float:
	return _s["drum"]

## Ein Schritt des Zeitplans; `sfx` klingt, sobald er beginnt (Name oder [Name, Tonhöhe]).
func _step(d: float, to: Dictionary, event := "", ease := "smooth", sfx: Variant = null) -> void:
	_steps.append({"d": d * TEMPO, "to": to, "event": event, "ease": ease, "sfx": sfx})

func _plan(old: int, new: int) -> void:
	_plan_new = new
	var g_platter := _radius
	var g_slot := _slot_r + _radius
	if old >= 0:
		# Nadel hoch, Arm aus, Teller läuft gleichmäßig aus.
		_step(0.3, {"cue": 1.0, "speed": SPIN * 0.75}, "", "smooth", &"juke_arm")
		_step(0.7, {"swing": 1.0, "speed": SPIN * 0.2}, "", "smooth", &"juke_spindown")
		_step(0.9, {"r": g_platter, "h": GLIDE_HEIGHT, "tilt": 0.0, "speed": 0.0}, "", "smooth", &"juke_crane")
		_step(0.6, {"h": _platter_h}, "", "smooth", [&"juke_crane", 0.85])
		_step(0.2, {"open": 0.0}, "grab_platter", "smooth", &"juke_grip")
		_step(0.6, {"h": GLIDE_HEIGHT}, "", "smooth", [&"juke_crane", 1.1])
		_step(1.0, {"r": g_slot}, "", "smooth", &"juke_crane")
		_step(0.7, {"tilt": 1.0}, "", "smooth", [&"juke_crane", 1.25])
		_step(0.9, {"h": _slot_h}, "drop_slot", "smooth", &"juke_slot")
		_step(0.2, {"open": 1.0}, "", "smooth", &"juke_release")
		_step(0.45, {"h": DRUM_CLEAR}, "", "smooth", [&"juke_crane", 1.1])
	elif new >= 0:
		_step(1.0, {"r": g_slot, "h": DRUM_CLEAR, "tilt": 1.0, "open": 1.0}, "", "smooth", &"juke_crane")
	if new < 0:
		_step(0.9, {"r": PARK_R, "h": _park_h, "tilt": 0.0}, "parked", "smooth", &"juke_crane")
		_begin()
		return
	_step(0.9, {"drum": _drum_target(new, _s["drum"])}, "", "cubic", &"juke_drum")
	_step(0.45, {"h": _slot_h}, "", "smooth", [&"juke_crane", 0.85])
	_step(0.2, {"open": 0.0}, "grab_slot", "smooth", &"juke_grip")
	_step(0.9, {"h": GLIDE_HEIGHT}, "", "smooth", [&"juke_slot", 1.1])
	_step(0.7, {"tilt": 0.0}, "", "smooth", [&"juke_crane", 1.25])
	_step(1.0, {"r": g_platter}, "", "smooth", &"juke_crane")
	_step(0.6, {"h": _platter_h}, "drop_platter", "smooth", [&"juke_crane", 0.85])
	_step(0.2, {"open": 1.0}, "", "smooth", &"juke_place")
	# Kran heim, Arm zurück, Teller läuft an; zuletzt senkt sich die Nadel.
	_step(0.9, {"r": PARK_R, "h": _park_h, "swing": 0.0, "speed": SPIN}, "", "smooth", &"juke_spinup")
	_step(0.35, {"cue": 0.0}, "needle", "smooth", &"juke_arm")
	_begin()

func _begin() -> void:
	_from = _s.duplicate()
	_step_t = 0.0
	_sound_of(_steps[0])

func _sound_of(step: Dictionary) -> void:
	var sfx: Variant = step.get("sfx")
	if sfx is StringName:
		sound.emit(sfx, 1.0)
	elif sfx is Array:
		sound.emit(sfx[0], sfx[1])

func _process(delta: float) -> void:
	if not _steps.is_empty():
		if _from.is_empty():
			_from = _s.duplicate()
		_step_t += delta
		while not _steps.is_empty():
			var step: Dictionary = _steps[0]
			var k := clampf(_step_t / maxf(step["d"], 0.0001), 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			if step["ease"] == "cubic":
				e = 4.0 * k * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 3.0) * 0.5
			for key: String in step["to"]:
				_s[key] = lerpf(_from[key], step["to"][key], k if key == "speed" else e)
			if k < 1.0:
				break
			_step_t -= step["d"]
			_steps.pop_front()
			_from = _s.duplicate()
			_fire(step["event"])
			if not _steps.is_empty():
				_sound_of(_steps[0])
		if _steps.is_empty():
			_from = {}
			if _wanted != _on_platter:
				_plan(_on_platter, _wanted)
	if _on_platter >= 0 and (busy() or _spinning):
		var speed: float = _s["speed"] if busy() else SPIN
		_spin_angle -= speed * delta
	_apply()

func _fire(event: String) -> void:
	match event:
		"grab_platter":
			_take_from_platter(_on_platter)
		"drop_slot":
			_put_in_slot(_held)
		"grab_slot":
			_take_from_slot(_plan_new)
		"drop_platter":
			_progress = 0.0
			_put_on_platter(_held)
		"needle":
			needle_down.emit(_on_platter)

func _take_from_platter(slot: int) -> void:
	_held = slot
	_on_platter = -1
	_grab_basis = global_basis.inverse() * _playing_disc.global_basis
	_tilt_sign = 1.0
	_write_disc.call(_carrier, slot)
	_record.visible = false

func _put_in_slot(slot: int) -> void:
	_held = -1
	if slot < 0 or slot >= _records.size() or _records[slot] == null:
		return
	_apply()
	_discs[slot].global_basis = global_basis * _carrier_basis()
	_records[slot].visible = true

func _take_from_slot(slot: int) -> void:
	if slot < 0 or slot >= _records.size() or _records[slot] == null:
		return
	_apply()
	_held = slot
	_grab_basis = global_basis.inverse() * _discs[slot].global_basis
	# Zurückgekippt soll die Platte mit ihrer Oberseite nach oben liegen.
	_tilt_sign = 1.0
	if (Basis(_dir, -PI * 0.5) * _grab_basis).y.dot(Vector3.UP) < 0.0:
		_tilt_sign = -1.0
	_grab_basis = Basis(_dir, -_tilt_sign * PI * 0.5) * _grab_basis
	_write_disc.call(_carrier, slot)
	_records[slot].visible = false

func _put_on_platter(slot: int) -> void:
	_held = -1
	_on_platter = slot
	if slot < 0:
		return
	_spin_angle = 0.0
	_apply()
	_write_disc.call(_playing_disc, slot)
	_playing_disc.global_basis = global_basis * _carrier_basis()
	_record.visible = true

func _carrier_basis() -> Basis:
	return Basis(_dir, _tilt_sign * float(_s["tilt"]) * PI * 0.5) * _grab_basis
#endregion

#region Schreiben
func _apply() -> void:
	if _trolley == null:
		return
	var g_r: float = _s["r"]
	var g_h: float = _s["h"]
	var open: float = _s["open"]
	var tilt: float = _s["tilt"]
	var jaw_r := g_r + open * JAW_OPEN
	var wrist_r := jaw_r + JAW_LENGTH + WRIST_LENGTH * 0.5
	_jaw.transform = Transform3D(Basis(_dir, _tilt_sign * tilt * PI * 0.5) * _rail_basis(), _at(jaw_r, g_h))
	_wrist.position = _at(wrist_r, g_h)
	var top := RAIL_HEIGHT - RAIL_SIZE.y * 0.5
	_trolley.position = _at(wrist_r, RAIL_HEIGHT)
	# Teleskop: das oberste Rohr hängt fest, die inneren teilen sich den Rest gleichmäßig.
	var length := maxf(top - g_h, MAST_LENGTH)
	var reach := (length - MAST_LENGTH) / float(MAST_SECTIONS - 1)
	for k in _mast.size():
		var bottom := top - MAST_LENGTH - reach * k if k > 0 else top - MAST_LENGTH
		if k == _mast.size() - 1:
			bottom = top - length
		_mast[k].position = _at(wrist_r, bottom + MAST_LENGTH * 0.5)
	if _arm != null:
		_arm.position = _arm_pivot + Vector3.UP * CUE_LIFT * float(_s["cue"])
		_arm.rotation = Vector3(0.0, lerpf(needle_angle(), _arm_angle, float(_s["swing"])), 0.0)
	if _drum != null:
		_drum.rotation.y = _s["drum"]
	if _record != null:
		_record.rotation.y = _spin_angle
	_carrier.visible = _held >= 0
	if _held >= 0:
		var center := _at(g_r - _radius, g_h)
		_carrier.transform = Transform3D(_carrier_basis(), center)
#endregion
