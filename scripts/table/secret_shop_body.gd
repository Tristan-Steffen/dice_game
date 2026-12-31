class_name SecretShopBody
extends Node3D
## Der Körper der THEKE (2026-12-08, Plan docs/plan_laden_theke.md; Haut „A · Graphit“ und
## Schubfächer aus dem Schwarzmarkt vom 2026-11-26): hinten das GEHÄUSE als Pult mit SCHRÄGEM
## Schirm (INFO-DISPLAY links, Tasten NACHSCHUB, Schloß, FERTIG rechts), vorn die THEKENLEISTE
## mit der Gravur „UNTER DER THEKE“ und den Kontakten der Hub-Ader, darunter drei SCHUBFÄCHER
## zum Spieler hin. Die Wannen des Regals dazwischen sind eigene Geräte (ShopPlaceBody).
## Ursprung = Stationsmitte auf dem Tisch, lokal +X = Bild-oben, +Z = Bild-rechts.
## Eingefahren liegt ein Fach hinter der Thekenleiste: was dahinter läge, schneidet der
## Shader ab (clip_plane), die Ware ist dann schon verborgen.

const BAYS := SecretShopView.BAYS
## Das Pult: vorn niedrig, hinten hoch - der Schirm liegt schräg zur Kamera.
const HOUSING_FRONT := 0.55
const HOUSING_BACK := 2.0
## Der Sockel: so hoch steht das Regal, darunter fahren die Schubfächer ein.
const DECK := 1.25
const PLATE := 0.03
const PLATE_MARGIN := 0.45
const LEISTE_HEIGHT := 0.14
const KEY_LIFT := 0.06
const ENGRAVING := "UNTER DER THEKE"
const FLOOR_TOP := 0.12
const RIM_HEIGHT := 0.5
## Die Schubfächer laufen VERSENKT in einem Graben: so tief, daß der Projektor unter die Theke paßt.
const SINK := 1.3
const RIM := 0.25
const NOSE_HEIGHT := 0.66
const GRIP_DEPTH := 0.08
const KEY_HEIGHT := 0.12
## Rand um die Neuwurf-Taste, der noch als Treffer zählt (Breite, Tiefe in Einheiten).
const REROLL_HIT_PAD := Vector2(0.3, 0.15)
const OPEN_TIME := 0.42
const CLOSE_TIME := 0.42
const HOVER_LIFT := 0.3
const BOLT := 0.55
const SCREW := 0.09

const SKIN_SHADER := JewelParts.SKIN_SHADER
## Das Bett eines Fachs: Oberkante des Polsters unter dem Tisch, so tief steckt kleine Ware darin.
const BED_TOP := -0.12
const BED_SINK := 0.45
const BED_AIR := 0.5
const BED_CORNER := 0.35
const STITCH_PITCH := 2.56
## Das SIEGEL des Tresors.
const SEAL_BAY := BAYS - 1
const SEAL_TEXT := "ÖFFNET NACH DEM 1. VIERTEL"
const SEAL_INK := Color(0.93, 0.74, 0.36)
const SEAL_TIME := 0.7

const RED := Color(0.95, 0.22, 0.28)
const LABEL := Color(0.92, 0.9, 1.0)
const LABEL_DIM := Color(0.45, 0.43, 0.52)
const GLASS := Color(0.01, 0.008, 0.02)
const GOLD := Color(0.72, 0.52, 0.18)

## Die Haut „A · Graphit“ (Spieler-Wahl 2026-11-26 aus Graphit, Nachtviolett, Perlmutt).
## body/top/front: Gehäuse und Nasen, bevel: Glanzgrat der Kanten, seam: Fugen, vent: Schlitze,
## Die Farben des Juwelier-Stils: body/house Lack unten und oben, cushion Samt (hell = bezahlbar).
const LOOK := {
	"body": Color(0.026, 0.018, 0.042), "house": Color(0.026, 0.024, 0.032),
	"bevel": JewelParts.BRASS, "metal": JewelParts.BRASS, "mouth": Color(0.03, 0.03, 0.04),
	"trim": Color(0.62, 0.3, 0.95), "trim_dim": Color(0.2, 0.1, 0.3),
	"cushion": Color(0.105, 0.050, 0.190), "cushion_dim": Color(0.045, 0.026, 0.078),
}

## Je Fach: Wurzel (fest, trägt die Schienen), der SCHUB als ein Stück, Hub der Ware.
var _drawers: Array[Node3D] = []
var _slides: Array[Node3D] = []
var _lifts: Array[Node3D] = []
var _names: Array[Label3D] = []
var _prices: Array[Label3D] = []
var _bolts: Array[MeshInstance3D] = []
var _bars: Array[MeshInstance3D] = []
var _floor_mats: Array[ShaderMaterial] = []
## Je Fach das Bett nach Maß, sein Samt und der Hub, mit dem kleine Ware höher liegt.
var _beds: Array[Node3D] = []
var _bed_mats: Array = []
var _raise: Array[float] = []
var _bay_lit: Array[bool] = []
var _bay_rects: Array[Rect2] = []
var _seal: Node3D
var _seal_home := 0.0
var _seal_share := 0.0           # 1 = versiegelt, 0 = unter die Theke gefahren
var _want_sealed := false
var _key_prices: Array[Label3D] = []
var _key_rims: Array[MultiMeshInstance3D] = []
var _key_arrows: Array[MeshInstance3D] = []
var _key_bolts: Array[MeshInstance3D] = []
var _key_glass: Array[MeshInstance3D] = []
var _key_rerolls: Array[Dictionary] = []
var _reroll_hovered := -1
var _clip_mats: Array[ShaderMaterial] = []
var _info_quad: MeshInstance3D
var _info_viewport: SubViewport
var _info_rect := Rect2()
var _key_labels := {}
var _key_prices_top := {}
var _key_frames := {}
var _key_nodes := {}
var _key_halves := {}
var _key_caps := {}
var _lock_open: Node3D
var _lock_shut: Node3D
var _slope := Basis()
var _slope_front := 0.0
var _mat := {}
var _look := {}

## Der Stand je Fach: 0 = eingefahren, 1 = ausgefahren.
var _share: Array[float] = []
var _want_key: Array[String] = []
var _want_open: Array[bool] = []
var _ware: Array[Node3D] = []
var _ware_key: Array[String] = []
var _ware_kind: Array[String] = []
var _want_ware: Array = []
var _tweens: Array = []
var _hovered := -1
var _writes := 0
var _travel := 9.2
var _top: Node3D
var _shelf := Rect2()
var _band := Rect2()
var _pads: Array[Rect2] = []
var _seat_x := 0.0
var _housing_back := 4.6
var _built := false

