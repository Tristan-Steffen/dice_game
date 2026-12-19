class_name BetRewardBody
extends Node3D
## Der GEWINN einer Nebenwette als ganzes TABLETT (2026-12-01), je Art ein eigenes
## Gerät. Das Tablett ist ein dicker Block mit Deckplatte; alles liegt IN ihm: Anzeige und
## Wandler in Fassungen, jede Einheit in ihrer Mulde. Alle drei lesen von links nach rechts:
## ANZEIGE (die Menge) - SPEICHER - WANDLER (digitalisiert am Rundenende) - STECKLEISTE zum Bus.
## Lokal: +X = Bild-oben, +Z = Bild-rechts, Ursprung = Mitte der Unterseite. Reine Anzeige.

## Das Tablett füllt den Wett-Plot (Welt 3,01 × 6,27; längs X, quer Z) und ist DECK hoch.
const TRAY := Vector2(3.0, 6.25)
const DECK := 0.9
const PLATE := 0.05
const DISPLAY_Z := Vector2(-3.0, -1.55)
const STORE_Z := Vector2(-1.4, 1.65)
const CONVERT_Z := Vector2(1.85, 2.5)
const PLUG_Z := Vector2(2.62, 3.125)
## Halbe Breite von Anzeige, Wandler und Steckleiste (längs X).
const DISPLAY_HALF := 1.0
const CONVERT_HALF := 0.8
const PLUG_HALF := 1.15
const CHIP_PITCH := 0.31
const CHIP_LEAN := 0.4       # so weit lehnen die Chips aus der Senkrechten (rad)
const CHIP_SUNK := 0.62      # so tief steht ihr unterer Rand im Tablett
const CELL_PITCH := 0.43
const CELLS := 7
const MONEY := Color(0.36, 1.0, 0.62)
const ENERGY := Color(0.66, 0.44, 1.0)
const DARK := Color(0.02, 0.022, 0.03)
const WELL := Color(0.015, 0.016, 0.022)
const OFF := Color(0.08, 0.08, 0.1)
const SILK := Color(0.55, 0.6, 0.57)
## Je Gerät ein eigenes Deck (gebürstet, mit festem Schlüssellicht) und eine Flanke dazu.
const MONEY_DECK := Color(0.05, 0.3, 0.19)      # Spieltisch-Grün unter Messing
const MONEY_FLANK := Color(0.5, 0.36, 0.14)
const ENERGY_DECK := Color(0.2, 0.17, 0.36)     # violett eloxiertes Aluminium unter Kupfer
const ENERGY_FLANK := Color(0.42, 0.44, 0.5)
const INK_LIGHT := Color(0.82, 0.86, 0.82)
## EINZELSTÜCKE: ein Würfel, eine Karte, ein Modul - je in einem Sockel, der es mißt.
const ITEM_DISPLAY_Z := Vector2(-3.0, -2.15)
const ITEM_STORE_Z := Vector2(-2.05, 2.0)
const ITEM_CONVERT_Z := Vector2(2.12, 2.6)
const ITEM_PLUG_Z := Vector2(2.7, 3.125)
## Das Stempel-Tablett: der Riegel liegt quer und füllt es fast; sein Lesekopf ist der Wandler.
const CARD_DISPLAY_Z := Vector2(-3.03, -2.3)
const CARD_STORE_Z := Vector2(-2.25, 2.4)
const CARD_PLUG_Z := Vector2(2.55, 3.125)
const ITEM_DRAIN := 0.5
const CARD_DECK := Color(0.12, 0.13, 0.16)      # Graphit eines Lesegeräts
const CARD_FLANK := Color(0.45, 0.47, 0.52)
const MODULE_DECK := Color(0.22, 0.16, 0.07)   # dunkle Bronze, Gold dazu wie am Kombinations-Chip
const MODULE_FLANK := Color(0.62, 0.45, 0.16)

var span := TRAY
var top := DECK
## Mulden im Deck: {x0, x1, z0, z1, depth}; daraus wird die Deckplatte geschnitten.
var _wells: Array[Dictionary] = []
var _deck: Material
var _ink := INK_LIGHT
## Die Einheiten in der Reihenfolge, in der sie digitalisiert werden (am Wandler zuerst):
## {move: Knoten, der in den Wandler rutscht (oder null), lights: was dabei erlischt, value}.
var _units: Array[Dictionary] = []
var _left := 0
var _prefix := "+"
var _tint := Color.WHITE
var _amount: Label3D
var _window: StandardMaterial3D
var _bus: StandardMaterial3D
var _drained := false
## Aufteilung links→rechts; ein EINZELSTÜCK braucht mehr Speicher und eine schmalere Anzeige.
var _display_z := DISPLAY_Z
var _store_z := STORE_Z
var _convert_z := CONVERT_Z
var _plug_z := PLUG_Z
var _single := false
## Ohne Wandler-Chip führen die Züge vom Speicher gleich in die Steckleiste.
var _converter := true
## Halbe Öffnung der Mulde eines Einzelstücks (längs X, quer Z).
var seat_half := Vector2.ZERO

