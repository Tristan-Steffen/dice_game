class_name ComboFallsView
extends Node3D
## Das LICHT der Kombinations-Pyramide: die Bänder zwischen den Platten und, als einziger Schreiber, das Licht auf den
## Platten selbst. seat nennt Quelle und Tiefe, das Licht fällt dann Band für Band dorthin; der harte Weg stellt es hin.
## Lokal wie ComboRowView, Ursprung = Mitte der Oberkante der Pyramide.

const SHADER := preload("res://assets/shaders/combo_fall.gdshader")
const HIGH := 0.2
const STEPS := 14
## Breite eines Bands, das seine Plattenkante allein hat, und der Saum zu Kante und Nachbarband.
const BAND_WIDE := 3.3
const EDGE := 0.34
const MIDDLE := 0.16
## So lange fällt das Licht eine Ebene tief.
const FALL_TIME := 0.15
const RISE_RATE := 9.0
const FADE_RATE := 5.0
## Was unter der Quelle liegt, leuchtet so stark wie ComboRowView.LIT zu 1.
const BELOW := ComboRowView.LIT
## Stärke des stehenden Lichts einer liegenden Hand und der Vorschau unter dem Zeiger.
const SOFT := 0.5
const FULL := 1.0
const ALL := 99

var _rows: Array = []
## {from, to, front, glow, paint}
var _bands: Array[Dictionary] = []
var _state := {"source": "", "depth": ALL, "power": 0.0}
## Je Kombination das Ziel (0 = dunkel) und der gezeigte Wert.
var _aim := {}
var _shown := {}
var _shade := 0.0

func setup(rows: Array) -> void:
	_rows = rows
	for key in ComboRows.ORDER:
		_aim[key] = 0.0
		_shown[key] = 0.0
		for low: String in ComboRows.FALLS.get(key, []):
			_build_band(key, low)
	settle_hard()

# --- Die Bänder ---------------------------------------------------------------------------------

static func parents_of(key: String) -> Array[String]:
	var out: Array[String] = []
	for above in ComboRows.ORDER:
		if (ComboRows.FALLS.get(above, []) as Array).has(key):
			out.append(above)
	return out

## Oberkante und Unterkante eines Bands als x-Spannen, dazu die Höhen: [x0, x1, x0, x1, oben, unten]. Teilen sich
## zwei Bänder eine Kante, hat jedes seine Hälfte.
static func span_of(from: String, to: String) -> PackedFloat32Array:
	var top := ComboRowView.plate_rect(ComboRows.home_of(from).x, ComboRows.home_of(from).y)
	var low := ComboRowView.plate_rect(ComboRows.home_of(to).x, ComboRows.home_of(to).y)
	var out := _share(top, (ComboRows.FALLS[from] as Array).find(to), (ComboRows.FALLS[from] as Array).size())
	out.append_array(_share(low, parents_of(to).find(from), parents_of(to).size()))
	out.append_array(PackedFloat32Array([top.end.y, low.position.y]))
	return out

static func _share(plate: Rect2, index: int, count: int) -> PackedFloat32Array:
	var mid := plate.get_center().x
	if count == 1:
		return PackedFloat32Array([mid - BAND_WIDE * 0.5, mid + BAND_WIDE * 0.5])
	if index == 0:
		return PackedFloat32Array([plate.position.x + EDGE, mid - MIDDLE * 0.5])
	return PackedFloat32Array([mid + MIDDLE * 0.5, plate.end.x - EDGE])

func _build_band(from: String, to: String) -> void:
	var q := span_of(from, to)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var t := float(i) / float(STEPS)
		var bend := smoothstep(0.0, 1.0, t)
		for side in 2:
			tool.set_uv(Vector2(float(side), t))
			tool.add_vertex(Vector3(lerpf(q[side], q[2 + side], bend), HIGH, lerpf(q[4] - 0.05, q[5] + 0.05, t)))
	for i in STEPS:
		for k: int in [0, 1, 3, 0, 3, 2]:
			tool.add_index(i * 2 + k)
	var node := MeshInstance3D.new()
	node.name = "Fall_%s_%s" % [from, to]
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("wide", (q[1] - q[0] + q[3] - q[2]) * 0.5)
	node.material_override = paint
	add_child(node)
	_bands.append({"from": from, "to": to, "front": 0.0, "glow": 0.0, "paint": paint})