func _ready() -> void:
	set_notify_transform(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_sync_clip()

## parts: je Teil ein Rechteck in der Ebene (x = Bild-rechts, y = Bild-unten, Welt-Einheiten,
## um die Stationsmitte) - die Schlüssel von SecretShopView.PARTS.
func setup(parts: Dictionary) -> void:
	for child in get_children():
		if child == _info_viewport:
			continue
		remove_child(child)
		child.queue_free()
	for list: Array in [_drawers, _slides, _lifts, _names, _prices, _bolts, _bars, _floor_mats,
			_beds, _bay_rects, _key_prices, _key_rims, _key_arrows, _key_bolts, _key_glass, _key_rerolls, _clip_mats]:
		list.clear()
	_key_labels.clear()
	_key_prices_top.clear()
	_key_frames.clear()
	_key_nodes.clear()
	_key_halves.clear()
	_key_caps.clear()
	for i in _tweens.size():
		_kill(i)
	# Frisch gefüllt: je Fach ein leerer, eingefahrener Stand.
	for list: Array in [_ware, _ware_key, _ware_kind, _want_key, _want_open, _want_ware, _share, _tweens, _bed_mats, _raise, _bay_lit]:
		list.clear()
		list.resize(BAYS)
	_look = LOOK
	var housing: Rect2 = parts["housing"]
	var leiste: Rect2 = parts["leiste"]
	# Die Schnittebene: die Vorderkante der Thekenleiste, dahinter liegt ein eingefahrenes Fach.
	_housing_back = -leiste.end.y
	var bay0: Rect2 = parts["bay0"]
	_travel = bay0.size.y
	_seat_x = -bay0.get_center().y
	_build_materials()
	_top = Node3D.new()
	_top.name = "Deck"
	_top.position.y = DECK
	add_child(_top)
	var bays: Array[Rect2] = []
	for i in BAYS:
		bays.append(parts["bay%d" % i])
	_build_housing(housing, parts["info"])
	for key: String in ShopController.KEYS:
		_build_counter_key(key, parts[key])
	_build_leiste(leiste, bays)
	_build_engraving(leiste)
	var shelf := Rect2(housing.position, Vector2(housing.size.x, leiste.end.y - housing.position.y))
	var tub: Rect2 = parts["pack0"]
	_build_plinth(shelf, Rect2(shelf.position.x, tub.position.y, shelf.size.x, tub.size.y),
		shelf.merge(parts["nose0"]), bays)
	for i in BAYS:
		_build_drawer(i, parts["bay%d" % i], parts["nose%d" % i], parts["reroll%d" % i])
	_build_foot(parts["contacts"])
	_build_seal(parts["bay%d" % SEAL_BAY], parts["nose%d" % SEAL_BAY])
	_built = true
	_sync_clip()
	if _info_viewport != null:
		_info_quad_material().albedo_texture = _info_viewport.get_texture()
	for i in BAYS:
		_tweens[i] = null
		_place(i)

## Ebene (rechts, unten) -> lokal (x = Bild-oben, z = Bild-rechts).
static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(-p.y, y, p.x)

# --- Der EINE Schreiber -----------------------------------------------------------------

## bays: je Fach {key, kind, item, name, price, state, open, reroll = {price, afford}}
## (SecretShopView.bay_state samt Schlüssel und reroll_state). hard = ungesehen: ohne Fahrt.
func seat(bays: Array, hard := false) -> void:
	if not _built:
		return
	_want_sealed = SEAL_BAY < bays.size() and bool((bays[SEAL_BAY] as Dictionary).get("sealed", false))
	if _seal_share != (1.0 if _want_sealed else 0.0) and not _riding(SEAL_BAY):
		if hard or _want_sealed:
			_settle_bay(SEAL_BAY)
		else:
			_advance(SEAL_BAY)
	for i in BAYS:
		var bay: Dictionary = bays[i] if i < bays.size() else {}
		var open := bool(bay.get("open", false))
		var key := String(bay.get("key", "")) if open else ""
		_write_labels(i, bay)
		_write_reroll(i, bay.get("reroll", {}))
		if key != _want_key[i] or open != _want_open[i]:
			_writes += 1
			_want_key[i] = key
			_want_open[i] = open
			_want_ware[i] = bay
			if hard:
				_settle_bay(i)
			else:
				_advance(i)
		elif hard and _riding(i):
			_settle_bay(i)

## Der harte Weg: jedes Fach steht auf seinem Endzustand.
func settle_hard() -> void:
	for i in BAYS:
		_settle_bay(i)

func _settle_bay(i: int) -> void:
	_kill(i)
	if i == SEAL_BAY:
		_place_seal(1.0 if _want_sealed else 0.0)
	if _ware_key[i] != _want_key[i]:
		_swap_ware(i)
	_share[i] = 1.0 if _want_open[i] else 0.0
	_place(i)

func _riding(i: int) -> bool:
	var tween: Tween = _tweens[i]
	return tween != null and tween.is_valid()

func riding() -> bool:
	for i in BAYS:
		if _riding(i):
			return true
	return false

## Der nächste Schritt eines Fachs: erst mit der alten Ware einfahren, drinnen tauschen,
## dann mit der neuen ausfahren. Ein laufender Schritt endet erst, dann wird neu gefragt.
func _advance(i: int) -> void:
	if _riding(i):
		return
	# Erst fährt das Siegel unter die Theke, dann das Fach heraus.
	if i == SEAL_BAY and _seal_share > 0.0 and not _want_sealed:
		var tween := create_tween()
		_tweens[i] = tween
		tween.tween_method(_place_seal, _seal_share, 0.0, SEAL_TIME * _seal_share) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tween.finished.connect(func() -> void:
			_tweens[i] = null
			_advance(i))
		return
	if _ware_key[i] != _want_key[i]:
		if _share[i] > 0.0:
			_ride(i, 0.0, CLOSE_TIME * _share[i])
			return
		_swap_ware(i)
	var goal := 1.0 if _want_open[i] else 0.0
	if not is_equal_approx(_share[i], goal):
		_ride(i, goal, (OPEN_TIME if goal > 0.5 else CLOSE_TIME) * absf(goal - _share[i]))

func _ride(i: int, goal: float, time: float) -> void:
	var tween := create_tween()
	_tweens[i] = tween
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(value: float) -> void:
		_share[i] = value
		_place(i), _share[i], goal, maxf(time, 0.01))
	tween.finished.connect(func() -> void:
		_tweens[i] = null
		_advance(i))

func _kill(i: int) -> void:
	var tween: Tween = _tweens[i]
	if tween != null and tween.is_valid():
		tween.kill()
	_tweens[i] = null

## Fahrzeit eines Fachs von ganz offen bis ganz zu.
static func close_time() -> float:
	return CLOSE_TIME

# --- Ware ---------------------------------------------------------------------------------

## Tauscht die Ware im (eingefahrenen) Fach gegen die gewollte.
func _swap_ware(i: int) -> void:
	if _ware[i] != null and is_instance_valid(_ware[i]):
		_ware[i].get_parent().remove_child(_ware[i])
		_ware[i].queue_free()
	_ware[i] = null
	_ware_key[i] = _want_key[i]
	_ware_kind[i] = ""
	_raise[i] = 0.0
	_clear_bed(i)
	if _want_key[i] == "":
		return
	var bay: Dictionary = _want_ware[i]
	var kind := String(bay.get("kind", ""))
	var body := spawn_ware(kind, bay.get("item"), _lifts[i])
	if body == null:
		return
	_ware[i] = body
	_ware_kind[i] = kind
	_lay_ware(i)
	_build_bed(i)

## Der Körper einer Ware - wie überall, in seiner EINEN Größe.
static func spawn_ware(kind: String, item: Variant, host: Node) -> Node3D:
	match kind:
		GameRun.KIND_CHARM:
			# Wie im Laden: die Diskette steckt im tragbaren Projektor, der ihr Hologramm zeigt.
			var projector := CharmProjectorView.new()
			projector.name = "Diskettenprojektor"
			host.add_child(projector)
			var disk := CharmDiskView.new(item as Charm)
			disk.name = "Diskette"
			projector.add_child(disk)
			disk.position = CharmProjectorView.disk_offset()
			projector.set_charm(item as Charm)
			return projector
		GameRun.KIND_SOUL_PACK:
			var card_pack := item as CardPack
			var hull := CardPackView.new()
			hull.name = "EssenzPaket"
			host.add_child(hull)
			hull.setup_pack(CardPack.SORT_SOUL, card_pack.rarity)
			hull.rotation.y = -PI / 2.0
			return hull
		GameRun.KIND_PART:
			var part := ComboPartBody.new()
			part.name = "Modul"
			host.add_child(part)
			part.setup(item as ComboPart)
			return part
		GameRun.KIND_PROJECTOR:
			var reader := CharmReaderView.new()
			reader.name = "Projektor"
			host.add_child(reader)
			reader.set_charm(null)
			return reader
		GameRun.KIND_POWERBANK:
			var bank := powerbank_body()
			host.add_child(bank)
			return bank
	if item is Pack:
		return dock_card(item as Pack, host)
	return null

## Eine lose Karte als Ware: das BETT mit dem liegenden Riegel (Knoten "Karte"); quer = freies
## Ende Bild-rechts (die flache Sonder-Wanne des Regals).
static func dock_card(pack: Pack, host: Node, across := false) -> Node3D:
	return StampStick.bedded(pack, host, across)

## Der Riegel einer Karten-Ware (null = keine Karte).
static func stamp_of(ware: Node) -> StampStick:
	if ware == null or not is_instance_valid(ware):
		return null
	return StampStick.stick_of(ware)

## Die Powerbank: ein silberner Einschub wie die Batterien des Racks, flach liegend; ihre Lampe trägt die Seltenheit.
const POWERBANK_FOOT := Vector2(1.6, 5.4)

static func powerbank_body() -> Node3D:
	var root := Node3D.new()
	root.name = "Powerbank"
	StationParts.box(root, "Rumpf", Vector3(POWERBANK_FOOT.x, 0.36, POWERBANK_FOOT.y), Vector3(0, 0.18, 0),
		StationParts.steel(ChipFrameView.STEEL, 0.6))
	StationParts.box(root, "Leiste", Vector3(0.62, 0.02, 4.2), Vector3(0, 0.37, 0),
		StationParts.lit(GLASS))
	var windows: Array[Transform3D] = []
	for k in GameRun.ENERGY_ROW:
		windows.append(StationParts.cube(Vector3(0.38, 0.012, 0.6),
			Vector3(0, 0.385, (float(k) - float(GameRun.ENERGY_ROW - 1) * 0.5) * 0.78)))
	StationParts.swarm(root, "Fenster", windows, StationParts.lit(CasinoStyle.ENERGY))
	StationParts.cyl(root, "Lampe", 0.12, 0.03, Vector3(0, 0.38, 2.45), StationParts.lit(Pack.rarity_color(GameRun.POWERBANK_RARITY)), 16)
	return root

## Halbe Tiefe (Bild-oben/-unten) einer Ware - daran mißt, wann sie im Gehäuse verschwindet.
static func ware_reach(kind: String) -> float:
	match kind:
		GameRun.KIND_CHARM:
			return CharmProjectorView.assembly_reach()
		GameRun.KIND_SOUL_PACK:
			return CardPackView.RAW_WIDTH * CardPackView.BODY_SCALE * 0.5 * CardPackView.FOOT_ROOM
		GameRun.KIND_PART:
			return ComboPartBody.HULL.y * 0.5
		GameRun.KIND_PROJECTOR:
			return CharmReaderView.local_bounds().size.x * 0.5
		GameRun.KIND_POWERBANK:
			return 0.8
	return StampStick.bed_size(false).x * 0.5