const DRAIN_SPAN := 0.9      # so lange dauert das Digitalisieren höchstens (ohne Ausklang)
const DRAIN_TAIL := 0.3

static func money(amount: int) -> BetRewardBody:
	var body := BetRewardBody.new()
	body.name = "ChipTablett"
	body._build_money(amount)
	return body

static func energy(count: int) -> BetRewardBody:
	var body := BetRewardBody.new()
	body.name = "EnergieTablett"
	body._build_energy(count)
	return body

# --- das gemeinsame Tablett --------------------------------------------------------------

## Eine Mulde vormerken; ihr Boden liegt depth unter dem Deck.
func _well(x0: float, x1: float, z0: float, z1: float, depth: float, floor: Material = null) -> void:
	_wells.append({"x0": x0, "x1": x1, "z0": z0, "z1": z1, "depth": depth})
	var mid := Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5)
	var size := Vector2(x1 - x0, z1 - z0)
	var wall := StationParts.lit(WELL)
	StationParts.box(self, "Muldenboden", Vector3(size.x, 0.02, size.y), mid + Vector3(0, DECK - depth - 0.01, 0),
		floor if floor != null else wall)
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Muldenwand", Vector3(0.02, depth, size.y),
			mid + Vector3(side * (size.x * 0.5 + 0.01), DECK - depth * 0.5, 0), wall)
		StationParts.box(self, "Muldenwand", Vector3(size.x, depth, 0.02),
			mid + Vector3(0, DECK - depth * 0.5, side * (size.y * 0.5 + 0.01)), wall)

## Die Deckplatte: das Tablett-Rechteck ohne die vorgemerkten Mulden, als EIN Schwarm.
func _close_deck() -> void:
	var xs: Array[float] = [-TRAY.x * 0.5, TRAY.x * 0.5]
	var zs: Array[float] = [-TRAY.y * 0.5, TRAY.y * 0.5]
	for well in _wells:
		xs.append(float(well["x0"]))
		xs.append(float(well["x1"]))
		zs.append(float(well["z0"]))
		zs.append(float(well["z1"]))
	xs.sort()
	zs.sort()
	var tiles: Array[Transform3D] = []
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var size := Vector2(xs[i + 1] - xs[i], zs[j + 1] - zs[j])
			if size.x < 0.001 or size.y < 0.001:
				continue
			var at := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
			var open := false
			for well in _wells:
				if at.x > float(well["x0"]) and at.x < float(well["x1"]) \
						and at.y > float(well["z0"]) and at.y < float(well["z1"]):
					open = true
					break
			if not open:
				tiles.append(StationParts.cube(Vector3(size.x, PLATE, size.y), Vector3(at.x, DECK - PLATE * 0.5, at.y)))
	StationParts.swarm(self, "Deck", tiles, _deck)

