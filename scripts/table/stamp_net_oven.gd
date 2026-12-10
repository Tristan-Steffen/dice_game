class_name StampNetOven
extends RefCounted
## Der OFEN der Karten-Fläche: er backt den STEMPEL samt Ladungen (StampShapeView) in
## eine Textur - ein kleiner SubViewport, nicht-HDR, transparent_bg, disable_3d. Gebacken
## wird nur beim Wechsel, nie je Bild; geteilt wird nach INHALT (face_signature), nicht
## nach pack_uid.

## Zellkante der Backung in Pixeln. Aus der Werkstatt-Weitsicht liegt die ganze
## Karte in wenigen Dutzend Bildschirmpixeln - mehr wäre Vorrat für nichts, weniger
## fräße die "+n" der Zellen.
const CELL := 34.0
## Die Kleider der Träger (dress).
const PUNCH_CELL := Color(0.02, 0.02, 0.026)
const PUNCH_MAX := 6
const PUNCH_MARK_SHARE := 0.5
const TILE_SHEEN := 0.22
const GLAZE := Color(0.03, 0.034, 0.05)
const GLAZE_BARE := Color(0.075, 0.075, 0.085)
const TAPE_BARE := Color(0.11, 0.09, 0.17)
## Der Saum einer LEEREN Zelle: die Sortenfarbe, so weit abgedunkelt.
const BARE_RIM_DARK := 0.35
const GLAZE_SHEEN := 0.12
const MODULE_CELL := Color(0.006, 0.012, 0.045)

static var _ovens: Dictionary = {}
static var _holder: Node = null

## Kantenmaß der Backung - Quad und Textur teilen dieses Seitenverhältnis: das 4 × 3-Feld
## hochkant (die Karte liegt überall quer gerollt).
static func span() -> Vector2:
	var wanted := DieNetView.net_size(CELL)
	return Vector2(wanted.y, wanted.x)

static func size_px() -> Vector2i:
	var wanted := span()
	return Vector2i(maxi(int(ceilf(wanted.x)), 1), maxi(int(ceilf(wanted.y)), 1))

# --- Die KARTEN-FLÄCHE: Stempel und Ladungen (StampShapeView) --------------------------

## Die geteilte Backung einer Fläche (null = der Baum nimmt gerade nichts auf).
static func face_texture(face: Dictionary, accent: Color, carrier := -1) -> Texture2D:
	var key := face_signature(face, accent, carrier, false)
	var known: SubViewport = _ovens.get(key)
	if known != null and is_instance_valid(known):
		return known.get_texture()
	var host := _shared_holder()
	if host == null:
		return null
	var oven := bake_face(face, accent, carrier)
	host.add_child(oven)
	_ovens[key] = oven
	return oven.get_texture()

## Ein EIGENER Ofen - abgedunkelt oder als Rückfall, wenn der geteilte fehlt.
static func bake_face(face: Dictionary, accent: Color, carrier := -1, dim := false) -> SubViewport:
	var oven := SubViewport.new()
	oven.name = "StampFaceOven"
	oven.size = size_px()
	oven.transparent_bg = true
	oven.use_hdr_2d = false
	oven.disable_3d = true
	oven.render_target_update_mode = SubViewport.UPDATE_ONCE
	var drawing := StampShapeView.build_upright(face, CELL, accent, dim)
	dress_face(drawing, face, accent, carrier)
	oven.add_child(drawing)
	return oven

static func dress_face(drawing: Control, face: Dictionary, accent: Color, carrier: int) -> void:
	if carrier < 0 or drawing.get_child_count() == 0:
		return
	var root := drawing.get_child(0)
	for i in StampShapeView.cell_count(face):
		var chip := root.get_node_or_null("StampCell%d" % i) as Panel
		if chip != null:
			_dress_chip(chip, StampShapeView.entry(face, i), accent, carrier)

## Der Schlüssel einer Fläche: Träger, Ton, Ladungen und jede Zelle samt Lage.
static func face_signature(face: Dictionary, accent: Color, carrier := -1, dim := false) -> String:
	var parts: Array[String] = ["face", "%d" % carrier, accent.to_html(false),
		"%d/%d" % [int(face.get("charges", 0)), int(face.get("charges_max", 0))], str(dim),
		"soul:" + StampShapeView.soul_id(face)]
	for item: Dictionary in face.get("cells", []):
		var cell: Dictionary = item["cell"]
		parts.append("%s:%s:%s:%s:%s" % [str(item["at"]), StampNet.kind_of(cell),
			String(cell.get("id", "")), str(cell.get("value", 0)), str(cell.get("dir", ""))])
	return "|".join(parts)