## Ob eine Ware höher ist, als das Gehäuse sie verbergen kann (dann zeigt sie sich nur ganz draußen).
static func ware_too_tall(_kind: String) -> bool:
	return false

func _lay_ware(i: int) -> void:
	var body := _ware[i]
	if body == null:
		return
	var base := FLOOR_TOP + LiftShaftView.FLOOR_CLEAR
	match _ware_kind[i]:
		GameRun.KIND_PROJECTOR:
			var mid := CharmReaderView.local_bounds().get_center()
			body.position = Vector3(-mid.x + _tuck(GameRun.KIND_PROJECTOR) * 0.5, base, -mid.z)
		GameRun.KIND_CHARM:
			body.position = Vector3(CharmProjectorView.origin_for(Vector3.ZERO).x, base, 0)
		_:
			body.position = Vector3(0, base, 0)
	if body is CardPackView:
		var hull := body as CardPackView
		hull.set_body_scale(CardPackView.BODY_SCALE)
		hull.lie_on_glass(hull.global_position)

## Der Anteil, ab dem die Ware sichtbar ist: nur was höher ist als das Gehäuse, zeigt sich erst ganz draußen.
func ware_shown_share(kind: String) -> float:
	return 0.999 if ware_too_tall(kind) else 0.0

## Was länger ist als die Schale, steckt hinten unter der Thekenleiste (das Kabel des Projektors).
func _tuck(kind: String) -> float:
	return maxf(ware_reach(kind) * 2.0 - (_travel - RIM * 2.0), 0.0)

## Sichtbare Hinterkante der Ware längs der Fahrt.
func ware_back(kind: String, share: float) -> float:
	return ware_center(kind, share) + ware_reach(kind) - _tuck(kind) * 0.5

## Mitte der Ware längs der Fahrt: sie fährt mit ihrem Fach.
func ware_center(_kind: String, share: float) -> float:
	return _seat_x + _travel * (1.0 - share)

## Ob die Ware bei diesem Anteil zu sehen ist: unter dem Dach ist sie fort, hinter der Rückwand nie.
func ware_shown(kind: String, share: float) -> bool:
	if share < ware_shown_share(kind):
		return false
	var at := ware_center(kind, share)
	var reach := ware_reach(kind)
	if ware_back(kind, share) > _housing_back + 0.001:
		return false
	var edge := at - reach + _tuck(kind) * 0.5
	return edge <= housing_front()

# --- Stellen ------------------------------------------------------------------------------

## Schreibt die Lage eines Fachs aus seinem Anteil (Endzustand jeder Fahrt ist ein Anteil).
func _place(i: int) -> void:
	if i >= _drawers.size():
		return
	_slides[i].position.x = _travel * (1.0 - _share[i])
	_lifts[i].position.y = _raise[i] - SINK + (HOVER_LIFT if i == _hovered and _share[i] >= 0.999 else 0.0)
	if _ware[i] != null and is_instance_valid(_ware[i]):
		_ware[i].visible = ware_shown(_ware_kind[i], _share[i])
		var projector := _ware[i] as CharmProjectorView
		if projector != null:
			# Das Hologramm ist höher als das Gehäuse: es steht nur bei ganz offenem Fach.
			projector.set_projecting(_share[i] >= 0.999)
			projector.set_hovered(i == _hovered)

## Das Fach unter dem Zeiger hebt seine Ware leicht (-1 = keins).
func set_hovered(index: int) -> void:
	if index == _hovered:
		return
	var old := _hovered
	_hovered = index
	if old >= 0 and old < _drawers.size():
		_place(old)
	if index >= 0 and index < _drawers.size():
		_place(index)

## Gibt die Ware eines Fachs frei (Trage-Ware fliegt): sie hängt danach am Eltern-Knoten.
func release_ware(i: int) -> Node3D:
	if i < 0 or i >= BAYS or _ware[i] == null or not is_instance_valid(_ware[i]):
		return null
	var body := _ware[i]
	var projector := body as CharmProjectorView
	if projector != null:
		return _release_disk(projector)
	var at := body.global_transform
	body.get_parent().remove_child(body)
	get_parent().add_child(body)
	body.global_transform = at
	body.visible = true
	_ware[i] = null
	_ware_key[i] = ""
	_ware_kind[i] = ""
	return body

## Gekauft verläßt nur die Diskette den Projektor (sie gleitet erst aus dem Schlitz); der
## dunkle Projektor fährt mit dem leeren Fach ein.
func _release_disk(projector: CharmProjectorView) -> CharmDiskView:
	var disk := projector.get_node_or_null("Diskette") as CharmDiskView
	if disk == null:
		return null
	var at := disk.global_transform
	projector.remove_child(disk)
	get_parent().add_child(disk)
	disk.global_transform = at
	disk.visible = true
	disk.set_meta(&"pull_out", projector.mouth_global_transform())
	projector.set_charm(null)
	return disk

## Die Vorderkante des Gehäuses über Fach i (lokal) - dort startet das Licht der Lieferung.
func front_point(i: int) -> Vector3:
	if i < 0 or i >= _drawers.size():
		return Vector3.ZERO
	return to_global(Vector3(housing_front(), 0.0, _drawers[i].position.z))

# --- Fragen -------------------------------------------------------------------------------

func share(i: int) -> float:
	return _share[i]

func ware(i: int) -> Node3D:
	return _ware[i]

func ware_key(i: int) -> String:
	return _ware_key[i]

func writes() -> int:
	return _writes

func name_shown(i: int) -> String:
	return _names[i].text

func bar_color(i: int) -> Color:
	return (_bars[i].material_override as StandardMaterial3D).albedo_color

func reroll_price_shown(i: int) -> String:
	return _key_prices[i].text

func reroll_lit(i: int) -> bool:
	var base: Color = (_key_rims[i].material_override as ShaderMaterial).get_shader_parameter("base")
	return base != Color(_look["trim_dim"])

func reroll_hovered(i: int) -> bool:
	return i == _reroll_hovered and bool(_key_rerolls[i].get("afford", false))

## Die Neuwurf-Taste unter einem Strahl (-1 = keine): sie steht erhöht auf der Nase, darum
## zählt der Treffer an ihrer Oberseite, nicht ihr Schatten auf der Tischebene.
func reroll_at(origin: Vector3, direction: Vector3) -> int:
	if not is_visible_in_tree():
		return -1
	var best := -1
	var nearest := INF
	for i in _key_glass.size():
		var node := _key_glass[i]
		var up := node.global_basis.y.normalized()
		var hit: Variant = Plane(up, up.dot(node.global_position + node.global_basis.y * KEY_HEIGHT * 0.5)) \
			.intersects_ray(origin, direction)
		if hit == null:
			continue
		var local := node.global_transform.affine_inverse() * (hit as Vector3)
		var half := Vector2((node.mesh as BoxMesh).size.x, (node.mesh as BoxMesh).size.z) * 0.5
		var dist := origin.distance_to(hit as Vector3)
		if absf(local.x) <= half.x + REROLL_HIT_PAD.y and absf(local.z) <= half.y + REROLL_HIT_PAD.x \
				and dist < nearest:
			best = i
			nearest = dist
	return best

## Die Neuwurf-Taste unter dem Zeiger leuchtet auf, wenn ein Klick sie auslöst (-1 = keine).
func set_reroll_hovered(index: int) -> void:
	if index == _reroll_hovered:
		return
	var old := _reroll_hovered
	_reroll_hovered = index
	for i in [old, index]:
		if i >= 0 and i < _key_rerolls.size():
			_write_reroll(i, _key_rerolls[i])

## Der Schub eines Fachs (ein Stück) - für Proben und Tests.
func slide(i: int) -> Node3D:
	return _slides[i]

## Der SICHTBARE Fußabdruck eines Fachs in lokalen Koordinaten (x Bild-oben, z Bild-rechts):
## was hinter der Rückwand läge, schneidet der Shader ab.
func drawer_footprint(i: int) -> AABB:
	var box := AABB()
	var first := true
	for child in _slides[i].find_children("*", "GeometryInstance3D", true, false):
		var mesh := child as GeometryInstance3D
		if not mesh.is_visible_in_tree() or mesh is Label3D:
			continue
		var local := global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		if clips(mesh):
			if local.position.x >= _housing_back:
				continue
			local.size.x = minf(_housing_back - local.position.x, local.size.x)
		box = local if first else box.merge(local)
		first = false
	return box

## Ob ein Teil an der Rückwand geschnitten wird (seine Haut trägt die Clip-Ebene).
func clips(mesh: GeometryInstance3D) -> bool:
	var material := mesh.material_override as ShaderMaterial
	return material != null and material.shader == SKIN_SHADER \
		and material.get_shader_parameter("clip_on") == true

## Die Schnittebene an der Vorderkante der Thekenleiste in Welt: Normale (Bild-oben) und Abstand.
func clip_plane() -> Plane:
	if not is_inside_tree():
		return Plane(Vector3.RIGHT, _housing_back)
	var normal := global_basis.x.normalized()
	return Plane(normal, normal.dot(to_global(Vector3(_housing_back, 0.0, 0.0))))

func housing_back() -> float:
	return _housing_back

func housing_front() -> float:
	return _seat_x + _travel * 0.5