func _tray(tint: Color, amount: String, unit: String, device: String, chip: String,
		deck: Color, flank_color: Color, ink: Color) -> void:
	var dim := Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5)
	_deck = StationParts.steel(deck, 0.35)
	_ink = ink
	# Körper: Sockel, Flanken, Stahlkante um das Deck
	StationParts.box(self, "Boden", Vector3(TRAY.x, 0.05, TRAY.y), Vector3(0, 0.025, 0), StationParts.lit(WELL))
	var flank := StationParts.steel(flank_color, 0.3)
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Flanke", Vector3(0.08, DECK - PLATE, TRAY.y), Vector3(side * (TRAY.x * 0.5 - 0.04), (DECK - PLATE) * 0.5, 0), flank)
		StationParts.box(self, "Flanke", Vector3(TRAY.x, DECK - PLATE, 0.08), Vector3(0, (DECK - PLATE) * 0.5, side * (TRAY.y * 0.5 - 0.04)), flank)
	var rim := MeshInstance3D.new()
	rim.name = "Deckkante"
	rim.mesh = ChipFrameView.ring_mesh(TRAY * 0.5, 0.2, ChipFrameView.collar(0.0, 0.1, 0.05, 0.02))
	rim.material_override = StationParts.steel(flank_color.lightened(0.25), 0.35)
	rim.position = Vector3(0, DECK, 0)
	add_child(rim)
	StationParts.label(self, "Geraet", device, Vector3(TRAY.x * 0.5 - 0.18, DECK + 0.004, (_store_z.x + _store_z.y) * 0.5), 0.16, _ink)
	# Schrauben in den Ecken, Pin-1-Marke, Bestückungs-Winkel um den Speicher
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			StationParts.cyl(self, "Schraube", 0.11, 0.03, Vector3(sx * (TRAY.x * 0.5 - 0.28), DECK + 0.015, sz * (TRAY.y * 0.5 - 0.28)),
				StationParts.steel(ChipFrameView.STEEL, 0.2), 12)
	var silk: Array[Transform3D] = []
	for sx: float in [-1.0, 1.0]:
		for z: float in [_store_z.x - 0.08, _store_z.y + 0.08]:
			silk.append(StationParts.cube(Vector3(0.2, 0.008, 0.03), Vector3(sx * (TRAY.x * 0.5 - 0.22), DECK + 0.004, z)))
	StationParts.swarm(self, "Winkel", silk, StationParts.lit(_ink))
	StationParts.cyl(self, "Pin1", 0.07, 0.01, Vector3(TRAY.x * 0.5 - 0.22, DECK + 0.005, -TRAY.y * 0.5 + 0.56), StationParts.lit(_ink), 12)
	# ANZEIGE: in ihrer Fassung versenkt
	var dz := (_display_z.x + _display_z.y) * 0.5
	var dw := _display_z.y - _display_z.x
	_well(-DISPLAY_HALF, DISPLAY_HALF, _display_z.x + 0.1, _display_z.y - 0.1, 0.08, StationParts.lit(DARK))
	var frame := MeshInstance3D.new()
	frame.name = "Anzeigerahmen"
	frame.mesh = ChipFrameView.ring_mesh(Vector2(DISPLAY_HALF, dw * 0.5 - 0.1), 0.08, ChipFrameView.collar(-0.08, 0.0, 0.04, 0.02))
	frame.material_override = StationParts.steel(ChipFrameView.STEEL, 0.3)
	frame.position = Vector3(0, DECK, dz)
	add_child(frame)
	_tint = tint
	_prefix = "$" if amount.begins_with("$") else "+"
	if _single:
		_amount = _name_on_display(amount, dz, dw, tint)
	else:
		_amount = StationParts.label(self, "Menge", amount, Vector3(-0.04, DECK - 0.066, dz),
			minf(1.5, (dw - 0.4) / (float(amount.length()) * 0.62)), tint)
	StationParts.label(self, "Einheit", unit, Vector3(-TRAY.x * 0.5 + 0.25, DECK + 0.004, dz), 0.18, tint if ink == INK_LIGHT else ink)
	_bus = StationParts.lit(Color(tint.r * 0.45, tint.g * 0.45, tint.b * 0.45))
	var runs: Array[Vector2] = [Vector2(_store_z.y, _plug_z.x)]
	if _converter:
		# WANDLER: ein Chip in seinem Sockel, das Fenster in der Farbe der Währung
		var cz := (_convert_z.x + _convert_z.y) * 0.5
		var cw := _convert_z.y - _convert_z.x
		_well(-CONVERT_HALF, CONVERT_HALF, _convert_z.x, _convert_z.y, 0.3)
		StationParts.box(self, "Wandler", Vector3(CONVERT_HALF * 2.0 - 0.3, 0.34, cw - 0.16), Vector3(0, DECK - 0.3 + 0.17, cz), StationParts.steel(Color(0.13, 0.135, 0.16), 0.1))
		_window = StationParts.lit(dim)
		StationParts.box(self, "Wandlerfenster", Vector3(0.6, 0.012, cw * 0.4), Vector3(0.22, DECK + 0.046, cz), _window)
		StationParts.label(self, "Wandlerschrift", chip, Vector3(-0.4, DECK + 0.046, cz),
			minf(0.2, (cw - 0.1) / (float(chip.length()) * 0.62)), SILK)
		var pads: Array[Transform3D] = []
		for i in 6:
			for side: float in [-1.0, 1.0]:
				pads.append(StationParts.cube(Vector3(0.12, 0.012, 0.08), Vector3((float(i) - 2.5) * 0.24, DECK + 0.006, cz + side * (cw * 0.5 + 0.05))))
		StationParts.swarm(self, "Wandlerpads", pads, StationParts.steel(ChipFrameView.GOLD, 0.3))
		runs = [Vector2(_store_z.y, _convert_z.x), Vector2(_convert_z.y, _plug_z.x)]
	# Züge Speicher -> Wandler -> Steckleiste, bündig im Deck
	var lines: Array[Transform3D] = []
	for run in runs:
		if run.y - run.x < 0.06:
			continue
		for i in 3:
			lines.append(StationParts.cube(Vector3(0.08, 0.012, run.y - run.x - 0.04),
				Vector3((float(i) - 1.0) * 0.3, DECK + 0.006, (run.x + run.y) * 0.5)))
	StationParts.swarm(self, "Buszug", lines, _bus)
	# STECKLEISTE: eine abgesetzte Stufe am rechten Rand mit Goldfingern
	_well(-PLUG_HALF, PLUG_HALF, _plug_z.x, _plug_z.y - 0.1, 0.45)
	var fingers: Array[Transform3D] = []
	for i in 7:
		fingers.append(StationParts.cube(Vector3(0.2, 0.02, _plug_z.y - _plug_z.x - 0.2),
			Vector3((float(i) - 3.0) * 0.3, DECK - 0.44, (_plug_z.x + _plug_z.y) * 0.5 - 0.05)))
	StationParts.swarm(self, "Steckleiste", fingers, StationParts.steel(ChipFrameView.GOLD, 0.3))

