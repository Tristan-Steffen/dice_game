class_name SeriesResolver
extends RefCounted
## Die SERIENSCHALTUNG: mehrere Prägenetze (StampNet) werden in der gesteckten
## Reihenfolge gegen EINEN Zielwürfel ausgewertet und ergeben EINE Projektion.
## Rein und rng-frei - dieselbe Serie liefert immer dasselbe Ergebnis, und darum
## ist die Live-Vorschau der Werkbank buchstäblich dieselbe Rechnung wie die
## Buchung.
##
## Gelesen wird strikt LINKS NACH RECHTS, je Seite und je Kanal:
##  - Zahl:     Wert-Zellen addieren; FAKTOR-Zelle und VERDOPPLER vervielfachen die
##              ganze Seite (Augen des Würfels samt Summe), Spiegel und Sammler
##              bewegen nur die Summe.
##  - Material: Schichtung - die spätere Karte übermalt die frühere; ZWEIMAL
##              dasselbe Material auf dieselbe Seite projiziert VEREDELT.
##  - Rune:     die spätere gewinnt; ein Duplikat weicht in einen freien Slot aus.
##  - Veredelung: eigene Zelle; auf illegalen Zielen verpufft sie.
##  - Pointer: KOPIERT die ganze Seite (Augen, Material, Runen) auf die
##             Nachbarseite, überdeckend; alle Pointer einer Karte lesen den Stand
##             VOR der Karte und schreiben NACH ihren übrigen Zellen.
## Operatoren wirken im Zahl-Kanal; das PRISMA im Material-Kanal, die BLAUPAUSE
## wiederholt die Karte vor ihr.

const FACES := 6

## Gründe, aus denen eine Zelle verpufft - die Vorschau nennt sie beim Namen.
const FIZZLE_NAKED := "naked"        # Veredelung auf einer Seite ohne Material
const FIZZLE_DOPED := "doped"        # Veredelung auf einer schon veredelten Seite
const FIZZLE_POINTER := "pointer"    # Pointer auf keine Nachbarseite
const FIZZLE_EMPTY := "empty"        # Pointer, dessen Ursprungsseite noch nichts trägt
const FIZZLE_CROWDED := "crowded"    # Verdichtung: eine spätere Karte nahm den Platz
const FIZZLE_OPERATOR := "operator"  # Verdichtung: Operator oder Pointer lässt sich nicht pressen
const FIZZLE_BLUEPRINT := "blueprint"  # Blaupause ohne Karte vor ihr

## Eine Zelle in ihre KANÄLE zerlegt. Eine gewöhnliche bleibt sie selbst; eine
## VERDICHTETE fällt in ihre Teile, in Rechenreihenfolge - erst der Faktor, dann der
## Summand. Damit laufen beide durch DIESELBEN Kanalregeln, und "Summe × factor +
## value" ist keine zweite Rechnung, sondern die vorhandene.
static func _expand(cell: Dictionary) -> Array[Dictionary]:
	if StampNet.kind_of(cell) != StampNet.KIND_COMPOUND:
		return [cell] as Array[Dictionary]
	var parts: Array[Dictionary] = []
	var factor := int(cell.get("factor", 1))
	if factor > 1:
		parts.append(StampNet.factor_cell(factor))
	var value := int(cell.get("value", 0))
	if value != 0:
		parts.append(StampNet.value_cell(value))
	var material := String(cell.get("id", ""))
	if material != "":
		parts.append(StampNet.material_cell(material))
	if bool(cell.get("dope", false)):
		parts.append(StampNet.dope_cell())
	var rune := String(cell.get("rune", ""))
	if rune != "":
		parts.append(StampNet.rune_cell(rune))
	return parts

## Leere Projektion - auch der Rückgabewert jeder Serie ohne Karten.
static func blank(die: DieDefinition = null) -> Dictionary:
	var bonus: Array[int] = []
	var factors: Array[int] = []
	var materials: Array[String] = []
	var doped: Array[bool] = []
	var runes: Array = []
	for i in FACES:
		bonus.append(0)
		factors.append(1)
		materials.append("")
		doped.append(false)
		runes.append([] as Array[String])
	# factors: das Produkt der Faktor-Zellen je Seite - nur Anzeige, gerechnet ist es
	# längst im Bonus. copies: je gelungener Pointer-Kopie {card, from, to}.
	return {"bonus": bonus, "factors": factors, "materials": materials, "doped": doped,
		"runes": runes, "copies": [] as Array[Dictionary],
		"fizzled": [] as Array[Dictionary], "faces_after": faces_after(die, bonus)}