# --- INFO-DISPLAY -------------------------------------------------------------------------

## Hängt den Inhalt des INFO-DISPLAYS in einen eigenen SubViewport und legt ihn auf den Schirm.
func mount_info(content: Control) -> void:
	if _info_viewport == null:
		_info_viewport = SubViewport.new()
		_info_viewport.name = "InfoViewport"
		_info_viewport.disable_3d = true
		_info_viewport.transparent_bg = false
		_info_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_info_viewport)
	_info_viewport.size = Vector2i(content.size)
	_info_viewport.add_child(content)
	if _info_quad != null:
		_info_quad_material().albedo_texture = _info_viewport.get_texture()

## Das Pixel des INFO-DISPLAYS unter einem Strahl ((-1, -1) = daneben).
func info_pixel(origin: Vector3, direction: Vector3) -> Vector2:
	if _info_viewport == null or _info_quad == null or not is_visible_in_tree() \
			or _info_rect.size.x <= 0.0:
		return Vector2(-1, -1)
	var normal := (_info_quad.global_basis.y).normalized()
	var hit: Variant = Plane(normal, normal.dot(_info_quad.global_position)).intersects_ray(
		origin, direction)
	if hit == null:
		return Vector2(-1, -1)
	var local := to_local(hit as Vector3)
	var uv := (Vector2(local.z, -local.x) - _info_rect.position) / _info_rect.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x > 1.0 or uv.y > 1.0:
		return Vector2(-1, -1)
	return uv * Vector2(_info_viewport.size)

func _info_quad_material() -> StandardMaterial3D:
	return _info_quad.material_override as StandardMaterial3D

# --- Haut ---------------------------------------------------------------------------------

## Eine Haut des Entwurfs; clip = sie schneidet sich an der Rückwand ab.
func _skin(color: Color, clip := false, flat := false) -> ShaderMaterial:
	var material := JewelParts.skin(JewelParts.LIT if flat else JewelParts.METAL, color)
	# Eigenlicht kommt als gewöhnliche Farbe.
	if flat:
		material.set_shader_parameter("base", color)
	return _clipped(material) if clip else material

## Diese Haut schneidet sich an der Thekenleiste ab.
func _clipped(material: ShaderMaterial) -> ShaderMaterial:
	material.set_shader_parameter("clip_on", true)
	_clip_mats.append(material)
	return material

func _lacquer(color: Color, sheen: Color, power: float) -> ShaderMaterial:
	return JewelParts.skin(JewelParts.LACQUER, color, sheen, power)

func _sync_clip() -> void:
	if not is_inside_tree():
		return
	JewelParts.set_center(global_position)
	for key: String in ["body", "house", "body_clip", "metal_clip"]:
		if _mat.has(key):
			(_mat[key] as ShaderMaterial).set_shader_parameter("center", Vector2(global_position.x, global_position.z))
	if _clip_mats.is_empty():
		return
	var plane := clip_plane()
	var value := Vector4(plane.normal.x, plane.normal.y, plane.normal.z, plane.d)
	for material in _clip_mats:
		material.set_shader_parameter("clip_plane", value)

func _build_materials() -> void:
	var look := _look
	_mat = {
		"body": _lacquer(look["body"], JewelParts.PLUM, 0.09),
		"house": _lacquer(look["house"], JewelParts.SHEEN, 0.10),
		"metal": JewelParts.brass(),
		"gold": StationParts.steel(GOLD, 0.1, 0.05),
		"mouth": StationParts.lit(look["mouth"]),
		"glass": StationParts.lit(GLASS),
		# Der Schub: alles, was eingefahren hinter die Thekenleiste reicht, schneidet sich ab.
		"body_clip": _clipped(_lacquer(look["body"], JewelParts.PLUM, 0.09)),
		"metal_clip": _clipped(JewelParts.skin(JewelParts.METAL, look["metal"])),
	}

# --- Bau ----------------------------------------------------------------------------------