## Der Name eines Einzelstücks auf der schmalen Anzeige: er läuft LÄNGS, von unten nach oben
## (wie die Wert-Kappen am Chip-Tray), umbrochen an Leerzeichen und Bindestrichen.
func _name_on_display(title: String, dz: float, dw: float, tint: Color) -> Label3D:
	var words := title.replace("-", "- ").split(" ", false)
	var lines: Array[String] = []
	var line := ""
	for word in words:
		var joined := word if line == "" else (line + word if line.ends_with("-") else line + " " + word)
		if line != "" and joined.length() > 11:
			lines.append(line.strip_edges())
			line = word
		else:
			line = joined
	lines.append(line.strip_edges())
	var longest := 1
	for entry in lines:
		longest = maxi(longest, entry.length())
	var room := Vector2(DISPLAY_HALF * 2.0 - 0.3, dw - 0.24)
	var tall := minf(0.6, minf(room.x / (float(longest) * 0.62), room.y / (float(lines.size()) * 1.12)))
	var label := StationParts.label(self, "Menge", "\n".join(lines), Vector3(0.0, DECK - 0.066, dz), tall, tint)
	label.transform.basis = Basis(Vector3.UP, PI * 0.5) * StationParts.FLAT
	return label

## Klares Glas mit einem Hauch der Währungsfarbe.
func _glass(tint: Color) -> StandardMaterial3D:
	var material := StationParts.lit(Color(tint.r, tint.g, tint.b, 0.28))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material

# --- das DIGITALISIEREN am Rundenende ------------------------------------------------------

## Wie viele Einheiten das Tablett trägt und was noch nicht digitalisiert ist.
func unit_count() -> int:
	return _units.size()

func left() -> int:
	return _left

## Die Einheiten gehen eine nach der anderen in den Wandler - die am Wandler zuerst -, die
## Anzeige zählt herunter, der Bus leuchtet. Liefert die Dauer; der Endzustand steht sofort
## fest (leer), gefahren wird nur der Weg dorthin. Ohne Baum ist es gleich vorbei.
func discharge() -> float:
	if _drained:
		return 0.0
	_drained = true
	if not is_inside_tree() or _units.is_empty():
		for i in _units.size():
			_unit_done(i)
		return 0.0
	var step := clampf(DRAIN_SPAN / float(_units.size()), 0.05, 0.16)
	if _single:
		step = ITEM_DRAIN
		if _units[0].has("scan"):
			return _discharge_single(step)
	_bus.albedo_color = _tint
	for i in _units.size():
		var tween := create_tween()
		tween.tween_interval(step * float(i))
		var mover: Node3D = _units[i]["move"]
		if mover != null:
			# der Chip rutscht durch die Lichtschranke in den Wandler
			var scan: Node3D = _units[i].get("scan")
			if scan != null:
				tween.tween_property(scan, "position:z", float(_units[i]["scan_to"]), step * 1.4) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			if unit_sinks(i):
				# ein Stück sinkt in seinen Sockel, als läse ihn der Wandler von unten
				tween.tween_property(mover, "position:y", mover.position.y - float(_units[i]["sink"]), step * 1.6) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			else:
				tween.tween_property(mover, "position:z", _convert_z.x + 0.3, step * 1.6) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(_unit_done.bind(i))
	var total := step * float(_units.size()) + step * 1.6 + DRAIN_TAIL
	var fade := create_tween()
	fade.tween_interval(total - DRAIN_TAIL)
	fade.tween_property(_bus, "albedo_color", Color(_tint.r * 0.2, _tint.g * 0.2, _tint.b * 0.2), DRAIN_TAIL)
	return total

