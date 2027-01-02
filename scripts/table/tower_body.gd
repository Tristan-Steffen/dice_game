class_name TowerBody
extends Node3D
## Der TURM im Schacht der Grube: Lampenreihen auf zwei Schienen, die angefangene unten; beim Boss stattdessen EINE Kette in
## Zeilen, im Laden die Wahl der Breite als einzelne Reihen. Kennt nur Daten: seat() ist der EINE Schreiber, play() fährt
## einen gebuchten Beleg, der Endzustand steht vorher fest. Gemalt wird alles in _pose aus Zustand und Uhr, in wenige
## MultiMeshes. Lokal: Ursprung = Mitte der Glasfläche (PotFloorBody), +X Bild-oben, +Z Bild-rechts.

## Eine Lampe wechselt (step = Schritt des Belegs, beim Boss 0).
signal lamp_flipped(step: int, lamp: int, lit: bool)
## Eine Reihe löst sich: Orte in Welt, lit je Lampe 0/1 in derselben Folge (rechts zuerst). Beim besiegten Boss step = BOSS_STEP,
## alle Lampen der Kette und die Plätze seiner Stücke.
signal row_torn(step: int, lamps: PackedVector3Array, lit: PackedByteArray, prizes: PackedVector3Array)
signal boss_beaten()

const BOSS_STEP := -1
## Die EINE Größe einer Lampe, ihr Abstand und der der Reihen.
const PITCH := 0.88
const ROW := 1.26
const DEEP := 1.06
## Oberseite der Reihen unter dem Glas (unter den Schatten der Würfel).
const TOP := -1.15
## Die unterste Reihe über dem unteren Rand der Öffnung.
const FIRST_ROW := 1.0
## So viele Reihen reichen bis unter den oberen Rahmen, samt der nachrückenden.
const SHOWN := 16
const PRIZE_PITCH := 1.06
const PRIZE_PAD := 0.35
const TILE_SIDE := 0.98
## So weit über seiner Reihe steht der Name eines Stücks.
const NAME_LIFT := 1.05
## Kette des Bosses: Lampen je Zeile und Abstand der Zeilen.
const CHAIN_LINE := 16
const CHAIN_ROW := 1.42
const CHAIN_LINES := 6
## Wahl der Breite: Abstand der Angebote, Schrift über der Reihe.
const OFFER_ROW := 4.35
const OFFER_HEAD := 1.55
const OFFER_LOW := 2.6

const CYAN := Color(0.25, 0.9, 1.0)
const GOLD := Color(1.0, 0.74, 0.22)
const LOST_TINT := Color(1.0, 0.22, 0.26)
const MARK_TINT := Color(0.92, 0.96, 1.0)
const BODY_COLOR := Color(0.19, 0.21, 0.28)
const EDGE_COLOR := Color(0.42, 0.45, 0.52)
const GUIDE_COLOR := Color(0.5, 0.42, 0.25)
const QUIET := Color(0.7, 0.76, 0.9)

## Zeiten eines Belegs bei pace 1; mehr als PLAY_MAX dauert keiner.
const FLIP_TIME := 0.055
const FLASH_TIME := 0.16
const DROP_TIME := 0.5
const SLIDE_LAG := 0.22
const SLIDE_TIME := 0.34
const HASTE := 0.78
const HASTE_MIN := 0.3
const PLAY_MAX := 3.8
const BOSS_WAVE := 0.9
const GLINT_TIME := 0.22
## So lange glühen Lampen rot nach, die ein Fumble löscht.
const LOSS_TIME := 0.7