func _build_housing(rect: Rect2, info: Rect2) -> void:
	var c := rect.get_center()
	var x0 := -rect.end.y
	var x1 := -rect.position.y
	var hw := rect.size.x * 0.5
	var angle := atan2(HOUSING_BACK - HOUSING_FRONT, x1 - x0)
	_slope_front = x0
	_slope = Basis(Vector3(cos(angle), sin(angle), 0.0), Vector3(-sin(angle), cos(angle), 0.0),
		Vector3(0.0, 0.0, 1.0))
	var v := PackedVector3Array([
		Vector3(x0, 0, c.x - hw), Vector3(x0, 0, c.x + hw), Vector3(x1, 0, c.x + hw), Vector3(x1, 0, c.x - hw),
		Vector3(x0, HOUSING_FRONT, c.x - hw), Vector3(x0, HOUSING_FRONT, c.x + hw),
		Vector3(x1, HOUSING_BACK, c.x + hw), Vector3(x1, HOUSING_BACK, c.x - hw)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [3, 0, 4, 7], [2, 3, 7, 6]]:
		for idx: int in [q[0], q[2], q[1], q[0], q[3], q[2]]:
			st.add_vertex(v[idx])
	st.generate_normals()
	var body := MeshInstance3D.new()
	body.name = "Gehaeuse"
	body.mesh = st.commit()
	body.material_override = _mat["house"]
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_top.add_child(body)
	# Kanten: vorn ein Messinggrat, hinten ein gestufter Sims - niedrig, dahinter stehen die Kombinations-Reihen.
	StationParts.box(_top, "FrontGrat", Vector3(0.05, 0.04, rect.size.x - 0.1),
		Vector3(x0, HOUSING_FRONT - 0.02, c.x), _mat["metal"])
	var sims := x1 - 0.14
	JewelParts.slab(_top, "Sims", Vector2(sims, c.x), Vector2(0.34, rect.size.x + 0.1), 0.1, HOUSING_BACK - 0.14,
		HOUSING_BACK + 0.10, _mat["metal"], 0.05)
	for step in 3:
		JewelParts.slab(_top, "Simsstufe", Vector2(sims - 0.06, c.x), Vector2(0.44, 12.0 - float(step) * 3.4), 0.1,
			HOUSING_BACK, HOUSING_BACK + 0.16 + float(step) * 0.07, _mat["metal"], 0.04)
	_info_rect = info
	var ic := info.get_center()
	var long := info.size.y / cos(angle)
	var at := _slope_point(ic, 0.012)
	var frame := MeshInstance3D.new()
	frame.name = "InfoRahmen"
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(long + 0.2, 0.02, info.size.x + 0.2)
	frame.mesh = frame_mesh
	frame.material_override = _mat["metal"]
	# Die Oberseite des Rahmens liegt unter dem Schirm (0,012), sonst deckt er ihn zu.
	frame.transform = Transform3D(_slope, _slope_point(ic, -0.004))
	_top.add_child(frame)
	var quad := PlaneMesh.new()
	quad.size = Vector2(info.size.x, long)
	_info_quad = MeshInstance3D.new()
	_info_quad.name = "InfoDisplay"
	_info_quad.mesh = quad
	# PlaneMesh liegt in XZ mit Breite längs X: so gedreht läuft u Bild-rechts, v die Schräge hinab.
	_info_quad.transform = Transform3D(_slope * Basis(Vector3.UP, -PI * 0.5), at)
	var screen := StandardMaterial3D.new()
	screen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.albedo_color = Color(0.92, 0.92, 0.92)
	# Ein SubViewport hat keine Mip-Stufen: aus der Ferne läse der Schirm sonst grau.
	screen.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	# Ein Neubau behält das schon gemountete Bild.
	if _info_viewport != null:
		screen.albedo_texture = _info_viewport.get_texture()
	_info_quad.material_override = screen
	_info_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_top.add_child(_info_quad)

## Ein Punkt auf dem Schirm über der Ebene p (x Bild-rechts, y Bild-unten), lift über der Schräge.
func _slope_point(p: Vector2, lift: float) -> Vector3:
	var x := -p.y
	var h := HOUSING_FRONT + (x - _slope_front) * tan(atan2(_slope.x.y, _slope.x.x))
	return Vector3(x, h, p.x) + _slope.y * lift

## Eine TASTE des Gehäuses auf der Schräge: Glas, Leuchtrahmen, Aufschrift und Preis.
func _build_counter_key(key: String, rect: Rect2) -> void:
	var c := rect.get_center()
	var long := rect.size.y / _slope.x.x
	var node := Node3D.new()
	node.name = "Taste_" + key
	node.transform = Transform3D(_slope, _slope_point(c, KEY_LIFT))
	_top.add_child(node)
	_key_nodes[key] = node
	_key_halves[key] = Vector2(long, rect.size.x) * 0.5
	var cap := StationParts.lit(GLASS)
	_key_caps[key] = cap
	StationParts.box(node, "Kappe", Vector3(long, KEY_LIFT * 2.0, rect.size.x), Vector3.ZERO, cap)
	var rim := StationParts.swarm(node, "Rahmen", StationParts.frame_boxes(Vector2.ZERO,
		Vector2(long, rect.size.x), Vector2(long - 0.1, rect.size.x - 0.1), KEY_LIFT + 0.008, 0.016),
		StationParts.lit(_look["trim_dim"]))
	_key_frames[key] = rim
	var label := StationParts.label(node, "Aufschrift", "", Vector3(long * 0.12, KEY_LIFT + 0.012, 0.0),
		long * 0.42, LABEL)
	label.set_meta(&"room", rect.size.x * 0.9)
	_key_labels[key] = label
	var price := StationParts.label(node, "Preis", "", Vector3(-long * 0.3, KEY_LIFT + 0.012, 0.0),
		long * 0.28, CasinoStyle.MONEY)
	_key_prices_top[key] = price
	if key == "key_lock":
		label.visible = false
		_lock_open = padlock(node, "SchlossOffen", true, Vector3(-0.15, KEY_LIFT + 0.012, 0.0), 1.25, LABEL)
		_lock_shut = padlock(node, "SchlossZu", false, Vector3(-0.15, KEY_LIFT + 0.012, 0.0), 1.25, LABEL)

## Ein Vorhängeschloß flach auf der Kappe (+x = Bild-oben); offen steht der Bügel rechts frei.
static func padlock(host: Node3D, part: String, open: bool, at: Vector3, grow: float, ink: Color) -> Node3D:
	const BAR := 0.08
	const WIDE := 0.5
	var node := Node3D.new()
	node.name = part
	node.position = at
	node.scale = Vector3.ONE * grow
	host.add_child(node)
	var look := StationParts.lit(ink)
	StationParts.box(node, "Koerper", Vector3(0.42, 0.012, WIDE), Vector3.ZERO, look)
	var lift := 0.14 if open else 0.0
	var reach := 0.3
	var legs := WIDE - BAR - 0.08
	StationParts.box(node, "BuegelLinks", Vector3(reach + lift, 0.01, BAR),
		Vector3(0.21 + (reach + lift) * 0.5, 0.0, -legs * 0.5), look)
	var right := reach * 0.45 if open else reach
	StationParts.box(node, "BuegelRechts", Vector3(right, 0.01, BAR),
		Vector3(0.21 + lift + reach - right * 0.5, 0.0, legs * 0.5), look)
	StationParts.box(node, "BuegelOben", Vector3(BAR, 0.01, legs + BAR),
		Vector3(0.21 + lift + reach, 0.0, 0.0), look)
	var hole := StationParts.lit(GLASS)
	StationParts.box(node, "Schluesselloch", Vector3(0.14, 0.004, 0.07), Vector3(-0.03, 0.008, 0.0), hole)
	return node

## Die Gehäuse-Taste unter einem Strahl ("" = keine): die Tasten stehen erhöht auf der Schräge.
func key_at(origin: Vector3, direction: Vector3) -> String:
	if not is_visible_in_tree():
		return ""
	var best := ""
	var nearest := INF
	for key: String in _key_nodes:
		var node: Node3D = _key_nodes[key]
		var up := node.global_basis.y.normalized()
		var hit: Variant = Plane(up, up.dot(node.global_position + node.global_basis.y * KEY_LIFT)) \
			.intersects_ray(origin, direction)
		if hit == null:
			continue
		var local := node.global_transform.affine_inverse() * (hit as Vector3)
		var half: Vector2 = _key_halves[key]
		var dist := origin.distance_to(hit as Vector3)
		if absf(local.x) <= half.x and absf(local.z) <= half.y and dist < nearest:
			best = key
			nearest = dist
	return best

## Die Tasten: je Taste {text, price, enabled, lit} (ShopController.key_state).
func set_keys(states: Dictionary) -> void:
	for key: String in states:
		if not _key_labels.has(key):
			continue
		var state: Dictionary = states[key]
		var label: Label3D = _key_labels[key]
		label.text = String(state.get("text", ""))
		label.font_size = _fit(label, float(label.get_meta(&"room")))
		var on := bool(state.get("enabled", false))
		label.modulate = LABEL if on else LABEL_DIM
		var price: Label3D = _key_prices_top[key]
		price.text = String(state.get("price", ""))
		price.modulate = CasinoStyle.MONEY if on else LABEL_DIM
		var lit := bool(state.get("lit", false))
		var tint: Color = CasinoStyle.MONEY if lit and key != "key_lock" else (CasinoStyle.GOLD if lit
			else _look["trim_dim"])
		# Unter dem Zeiger leuchtet, was ein Klick auslösen würde.
		var hot := on and bool(state.get("hover", false))
		if hot:
			tint = (tint if lit else _look["trim"] as Color).lightened(0.35)
			label.modulate = Color.WHITE
		((_key_frames[key] as MultiMeshInstance3D).material_override as StandardMaterial3D).albedo_color = tint
		(_key_caps[key] as StandardMaterial3D).albedo_color = (tint as Color).darkened(0.78) if hot else GLASS
		if key == "key_lock" and _lock_open != null:
			var shut := bool(state.get("locked", false))
			_lock_open.visible = not shut
			_lock_shut.visible = shut
			var ink: Color = CasinoStyle.GOLD if shut else (Color.WHITE if hot else (LABEL if on else LABEL_DIM))
			for part in [_lock_open, _lock_shut]:
				for box in (part as Node3D).get_children():
					if box.name != "Schluesselloch":
						((box as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = ink

## Steht das Schloß der Sperre zu?
func lock_shown_shut() -> bool:
	return _lock_shut != null and _lock_shut.visible

## Die THEKENLEISTE: niedriger Lack mit Stahlkante, vorn je Fach ein dunkles Maul.
func _build_leiste(rect: Rect2, bays: Array[Rect2]) -> void:
	var c := rect.get_center()
	StationParts.box(_top, "Thekenleiste", Vector3(rect.size.y, LEISTE_HEIGHT, rect.size.x),
		_at(c, LEISTE_HEIGHT * 0.5), _mat["body"])
	StationParts.box(_top, "Leistenkante", Vector3(0.05, 0.04, rect.size.x - 0.06),
		Vector3(-rect.end.y + 0.025, LEISTE_HEIGHT - 0.02, c.x), _mat["metal"])
	# Die Mäuler der Schubfächer in der Sockelfront, darüber eine Lichtlinie.
	for bay in bays:
		StationParts.box(self, "Maul", Vector3(0.03, DECK - 0.16 + SINK, bay.size.x + 0.08),
			Vector3(-rect.end.y - 0.015, (DECK - 0.16 - SINK) * 0.5, bay.get_center().x), _mat["mouth"])
	StationParts.box(self, "Sockellicht", Vector3(0.03, 0.05, rect.size.x - 0.5),
		Vector3(-rect.end.y - 0.016, DECK - 0.07, c.x), StationParts.lit(CasinoStyle.ENERGY))

## Der SOCKEL trägt das Regal: volle Blöcke hinter und vor dem Paket-Band, im Band bleiben
## die Mulden offen (set_pads). Davor und darunter die GRUNDPLATTE auf dem Tisch.
func _build_plinth(shelf: Rect2, band: Rect2, area: Rect2, bays: Array[Rect2]) -> void:
	_shelf = shelf
	_band = band
	var lack: Material = JewelParts.lacquer()
	# Messingkante rund um die Deckfläche, an den Flanken eine grüne Lichtlinie.
	var sc := shelf.get_center()
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Deckkante", Vector3(shelf.size.y, 0.04, 0.16),
			_at(Vector2(sc.x + side * (shelf.size.x * 0.5 - 0.08), sc.y), DECK + 0.02), _mat["metal"])
		StationParts.box(self, "Flankenlicht", Vector3(shelf.size.y - 0.6, 0.05, 0.03),
			_at(Vector2(sc.x + side * (shelf.size.x * 0.5 + 0.016), sc.y), DECK - 0.07),
			StationParts.lit(CasinoStyle.MONEY))
	# Grundplatte: Lack mit Stahlrahmen, je Schubfach ein violett gesäumtes Stellfeld.
	var plate := area.grow(PLATE_MARGIN)
	var pc := plate.get_center()
	var trenches: Array[Rect2] = []
	for bay in bays:
		trenches.append(trench_rect(bay))
	for piece in _cut(plate, trenches):
		StationParts.box(self, "Grundplatte", Vector3(piece.size.y, PLATE, piece.size.x),
			_at(piece.get_center(), PLATE * 0.5), lack)
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Plattenrahmen", Vector3(plate.size.y, PLATE + 0.02, 0.08),
			_at(Vector2(pc.x + side * (plate.size.x * 0.5 - 0.04), pc.y), (PLATE + 0.02) * 0.5), _mat["metal"])
		StationParts.box(self, "Plattenrahmen", Vector3(0.08, PLATE + 0.02, plate.size.x),
			_at(Vector2(pc.x, pc.y + side * (plate.size.y * 0.5 - 0.04)), (PLATE + 0.02) * 0.5), _mat["metal"])
	StationParts.box(self, "Plattenlicht", Vector3(0.05, 0.012, plate.size.x - 0.5),
		_at(Vector2(pc.x, plate.end.y - 0.22), PLATE + 0.008), StationParts.lit(CasinoStyle.ENERGY))
	var dim := StationParts.lit(CasinoStyle.ENERGY.darkened(0.55))
	for bay in bays:
		var trench := trench_rect(bay)
		var fc := trench.get_center()
		# Stahlfase um die Grabenkante, auf dem Grabenboden Pfeile zur Theke.
		StationParts.swarm(self, "Grabenfase", StationParts.frame_boxes(Vector2(-fc.y, fc.x),
			Vector2(trench.size.y + 0.1, trench.size.x + 0.1), Vector2(trench.size.y, trench.size.x),
			PLATE + 0.01, 0.02), _mat["metal"])
		for k in 3:
			StationParts.box(self, "Stellpfeil", Vector3(0.08, 0.01, 1.6 - float(k) * 0.45),
				_at(Vector2(fc.x, fc.y + 1.2 - float(k) * 1.2), -SINK + 0.006), dim)
	_lay_band()

## Der Graben eines Schubfachs im Tisch (Ebene, um die Stationsmitte).
static func trench_rect(bay: Rect2) -> Rect2:
	return Rect2(bay.position.x - 0.03, bay.position.y, bay.size.x + 0.06, bay.size.y)

## rect ohne die Löcher, in Streifen zerlegt.
static func _cut(rect: Rect2, holes_in: Array[Rect2]) -> Array[Rect2]:
	var holes: Array[Rect2] = []
	var cuts: Array[float] = [rect.position.y, rect.end.y]
	for raw: Rect2 in holes_in:
		var hole := raw.intersection(rect)
		if hole.size.x > 0.0 and hole.size.y > 0.0:
			holes.append(hole)
			cuts.append(hole.position.y)
			cuts.append(hole.end.y)
	cuts.sort()
	holes.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var pieces: Array[Rect2] = []
	for k in cuts.size() - 1:
		var y0 := cuts[k]
		var y1 := cuts[k + 1]
		if y1 - y0 <= 0.001:
			continue
		var x := rect.position.x
		for hole in holes:
			if hole.position.y < y1 - 0.0005 and hole.end.y > y0 + 0.0005:
				if hole.position.x - x > 0.001:
					pieces.append(Rect2(x, y0, hole.position.x - x, y1 - y0))
				x = hole.end.x
		if rect.end.x - x > 0.001:
			pieces.append(Rect2(x, y0, rect.end.x - x, y1 - y0))
	return pieces

## Die Schächte der Wannen im Sockel (Ebene, um die Stationsmitte); baut nur den Wechsel.
func set_pads(pads: Array[Rect2]) -> void:
	if pads == _pads:
		return
	_pads = pads.duplicate()
	if _built:
		_lay_band()

func _lay_band() -> void:
	var old := get_node_or_null("Sockelband")
	if old != null:
		remove_child(old)
		old.queue_free()
	var band := Node3D.new()
	band.name = "Sockelband"
	add_child(band)
	var lack: Material = JewelParts.lacquer()
	var pieces := _cut(_shelf, _pads)
	for piece in pieces:
		if piece.size.x > 0.001 and piece.size.y > 0.001:
			StationParts.box(band, "Bandstueck", Vector3(piece.size.y, DECK, piece.size.x),
				_at(piece.get_center(), DECK * 0.5), lack)

## EINE Gravur auf der Thekenleiste, links und rechts eine Linie.
func _build_engraving(leiste: Rect2) -> void:
	var c := leiste.get_center()
	var label := StationParts.label(_top, "Gravur", " ".join(ENGRAVING.split("")), _at(c, LEISTE_HEIGHT + 0.012),
		0.62, JewelParts.ENGRAVED)
	label.font = DieFaceDisplay.NUMBER_FONT
	for side: float in [-1.0, 1.0]:
		StationParts.box(_top, "Gravurlinie", Vector3(0.05, 0.02, leiste.size.x * 0.26),
			_at(Vector2(c.x + side * leiste.size.x * 0.31, c.y), LEISTE_HEIGHT + 0.005),
			StationParts.lit(JewelParts.ENGRAVED.darkened(0.4)))

func _build_drawer(i: int, bay: Rect2, nose: Rect2, key: Rect2) -> void:
	var drawer := Node3D.new()
	drawer.name = "Fach%d" % i
	drawer.position = Vector3(0, 0, bay.get_center().x)
	add_child(drawer)
	_drawers.append(drawer)
	_bay_rects.append(bay)
	_beds.append(null)
	_bed_mats[i] = null
	_raise[i] = 0.0
	var back := bay.position.y
	var width := bay.size.x
	# Die Schienen auf dem Grabenboden (fest, unter dem Fach).
	for side in [-1.0, 1.0]:
		StationParts.box(drawer, "Schiene%d" % int(side + 1.0),
			Vector3(bay.size.y, 0.012, 0.28),
			_at(Vector2(side * width * 0.32, bay.get_center().y), -SINK + 0.006), _mat["metal"])
	# Der SCHUB: Boden, Wände, Raster und Nase fahren als EIN Stück.
	var slide := Node3D.new()
	slide.name = "Schub"
	drawer.add_child(slide)
	_slides.append(slide)
	var tub := Node3D.new()
	tub.name = "Wanne"
	tub.position = Vector3(0, -SINK, 0)
	slide.add_child(tub)
	_build_tray(tub, Rect2(-width * 0.5, back, width, bay.size.y))
	_build_nose(i, slide, nose, Rect2(key.position - Vector2(bay.get_center().x, 0.0), key.size))
	var lift := Node3D.new()
	lift.name = "Hub"
	lift.position = Vector3(_seat_x, -SINK, 0)
	slide.add_child(lift)
	_lifts.append(lift)

## Die Schale: dunkler Samtboden, Lackwände an drei Seiten mit Messinggrat und Schrauben - alles schneidet sich an der Rückwand ab.
func _build_tray(host: Node3D, rect: Rect2) -> void:
	var c := rect.get_center()
	var floor_mat := _clipped(JewelParts.skin(JewelParts.VELVET, _look["cushion_dim"], JewelParts.PLUM, 0.0, Vector2.ZERO,
		Vector2(rect.size.y, rect.size.x) * 0.5))
	_floor_mats.append(floor_mat)
	StationParts.box(host, "Boden", Vector3(rect.size.y, FLOOR_TOP, rect.size.x - RIM * 2.0),
		_at(c, FLOOR_TOP * 0.5), floor_mat)
	var walls: Array[Transform3D] = []
	var grat: Array[Transform3D] = []
	# Die Wände reichen vom versenkten Boden bis über den Tisch, vorn schließt die Stirn unter der Nase.
	var wall_h := SINK + RIM_HEIGHT
	for side in [-1.0, 1.0]:
		var z: float = c.x + side * (rect.size.x - RIM) * 0.5
		walls.append(StationParts.cube(Vector3(rect.size.y, wall_h, RIM), _at(Vector2(z, c.y), wall_h * 0.5)))
		grat.append(StationParts.cube(Vector3(rect.size.y, 0.012, 0.04),
			_at(Vector2(z - side * (RIM * 0.5 - 0.03), c.y), wall_h + 0.006)))
	walls.append(StationParts.cube(Vector3(RIM, wall_h, rect.size.x),
		_at(Vector2(c.x, rect.position.y + RIM * 0.5), wall_h * 0.5)))
	walls.append(StationParts.cube(Vector3(RIM, SINK, rect.size.x),
		_at(Vector2(c.x, rect.end.y - RIM * 0.5), SINK * 0.5)))
	StationParts.swarm(host, "Wand", walls, _mat["body_clip"])
	StationParts.swarm(host, "WandGrat", grat, _mat["metal_clip"])
	# Schrauben auf den Wandköpfen, in festem Abstand längs.
	var screws := 4
	for side in [-1.0, 1.0]:
		var z: float = c.x + side * (rect.size.x - RIM) * 0.5
		for k in screws:
			var y := rect.position.y + 0.6 + float(k) * (rect.size.y - 1.2) / float(screws - 1)
			StationParts.cyl(host, "WandSchraube", 0.06, 0.02, _at(Vector2(z, y), SINK + RIM_HEIGHT + 0.01),
				_mat["metal_clip"], 10)

## Der Grundriß der Mulde im Fach (Bild-oben × Bild-rechts), gemessen an der Ware.
func _bed_hole(i: int, room: Vector2) -> Rect2:
	var lift := _lifts[i].position
	var size := Vector2.ZERO
	var mid := Vector2(lift.x, 0.0)
	match _ware_kind[i]:
		GameRun.KIND_CHARM:
			size = Vector2(CharmProjectorView.assembly_reach() * 2.0, CharmProjectorView.WIDTH)
		GameRun.KIND_PROJECTOR:
			size = room
		GameRun.KIND_SOUL_PACK:
			size = Vector2(CardPackView.RAW_WIDTH, CardPackView.RAW_HEIGHT) * CardPackView.BODY_SCALE
		_:
			var box := _ware_box(i)
			size = Vector2(box.size.x, box.size.z)
			mid += Vector2(box.get_center().x, box.get_center().z)
	size = (size + Vector2.ONE * BED_AIR).min(room - Vector2(0.5, 0.4))
	var play := ((room - size) * 0.5 - Vector2.ONE * 0.1).maxf(0.0)
	var home := Vector2(_seat_x, 0.0)
	mid = home + (mid - home).clamp(-play, play)
	return Rect2(mid - size * 0.5, size)

## Die Hülle der Ware im Hub.
func _ware_box(i: int) -> AABB:
	var box := AABB()
	var first := true
	var host := _lifts[i].global_transform.affine_inverse()
	for child in _ware[i].find_children("*", "VisualInstance3D", true, false):
		if child is Label3D or child is Light3D:
			continue
		var part := child as VisualInstance3D
		var local := host * part.global_transform * part.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

func _clear_bed(i: int) -> void:
	if _beds[i] != null and is_instance_valid(_beds[i]):
		_beds[i].get_parent().remove_child(_beds[i])
		_beds[i].queue_free()
	_beds[i] = null
	_bed_mats[i] = null

## Das BETT: ein gestepptes Polster mit einer Mulde nach Maß. Kleine Ware liegt darin höher,
## Projektoren stehen auf dem Boden - die Ware bleibt überall gleich groß.
func _build_bed(i: int) -> void:
	_clear_bed(i)
	if _ware[i] == null or not is_inside_tree():
		return
	var bay := _bay_rects[i]
	var room := Vector2(bay.size.y - 0.04, bay.size.x - RIM * 2.0 - 0.06)
	var home := Vector2(_seat_x, 0.0)
	var hole := _bed_hole(i, room)
	var mid := hole.get_center()
	var tall := _ware_kind[i] in [GameRun.KIND_PROJECTOR, GameRun.KIND_CHARM]
	var ground := FLOOR_TOP - SINK
	if not tall:
		ground = maxf(BED_TOP - minf(_ware_box(i).size.y * 0.6, BED_SINK), ground)
	_raise[i] = ground - (FLOOR_TOP - SINK)
	var bed := Node3D.new()
	bed.name = "Einlage"
	_slides[i].add_child(bed)
	_beds[i] = bed
	var cushion := _clipped(JewelParts.skin(JewelParts.VELVET, _look["cushion"], JewelParts.PLUM, 0.0, home, room * 0.5))
	var well := _clipped(JewelParts.skin(JewelParts.VELVET, _look["cushion_dim"], JewelParts.LAMP, 0.0, mid, hole.size * 0.5))
	var stitch := _skin(_look["cushion"], true, true)
	_bed_mats[i] = [cushion, well, stitch]
	JewelParts.hoop(bed, "Polster", home, room, 0.02, mid, hole.size, BED_CORNER, -SINK + 0.02, BED_TOP, cushion)
	JewelParts.slab(bed, "Muldenboden", mid, hole.size + Vector2.ONE * 0.02, BED_CORNER, ground - 0.02, ground + 0.004, well)
	JewelParts.hoop(bed, "Muldenrand", mid, hole.size + Vector2.ONE * 0.2, BED_CORNER + 0.1, mid, hole.size, BED_CORNER,
		BED_TOP - 0.03, BED_TOP + 0.03, _mat["metal_clip"])
	if not tall:
		_stitch(bed, home, room, hole.grow(0.25), stitch)
	_write_bed_light(i, _bay_lit[i])
	_sync_clip()

## Die Rautensteppung des Polsters in kurzen Stichen, die Mulde bleibt frei.
func _stitch(bed: Node3D, home: Vector2, room: Vector2, hole: Rect2, material: Material) -> void:
	var inside := Rect2(home - room * 0.5, room).grow(-0.12)
	var reach := room.length() * 0.5
	var stitches: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, -side * PI * 0.25)
		for row in range(-5, 6):
			var along := -reach
			while along < reach:
				var p := home + Vector2(along, side * along + float(row) * STITCH_PITCH)
				along += 0.22
				if inside.has_point(p) and not hole.has_point(p):
					stitches.append(Transform3D(turn * Basis.from_scale(Vector3(0.2, 0.006, 0.035)),
						Vector3(p.x, BED_TOP + 0.006, p.y)))
	if not stitches.is_empty():
		StationParts.swarm(bed, "Steppung", stitches, material)