## Ein Stück mit Lesekopf: erst die Abtastung, dann sinkt es.
func _discharge_single(step: float) -> float:
	var unit: Dictionary = _units[0]
	var scan: Node3D = unit["scan"]
	var item: Node3D = unit["move"]
	_bus.albedo_color = _tint
	var tween := create_tween()
	tween.tween_property(scan, "position:z", float(unit["scan_to"]), step * 1.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(item, "position:y", item.position.y - float(unit["sink"]), step) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(_unit_done.bind(0))
	tween.tween_property(_bus, "albedo_color", Color(_tint.r * 0.2, _tint.g * 0.2, _tint.b * 0.2), DRAIN_TAIL)
	return step * 2.4 + DRAIN_TAIL

## Eine Einheit ist digitalisiert: sie ist fort bzw. dunkel, die Anzeige zählt, der Wandler blitzt.
func _unit_done(index: int) -> void:
	var unit: Dictionary = _units[index]
	var mover: Node3D = unit["move"]
	if mover != null and is_instance_valid(mover):
		mover.visible = false
	for node: Node3D in unit["lights"]:
		if is_instance_valid(node):
			node.visible = false
	_left = maxi(0, _left - int(unit["value"]))
	if _amount != null and _single:
		_amount.modulate = Color(0.35, 0.35, 0.4)
	elif _amount != null:
		_amount.text = "%s%d" % [_prefix, _left]
	if _window != null:
		_window.albedo_color = _tint
		if is_inside_tree():
			create_tween().tween_property(_window, "albedo_color",
				Color(_tint.r * 0.5, _tint.g * 0.5, _tint.b * 0.5), 0.18)

# --- EINZELSTÜCKE -----------------------------------------------------------------------

## STEMPEL: ein Lesegerät; der Stempel liegt 1:1 in seinem Bett zwischen zwei Führungsschienen.
static func card(pack: Pack, _sort: String, tint: Color, title: String) -> BetRewardBody:
	var body := BetRewardBody.new()
	body.name = "KartenTablett"
	body._build_card(pack, tint, title)
	return body

## MODUL: ein Steckplatz wie am Kombinations-Chip; das Modul steckt bis über die Beinchen.
static func module(part: ComboPart) -> BetRewardBody:
	var body := BetRewardBody.new()
	body.name = "ModulTablett"
	body._build_module(part)
	return body

func _single_layout() -> void:
	_single = true
	_display_z = ITEM_DISPLAY_Z
	_store_z = ITEM_STORE_Z
	_convert_z = ITEM_CONVERT_Z
	_plug_z = ITEM_PLUG_Z

## Die Hülle eines Stücks im Raum seines Elternknotens (Lage ohne Verschiebung), aus seinen Netzen.
static func item_bounds(item: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[item, Transform3D(item.transform.basis, Vector3.ZERO)]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var node: Node3D = entry[0]
		var xf: Transform3D = entry[1]
		var mesh := node as MeshInstance3D
		if mesh != null and mesh.mesh != null and mesh.visible:
			var box: AABB = xf * mesh.mesh.get_aabb()
			out = box if first else out.merge(box)
			first = false
		var multi := node as MultiMeshInstance3D
		if multi != null and multi.multimesh != null and multi.visible \
				and multi.multimesh.instance_count > 0:
			var mbox: AABB = xf * multi.multimesh.get_aabb()
			out = mbox if first else out.merge(mbox)
			first = false
		for child in node.get_children():
			if child is Node3D:
				stack.append([child, xf * (child as Node3D).transform])
	return out

## Ein Stück in seiner Mulde: die Mulde mißt seine Hülle samt Luft, das Stück steht so tief,
## dass nur above über das Deck ragt. Setzt seine Lage selbst.
func _seat_item(item: Node3D, bounds: AABB, above: float, rim: Color) -> void:
	var mid_z := (_store_z.x + _store_z.y) * 0.5
	var half := Vector2(bounds.size.x, bounds.size.z) * 0.5 + Vector2(0.09, 0.09)
	var depth := bounds.size.y - above + 0.04
	_well(-half.x, half.x, mid_z - half.y, mid_z + half.y, depth)
	var collar := MeshInstance3D.new()
	collar.name = "Sockelkragen"
	collar.mesh = ChipFrameView.ring_mesh(half, 0.1, ChipFrameView.collar(-0.12, 0.0, 0.05, 0.02))
	collar.material_override = StationParts.steel(ChipFrameView.STEEL, 0.3)
	collar.position = Vector3(0.0, DECK, mid_z)
	add_child(collar)
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Sockellicht", Vector3(0.06, 0.012, half.y * 2.0 - 0.2),
			Vector3(side * (half.x + 0.2), DECK + 0.006, mid_z), StationParts.lit(rim))
	var center := bounds.get_center()
	item.position = Vector3(-center.x, DECK - depth + 0.04 - bounds.position.y, mid_z - center.z)
	add_child(item)
	_units.append({"move": item, "lights": [], "value": 1, "sink": bounds.size.y + 0.2})
	top = DECK + above
	seat_half = half

func unit_sinks(index: int) -> bool:
	return _units[index].has("sink")

func _build_card(pack: Pack, tint: Color, title: String) -> void:
	_single_layout()
	_display_z = CARD_DISPLAY_Z
	_store_z = CARD_STORE_Z
	_plug_z = CARD_PLUG_Z
	_converter = false
	_tray(tint, title, "", "STEMPELLESER", "LESER", CARD_DECK, CARD_FLANK, INK_LIGHT)
	_left = 1
	var cell := Node3D.new()
	cell.name = "Karte"
	var stick := StampStick.new()
	stick.name = "Stempel"
	cell.add_child(stick)
	stick.setup(pack, true)
	stick.lay_in_bed()
	var bounds := item_bounds(cell)
	_seat_item(cell, bounds, 0.03, tint)
	var mid_z := (_store_z.x + _store_z.y) * 0.5
	var lit := StationParts.lit(Color(tint.r * 0.8, tint.g * 0.8, tint.b * 0.8))
	# das Bett glimmt im Luftspalt um die Karte
	StationParts.swarm(self, "Bettlicht", StationParts.frame_boxes(Vector2(0.0, mid_z), seat_half * 2.0,
		seat_half * 2.0 - Vector2(0.08, 0.08), DECK - 0.03, 0.02), lit)
	# der LESEKOPF: eine Brücke über der Karte, darunter seine Linie auf der Karte
	var steel := StationParts.steel(ChipFrameView.STEEL, 0.35)
	var head := Node3D.new()
	head.name = "Lesekopf"
	add_child(head)
	var start_z := mid_z + seat_half.y - 0.3
	head.position = Vector3(0.0, 0.0, start_z)
	var post_x := seat_half.x + 0.17
	for side: float in [-1.0, 1.0]:
		StationParts.box(head, "Pfosten", Vector3(0.1, 0.42, 0.26), Vector3(side * post_x, DECK + 0.21, 0.0), steel)
	StationParts.box(head, "Bruecke", Vector3(post_x * 2.0 + 0.1, 0.1, 0.26), Vector3(0.0, DECK + 0.47, 0.0), steel)
	StationParts.box(head, "Kopflicht", Vector3(post_x * 2.0 - 0.3, 0.014, 0.08), Vector3(0.0, DECK + 0.415, 0.0),
		StationParts.lit(tint))
	StationParts.box(head, "Leselinie", Vector3(seat_half.x * 2.0 - 0.2, 0.006, 0.05), Vector3(0.0, top + 0.012, 0.0),
		StationParts.lit(tint))
	_units[0]["scan"] = head
	_units[0]["scan_to"] = mid_z - seat_half.y + 0.3
	_close_deck()

func _build_module(part: ComboPart) -> void:
	_single_layout()
	var tint := part.rarity_color()
	_tray(tint, part.display_name, "", "STECKPLATZ", "BUS", MODULE_DECK, MODULE_FLANK, INK_LIGHT)
	_left = 1
	var pin := ComboPartBody.new()
	pin.setup(part)
	var bounds := item_bounds(pin)
	_seat_item(pin, bounds, bounds.size.y * 0.55, tint)
	var mid_z := (_store_z.x + _store_z.y) * 0.5
	# der CHIP um den Steckplatz: ein Epoxid-Gehäuse wie am Kombinations-Chip, das Fach darin
	var chip_half := Vector2(seat_half.x + 0.2, minf(seat_half.y + 0.95, (_store_z.y - _store_z.x) * 0.5 - 0.05))
	var epoxy := StationParts.steel(Color(0.1, 0.1, 0.12), 0.12)
	StationParts.swarm(self, "Chipgehaeuse", StationParts.frame_boxes(Vector2(0.0, mid_z), chip_half * 2.0,
		seat_half * 2.0 + Vector2(0.24, 0.24), DECK + 0.07, 0.14), epoxy)
	# Beinchen an beiden Langseiten
	var legs: Array[Transform3D] = []
	var count := int(floor(chip_half.y * 2.0 / 0.36))
	for i in count:
		var z := mid_z + (float(i) - float(count - 1) * 0.5) * 0.36
		for side: float in [-1.0, 1.0]:
			legs.append(StationParts.cube(Vector3(0.14, 0.05, 0.14), Vector3(side * (chip_half.x + 0.06), DECK + 0.025, z)))
	StationParts.swarm(self, "Beinchen", legs, StationParts.steel(ChipFrameView.STEEL, 0.25))
	# vor dem Fach der Lichtstrich in der Seltenheit, dahinter der Laser-Druck
	StationParts.box(self, "Fachlicht", Vector3(seat_half.x * 2.0, 0.014, 0.1),
		Vector3(0.0, DECK + 0.147, mid_z - seat_half.y - 0.42), StationParts.lit(tint))
	var rarity := part.rarity_name().to_upper()
	StationParts.label(self, "Seltenheit", rarity, Vector3(0.0, DECK + 0.148, mid_z + (seat_half.y + chip_half.y) * 0.5 + 0.06),
		minf(0.3, (chip_half.y - seat_half.y - 0.2) / (float(rarity.length()) * 0.62)), tint)
	_close_deck()

# --- GELD: Chip-Magazin, die Chips stehen halb versenkt in ihrer Rinne ---------------------

func _build_money(amount: int) -> void:
	_tray(MONEY, "$%d" % amount, "", "CHIP-MAGAZIN", "ZÄHLER", MONEY_DECK, MONEY_FLANK, INK_LIGHT)
	_left = amount
	var values := ChipStackView.split_greedy(amount)
	# EINE Rinne; was nicht hineinpaßt, zählt der letzte Chip mit.
	var per_row := int(floor((STORE_Z.y - STORE_Z.x - 0.24) / CHIP_PITCH))
	var rows := 1
	var shown := mini(values.size(), per_row)
	var radius := ChipStackView.CHIP_RADIUS
	top = DECK + radius * cos(CHIP_LEAN) * 2.0 - CHIP_SUNK
	var brass := StationParts.steel(ChipFrameView.GOLD, 0.3)
	var glow := StationParts.lit(Color(MONEY.r * 0.3, MONEY.g * 0.3, MONEY.b * 0.3))
	var teeth: Array[Transform3D] = []
	for r in rows:
		var x := (float(rows - 1) * 0.5 - float(r)) * (radius * 2.0 + 0.16)
		var lane := radius + 0.04
		_well(x - lane, x + lane, STORE_Z.x, STORE_Z.y, DECK - 0.06, glow)
		for side: float in [-1.0, 1.0]:
			StationParts.box(self, "Rinnenkante", Vector3(0.06, 0.03, STORE_Z.y - STORE_Z.x),
				Vector3(x + side * (lane + 0.03), DECK + 0.015, (STORE_Z.x + STORE_Z.y) * 0.5), brass)
			for i in per_row + 1:
				teeth.append(StationParts.cube(Vector3(0.2, 0.05, 0.04),
					Vector3(x + side * (lane - 0.07), DECK - 0.02, STORE_Z.y - 0.12 - float(i) * CHIP_PITCH)))
		# gefüllt wird von RECHTS: die Chips stehen an der Lichtschranke an, die Mitte auf Deckhöhe
		for i in per_row:
			var index := r * per_row + i
			if index >= shown:
				break
			# Die Chips LEHNEN in der Rinne wie eine gefächerte Reihe: so zeigt jeder sein Gesicht.
			var chip := ChipStackView.make_chip(values[index], true)
			chip.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - CHIP_LEAN) * Basis(Vector3.UP, -PI / 2.0),
				Vector3(x, DECK + radius * cos(CHIP_LEAN) - CHIP_SUNK,
					STORE_Z.y - 0.5 - radius * sin(CHIP_LEAN) - float(i) * CHIP_PITCH))
			add_child(chip)
			var worth := values[index]
			if index == shown - 1:
				for rest in range(shown, values.size()):
					worth += values[rest]
			_units.append({"move": chip, "lights": [], "value": worth})
		# Lichtschranke am Rinnenende: zwei flache Köpfe, dazwischen der Strahl
		for side: float in [-1.0, 1.0]:
			StationParts.box(self, "Schrankenkopf", Vector3(0.16, 0.12, 0.2), Vector3(x + side * (lane + 0.12), DECK + 0.06, STORE_Z.y + 0.02),
				StationParts.steel(ChipFrameView.STEEL, 0.3))
		StationParts.box(self, "Lichtstrahl", Vector3(lane * 2.0, 0.025, 0.025), Vector3(x, DECK + 0.07, STORE_Z.y + 0.02), StationParts.lit(MONEY))
	StationParts.swarm(self, "Kamm", teeth, brass)
	_close_deck()