## Der Zielzustand der Augenzahlen - die Vorschau zeigt ihn, die Buchung schreibt
## ihn. Ohne Würfel bleibt der Bonus für sich stehen.
static func faces_after(die: DieDefinition, bonus: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for i in FACES:
		var base := 0
		if die != null and i < die.faces.size():
			base = int(die.faces[i])
		out.append(maxi(base + bonus[i], EtchingEffects.MIN_FACE_VALUE))
	return out

## DIE AUSWERTUNG. nets ist die Serie in Steckreihenfolge (je Karte ihr
## StampNet-Array; ein Katalysator gibt ein leeres Netz ab), terms sind die
## Zulagen: {"pointer_add": bool}.
static func resolve(nets: Array, die: DieDefinition,
		terms: Dictionary = {}) -> Dictionary:
	var out := blank(die)
	var bonus: Array[int] = out["bonus"]
	var runes: Array = out["runes"]
	var slots := die.rune_slots() if die != null else 1
	# Laufende Sicht auf die Seiten: sie mischt den Würfel mit dem, was frühere
	# Karten derselben Serie schon aufgetragen haben.
	var rune_slots_state := _rune_state(die, slots)
	var pointer_add := bool(terms.get("pointer_add", false))
	# Was jede Karte WIRKLICH prägt: eine Blaupause trägt das Netz der Karte vor ihr.
	var played: Array = []
	for card in nets.size():
		var net: Array = nets[card]
		var op := StampNet.operator_of(net)
		if String(op.get("id", "")) == StampNet.OP_BLUEPRINT:
			var previous: Array = played[card - 1] if card > 0 else StampNet.empty_net()
			if StampNet.filled_count(previous) == 0:
				(out["fizzled"] as Array[Dictionary]).append(
					_fizzle(card, _operator_face(net), FIZZLE_BLUEPRINT))
				played.append(StampNet.empty_net())
				continue
			net = previous
		played.append(net)
		var before := _snapshot(out, rune_slots_state)
		var pointers: Array[Dictionary] = []
		for face in FACES:
			for cell in _expand(StampNet.cell_at(net, face)):
				if StampNet.kind_of(cell) == StampNet.KIND_POINTER:
					pointers.append({"face": face, "to": int(cell.get("to", -1))})
				else:
					_apply_cell(out, rune_slots_state, die, slots, card, face, cell)
		for pointer in pointers:
			_copy_face(out, rune_slots_state, before, die, slots, card,
				int(pointer["face"]), int(pointer["to"]), pointer_add)
	for face in FACES:
		runes[face] = _rune_changes(die, rune_slots_state, face, slots)
	out["faces_after"] = faces_after(die, bonus)
	return out

## Eine Zelle durch ihre Kanalregel - gemeinsam für gesteckte und kopierte Zellen.
static func _apply_cell(out: Dictionary, rune_slots_state: Array, die: DieDefinition,
		slots: int, card: int, face: int, cell: Dictionary) -> void:
	var bonus: Array[int] = out["bonus"]
	var factors: Array[int] = out["factors"]
	var materials: Array[String] = out["materials"]
	var doped: Array[bool] = out["doped"]
	var fizzled: Array[Dictionary] = out["fizzled"]
	match StampNet.kind_of(cell):
		StampNet.KIND_VALUE:
			bonus[face] += int(cell.get("value", 0))
		StampNet.KIND_FACTOR:
			var base := _base_of(die, face)
			bonus[face] = (base + bonus[face]) * int(cell.get("value", 1)) - base
			factors[face] *= int(cell.get("value", 1))
		StampNet.KIND_OPERATOR:
			if String(cell.get("id", "")) == StampNet.OP_PRISM:
				_spread_material(out, die, card, face)
			else:
				_apply_operator(bonus, die, face, cell)
		StampNet.KIND_MATERIAL:
			var id := String(cell.get("id", ""))
			if _material_on(die, materials, face) == id:
				doped[face] = true  # zweimal dieselbe Farbe = Veredelung
				materials[face] = id
			else:
				materials[face] = id
				doped[face] = false
		StampNet.KIND_RUNE:
			_place_rune(rune_slots_state, face, String(cell.get("id", "")), slots)
		StampNet.KIND_DOPE:
			if _material_on(die, materials, face) == "":
				fizzled.append(_fizzle(card, face, FIZZLE_NAKED))
			elif _doped_on(die, materials, doped, face):
				fizzled.append(_fizzle(card, face, FIZZLE_DOPED))
			else:
				doped[face] = true

## Der Stand am Kartenanfang - aus ihm lesen alle Pointer dieser Karte.
static func _snapshot(out: Dictionary, rune_slots_state: Array) -> Dictionary:
	var runes: Array = []
	for row: Array[String] in rune_slots_state:
		runes.append(row.duplicate())
	return {"bonus": (out["bonus"] as Array[int]).duplicate(),
		"factors": (out["factors"] as Array[int]).duplicate(),
		"materials": (out["materials"] as Array[String]).duplicate(),
		"doped": (out["doped"] as Array[bool]).duplicate(), "runes": runes}

## DIE KOPIE: die GANZE Seite from_face, wie sie im
## Schnappschuss steht - Augenzahl samt Grundaugen, Material samt Veredelung, Runen -
## landet auf to_face. Was from_face nicht trägt, bleibt auf to_face stehen.
static func _copy_face(out: Dictionary, rune_slots_state: Array, before: Dictionary,
		die: DieDefinition, slots: int, card: int, from_face: int, to_face: int,
		pointer_add: bool) -> void:
	var fizzled: Array[Dictionary] = out["fizzled"]
	if not DieDefinition.adjacent_faces(from_face).has(to_face):
		fizzled.append(_fizzle(card, from_face, FIZZLE_POINTER))
		return
	var before_materials: Array[String] = before["materials"]
	var material := _material_on(die, before_materials, from_face)
	var dope := material != "" and _doped_on(die, before_materials, before["doped"], from_face)
	var runes: Array[String] = before["runes"][from_face]
	var value := _base_of(die, from_face) + int(before["bonus"][from_face])
	if die == null and value == 0 and material == "" and runes.all(func(r): return r == ""):
		fizzled.append(_fizzle(card, from_face, FIZZLE_EMPTY))
		return
	var bonus: Array[int] = out["bonus"]
	var factors: Array[int] = out["factors"]
	if pointer_add:
		bonus[to_face] += value  # Lötkolben: die ganze Zahl wird dazugelötet
	else:
		var current := _base_of(die, to_face) + bonus[to_face]
		var target := value
		if target < current:
			target = current - _shielded_loss(die, to_face, current - target)
		bonus[to_face] = target - _base_of(die, to_face)
		factors[to_face] = int(before["factors"][from_face])
	if material != "":
		var materials: Array[String] = out["materials"]
		var doped: Array[bool] = out["doped"]
		materials[to_face] = material
		doped[to_face] = dope
	var target_runes: Array[String] = rune_slots_state[to_face]
	for slot in mini(slots, runes.size()):
		if runes[slot] != "":
			target_runes[slot] = runes[slot]
	var copies: Array[Dictionary] = out["copies"]
	copies.append({"card": card, "from": from_face, "to": to_face})

static func _base_of(die: DieDefinition, face: int) -> int:
	if die != null and face < die.faces.size():
		return int(die.faces[face])
	return 0

## DIE VERDICHTUNG: mehrere Netze werden zu EINEM
## neuen Netz aus verdichteten Zellen. Sie ist bewusst eine ANDERE Rechnung als das
## Prägen: Faktoren und Zahlen ADDIEREN (×4 + ×4 = ×8, nicht ×16), darum ist die
## Reihenfolge hier GLEICHGÜLTIG - sie entscheidet erst wieder, wo die fertige Karte
## später im Turm steckt. Verdichten ist ein Einsammeln, die Serie eine Auswertung.
##
## Material, Rune und Veredelung passen je Seite nur EINMAL - so viel trägt
## auch ein Würfel: der letzte gewinnt, die früheren verpuffen (FIZZLE_CROWDED).
## Zweimal dasselbe Material ergibt die Veredelung, genau wie beim Prägen.
## OPERATOREN und POINTER lassen sich nicht verdichten (FIZZLE_OPERATOR): sie
## schreiben auf FREMDE Seiten - auf einer Karte mit mehreren Zellen würde die
## Seitennummer zur versteckten Rechenreihenfolge.
static func compress(nets: Array) -> Dictionary:
	var fizzled: Array[Dictionary] = []
	var factors: Array[int] = []
	var values: Array[int] = []
	var materials: Array[String] = []
	var dopes: Array[bool] = []
	var runes: Array[String] = []
	for i in FACES:
		factors.append(0)
		values.append(0)
		materials.append("")
		dopes.append(false)
		runes.append("")
	for card in nets.size():
		var net: Array = nets[card]
		for face in FACES:
			for cell in _expand(StampNet.cell_at(net, face)):
				match StampNet.kind_of(cell):
					StampNet.KIND_VALUE:
						values[face] += int(cell.get("value", 0))
					StampNet.KIND_FACTOR:
						factors[face] += int(cell.get("value", 0))
					StampNet.KIND_MATERIAL:
						var id := String(cell.get("id", ""))
						if materials[face] == id:
							dopes[face] = true  # zweimal dieselbe Farbe = Veredelung
						else:
							if materials[face] != "":
								fizzled.append(_fizzle(card, face, FIZZLE_CROWDED))
							materials[face] = id
							dopes[face] = false
					StampNet.KIND_DOPE:
						if materials[face] == "":
							fizzled.append(_fizzle(card, face, FIZZLE_NAKED))
						else:
							dopes[face] = true
					StampNet.KIND_RUNE:
						var rune := String(cell.get("id", ""))
						if runes[face] != "" and runes[face] != rune:
							fizzled.append(_fizzle(card, face, FIZZLE_CROWDED))
						runes[face] = rune
					StampNet.KIND_OPERATOR, StampNet.KIND_POINTER:
						fizzled.append(_fizzle(card, face, FIZZLE_OPERATOR))
	var out := StampNet.empty_net()
	for face in FACES:
		if factors[face] == 0 and values[face] == 0 and materials[face] == "" \
				and not dopes[face] and runes[face] == "":
			continue
		out[face] = StampNet.compound_cell(factors[face], values[face],
			materials[face], dopes[face], runes[face])
	return {"net": out, "fizzled": fizzled}

## Lässt sich diese Serie überhaupt verdichten? Ein Operator oder Pointer sperrt sie.
static func compressible(nets: Array) -> bool:
	for net in nets:
		for face in FACES:
			var kind := StampNet.kind_of(StampNet.cell_at(net, face))
			if kind == StampNet.KIND_OPERATOR or kind == StampNet.KIND_POINTER:
				return false
	return true

## Trägt die Projektion überhaupt etwas ein?
static func is_empty(projection: Dictionary) -> bool:
	for face in FACES:
		if int(projection["bonus"][face]) != 0:
			return false
		if String(projection["materials"][face]) != "":
			return false
		if bool(projection["doped"][face]):
			return false
		if not Array(projection["runes"][face]).is_empty():
			return false
	return true

## --- Die Operatoren ------------------------------------------------------------

## Der Verdoppler nimmt wie der Faktor die Augen des Würfels mit (2026-12-05).
static func _apply_operator(bonus: Array[int], die: DieDefinition, face: int,
		cell: Dictionary) -> void:
	match String(cell.get("id", "")):
		StampNet.OP_DOUBLER:
			bonus[face] = bonus[face] * 2 + _base_of(die, face)
		StampNet.OP_MIRROR:
			bonus[DieDefinition.opposite_face(face)] = bonus[face]
		StampNet.OP_COLLECTOR:
			var sum := 0
			for i in FACES:
				sum += bonus[i]
				bonus[i] = 0
			bonus[face] = sum
		StampNet.OP_RASTER:
			var digit := int(cell.get("value", 0))
			for i in FACES:
				var base := _base_of(die, i)
				bonus[i] = round_to_digit(base + bonus[i], digit) - base

## Die nächste Zahl mit dieser Endziffer; gleich weit = aufwärts, nie unter 1.
## Der Schild mindert das Abrunden nicht: Raster ist Feinstellung, kein Schaden.
static func round_to_digit(value: int, digit: int) -> int:
	var down := value - posmod(value - digit, 10)
	var up := down + 10
	if down < EtchingEffects.MIN_FACE_VALUE:
		return up
	return down if value - down < up - value else up

## PRISMA: das Material dieser Seite, samt Veredelung, liegt danach auch auf allen
## vier Nachbarn; ein Nachbar mit demselben Material behält seine Veredelung.
static func _spread_material(out: Dictionary, die: DieDefinition, card: int,
		face: int) -> void:
	var materials: Array[String] = out["materials"]
	var doped: Array[bool] = out["doped"]
	var material := _material_on(die, materials, face)
	if material == "":
		(out["fizzled"] as Array[Dictionary]).append(_fizzle(card, face, FIZZLE_NAKED))
		return
	var dope := _doped_on(die, materials, doped, face)
	for n in DieDefinition.adjacent_faces(face):
		var kept := _material_on(die, materials, n) == material 			and _doped_on(die, materials, doped, n)
		materials[n] = material
		doped[n] = dope or kept

## Die Seite, auf der die Operator-Zelle eines Netzes sitzt (0 = keine).
static func _operator_face(net: Array) -> int:
	for face in FACES:
		if StampNet.kind_of(StampNet.cell_at(net, face)) == StampNet.KIND_OPERATOR:
			return face
	return 0

## --- Die Kanäle ----------------------------------------------------------------

## Material, das auf dieser Seite liegt, WENN die Serie bis hierhin gelaufen ist.
static func _material_on(die: DieDefinition, materials: Array[String], face: int) -> String:
	if materials[face] != "":
		return materials[face]
	if die != null and face < die.materials.size():
		return String(die.materials[face])
	return ""

static func _doped_on(die: DieDefinition, materials: Array[String],
		doped: Array[bool], face: int) -> bool:
	if doped[face]:
		return true
	if materials[face] != "":
		return false  # frische Farbe liegt immer unveredelt
	return die != null and die.material_level(face) >= DieMaterial.MAX_LEVEL

## Was ein Pointer-Überschreiben der Seite wirklich nimmt - Schild und Stickstoff mindern es.
static func _shielded_loss(die: DieDefinition, face: int, loss: int) -> int:
	if die == null:
		return loss
	return MaterialEffects.shielded_loss(loss, [die.essence_id], die.runes_on(face))

## Ausgangsbelegung der Runen-Plätze je Seite.
static func _rune_state(die: DieDefinition, slots: int) -> Array:
	var state: Array = []
	for face in FACES:
		var row: Array[String] = []
		for slot in slots:
			var occupied := ""
			if die != null:
				match slot:
					1:
						occupied = String(die.second_runes[face])
					2:
						occupied = String(die.third_runes[face])
					_:
						occupied = String(die.runes[face])
			row.append(occupied)
		state.append(row)
	return state

## Die spätere Rune gewinnt den ersten Platz; ein DUPLIKAT weicht in den nächsten
## freien aus (Vakuum) und ersetzt sonst gar nichts.
static func _place_rune(state: Array, face: int, rune_id: String, slots: int) -> void:
	var row: Array[String] = state[face]
	if row[0] == rune_id:
		for slot in range(1, slots):
			if row[slot] == "":
				row[slot] = rune_id
				return
		return
	row[0] = rune_id

## Was die Serie an dieser Seite WIRKLICH verändert - Plätze, die schon so
## belegt waren, meldet die Projektion nicht.
static func _rune_changes(die: DieDefinition, state: Array, face: int,
		slots: int) -> Array[String]:
	var before: Array[String] = _rune_state(die, slots)[face]
	var after: Array[String] = state[face]
	var changes: Array[String] = []
	for slot in slots:
		changes.append(after[slot] if after[slot] != before[slot] else "")
	while not changes.is_empty() and changes[changes.size() - 1] == "":
		changes.remove_at(changes.size() - 1)
	return changes

static func _fizzle(card: int, face: int, reason: String) -> Dictionary:
	return {"card": card, "face": face, "reason": reason}