## Bezahlbare Ware liegt im Licht, zu teure auf dunklem Samt.
func _write_bed_light(i: int, lit: bool) -> void:
	_bay_lit[i] = lit
	if _bed_mats[i] == null:
		return
	var velvet: Color = _look["cushion"] if lit else _look["cushion_dim"]
	var parts: Array = _bed_mats[i]
	(parts[0] as ShaderMaterial).set_shader_parameter("base", velvet.linear_to_srgb())
	(parts[0] as ShaderMaterial).set_shader_parameter("power", 0.10 if lit else 0.02)
	(parts[1] as ShaderMaterial).set_shader_parameter("power", 0.16 if lit else 0.04)
	(parts[2] as ShaderMaterial).set_shader_parameter("base", velvet.lightened(0.16))

## Das Bett eines Fachs (null = leer) und sein Hub - für Tests und Proben.
func bed(i: int) -> Node3D:
	return _beds[i]

func bed_raise(i: int) -> float:
	return _raise[i]

## Das SIEGEL über dem TRESOR: geschlossene Lackfront mit Messing-Wabe, bis das erste Viertel geschafft ist.
func _build_seal(bay: Rect2, nose: Rect2) -> void:
	_seal = Node3D.new()
	_seal.name = "Siegel"
	add_child(_seal)
	var area := bay.merge(nose)
	var size := Vector2(area.size.y - 0.04, area.size.x - 0.06)
	var c := area.get_center()
	_seal_home = -c.y
	_seal.position = Vector3(_seal_home, 0.0, c.x)
	var brass: Material = _mat["metal_clip"]
	JewelParts.slab(_seal, "Front", Vector2.ZERO, size, 0.12, 0.0, RIM_HEIGHT, _mat["body_clip"], 0.08)
	JewelParts.hoop(_seal, "Zierrahmen", Vector2(0.1, 0.0), size - Vector2(1.0, 0.8), JewelParts.CORNER, Vector2(0.1, 0.0),
		size - Vector2(1.16, 0.96), JewelParts.CORNER, RIM_HEIGHT - 0.02, RIM_HEIGHT + 0.03, brass)
	var at := Vector3(0.7, 0.0, 0.0)
	var pit := _clipped(_lacquer(Color(0.014, 0.016, 0.026), SEAL_INK, 0.08))
	var heart := _skin(Color(0.05, 0.05, 0.09), true, true)
	for ring: Array in [[2.35, 0.10, brass], [2.10, 0.14, pit], [1.35, 0.20, brass], [1.20, 0.24, heart]]:
		StationParts.cyl(_seal, "Wabe", ring[0], ring[1], at + Vector3(0.0, RIM_HEIGHT + float(ring[1]) * 0.5, 0.0), ring[2], 6)
	for line: Array in [["Wort", "TRESOR", at.x, RIM_HEIGHT + 0.27, 0.72, SEAL_INK],
			["Zeile", SEAL_TEXT, -size.x * 0.33, RIM_HEIGHT + 0.03, 0.62, JewelParts.ENGRAVED]]:
		var label := StationParts.label(_seal, line[0], line[1], Vector3(line[2], line[3], 0.0), line[4], line[5])
		label.font = DieFaceDisplay.NUMBER_FONT
	_place_seal(0.0)