# --- ENERGIE: Kondensatorbank, jede Zelle liegt in ihrer Nut zwischen zwei Kontakten ---------

func _build_energy(count: int) -> void:
	_tray(ENERGY, "+%d" % count, "ENERGIE", "KONDENSATORBANK", "LADER", ENERGY_DECK, ENERGY_FLANK, INK_LIGHT)
	_left = count
	top = DECK + 0.1
	var copper := StationParts.steel(Color(0.78, 0.42, 0.2), 0.3)
	var steel := StationParts.steel(ChipFrameView.STEEL, 0.25)
	var mid := (STORE_Z.x + STORE_Z.y) * 0.5
	var first := mid - float(CELLS - 1) * 0.5 * CELL_PITCH
	var contacts: Array[Transform3D] = []
	for i in CELLS:
		var z := first + float(i) * CELL_PITCH
		_well(-1.0, 1.0, z - 0.18, z + 0.18, 0.22)
		for side: float in [-1.0, 1.0]:
			contacts.append(StationParts.cube(Vector3(0.2, 0.2, 0.3), Vector3(side * 0.9, DECK - 0.12, z)))
		# geladen wird von RECHTS, am Wandler; eine leere Nut zeigt nur ihre Kontakte
		var charged := i >= CELLS - mini(count, CELLS)
		# Meldelampe am Fuß jeder Nut
		var lamp := StationParts.box(self, "Zelllampe", Vector3(0.1, 0.012, 0.2), Vector3(-1.27, DECK + 0.006, z),
			StationParts.lit(ENERGY if charged else OFF))
		if not charged:
			continue
		# Glasrohr mit Leuchtkern, Elektroden-Ringen und Stahlkappen
		var core := StationParts.cyl(self, "Zellkern", 0.07, 1.3, Vector3(0, DECK - 0.06, z), StationParts.lit(ENERGY.lightened(0.35)), 12)
		core.rotation = Vector3(0.0, 0.0, PI * 0.5)
		# die Zelle am Wandler entlädt zuerst
		# die letzte Zelle trägt, was über die Bank hinausgeht
		_units.push_front({"move": null, "lights": [core, lamp], "value": 1 if i > 0 else maxi(1, count - CELLS + 1)})
		var tube := StationParts.cyl(self, "Zellglas", 0.155, 1.44, Vector3(0, DECK - 0.06, z), _glass(ENERGY), 16)
		tube.rotation = Vector3(0.0, 0.0, PI * 0.5)
		for k in 3:
			var ring := StationParts.cyl(self, "Elektrode", 0.16, 0.05, Vector3((float(k) - 1.0) * 0.42, DECK - 0.06, z), steel, 16)
			ring.rotation = Vector3(0.0, 0.0, PI * 0.5)
		for side: float in [-1.0, 1.0]:
			var cap := StationParts.cyl(self, "Zellkappe", 0.17, 0.22, Vector3(side * 0.74, DECK - 0.06, z), steel, 16)
			cap.rotation = Vector3(0.0, 0.0, PI * 0.5)
	StationParts.swarm(self, "Kontakte", contacts, copper)
	# die beiden Stromschienen: bündig im Deck, sie führen in den Wandler
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Stromschiene", Vector3(0.16, 0.014, STORE_Z.y - STORE_Z.x + 0.2),
			Vector3(side * 1.1, DECK + 0.007, mid + 0.1), copper)
	_close_deck()