## Eine Zelle nach ihrem TRÄGER (DataCellView.CARRIER_*) gekleidet: Lochkarte mit Stanzungen
## je Wert, Kristall mit Material-Kacheln, Runenstein glasiert, Service-Modul dunkle Plättchen.
static func _dress_chip(chip: Panel, entry: Dictionary, accent: Color, carrier: int) -> void:
	var box := chip.get_theme_stylebox("panel") as StyleBoxFlat
	if box == null:
		return
	var kind := StampNet.kind_of(entry)
	var filled := StampNet.is_filled(entry)
	match carrier:
		DataCellView.CARRIER_PUNCH:
			# Wie gedruckt: eckiger Kasten in der Sortenfarbe, der Wert groß darin.
			box.bg_color = PUNCH_CELL
			box.set_corner_radius_all(1)
			if kind == StampNet.KIND_VALUE or not filled:
				box.border_color = accent
			var mark := chip.get_node_or_null("CellMark") as Label
			if mark != null and kind == StampNet.KIND_VALUE:
				mark.add_theme_color_override("font_color", accent.lightened(0.2))
				mark.add_theme_font_size_override("font_size", int(CELL * PUNCH_MARK_SHARE))
				mark.offset_bottom = -CELL * 0.2
			if kind == StampNet.KIND_VALUE or kind == StampNet.KIND_FACTOR:
				_punch_holes(chip, int(entry.get("value", 0)), accent)
		DataCellView.CARRIER_CRYSTAL:
			if kind == StampNet.KIND_MATERIAL:
				box.border_color = accent
				_sheen(chip, TILE_SHEEN)
			elif not filled:
				# Auf der dunklen Netzplatte soll das ganze Kreuz lesen: voller Saum.
				box.bg_color = TAPE_BARE
				box.border_color = accent
		DataCellView.CARRIER_STONE:
			box.bg_color = GLAZE if filled else GLAZE_BARE
			box.border_color = accent.darkened(BARE_RIM_DARK)
			if filled:
				_sheen(chip, GLAZE_SHEEN)
		DataCellView.CARRIER_MODULE:
			# Das Einzige, was auf der Platine leuchtet: dunkle Plättchen mit hellem Saum.
			box.bg_color = MODULE_CELL
			box.set_corner_radius_all(2)
			# Eine Pflege-Karte trägt ein leeres Netz: auch der leere Saum leuchtet voll.
			if not filled:
				box.border_color = accent

## So viele Stanzungen, wie die Zelle wert ist (höchstens PUNCH_MAX), unter dem Wert -
## das Licht der Karte scheint hindurch.
static func _punch_holes(chip: Panel, amount: int, accent: Color) -> void:
	var count := clampi(absi(amount), 0, PUNCH_MAX)
	var width := CELL * 0.075
	var pitch := CELL * 0.12
	for k in count:
		var hole := ColorRect.new()
		hole.name = "Stanzung%d" % k
		hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hole.color = accent.lightened(0.3)
		hole.size = Vector2(width, CELL * 0.13)
		hole.position = Vector2(CELL * 0.5 + (float(k) - float(count - 1) * 0.5) * pitch
			- width * 0.5, CELL * 0.76)
		chip.add_child(hole)

## Ein Glanzstreif im oberen Drittel: aus der Zelle wird eine Kachel.
static func _sheen(chip: Panel, alpha: float) -> void:
	var band := ColorRect.new()
	band.name = "Glanz"
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.color = Color(1.0, 1.0, 1.0, alpha)
	band.position = Vector2(CELL * 0.16, CELL * 0.12)
	band.size = Vector2(CELL * 0.68, CELL * 0.14)
	chip.add_child(band)

static func _shared_holder() -> Node:
	if _holder != null and is_instance_valid(_holder):
		return _holder
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	var holder := Node.new()
	holder.name = "StampNetOvens"
	tree.root.add_child(holder)
	if not holder.is_inside_tree():
		holder.free()  # der Baum nimmt gerade nichts auf
		return null
	_holder = holder
	return _holder
