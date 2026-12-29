class_name ComboRows
## Die vier REIHEN der Kombinationen: je drei teilen sich ihre Steckplätze.
## Index 0 ist die oberste Reihe (im UI "Reihe 4"), 3 die unterste ("Reihe 1").

const ROWS := 4
const KEYS_PER_ROW := 3
const SLOTS_PER_ROW := 5

## Die Reihe einer Kombination (-1 = keine, etwa NO_HAND).
static func row_of(key: String) -> int:
	var index := DiceScoring.HAND_PRIORITY.find(key)
	@warning_ignore("integer_division")
	return index / KEYS_PER_ROW if index >= 0 else -1

static func keys_of(row: int) -> Array[String]:
	var keys: Array[String] = []
	if is_row(row):
		keys.assign(DiceScoring.HAND_PRIORITY.slice(row * KEYS_PER_ROW, (row + 1) * KEYS_PER_ROW))
	return keys

static func is_row(row: int) -> bool:
	return row >= 0 and row < ROWS

static func slots_of(row: int) -> int:
	return SLOTS_PER_ROW if is_row(row) else 0

## Reihen über der untersten, 0 bis 3; so oft kommt der Zuschlag eines Moduls dazu. Ohne Reihe 0.
static func tier_of(row: int) -> int:
	return ROWS - 1 - row if is_row(row) else 0

## "Reihe 4" für die oberste.
static func title_of(row: int) -> String:
	return "Reihe %d" % (ROWS - row)

# --- Platz für weitere Module ------------------------------------------------------

## Der Platz einer Belegung: {free: freie Plätze, twins: {Zwillings-Schlüssel: Anzahl}}.
static func room_of(combo_parts: Dictionary) -> Dictionary:
	var room := {"free": 0, "twins": {}}
	for row in ROWS:
		var sockets: Array = combo_parts.get(row, [])
		room["free"] += maxi(0, slots_of(row) - ComboPartEffects.part_count(sockets))
		for part: ComboPart in sockets:
			_add_twin(room, part)
	return room

## Findet das Modul einen freien Platz oder einen Zwilling?
static func fits(room: Dictionary, part: ComboPart) -> bool:
	return part != null and (int(room["free"]) > 0 or _has_twin(room, part))

## Belegt den Platz des Moduls, einen Zwilling zuerst; das Ergebnis kann selbst Zwilling sein.
static func claim(room: Dictionary, part: ComboPart) -> bool:
	if not fits(room, part):
		return false
	if _has_twin(room, part):
		var twins: Dictionary = room["twins"]
		twins[_twin_key(part.id, part.level)] -= 1
		_add_twin(room, part.merged(part))
	else:
		room["free"] -= 1
		_add_twin(room, part)
	return true

static func _has_twin(room: Dictionary, part: ComboPart) -> bool:
	return part.can_rise() and int((room["twins"] as Dictionary).get(_twin_key(part.id, part.level), 0)) > 0

static func _add_twin(room: Dictionary, part: ComboPart) -> void:
	if part == null or not part.can_rise():
		return
	var key := _twin_key(part.id, part.level)
	room["twins"][key] = int(room["twins"].get(key, 0)) + 1

static func _twin_key(part_id: String, level: int) -> String:
	return "%s:%d" % [part_id, level]
