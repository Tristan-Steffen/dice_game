class_name CardStamping
extends RefCounted
## Die EINE Buchung eines Stempels (BossStamp) auf einen Würfel - Boss-Stempel und Karte
## teilen sie. Folge innerhalb eines Stempels: erst je Zelle ihre Kanalregel, dann die
## Faktoren, dann die Operatoren, zuletzt die Pfeile.

## Gründe, aus denen eine Zelle verpufft.
const FIZZLE_NAKED := "naked"        # Veredelung auf einer Seite ohne Material
const FIZZLE_DOPED := "doped"        # Veredelung auf einer schon veredelten Seite
const FIZZLE_POINTER := "pointer"    # Pfeil ohne Nachbarseite
const FIZZLE_OPERATOR := "operator"  # Operator, den ein Stempel nicht tragen kann (Blaupause)

## Gibt dem Würfel die Seele einer Seelen-Karte; liefert die alte ("" = keine), sie ist verloren.
static func apply_essence(die: DieDefinition, essence_id: String) -> String:
	if die == null:
		return ""
	return die.set_essence(essence_id)

## Legt stamp mit Zelle cell auf Seite face, um turns gedreht, und schreibt die Wirkung in
## die. terms: {extra_rune_slots: int, pointer_add: bool}. Ungültige Lage = nichts gebucht.
## Liefert {valid, faces (je Zelle), targets (je Zelle die Fremdseite, -1 = keine), fizzled,
## touched (jede berührte Seite)}.
static func apply(die: DieDefinition, stamp: BossStamp, face: int, cell: int, turns: int,
		terms: Dictionary = {}) -> Dictionary:
	var faces: Array[int] = []
	var targets: Array[int] = []
	var fizzled: Array[Dictionary] = []
	var touched: Array[int] = []
	if stamp != null:
		faces = stamp.faces_for(face, cell, turns)
	if die == null or faces.is_empty():
		return {"valid": false, "faces": faces, "targets": targets, "fizzled": fizzled,
			"touched": touched}
	for i in stamp.size():
		targets.append(_target_of(stamp, face, cell, turns, i, faces[i]))
	touched.assign(faces)
	var extra := int(terms.get("extra_rune_slots", 0))
	var count := mini(faces.size(), stamp.size())
	for i in count:
		var reason := _apply_cell(die, faces[i], stamp.cell_at(i), extra)
		if reason != "":
			fizzled.append({"cell": i, "face": faces[i], "reason": reason})
	for i in count:
		var c := stamp.cell_at(i)
		if StampNet.kind_of(c) == StampNet.KIND_FACTOR:
			die.faces[faces[i]] *= maxi(1, int(c.get("value", 1)))
		elif _operator_id(c) == StampNet.OP_DOUBLER:
			die.faces[faces[i]] *= 2
	for i in count:
		var reason := _apply_operator(die, faces[i], stamp.cell_at(i), touched)
		if reason != "":
			fizzled.append({"cell": i, "face": faces[i], "reason": reason})
	for i in count:
		if StampNet.kind_of(stamp.cell_at(i)) != StampNet.KIND_POINTER:
			continue
		var to := targets[i]
		if to < 0:
			fizzled.append({"cell": i, "face": faces[i], "reason": FIZZLE_POINTER})
		elif bool(terms.get("pointer_add", false)):
			die.faces[to] += die.faces[faces[i]]  # Lötkolben: die Zahl wird dazugelötet
			_touch(touched, to)
		elif die.faces[faces[i]] <= die.faces[to]:
			fizzled.append({"cell": i, "face": faces[i], "reason": BossStamp.FIZZLE_LOW})
		else:
			die.faces[to] = die.faces[faces[i]]
			_touch(touched, to)
	return {"valid": true, "faces": faces, "targets": targets, "fizzled": fizzled,
		"touched": touched}