## Schreibt die Lage des Siegels; Schrift läßt sich nicht abschneiden und geht, sobald es fährt.
func _place_seal(share_now: float) -> void:
	_seal_share = share_now
	_seal.visible = share_now > 0.0
	_seal.position.x = _seal_home + (1.0 - share_now) * (_travel + 2.0)
	for part in ["Wort", "Zeile"]:
		(_seal.get_node(part) as Label3D).visible = share_now >= 1.0
	_drawers[SEAL_BAY].visible = share_now <= 0.0

func sealed() -> bool:
	return _seal_share > 0.0

## Die Nase: Name links, Preisfenster mit Blitz, Kauf-Leiste, Glanzgrat, vorn der Griff und
## rechts die NEUWURF-TASTE.
func _build_nose(i: int, host: Node3D, nose: Rect2, key: Rect2) -> void:
	var nc := Vector2(0.0, nose.get_center().y)
	var width := nose.size.x - 0.05
	# Der Griff liegt im Grundriß der Nase - vor ihr endet die Theke.
	var face := nose.end.y - GRIP_DEPTH
	StationParts.box(host, "Nase", Vector3(face - nose.position.y, NOSE_HEIGHT, width),
		_at(Vector2(0.0, (nose.position.y + face) * 0.5), NOSE_HEIGHT * 0.5), _mat["body"])
	StationParts.box(host, "NaseGrat", Vector3(0.04, 0.03, width),
		_at(Vector2(0.0, face - 0.02), NOSE_HEIGHT - 0.01), _mat["metal"])
	StationParts.box(host, "Griff", Vector3(GRIP_DEPTH, 0.12, 3.2),
		_at(Vector2(0.0, face + GRIP_DEPTH * 0.5), NOSE_HEIGHT * 0.5), _mat["metal"])
	var bar := StationParts.box(host, "Leiste", Vector3(0.08, 0.02, nose.size.x - 0.5),
		_at(Vector2(0.0, nose.position.y + 0.1), NOSE_HEIGHT + 0.01), StationParts.lit(_look["trim"]))
	_bars.append(bar)
	var name_at := Vector2(-width * 0.5 + 0.3, nc.y + 0.06)
	var label := StationParts.label(host, "Name", "", _at(name_at, NOSE_HEIGHT + 0.015),
		nose.size.y * 0.42, LABEL, HORIZONTAL_ALIGNMENT_LEFT)
	label.set_meta(&"room", 3.6)
	_names.append(label)
	var price_at := Vector2(0.55, nc.y + 0.06)
	StationParts.box(host, "PreisGlas", Vector3(0.62, 0.04, 1.5), _at(price_at, NOSE_HEIGHT + 0.02), _mat["glass"])
	var price := StationParts.label(host, "Preis", "", _at(price_at, NOSE_HEIGHT + 0.045), 0.46, CasinoStyle.ENERGY)
	price.outline_size = 8
	price.outline_modulate = Color(CasinoStyle.ENERGY.r, CasinoStyle.ENERGY.g, CasinoStyle.ENERGY.b) * 0.5
	_prices.append(price)
	_bolts.append(_bolt(host, "Blitz", Vector2(1.55, nc.y + 0.06), NOSE_HEIGHT + 0.03, BOLT * 0.8))
	for side in [-1.0, 1.0]:
		StationParts.cyl(host, "NasenSchraube", SCREW, 0.02,
			_at(Vector2(side * (width * 0.5 - 0.15), nc.y + 0.3), NOSE_HEIGHT + 0.01), _mat["metal"], 12)
	_build_key(i, host, key)

