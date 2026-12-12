class_name CardStamping
extends RefCounted
## Die EINE Buchung eines Stempels (BossStamp) auf das BRETT eines Blocks (sechs Würfel als
## Spalten, ihre Seiten als Reihen). Folge innerhalb eines Stempels: erst je Zelle ihre Kanalregel, dann die
## Faktoren, dann die Operatoren, zuletzt die Pfeile.

## Gründe, aus denen eine Zelle verpufft.
const FIZZLE_NAKED := "naked"        # Veredelung auf einer Seite ohne Material
const FIZZLE_DOPED := "doped"        # Veredelung auf einer schon veredelten Seite
const FIZZLE_POINTER := "pointer"    # Pfeil vom Brett hinaus
const FIZZLE_OPERATOR := "operator"  # Operator, den ein Stempel nicht tragen kann (Blaupause)

## Gibt dem Würfel die Seele einer Seelen-Karte; liefert die alte ("" = keine), sie ist verloren.
static func apply_essence(die: DieDefinition, essence_id: String) -> String:
	if die == null:
		return ""
	return die.set_essence(essence_id)

## Legt stamp aufs BRETT eines Blocks: Zelle cell auf Feld (col, row), um turns gedreht;
## Spalte = Würfel dice[col], Reihe = Seite. terms: {extra_rune_slots: int, pointer_add: bool}.
## Ungültige Lage (ein Feld neben dem Brett oder auf einem leeren Sitz) = nichts gebucht.
## Liefert {valid, hits (je Zelle {slot, face}), targets (je Zelle {slot, face}, slot -1 =
## keins), fizzled, touched (jedes berührte {slot, face})}.
static func apply_board(dice: Array, stamp: BossStamp, col: int, row: int, cell: int,
		turns: int, terms: Dictionary = {}) -> Dictionary:
	var hits: Array[Dictionary] = []
	var targets: Array[Dictionary] = []
	var fizzled: Array[Dictionary] = []
	var touched: Array[Dictionary] = []
	var at: Array[Vector2i] = []
	if stamp != null:
		at = stamp.board_cells(col, row, cell, turns)
	for field in at:
		if field.x >= dice.size() or not (dice[field.x] is DieDefinition):
			at.clear()
			break
	if at.is_empty():
		return {"valid": false, "hits": hits, "targets": targets, "fizzled": fizzled,
			"touched": touched}
	for i in at.size():
		hits.append({"slot": at[i].x, "face": at[i].y})
		targets.append(_target_of(stamp, dice, col, row, cell, turns, i, at[i]))
		_touch(touched, at[i].x, at[i].y)
	var extra := int(terms.get("extra_rune_slots", 0))
	for i in at.size():
		var die: DieDefinition = dice[at[i].x]
		var reason := _apply_cell(die, at[i].y, stamp.cell_at(i), extra)
		if reason != "":
			fizzled.append({"cell": i, "slot": at[i].x, "face": at[i].y, "reason": reason})
	for i in at.size():
		var c := stamp.cell_at(i)
		var die: DieDefinition = dice[at[i].x]
		if StampNet.kind_of(c) == StampNet.KIND_FACTOR:
			die.faces[at[i].y] *= maxi(1, int(c.get("value", 1)))
		elif _operator_id(c) == StampNet.OP_DOUBLER:
			die.faces[at[i].y] *= 2
	for i in at.size():
		var reason := _apply_operator(dice[at[i].x], at[i].x, at[i].y, stamp.cell_at(i), touched)
		if reason != "":
			fizzled.append({"cell": i, "slot": at[i].x, "face": at[i].y, "reason": reason})
	for i in at.size():
		if StampNet.kind_of(stamp.cell_at(i)) != StampNet.KIND_POINTER:
			continue
		var from: DieDefinition = dice[at[i].x]
		var value := from.faces[at[i].y]
		var to: Dictionary = targets[i]
		var target: DieDefinition = dice[int(to["slot"])] \
			if int(to["slot"]) >= 0 and int(to["slot"]) < dice.size() else null
		if target == null:
			fizzled.append({"cell": i, "slot": at[i].x, "face": at[i].y, "reason": FIZZLE_POINTER})
		elif bool(terms.get("pointer_add", false)):
			target.faces[int(to["face"])] += value  # Lötkolben: die Zahl wird dazugelötet
			_touch(touched, int(to["slot"]), int(to["face"]))
		elif value <= target.faces[int(to["face"])]:
			fizzled.append({"cell": i, "slot": at[i].x, "face": at[i].y,
				"reason": BossStamp.FIZZLE_LOW})
		else:
			target.faces[int(to["face"])] = value
			_touch(touched, int(to["slot"]), int(to["face"]))
	return {"valid": true, "hits": hits, "targets": targets, "fizzled": fizzled,
		"touched": touched}

## Pfeil: das Brettfeld in seiner Richtung (darf ein anderer Würfel sein); Spiegel: die
## Gegenseite DESSELBEN Würfels; sonst slot -1.
static func _target_of(stamp: BossStamp, dice: Array, col: int, row: int, cell: int,
		turns: int, i: int, field: Vector2i) -> Dictionary:
	if _operator_id(stamp.cell_at(i)) == StampNet.OP_MIRROR:
		return {"slot": field.x, "face": DieDefinition.opposite_face(field.y)}
	var to := stamp.board_pointer_target(col, row, cell, turns, i)
	if to == BossStamp.NO_CELL or to.x >= dice.size() or not (dice[to.x] is DieDefinition):
		return {"slot": -1, "face": -1}
	return {"slot": to.x, "face": to.y}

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
static func _apply_operator(die: DieDefinition, slot: int, face: int, cell: Dictionary,
		touched: Array[Dictionary]) -> String:
	if StampNet.kind_of(cell) != StampNet.KIND_OPERATOR:
		return ""
	match _operator_id(cell):
		StampNet.OP_DOUBLER:
			return ""
		StampNet.OP_MIRROR:
			var other := DieDefinition.opposite_face(face)
			die.faces[other] = die.faces[face]
			_touch(touched, slot, other)
		StampNet.OP_RASTER:
			die.faces[face] = round_to_digit(die.faces[face], int(cell.get("value", 0)))
		StampNet.OP_PRISM:
			return _spread_material(die, slot, face, touched)
		_:
			return FIZZLE_OPERATOR
	return ""

## PRISMA: das Material der Seite samt Veredelung liegt danach auch auf allen vier
## Nachbarn; ein Nachbar mit demselben Material behält seine Veredelung.
static func _spread_material(die: DieDefinition, slot: int, face: int,
		touched: Array[Dictionary]) -> String:
	var material := die.materials[face]
	if material == "":
		return FIZZLE_NAKED
	var doped := die.material_level(face) >= DieMaterial.MAX_LEVEL
	for n in DieDefinition.adjacent_faces(face):
		var kept := die.materials[n] == material and die.material_level(n) >= DieMaterial.MAX_LEVEL
		die.set_face_material(n, material)
		if doped or kept:
			die.dope(n)
		_touch(touched, slot, n)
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

static func _touch(touched: Array[Dictionary], slot: int, face: int) -> void:
	var entry := {"slot": slot, "face": face}
	if not touched.has(entry):
		touched.append(entry)