## Pfeil: die Seite in seiner Richtung; Spiegel: die Gegenseite; sonst -1.
static func _target_of(stamp: BossStamp, face: int, cell: int, turns: int, i: int,
		hit: int) -> int:
	if _operator_id(stamp.cell_at(i)) == StampNet.OP_MIRROR:
		return DieDefinition.opposite_face(hit)
	return stamp.pointer_target(face, cell, turns, i)

## Kanalregel einer Zelle: Augen addieren, Material übermalt (dasselbe zweimal veredelt),
## Rune nimmt Platz 0 (ein Duplikat weicht in einen freien aus), Veredelung braucht Material.
static func _apply_cell(die: DieDefinition, face: int, cell: Dictionary, extra: int) -> String:
	match StampNet.kind_of(cell):
		StampNet.KIND_VALUE:
			die.faces[face] += int(cell.get("value", 0))
		StampNet.KIND_MATERIAL:
			var id := String(cell.get("id", ""))
			if die.materials[face] == id:
				die.dope(face)
			else:
				die.set_face_material(face, id)
		StampNet.KIND_RUNE:
			_place_rune(die, face, String(cell.get("id", "")), extra)
		StampNet.KIND_DOPE:
			if die.materials[face] == "":
				return FIZZLE_NAKED
			if not die.dope(face):
				return FIZZLE_DOPED
	return ""

static func _place_rune(die: DieDefinition, face: int, rune_id: String, extra: int) -> void:
	if die.runes[face] != rune_id:
		die.set_rune(face, rune_id, 0, extra)
		return
	var seated := [die.runes, die.second_runes, die.third_runes]
	for slot in range(1, die.rune_slots(extra)):
		if String(seated[slot][face]) == "":
			die.set_rune(face, rune_id, slot, extra)
			return

## Spiegel, Raster, Prisma auf der getroffenen Seite; der Verdoppler rechnet bei den Faktoren.
static func _apply_operator(die: DieDefinition, face: int, cell: Dictionary,
		touched: Array[int]) -> String:
	if StampNet.kind_of(cell) != StampNet.KIND_OPERATOR:
		return ""
	match _operator_id(cell):
		StampNet.OP_DOUBLER:
			return ""
		StampNet.OP_MIRROR:
			var other := DieDefinition.opposite_face(face)
			die.faces[other] = die.faces[face]
			_touch(touched, other)
		StampNet.OP_RASTER:
			die.faces[face] = round_to_digit(die.faces[face], int(cell.get("value", 0)))
		StampNet.OP_PRISM:
			return _spread_material(die, face, touched)
		_:
			return FIZZLE_OPERATOR
	return ""

## PRISMA: das Material der Seite samt Veredelung liegt danach auch auf allen vier
## Nachbarn; ein Nachbar mit demselben Material behält seine Veredelung.
static func _spread_material(die: DieDefinition, face: int, touched: Array[int]) -> String:
	var material := die.materials[face]
	if material == "":
		return FIZZLE_NAKED
	var doped := die.material_level(face) >= DieMaterial.MAX_LEVEL
	for n in DieDefinition.adjacent_faces(face):
		var kept := die.materials[n] == material and die.material_level(n) >= DieMaterial.MAX_LEVEL
		die.set_face_material(n, material)
		if doped or kept:
			die.dope(n)
		_touch(touched, n)
	return ""

## Die nächste Zahl mit dieser Endziffer; gleich weit = aufwärts, nie unter 1.
static func round_to_digit(value: int, digit: int) -> int:
	var down := value - posmod(value - digit, 10)
	var up := down + 10
	if down < EtchingEffects.MIN_FACE_VALUE:
		return up
	return down if value - down < up - value else up

static func _operator_id(cell: Dictionary) -> String:
	if StampNet.kind_of(cell) != StampNet.KIND_OPERATOR:
		return ""
	return String(cell.get("id", ""))

static func _touch(touched: Array[int], face: int) -> void:
	if not touched.has(face):
		touched.append(face)