## Die NEUWURF-TASTE: dunkle Glas-Taste mit Leuchtrahmen, Kreispfeil, Preis und Blitz.
func _build_key(_i: int, host: Node3D, key: Rect2) -> void:
	var kc := key.get_center()
	var top := NOSE_HEIGHT + KEY_HEIGHT
	_key_glass.append(StationParts.box(host, "Neuwurf", Vector3(key.size.y, KEY_HEIGHT, key.size.x),
		_at(kc, NOSE_HEIGHT + KEY_HEIGHT * 0.5), StationParts.lit(GLASS)))
	_key_rerolls.append({})
	var rim := StationParts.swarm(host, "NeuwurfRahmen", StationParts.frame_boxes(Vector2(-kc.y, kc.x),
		Vector2(key.size.y, key.size.x), Vector2(key.size.y - 0.1, key.size.x - 0.1), top + 0.008, 0.016),
		_skin(_look["trim"], true, true))
	_key_rims.append(rim)
	var arrow := _arrow(host, "Kreispfeil", Vector2(kc.x - key.size.x * 0.26, kc.y), top + 0.01, 0.27)
	_key_arrows.append(arrow)
	var price := StationParts.label(host, "NeuwurfPreis", "", _at(Vector2(kc.x + key.size.x * 0.08, kc.y), top + 0.015),
		0.62, CasinoStyle.ENERGY)
	_key_prices.append(price)
	_key_bolts.append(_bolt(host, "NeuwurfBlitz", Vector2(kc.x + key.size.x * 0.32, kc.y), top + 0.01, BOLT * 0.8))

## Ein flacher Kreispfeil (offener Ring mit Spitze), liegend.
func _arrow(host: Node3D, part: String, at: Vector2, y: float, radius: float) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var inner := radius * 0.62
	var steps := 18
	var start := deg_to_rad(50.0)
	var end := deg_to_rad(320.0)
	for k in steps:
		var a0 := lerpf(start, end, float(k) / float(steps))
		var a1 := lerpf(start, end, float(k + 1) / float(steps))
		var o0 := _ring_point(a0, radius)
		var o1 := _ring_point(a1, radius)
		var i0 := _ring_point(a0, inner)
		var i1 := _ring_point(a1, inner)
		verts.append_array(PackedVector3Array([o0, i0, o1, i0, i1, o1]))
	var tip_dir := Vector3(cos(end), 0.0, -sin(end))
	var mid := _ring_point(end, (radius + inner) * 0.5)
	var spread := (radius - inner) * 1.6
	var out := _ring_point(end, 1.0)
	verts.append_array(PackedVector3Array([mid + out * spread * 0.5, mid - out * spread * 0.5,
		mid + tip_dir * spread * 0.9]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.position = _at(at, y)
	var material := StationParts.lit(LABEL)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

## Punkt auf einem liegenden Kreis: 0° = Bild-rechts, gegen den Uhrzeigersinn im Bild.
static func _ring_point(angle: float, radius: float) -> Vector3:
	return Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)

## Ein Blitz aus drei schrägen Stegen - das Zeichen der Energie.
func _bolt(host: Node3D, part: String, at: Vector2, y: float, size: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	var mesh := ArrayMesh.new()
	var pts := PackedVector2Array([Vector2(0.15, -0.5), Vector2(-0.25, 0.05), Vector2(0.0, 0.05),
		Vector2(-0.15, 0.5), Vector2(0.25, -0.05), Vector2(0.0, -0.05)])
	var verts := PackedVector3Array()
	for tri in [[0, 1, 5], [1, 2, 5], [5, 2, 4], [2, 3, 4]]:
		for k: int in tri:
			verts.append(Vector3(-pts[k].y * size, 0.0, pts[k].x * size))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	node.mesh = mesh
	node.position = _at(at, y)
	node.material_override = StationParts.lit(CasinoStyle.ENERGY)
	(node.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

func _build_foot(contacts: Rect2) -> void:
	var cc := contacts.get_center()
	var pads: Array[Transform3D] = []
	for k in 4:
		pads.append(StationParts.cube(Vector3(0.1, 0.03, contacts.size.x),
			_at(Vector2(cc.x, contacts.position.y + 0.1 + float(k) * (contacts.size.y - 0.2) / 3.0),
				LEISTE_HEIGHT + 0.015)))
	StationParts.swarm(_top, "Kontakte", pads, _mat["gold"])

# --- Schrift und Licht --------------------------------------------------------------------

const WINDOW_LETTERS := 13

func _write_labels(i: int, bay: Dictionary) -> void:
	var state := String(bay.get("state", SecretShopView.STATE_EMPTY))
	var title := String(bay.get("name", SecretShopView.EMPTY_NAME))
	var blocked := state == SecretShopView.STATE_BLOCKED
	var tag := SecretShopView.blocked_tag(String(bay.get("kind", ""))) if blocked else ""
	# Eine lange Sperre wäre im Preisfenster unlesbar klein: sie steht statt des Namens da.
	var wide := tag.length() > WINDOW_LETTERS
	if wide:
		title = tag
	_names[i].text = title.to_upper()
	_names[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_names[i].font_size = _fit(_names[i], float(_names[i].get_meta(&"room")))
	_names[i].modulate = LABEL if state == SecretShopView.STATE_AFFORD else (RED
		if state == SecretShopView.STATE_SOLD else LABEL_DIM)
	if state == SecretShopView.STATE_AFFORD and String(bay.get("kind", "")) == GameRun.KIND_POWERBANK:
		_names[i].modulate = Pack.rarity_color(GameRun.POWERBANK_RARITY)
	if wide:
		_names[i].modulate = RED
	_prices[i].text = tag if tag != "" and not wide else String(bay.get("price", ""))
	_prices[i].font_size = _fit(_prices[i], 1.4)
	_prices[i].modulate = RED if blocked else (CasinoStyle.ENERGY if state == SecretShopView.STATE_AFFORD
		else CasinoStyle.ENERGY.darkened(0.6))
	_bolts[i].visible = (wide or not blocked) and _prices[i].text != ""
	var bar_tint: Color = _look["trim"] if state == SecretShopView.STATE_AFFORD else (RED
		if state == SecretShopView.STATE_SOLD else _look["trim_dim"])
	(_bars[i].material_override as StandardMaterial3D).albedo_color = bar_tint
	var lit := state == SecretShopView.STATE_AFFORD
	_write_bed_light(i, lit)

## Eine Zeile so groß wie die Breite (Welt) erlaubt, höchstens die gebaute Größe.
static func _fit(label: Label3D, width: float) -> int:
	return CharmDiskView.fit_line(label.text, width / label.pixel_size, StationParts.FONT_SIZE, 16)

## Die Neuwurf-Taste: hell, solange die Energie reicht, sonst gedimmt.
func _write_reroll(i: int, reroll: Dictionary) -> void:
	_key_rerolls[i] = reroll
	var afford := bool(reroll.get("afford", false))
	var hot := reroll_hovered(i)
	_key_prices[i].text = String(reroll.get("price", ""))
	_key_prices[i].modulate = CasinoStyle.ENERGY if afford else CasinoStyle.ENERGY.darkened(0.6)
	_key_bolts[i].visible = _key_prices[i].text != ""
	(_key_bolts[i].material_override as StandardMaterial3D).albedo_color = CasinoStyle.ENERGY \
		if afford else CasinoStyle.ENERGY.darkened(0.6)
	(_key_arrows[i].material_override as StandardMaterial3D).albedo_color = Color.WHITE if hot \
		else (LABEL if afford else LABEL_DIM)
	var rim: Color = (_look["trim"] as Color).lightened(0.45) if hot else (_look["trim"] if afford else _look["trim_dim"])
	(_key_rims[i].material_override as ShaderMaterial).set_shader_parameter("base", rim)
	(_key_glass[i].material_override as StandardMaterial3D).albedo_color = rim.darkened(0.7) if hot else GLASS