const LAMP_SKIN := """
shader_type spatial;
render_mode unshaded;
varying vec4 st;
varying vec3 tint;
void vertex() { st = INSTANCE_CUSTOM; tint = COLOR.rgb; }
float rb(vec2 p, vec2 b, float r) { vec2 d = abs(p) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	if (rb(p, vec2(0.95), 0.3) > 0.0) discard;
	float aa = fwidth(p.x) * 1.2;
	float lit = st.x;
	float on = clamp(lit, 0.0, 1.0);
	float g = rb(p, vec2(0.80), 0.22);
	vec3 rim = mix(vec3(0.10, 0.12, 0.17), vec3(0.30, 0.34, 0.42), smoothstep(-0.9, 0.9, p.y));
	rim = mix(rim, tint * 0.75, on * 0.7);
	vec3 dark = mix(vec3(0.016, 0.024, 0.055), vec3(0.075, 0.10, 0.17), smoothstep(-0.8, 0.9, p.y));
	dark += vec3(0.06, 0.078, 0.12) * smoothstep(0.09, 0.0, abs(rb(p - vec2(0.0, 0.02), vec2(0.70), 0.18))) * step(0.3, p.y);
	vec3 c = mix(dark, tint * (0.50 + 0.38 * (1.0 - dot(p, p) * 0.5)), on);
	float one = min(rb(p - vec2(0.05, 0.0), vec2(0.12, 0.52), 0.05), rb(p - vec2(-0.14, 0.38), vec2(0.17, 0.10), 0.05));
	float zero = abs(rb(p, vec2(0.25, 0.43), 0.24)) - 0.085;
	float ink = 1.0 - smoothstep(-aa, aa, st.y > 0.5 ? one : zero);
	c = mix(c, mix(mix(vec3(0.24, 0.29, 0.40), tint * 0.7, st.z), vec3(1.0), on), ink * 0.95);
	c += (tint * 0.7 + 0.3) * max(lit - 1.0, 0.0);
	c = mix(rim, c, 1.0 - smoothstep(-aa, aa, g));
	c = mix(c, tint * 1.05, (1.0 - smoothstep(0.05, 0.05 + aa * 1.5, abs(g + 0.06))) * st.w);
	c += tint * 0.16 * st.w * (1.0 - smoothstep(-0.5, 0.1, g));
	ALBEDO = c;
}
"""
const HALO_SKIN := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
varying float lit;
varying vec3 tint;
void vertex() { lit = INSTANCE_CUSTOM.x; tint = COLOR.rgb; }
void fragment() { float d = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0); ALBEDO = tint * d * d * 0.34 * lit; }
"""

var half := Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)
## Faktor auf alle Zeiten (kleiner = schneller), gilt ab dem nächsten play().
var pace := 1.0

var _state := {}
## Laufende Nummer der Reihe -> ihre Stücke: so findet play() auch Reihen, die der Stand nicht mehr nennt.
var _known := {}
## Fahrender Beleg: {kind, first, value, steps: [{…, t0, flip, tear, slide, slide_time}], dur, …}; {} = Ruhe.
var _play := {}
var _events: Array[Dictionary] = []
var _t := 0.0
var _loss := {}
var _clock := 0.0
var _layers := {}
var _fade: MeshInstance3D
var _labels: Array[Label3D] = []
var _said := 0
## Was zuletzt gemalt wurde, zur Kontrolle: ein MultiMesh liest sich kopflos nicht zurück. Je Reihe {at, width, lamps}.
var drawn: Array[Dictionary] = []

# --- Aufbau ------------------------------------------------------------------------------------------

## Eine Ebene gleicher Körper mit fester Farbe oder Farbe je Stück.
class Layer:
	var mm := MultiMesh.new()
	var used := 0
	func put(at: Transform3D, tint := Color.WHITE, custom := Color()) -> void:
		if used == mm.instance_count:
			return
		mm.set_instance_transform(used, at)
		if mm.use_colors:
			mm.set_instance_color(used, tint)
		if mm.use_custom_data:
			mm.set_instance_custom_data(used, custom)
		used += 1

func _init() -> void:
	set_process(false)

func _ready() -> void:
	if _layers.is_empty():
		setup(half)

func setup(half_size: Vector2) -> void:
	half = half_size
	for child in get_children():
		child.free()
	_layers.clear()
	_labels.clear()
	var cube := BoxMesh.new()
	_layer("Riegel", 24, cube, StationParts.steel(BODY_COLOR, 0.3))
	_layer("Kanten", 56, cube, StationParts.steel(EDGE_COLOR, 0.4))
	_layer("Messing", 48, cube, StationParts.steel(GUIDE_COLOR, 0.4))
	var glow := StationParts.lit(Color.WHITE)
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	_layer("Licht", 96, cube, glow, true)
	_layer("Lampen", 400, _quad(PITCH * 0.94), _shader(LAMP_SKIN), true, true)
	_layer("Zeichen", 64, _quad(TILE_SIDE), LootGlyph.skin(), true, true)
	var halo := _shader(HALO_SKIN)
	halo.render_priority = -4
	_layer("Schein", 400, _quad(PITCH * 2.5), halo, true, true)
	# Was noch kommt, verliert sich nach oben im Dunkel.
	_fade = StationParts.shade(self, "Dunkel", Vector2(half.y * 2.0, half.x * 2.0), Vector3(0.0, TOP + 0.3, 0.0), StationParts.FLAT,
		PackedFloat32Array([0.62, 0.5, 0.36, 0.22, 0.1, 0.0, 0.0]), Color(0.005, 0.012, 0.02), -5)
	_write()

static func _shader(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var skin := ShaderMaterial.new()
	skin.shader = shader
	return skin

static func _quad(side: float) -> PlaneMesh:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * side
	return mesh

func _layer(part: String, count: int, mesh: Mesh, material: Material, colors := false, custom := false) -> void:
	var layer := Layer.new()
	layer.mm.transform_format = MultiMesh.TRANSFORM_3D
	layer.mm.use_colors = colors
	layer.mm.use_custom_data = custom
	layer.mm.mesh = mesh
	layer.mm.instance_count = count
	layer.mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = part
	node.multimesh = layer.mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-half.x - 3.0, -4.0, -half.y - 2.0), Vector3(half.x * 2.0 + 6.0, 6.0, half.y * 2.0 + 4.0))
	add_child(node)
	_layers[part] = layer

# --- Maße (rein) -------------------------------------------------------------------------------------

static func zone_of(pieces: int) -> float:
	return PRIZE_PAD + float(pieces) * PRIZE_PITCH if pieces > 0 else 0.0

## Länge einer Reihe samt Beute, ohne die Führungen.
static func span_of(width: int, pieces: int) -> float:
	return float(width) * PITCH + 0.3 + zone_of(pieces)

static func lamp_z(lamp: int, width: int, pieces: int) -> float:
	return zone_of(pieces) * 0.5 + (float(width) * 0.5 - 0.5 - float(lamp)) * PITCH

static func prize_z(prize: int, width: int, pieces: int) -> float:
	return zone_of(pieces) * 0.5 - float(width) * 0.5 * PITCH - 0.72 - float(prize) * PRIZE_PITCH

func row_x(row: float) -> float:
	return -half.x + FIRST_ROW + row * ROW

## Unterste Zeile einer Kette: eine kurze steht weiter oben, mittiger.
func chain_x(length: int) -> float:
	return row_x(0.0) + maxf(0.0, float(CHAIN_LINES - _lines(length))) * CHAIN_ROW * 0.35

## Lampe i der Kette als (x, z): die Zeilen laufen hin und her, damit die Kette EINE bleibt; Lampe 0 unten rechts.
func chain_at(lamp: int, length: int) -> Vector2:
	@warning_ignore("integer_division")
	var line := lamp / CHAIN_LINE
	var k := lamp % CHAIN_LINE
	return Vector2(chain_x(length) + float(line) * CHAIN_ROW, lamp_z(k if line % 2 == 0 else CHAIN_LINE - 1 - k, CHAIN_LINE, 0))

## Mitte der Reihe von Angebot i; das schmalste steht oben.
func offer_x(i: int, count: int) -> float:
	return -half.x + OFFER_LOW + float(count - 1 - i) * OFFER_ROW

# --- Zustand -----------------------------------------------------------------------------------------

const KEYS: Array[String] = ["tower", "chain", "offer", "choice", "measure", "preview", "hover"]

## Der EINE Schreiber. state: {tower, chain, offer, choice, measure} wie in stage_state(), dazu preview ({} oder ein Beleg ohne
## Buchung) und hover (die Antwort von hit(), dazu name); fremde Schlüssel stören nicht. Während play() fährt, gilt er erst danach.
func seat(state: Dictionary, hard := false) -> void:
	var next := {}
	for key in KEYS:
		if state.has(key):
			next[key] = state[key]
	if next != _state:
		_note_loss(next, hard)
		_state = next.duplicate(true)
		_learn()
		if not animating():
			_write()
	if hard:
		settle_hard()

## Ein Fumble löscht die angefangene Reihe: ihre Lampen glühen rot nach.
func _note_loss(next: Dictionary, hard: bool) -> void:
	_loss = {}
	var was: Dictionary = _state.get("tower", {})
	var now: Dictionary = next.get("tower", {})
	if hard or animating() or was.is_empty() or now.is_empty() or int(was["torn"]) != int(now["torn"]) or int(was["width"]) != int(now["width"]):
		return
	if float(now["value"]) < float(was["value"]):
		_loss = {"value": float(was["value"]), "t0": _clock}
		set_process(true)

func _learn() -> void:
	var tower: Dictionary = _state.get("tower", {})
	if tower.is_empty():
		_known = {}
		return
	var torn := int(tower["torn"])
	for number: int in _known.keys():
		if number < torn - SHOWN:
			_known.erase(number)
	for i in (tower["rows"] as Array).size():
		_known[torn + i] = tower["rows"][i]["prizes"]

func animating() -> bool:
	return not _play.is_empty()

## Der harte Weg: nichts fährt, der gebuchte Stand steht; Ausstehendes wird nicht mehr gemeldet.
func settle_hard() -> void:
	_play = {}
	_events.clear()
	_loss = {}
	set_process(false)
	_write()

# --- Der Beleg ---------------------------------------------------------------------------------------

## Fährt einen GEBUCHTEN Beleg (Turm oder Boss) und liefert seine Dauer. Der Stand danach gilt sofort, das Bild holt ihn ein.
func play(receipt: Dictionary) -> float:
	if receipt.is_empty():
		return 0.0
	settle_hard()
	_events.clear()
	_t = 0.0
	if receipt.has("length"):
		_plan_chain(receipt)
	elif (receipt["steps"] as Array).is_empty():
		return 0.0
	else:
		_plan_tower(receipt)
	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	set_process(true)
	_write()
	return float(_play["dur"])

func _plan_tower(receipt: Dictionary) -> void:
	var was: Dictionary = _state.get("tower", {})
	var steps: Array[Dictionary] = []
	var clock := 0.0
	for step: Dictionary in receipt["steps"]:
		var n := steps.size()
		var haste := maxf(pow(HASTE, n), HASTE_MIN)
		var width := int(step["width"])
		var old := BitMath.digits_of(float(step["from"]), width)
		var new := BitMath.digits_of(float(step["to"]), width)
		var reach := maxi(BitMath.length_of(float(step["from"])), BitMath.length_of(float(step["to"])))
		if step["tears"]:
			reach = width
		var own := {"row": int(step["row"]), "width": width, "tears": bool(step["tears"]), "old": old, "new": new, "t0": clock,
			"flip": FLIP_TIME * haste, "reach": reach, "money": int(step.get("money", step["lit"]))}
		_known[own["row"]] = step["prizes"]
		clock += own["flip"] * float(reach)
		if own["tears"]:
			own["flash"] = clock
			own["tear"] = clock + FLASH_TIME * haste
			own["drop"] = DROP_TIME * haste
			own["slide"] = own["tear"] + SLIDE_LAG * haste
			own["slide_time"] = SLIDE_TIME * haste
			clock = own["slide"] + own["slide_time"]
		steps.append(own)
	clock += GLINT_TIME
	# Zu viel auf einmal: alles fährt entsprechend schneller.
	var squeeze := minf(1.0, PLAY_MAX / maxf(clock, 0.001)) * pace
	for own in steps:
		for key: String in ["t0", "flip", "flash", "tear", "drop", "slide", "slide_time"]:
			if own.has(key):
				own[key] *= squeeze
	var first := int(steps[0]["row"])
	_play = {"kind": "tower", "first": first, "steps": steps, "dur": clock * squeeze,
		"width": int(steps[0]["width"]), "pieces": int(was.get("pieces", (receipt["steps"][0]["prizes"] as Array).size()))}
	for n in steps.size():
		var own := steps[n]
		for lamp in int(own["reach"]):
			if own["old"][lamp] != own["new"][lamp]:
				_events.append({"t": own["t0"] + own["flip"] * float(lamp + 1), "what": "flip", "step": n, "lamp": lamp, "lit": own["new"][lamp] == 1})
		if own["tears"]:
			_events.append({"t": own["tear"], "what": "tear", "step": n})
	# Endzustand zuerst.
	var torn := first + steps.filter(func(own: Dictionary) -> bool: return own["tears"]).size()
	var rows: Array[Dictionary] = []
	for i in SHOWN:
		rows.append({"prizes": _known.get(torn + i, [])})
	_state["tower"] = {"width": _play["width"], "pieces": _play["pieces"], "value": float(receipt["after"]), "torn": torn, "rows": rows}
	_state.erase("preview")
	_state.erase("hover")

func _plan_chain(receipt: Dictionary) -> void:
	var length := int(receipt["length"])
	var room := maxi(0, length - int(receipt["gold"]))
	var old := BitMath.digits_of(float(receipt["before"]), room)
	var new := BitMath.digits_of(float(receipt["after"]), room)
	var reach := mini(room, maxi(BitMath.length_of(float(receipt["before"])), BitMath.length_of(float(receipt["after"]))))
	var beaten := bool(receipt["beaten"])
	var flip := FLIP_TIME
	var clock := flip * float(reach) + GLINT_TIME + (FLASH_TIME + BOSS_WAVE + 0.3 if beaten else 0.0)
	var squeeze := minf(1.0, PLAY_MAX / clock) * pace
	flip *= squeeze
	_play = {"kind": "chain", "length": length, "gold": int(receipt["gold"]), "old": old, "new": new, "flip": flip, "reach": reach,
		"beaten": beaten, "wave": flip * float(reach) + FLASH_TIME * squeeze, "wave_time": BOSS_WAVE * squeeze, "dur": clock * squeeze,
		"after": float(receipt["after"]), "before": float(receipt["before"]), "prizes": (receipt.get("prizes", []) as Array).size()}
	for lamp in reach:
		if old[lamp] != new[lamp]:
			_events.append({"t": flip * float(lamp + 1), "what": "flip", "step": 0, "lamp": lamp, "lit": new[lamp] == 1})
	if beaten:
		_events.append({"t": _play["wave"] + _play["wave_time"], "what": "beaten"})
	_state["chain"] = {"length": length, "gold": int(receipt["gold"]), "value": float(receipt["after"]), "beaten": beaten}
	_state.erase("preview")
	_state.erase("hover")

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	_clock += delta
	if not _loss.is_empty() and _clock - float(_loss["t0"]) >= LOSS_TIME:
		_loss = {}
	if animating():
		_t += delta
		while not _events.is_empty() and float(_events[0]["t"]) <= _t:
			_tell(_events.pop_front())
			if not animating():
				return  # wer zuhört, darf hart räumen
		if _t >= float(_play["dur"]):
			_play = {}
	_write()
	if not animating() and _loss.is_empty():
		set_process(false)

func _tell(event: Dictionary) -> void:
	match String(event["what"]):
		"flip":
			lamp_flipped.emit(int(event["step"]), int(event["lamp"]), bool(event["lit"]))
		"tear":
			var own: Dictionary = _play["steps"][int(event["step"])]
			var pieces := int(_play["pieces"])
			var lamps := PackedVector3Array()
			for lamp in int(own["width"]):
				lamps.append(_out(Vector3(row_x(0.0), TOP + 0.1, lamp_z(lamp, own["width"], pieces))))
			var prizes := PackedVector3Array()
			for k in (_known.get(own["row"], []) as Array).size():
				prizes.append(_out(Vector3(row_x(0.0), TOP + 0.1, prize_z(k, own["width"], pieces))))
			row_torn.emit(int(event["step"]), lamps, own["new"], prizes)
		"beaten":
			var length := int(_play["length"])
			var lamps := PackedVector3Array()
			var lit := PackedByteArray()
			for lamp in length:
				var at := chain_at(lamp, length)
				lamps.append(_out(Vector3(at.x, TOP + 0.1, at.y)))
				lit.append(1 if lamp >= (_play["new"] as PackedByteArray).size() else _play["new"][lamp])
			var prizes := PackedVector3Array()
			var count := int(_play["prizes"])
			for k in count:
				prizes.append(_out(Vector3(chain_x(length) + CHAIN_ROW * 0.5 * float(_lines(length) - 1), 0.1, (float(k) - float(count - 1) * 0.5) * 2.0)))
			row_torn.emit(BOSS_STEP, lamps, lit, prizes)
			boss_beaten.emit()

func _out(at: Vector3) -> Vector3:
	return to_global(at) if is_inside_tree() else at

# --- Bild --------------------------------------------------------------------------------------------

func _write() -> void:
	if _layers.is_empty():
		return
	for layer: Layer in _layers.values():
		layer.used = 0
	_said = 0
	drawn.clear()
	var chain: Dictionary = _state.get("chain", {})
	var tower: Dictionary = _state.get("tower", {})
	var offer: Array = _state.get("offer", [])
	_fade.visible = false
	if _play.get("kind", "") == "chain" or (not chain.is_empty() and _play.is_empty()):
		_draw_chain(chain)
	elif _play.get("kind", "") == "tower" or not tower.is_empty():
		_draw_tower(tower)
	elif offer.size() == 1:
		_draw_plain(offer[0])
	elif offer.size() > 1:
		_draw_offer(offer)
	for layer: Layer in _layers.values():
		layer.mm.visible_instance_count = layer.used
	for i in range(_said, _labels.size()):
		_labels[i].visible = false

func _put(layer: String, size: Vector3, at: Vector3, tint := Color.WHITE, frame := Transform3D()) -> void:
	(_layers[layer] as Layer).put(frame * StationParts.cube(size, at), tint)

## Liegende Quads: u = Bild-rechts, v = Bild-unten.
func _lamp(at: Transform3D, tint: Color, st: Color, halo: float) -> void:
	(_layers["Lampen"] as Layer).put(at * Transform3D(BitFlight.TURN, Vector3(0.0, 0.03, 0.0)), tint, st)
	if halo > 0.01:
		(_layers["Schein"] as Layer).put(at * Transform3D(BitFlight.TURN, Vector3(0.0, 0.06, 0.0)), tint, Color(halo, 0.0, 0.0, 0.0))

## Der Stahl EINER Reihe. prizes: {kind, tier} je Stück, leere Plätze mit LootGlyph.EMPTY; glow ihr Licht.
func _strip(frame: Transform3D, width: int, pieces: int, prizes: Array, glow := 1.0) -> void:
	var span := span_of(width, pieces)
	_put("Riegel", Vector3(DEEP, 0.34, span), Vector3(0.0, -0.19, 0.0), Color.WHITE, frame)
	for side: float in [-1.0, 1.0]:
		_put("Kanten", Vector3(0.05, 0.05, span), Vector3(side * (DEEP * 0.5 - 0.02), -0.005, 0.0), Color.WHITE, frame)
		_put("Messing", Vector3(0.5, 0.3, 0.34), Vector3(0.0, -0.24, side * (span * 0.5 + 0.1)), Color.WHITE, frame)
	if pieces <= 0:
		return
	var best := LootGlyph.EMPTY_TINT
	var tier := -1
	for k in prizes.size():
		var kind := String(prizes[k]["kind"])
		var own := int(prizes[k].get("tier", 0))
		var tint := LootGlyph.tint_of(own) if kind != LootGlyph.EMPTY else LootGlyph.EMPTY_TINT
		if own > tier and kind != LootGlyph.EMPTY:
			tier = own
			best = tint
		(_layers["Zeichen"] as Layer).put(frame * Transform3D(BitFlight.TURN, Vector3(0.0, 0.03, prize_z(k, width, pieces))),
			tint, LootGlyph.custom_of(kind, glow))
	_put("Licht", Vector3(DEEP * 0.86, 0.06, 0.07), Vector3(0.0, 0.0, zone_of(pieces) * 0.5 - float(width) * 0.5 * PITCH - 0.1),
		best, frame)

## Ein liegender Rahmen aus Licht um eine Fläche.
func _frame(at: Vector3, size: Vector2, tint: Color, thick := 0.08) -> void:
	for bar in StationParts.frame_boxes(Vector2(at.x, at.z), size + Vector2.ONE * thick * 2.0, size, at.y, 0.05):
		(_layers["Licht"] as Layer).put(bar, tint)

func _rails(span: float, top: float) -> void:
	var low := -half.x - 0.5
	for side: float in [-1.0, 1.0]:
		var at := Vector3((low + top) * 0.5, TOP - 0.5, side * (span * 0.5 + 0.1))
		_put("Kanten", Vector3(top - low, 0.16, 0.26), at)
		_put("Licht", Vector3(top - low, 0.03, 0.06), at + Vector3.UP * 0.09, CYAN * 0.55)

## over: über dem Glas, damit der Rahmen der Grube die Schrift nicht verdeckt.
func _say(text: String, x: float, z: float, high: float, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER, over := false) -> void:
	if _said == _labels.size():
		var node := StationParts.label(self, "Schrift%d" % _said, "", Vector3.ZERO, 1.0, tint)
		node.font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
		node.font_size = 96
		_labels.append(node)
	var label := _labels[_said]
	_said += 1
	label.visible = true
	label.text = text
	label.pixel_size = high * 1.12 / 96.0
	label.modulate = tint
	label.horizontal_alignment = align
	label.render_priority = 1 if over else -4
	label.outline_size = 30 if over else 0
	label.outline_render_priority = label.render_priority - 1
	label.outline_modulate = Color(0.01, 0.02, 0.04)
	label.position = Vector3(x, 0.05 if over else TOP + 0.35, z)

func _said_text() -> PackedStringArray:
	var out := PackedStringArray()
	for i in _said:
		out.append(_labels[i].text)
	return out

# --- Turm --------------------------------------------------------------------------------------------

func _draw_tower(tower: Dictionary) -> void:
	_fade.visible = true
	var width := int(_play["width"] if animating() else tower["width"])
	var pieces := int(_play["pieces"] if animating() else tower["pieces"])
	var span := span_of(width, pieces)
	_rails(span, half.x + 0.8)
	var first := int(_play["first"] if animating() else tower["torn"])
	var steps: Array = _play.get("steps", [])
	var gone := 0.0
	for own: Dictionary in steps:
		if own["tears"]:
			gone += smoothstep(0.0, 1.0, clampf((_t - float(own["slide"])) / maxf(float(own["slide_time"]), 0.001), 0.0, 1.0))
	var ahead := {}
	for step: Dictionary in _preview_steps():
		ahead[int(step["row"])] = step
	# Nur was im Schacht zu sehen ist; die Nummern darunter sind längst abgerissen.
	var low := first + maxi(0, floori(gone) - 2)
	for number in range(low, low + SHOWN + 3):
		var own: Dictionary = steps[number - first] if number - first < steps.size() else {}
		var at := float(number - first) - gone
		var frame := Transform3D(Basis(), Vector3(row_x(at), TOP, 0.0))
		var glow := 1.0
		var flash := 0.0
		if not own.is_empty() and own["tears"]:
			var u := (_t - float(own["tear"])) / maxf(float(own["drop"]), 0.001)
			if u >= 1.0:
				continue
			flash = smoothstep(float(own["flash"]), lerpf(float(own["flash"]), float(own["tear"]), 0.5), _t) * (1.0 - clampf(u * 1.4, 0.0, 1.0))
			if u > 0.0:
				# Gekippt, gelöst, unter den Sims gerutscht; die Reihe bleibt dabei an ihrem Platz der Zählung.
				var drop := smoothstep(0.0, 0.55, u)
				var out := smoothstep(0.45, 1.0, u)
				frame = Transform3D(Basis(Vector3.UP, 0.025 * drop) * Basis(Vector3.BACK, 0.17 * drop),
					Vector3(row_x(0.0) - 0.35 * drop - 2.2 * out, TOP - 0.1 * drop - 1.3 * out, 0.0))
		elif at > float(SHOWN - 1) + 0.5:
			break
		glow = 1.0 + 0.9 * flash
		var prizes: Array = _known.get(number, [])
		_strip(frame, width, pieces, [] if _t_torn(own) else prizes, glow)
		var step: Dictionary = ahead.get(number, {})
		_row_lamps(frame, width, pieces, number, first, own, step, flash, tower)
		if not step.is_empty() and step["tears"]:
			_frame(Vector3(row_x(at), TOP + 0.1, 0.0), Vector2(DEEP + 0.1, span + 0.62), GOLD)
			_say("+$%d" % int(step.get("money", step["lit"])), row_x(at), minf(span * 0.5 + 1.7, half.y + 0.25), 1.1, CasinoStyle.MONEY,
				HORIZONTAL_ALIGNMENT_CENTER, true)
	var hover: Dictionary = _state.get("hover", {})
	if hover.has("prize") and not animating():
		_frame(Vector3(row_x(float(hover["row"])), TOP + 0.1, prize_z(int(hover["prize"]), width, pieces)), Vector2.ONE * 1.02, MARK_TINT, 0.06)
		if hover.has("name"):
			_say(hover["name"], row_x(float(hover["row"])) + NAME_LIFT, prize_z(int(hover["prize"]), width, pieces) - TILE_SIDE * 0.5, 0.85, MARK_TINT,
				HORIZONTAL_ALIGNMENT_LEFT, true)

func _t_torn(own: Dictionary) -> bool:
	return not own.is_empty() and own["tears"] and _t >= float(own["tear"])

func _preview_steps() -> Array:
	return [] if animating() else (_state.get("preview", {}) as Dictionary).get("steps", [])

func _row_lamps(frame: Transform3D, width: int, pieces: int, number: int, first: int, own: Dictionary, ahead: Dictionary, flash: float,
		tower: Dictionary) -> void:
	var burns := PackedByteArray()
	burns.resize(width)
	var reach := 0
	var glint := PackedFloat32Array()
	glint.resize(width)
	if not own.is_empty():
		# Die Zahl läuft von rechts nach links in die Reihe.
		var front := floori((_t - float(own["t0"])) / maxf(float(own["flip"]), 0.0001)) if _t >= float(own["t0"]) else 0
		for lamp in width:
			var passed := lamp < front
			burns[lamp] = own["new"][lamp] if passed else own["old"][lamp]
			if passed and own["new"][lamp] != own["old"][lamp]:
				glint[lamp] = 1.0 - clampf((_t - float(own["t0"]) - float(own["flip"]) * float(lamp + 1)) / (GLINT_TIME * pace), 0.0, 1.0)
		if _t_torn(own):
			# Jede Lampe geht aus, sobald ihr Bit fliegt.
			var left := clampf((_t - float(own["tear"])) / (float(own["drop"]) * 0.6), 0.0, 1.0) * float(width)
			for lamp in mini(ceili(left), width):
				burns[lamp] = 0
		reach = burns.rfind(1) + 1
	elif number == first and not animating():
		burns = BitMath.digits_of(float(tower["value"]), width)
		reach = BitMath.length_of(float(tower["value"]))
	var ghosts := BitMath.digits_of(float(ahead["to"]), width) if not ahead.is_empty() else PackedByteArray()
	if not ahead.is_empty():
		reach = maxi(reach, width if ahead["tears"] else BitMath.length_of(float(ahead["to"])))
	var lost := PackedByteArray()
	var red := 0.0
	if number == first and not _loss.is_empty():
		lost = BitMath.digits_of(float(_loss["value"]), width)
		red = 1.0 - smoothstep(0.0, 1.0, (_clock - float(_loss["t0"])) / LOSS_TIME)
	for lamp in width:
		var at := frame * Transform3D(Basis(), Vector3(0.0, 0.0, lamp_z(lamp, width, pieces)))
		var b := int(burns[lamp])
		if b == 0 and not lost.is_empty() and lost[lamp] == 1:
			_lamp(at, LOST_TINT, Color(red, 1.0, 0.0, 0.0), red)
			continue
		var ghost := int(ghosts[lamp]) if not ghosts.is_empty() else 0
		var lit := float(b) * (1.0 + 0.55 * flash + 0.6 * glint[lamp])
		if b == 1 and ghost == 0 and not ghosts.is_empty():
			lit = 0.42  # sie geht mit dieser Hand aus
		_lamp(at, CYAN, Color(lit, float(ghost if b == 0 else b), 1.0 if lamp < reach else 0.0, float(ghost)),
			lit + float(b) * flash + (0.25 * float(ghost) if b == 0 else 0.0))
	drawn.append({"number": number, "at": frame.origin, "width": width, "burns": burns, "ghosts": ghosts})

## Nur eine Breite im Angebot: der Turm, wie er kommt, mit leeren Plätzen.
func _draw_plain(entry: Dictionary) -> void:
	_fade.visible = true
	var width := int(entry["width"])
	var pieces := int(entry["pieces"])
	_rails(span_of(width, pieces), half.x + 0.8)
	for i in SHOWN:
		_blank_row(Vector3(row_x(float(i)), TOP, 0.0), width, pieces)

func _blank_row(at: Vector3, width: int, pieces: int) -> void:
	var slots: Array = []
	for k in pieces:
		slots.append({"kind": LootGlyph.EMPTY})
	var frame := Transform3D(Basis(), at)
	_strip(frame, width, pieces, slots, 1.0)
	for lamp in width:
		_lamp(frame * Transform3D(Basis(), Vector3(0.0, 0.0, lamp_z(lamp, width, pieces))), CYAN, Color(0.0, 0.0, 0.0, 0.0), 0.0)
	drawn.append({"number": drawn.size(), "at": at, "width": width, "burns": PackedByteArray(), "ghosts": PackedByteArray()})

# --- Wahl der Breite ---------------------------------------------------------------------------------

const OFFER_TITLE := "WIE BREIT WIRD DER TURM?"

## Alle Reihen enden rechts auf derselben Kante: so mißt EINE Linie alle drei.
func _offer_right(offer: Array) -> float:
	var most := 0.0
	for entry: Dictionary in offer:
		most = maxf(most, span_of(int(entry["width"]), int(entry["pieces"])))
	return most * 0.5

func _draw_offer(offer: Array) -> void:
	var right := _offer_right(offer)
	var choice := int(_state.get("choice", -1))
	var hover := int((_state.get("hover", {}) as Dictionary).get("offer", -1))
	var measure := int(_state.get("measure", 0))
	var wide := 0
	for i in offer.size():
		var width := int(offer[i]["width"])
		var pieces := int(offer[i]["pieces"])
		wide = maxi(wide, width)
		var x := offer_x(i, offer.size())
		var z := right - span_of(width, pieces) * 0.5
		var picked := i == choice
		_blank_row(Vector3(x, TOP, z), width, pieces)
		_say("%d BIT" % width, x + OFFER_HEAD, -right, 1.7, GOLD if picked else MARK_TINT, HORIZONTAL_ALIGNMENT_LEFT)
		_say("%d Stück je Reihe" % pieces, x + OFFER_HEAD - 0.12, right, 1.15, GOLD if picked else QUIET, HORIZONTAL_ALIGNMENT_RIGHT)
		if picked or i == hover:
			var box := _offer_box(i, offer)
			_frame(Vector3(box.get_center().x, TOP + 0.1, box.get_center().y), box.size, GOLD if picked else MARK_TINT * 0.6, 0.09 if picked else 0.05)
		if measure > 0 and measure <= width:
			_put("Licht", Vector3(1.5, 0.05, 0.09), Vector3(x, TOP + 0.14, right - 0.15 - float(measure) * PITCH), CYAN)
	_say(OFFER_TITLE, offer_x(0, offer.size()) + OFFER_HEAD + 2.75, 0.0, 1.9, MARK_TINT)
	if measure > 0:
		_say("deine beste Hand: %d %s" % [measure, "Lampe" if measure == 1 else "Lampen"], offer_x(offer.size() - 1, offer.size()) - 1.45,
			clampf(right - 0.15 - float(mini(measure, wide)) * PITCH, -right + 4.0, right - 4.0), 1.0, CYAN)

## Das Feld eines Angebots (x, z): Reihe samt Schrift.
func _offer_box(i: int, offer: Array) -> Rect2:
	var right := _offer_right(offer)
	var x := offer_x(i, offer.size())
	return Rect2(x - 0.95, -right - 0.5, OFFER_HEAD + 1.85, right * 2.0 + 1.0)

# --- Kette des Bosses --------------------------------------------------------------------------------

static func _lines(length: int) -> int:
	return ceili(float(length) / float(CHAIN_LINE))

func _draw_chain(chain: Dictionary) -> void:
	var length := int(_play["length"] if animating() else chain["length"])
	var gold := int(_play["gold"] if animating() else chain["gold"])
	var room := maxi(0, length - gold)
	var lines := _lines(length)
	var span := span_of(CHAIN_LINE, 0)
	_rails(span, chain_x(length) + CHAIN_ROW * float(lines - 1) + 1.3)
	for line in lines:
		var count := mini(CHAIN_LINE, length - line * CHAIN_LINE)
		var x := chain_x(length) + float(line) * CHAIN_ROW
		# Eine kürzere letzte Zeile sitzt da, wo die Kette ankommt.
		var side := 1.0 if line % 2 == 0 else -1.0
		var z := side * float(CHAIN_LINE - count) * PITCH * 0.5
		_strip(Transform3D(Basis(), Vector3(x, TOP, z)), count, 0, [])
		if line > 0:
			var turn := 1.0 if line % 2 == 0 else -1.0
			_put("Messing", Vector3(CHAIN_ROW + 0.16, 0.14, 0.2), Vector3(x - CHAIN_ROW * 0.5, TOP - 0.03, turn * (span * 0.5 + 0.42)))
			for end: float in [0.0, 1.0]:
				_put("Messing", Vector3(0.18, 0.12, 0.34), Vector3(x - CHAIN_ROW * end, TOP - 0.03, turn * (span * 0.5 + 0.2)))
	var burns := PackedByteArray()
	var reach := 0
	var glint := -1.0
	var wave := -1.0
	if animating():
		glint = _t / maxf(float(_play["flip"]), 0.0001)
		burns.resize(room)
		for lamp in room:
			burns[lamp] = _play["new"][lamp] if lamp < floori(glint) else _play["old"][lamp]
		reach = BitMath.length_of(float(_play["before"]))
		if floori(glint) >= int(_play["reach"]):
			reach = BitMath.length_of(float(_play["after"]))
		reach = mini(reach, room)
		if _play["beaten"] and _t >= float(_play["wave"]):
			wave = (_t - float(_play["wave"])) / float(_play["wave_time"])
	else:
		burns = BitMath.digits_of(float(chain["value"]), room)
		reach = mini(BitMath.length_of(float(chain["value"])), room)
	var preview: Dictionary = {} if animating() else _state.get("preview", {})
	var ghosts := BitMath.digits_of(float(preview["after"]), room) if preview.has("length") else PackedByteArray()
	var won := preview.has("length") and bool(preview["beaten"])
	for lamp in length:
		var at := chain_at(lamp, length)
		var frame := Transform3D(Basis(), Vector3(at.x, TOP, at.y))
		# Die Welle läuft vom Treffpunkt nach beiden Enden.
		var heat := 0.0
		if wave >= 0.0:
			var far := absf(float(lamp) - float(room)) / float(maxi(length, 1))
			heat = maxf(0.0, 1.0 - absf(wave * 1.3 - far) * 4.0) + 0.35 * clampf(wave, 0.0, 1.0)
		if lamp >= room:
			_lamp(frame, GOLD, Color(1.0 + heat, 1.0, 1.0, 0.0), 1.0 + heat)
			continue
		var b := int(burns[lamp])
		var ghost := int(ghosts[lamp]) if not ghosts.is_empty() else 0
		var lit := float(b) * (1.0 + heat)
		if animating() and b == 1 and lamp < floori(glint):
			lit += 0.6 * clampf(1.0 - (glint - float(lamp + 1)) * float(_play["flip"]) / (GLINT_TIME * pace), 0.0, 1.0) * float(_play["old"][lamp] != b)
		if b == 1 and ghost == 0 and not ghosts.is_empty():
			lit = 0.42
		var covered := 1.0 if lamp < reach or ghost == 1 else 0.0
		_lamp(frame, CYAN, Color(lit, float(ghost if b == 0 else b), covered, float(ghost)), lit + (0.25 * float(ghost) if b == 0 else 0.0))
	# Was zwischen Cyan und Gold noch fehlt, trägt einen Rahmen aus Licht.
	if reach < room:
		for lamp: int in ([reach, room - 1] if room - 1 > reach else [reach]):
			var at := chain_at(lamp, length)
			_frame(Vector3(at.x, TOP + 0.08, at.y), Vector2.ONE * (PITCH - 0.06), MARK_TINT if lamp == reach else MARK_TINT * 0.45, 0.06)
	var top := chain_x(length) + CHAIN_ROW * float(lines - 1)
	if won:
		_frame(Vector3((chain_x(length) + top) * 0.5, TOP + 0.1, 0.0), Vector2(top - chain_x(length) + DEEP + 0.3, span + 1.5), GOLD)
	_say("BOSS · %d" % length, top + 1.6, -span * 0.5, 1.25, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_say("%d" % gold, top + 1.6, span * 0.5 - 1.9, 1.25, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_say("+%d" % reach, top + 1.6, span * 0.5, 1.25, CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	drawn.append({"number": 0, "at": Vector3(chain_x(length), TOP, 0.0), "width": length, "burns": burns, "ghosts": ghosts})

# --- Zeiger ------------------------------------------------------------------------------------------

## Was ein Strahl (Welt) trifft: {row (ab der untersten hängenden), prize}, {offer} oder {}.
func hit(from: Vector3, dir: Vector3) -> Dictionary:
	if animating():
		return {}
	var back := global_transform.affine_inverse() if is_inside_tree() else Transform3D()
	from = back * from
	dir = back.basis * dir
	if absf(dir.y) < 0.0001:
		return {}
	var at := from + dir * ((TOP - from.y) / dir.y)
	var tower: Dictionary = _state.get("tower", {})
	var offer: Array = _state.get("offer", [])
	if not tower.is_empty() and (_state.get("chain", {}) as Dictionary).is_empty():
		var row := roundi((at.x - row_x(0.0)) / ROW)
		if row < 0 or row >= (tower["rows"] as Array).size() or absf(at.x - row_x(float(row))) > TILE_SIDE * 0.5 or absf(at.x) > half.x:
			return {}
		for k in (tower["rows"][row]["prizes"] as Array).size():
			if absf(at.z - prize_z(k, int(tower["width"]), int(tower["pieces"]))) <= TILE_SIDE * 0.5:
				return {"row": row, "prize": k}
	elif tower.is_empty() and offer.size() > 1:
		for i in offer.size():
			if _offer_box(i, offer).has_point(Vector2(at.x, at.z)):
				return {"offer": i}
	return {}

## Rechnen mit Lampen; dieselben Regeln wie im Kern, aber ohne ihn.
class BitMath:
	static func length_of(number: float) -> int:
		if number < 1.0:
			return 0
		var n := int(floorf(log(number) / log(2.0)))
		# Der Logarithmus trifft Zweierpotenzen nicht genau.
		while pow(2.0, n) > number:
			n -= 1
		while pow(2.0, n + 1) <= number:
			n += 1
		return n + 1

	static func digits_of(number: float, lamps: int) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(lamps)
		var rest := floorf(number)
		for i in lamps:
			out[i] = int(fmod(rest, 2.0))
			rest = floorf(rest / 2.0)
		return out