func band_count() -> int:
	return _bands.size()

## Wie weit das Licht in einem Band gefallen ist und wie stark es steht (front, glow).
func band(from: String, to: String) -> Vector2:
	for entry in _bands:
		if entry["from"] == from and entry["to"] == to:
			return Vector2(entry["front"], entry["glow"])
	return Vector2(-1.0, -1.0)

# --- Das Licht ----------------------------------------------------------------------------------

## Der EINE Schreiber: source = Lichtquelle ("" = dunkel), depth = so viele Ebenen ist es gefallen, power = Stärke.
func seat(source: String, depth := ALL, power := FULL, hard := false) -> void:
	var state := {"source": source, "depth": depth, "power": power if source != "" else 0.0}
	if state != _state:
		_state = state
		var falls := ComboRows.falls_from(source) if source != "" else []
		for key: String in _aim:
			_aim[key] = 0.0
		for d in mini(depth + 1, falls.size()):
			for key: String in falls[d]:
				_aim[key] = power * (1.0 if d == 0 else BELOW)
		set_process(true)
	if hard:
		settle_hard()

func source() -> String:
	return _state["source"]

func depth() -> int:
	return _state["depth"]

## Trifft das Licht diese Kombination (Ziel, nicht der Weg dorthin)?
func lit(key: String) -> bool:
	return float(_aim.get(key, 0.0)) > 0.0

func shown(key: String) -> float:
	return float(_shown.get(key, 0.0))

func settle_hard() -> void:
	for entry in _bands:
		var on := _band_aim(entry)
		entry["front"] = 1.0 if on > 0.0 else 0.0
		entry["glow"] = on
	for key: String in _aim:
		_shown[key] = _aim[key]
	_shade = _shade_aim()
	_write()
	set_process(false)

func _band_aim(entry: Dictionary) -> float:
	return _state["power"] if lit(entry["from"]) and lit(entry["to"]) else 0.0

func _shade_aim() -> float:
	return 1.0 if _state["source"] != "" else 0.0

func _process(delta: float) -> void:
	var open := false
	for entry in _bands:
		var aim := _band_aim(entry)
		if aim > 0.0:
			if shown(entry["from"]) >= float(_aim[entry["from"]]) * 0.6:
				entry["front"] = minf(1.0, float(entry["front"]) + delta / FALL_TIME)
			entry["glow"] = move_toward(entry["glow"], aim, RISE_RATE * delta)
		else:
			entry["glow"] = move_toward(entry["glow"], 0.0, FADE_RATE * delta)
			if float(entry["glow"]) <= 0.0:
				entry["front"] = 0.0
		open = open or entry["glow"] != aim or (aim > 0.0 and float(entry["front"]) < 1.0)
	for key: String in _aim:
		var aim: float = _aim[key]
		if aim > shown(key):
			if _reached(key):
				_shown[key] = move_toward(shown(key), aim, RISE_RATE * delta)
		else:
			_shown[key] = move_toward(shown(key), aim, FADE_RATE * delta)
		open = open or shown(key) != aim
	_shade = move_toward(_shade, _shade_aim(), FADE_RATE * delta)
	open = open or _shade != _shade_aim()
	_write()
	set_process(open)

## Eine Platte leuchtet erst, wenn ein Band sie erreicht hat; die Quelle sofort.
func _reached(key: String) -> bool:
	if key == _state["source"] or shown(key) > 0.0:
		return true
	return _bands.any(func(entry: Dictionary) -> bool:
		return entry["to"] == key and float(entry["front"]) >= 0.9)

func _write() -> void:
	for entry in _bands:
		var paint: ShaderMaterial = entry["paint"]
		paint.set_shader_parameter("front", entry["front"])
		paint.set_shader_parameter("glow", entry["glow"])
		paint.set_shader_parameter("shade", _shade * (1.0 - float(entry["glow"])))
	for view: ComboRowView in _rows:
		for key in ComboRows.keys_of(view.row):
			view.set_light(key, shown(key), 0.0 if lit(key) else _shade)
