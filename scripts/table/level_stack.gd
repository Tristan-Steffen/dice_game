class_name LevelStack
extends RefCounted
## Rein: die LEVEL als Blöcke. Erst sammelt sie das Fach ihres Viertels (hinten die Pflicht, vorn der Überschuß), am Ende des
## Viertels ziehen sie in den Schacht um, Stockwerk für Stockwerk zu je STOREY. Zehn lose werden ein ZEHNER, fünf Zehner
## ein FÜNFZIGER. Rad (ui/) und Körper rechnen ihre Zeiten beide hier aus.

const STOREY := 50
## Die Plätze eines Stockwerks: außen, innen.
const RINGS: Array[int] = [28, 22]
const SEATS := 10
const TEN := 10
const FIFTY := 50
const BACK := 0
const FRONT := 1

## Takt neuer Blöcke im Fach; wie viele auch kommen, länger als GROW_MAX dauert es nicht. Mehr als GROW_SHOWN steigen nicht einzeln.
const GROW_STEP := 0.09
const GROW_MAX := 1.8
const GROW_SHOWN := 120
const MERGE_TIME := 0.3

## Der Umzug: Vorlauf, Flug eines Blocks, Takt der einzelnen; ein volles Stockwerk preßt sich und sinkt.
const LEAD := 0.5
const FLIGHT := 0.42
const SINGLE_STEP := 0.052
const SINGLE_STEP_FAST := 0.035
const TEN_STEP := 0.15
const SINK := 0.62
const SINK_FAST := 0.15
const PRESS := 0.32
const PRESS_FAST := 0.05
const REST := 0.35
## Mehr Level ziehen nicht mehr sichtbar um, sie stehen sofort.
const SHOWN_MOVE := 1500

# --- Das Fach ----------------------------------------------------------------------

## Ab hier reichen die Plätze nicht: hinten liegen Zehner, vorn die übrigen einzelnen.
static func counts_tens(need: int) -> bool:
	return need > SEATS * 2

## So viele Plätze einer Reihe verlangt das Viertel.
static func demanded(row: int, need: int) -> int:
	if counts_tens(need):
		return mini(need / TEN, SEATS) if row == BACK else need % TEN
	return clampi(need if row == BACK else need - SEATS, 0, SEATS)

## Der Platz (Reihe, Stelle, Lage) des nächsten einzelnen Blocks bei n Leveln.
static func next_seat(n: int, need: int) -> Vector3i:
	if counts_tens(need):
		return Vector3i(FRONT, _loose_of(n, need) % TEN, 0)
	if n < need:
		return Vector3i(BACK, n, 0) if n < SEATS else Vector3i(FRONT, n - SEATS, 0)
	var i := demanded(FRONT, need) + (n - need) % TEN
	return Vector3i(FRONT, i % SEATS, i / SEATS)

## Was über die Pflicht hinausgeht; zählt sie in Zehnern, auch die noch losen einzelnen.
static func _loose_of(n: int, need: int) -> int:
	if counts_tens(need):
		return n - mini(n / TEN, demanded(BACK, need)) * TEN
	return maxi(0, n - need)

## Der k-te lose Zehner: hinten auf die freien Plätze, sonst von rechts auf die Pflicht.
static func _ten_seat(k: int, need: int) -> Vector3i:
	var i := demanded(BACK, need) + k
	return Vector3i(BACK, i, 0) if i < SEATS else Vector3i(BACK, SEATS * 2 - 1 - i, 1)

static func _fifty_seat(k: int, need: int) -> Vector3i:
	var wide := mini(5, demanded(BACK, need))
	return Vector3i(BACK, k % wide, 1 + k / wide)

## Was schon lag, stieg vor langer Zeit auf.
const LONG_AGO := -1000.0

static func _piece(value: int, seat: Vector3i, born := LONG_AGO) -> Dictionary:
	return {"value": value, "seat": seat, "born": born, "dies": INF, "to": seat}

## Die n Level eines Viertels in Ruhe, je {value (1, 10, 50), seat, born, dies, to}.
static func rest(n: int, need: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var loose := _loose_of(n, need)
	if counts_tens(need):
		for k in (n - loose) / TEN:
			out.append(_piece(TEN, Vector3i(BACK, k, 0)))
	else:
		for k in n - loose:
			out.append(_piece(1, next_seat(k, need)))
	for k in loose % TEN:
		out.append(_piece(1, next_seat(n - loose % TEN + k, need)))
	for k in loose % FIFTY / TEN:
		out.append(_piece(TEN, _ten_seat(k, need)))
	for k in loose / FIFTY:
		out.append(_piece(FIFTY, _fifty_seat(k, need)))
	return out

## Von from auf to Level: dieselben Blöcke mit Zeiten. born = er steigt auf, dies = er ist in to mit anderen verschmolzen.
static func grow(from: int, to: int, need: int) -> Array[Dictionary]:
	var start := maxi(from, to - GROW_SHOWN)
	var out := rest(start, need)
	var step := minf(GROW_STEP, GROW_MAX / float(maxi(1, to - start)))
	for n in range(start, to):
		var now := step * float(n - start)
		out.append(_piece(1, next_seat(n, need), now))
		var loose := _loose_of(n, need) + 1
		if loose % TEN != 0 or (not counts_tens(need) and n < need):
			continue
		var full := counts_tens(need) and n / TEN < demanded(BACK, need)
		var seat := Vector3i(BACK, n / TEN, 0) if full else _ten_seat((loose - 1) % FIFTY / TEN, need)
		_merge(out, 1, need, seat, now + MERGE_TIME)
		out.append(_piece(TEN, seat, now + MERGE_TIME))
		if not full and loose % FIFTY == 0:
			var top := _fifty_seat(loose / FIFTY - 1, need)
			_merge(out, TEN, need, top, now + MERGE_TIME * 2.0)
			out.append(_piece(FIFTY, top, now + MERGE_TIME * 2.0))
	return out

## Alle losen Blöcke eines Werts gehen in seat auf.
static func _merge(pieces: Array[Dictionary], value: int, need: int, seat: Vector3i, at: float) -> void:
	for piece in pieces:
		if int(piece["value"]) == value and is_inf(piece["dies"]) and not _is_duty(piece, need):
			piece["dies"] = at
			piece["to"] = seat

static func _is_duty(piece: Dictionary, need: int) -> bool:
	var seat: Vector3i = piece["seat"]
	if seat.z > 0 or seat.y >= demanded(seat.x, need):
		return false
	return not counts_tens(need) or int(piece["value"]) == TEN

static func grow_time(pieces: Array[Dictionary]) -> float:
	var last := 0.0
	for piece in pieces:
		last = maxf(last, float(piece["born"]))
	return last + REST

# --- Der Umzug ---------------------------------------------------------------------

## levels Level eines Viertels ziehen zu den base schon liegenden: {flights: [{piece, go, arrive, mark}], stones: [{mark, land, flight}],
## sinks: [[von, bis]] (je volles Stockwerk), end}. mark zählt die Level des Schachts ab 1.
static func move(base: int, levels: int, need: int) -> Dictionary:
	var flights: Array[Dictionary] = []
	var stones: Array[Dictionary] = []
	var sinks: Array = []
	if levels <= 0 or levels > SHOWN_MOVE:
		return {"flights": flights, "stones": stones, "sinks": sinks, "end": 0.0}
	var pieces := rest(levels, need)
	pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return seat_order(a) < seat_order(b))
	var calm := storeys_full(base + levels) - storeys_full(base) <= 2
	var mark := base
	var clock := LEAD + FLIGHT
	for piece in pieces:
		var value := int(piece["value"])
		var flight := {"piece": piece, "go": clock - FLIGHT, "arrive": clock, "mark": mark + 1}
		var now := clock
		for k in value:
			if mark > 0 and mark % STOREY == 0:
				var press := PRESS if calm else PRESS_FAST
				var sink := SINK if calm else SINK_FAST
				sinks.append([now + press, now + press + sink])
				now += press + sink
			mark += 1
			if value == 1:
				flight["arrive"] = now
				flight["go"] = now - FLIGHT
			else:
				now += 0.014 if value == TEN else 0.001
			stones.append({"mark": mark, "land": now + (0.0 if value == 1 else 0.2), "flight": flights.size()})
		flights.append(flight)
		clock = maxf(clock, now) + ((SINGLE_STEP if calm else SINGLE_STEP_FAST) if value == 1 else (TEN_STEP if value == TEN else 0.02))
	return {"flights": flights, "stones": stones, "sinks": sinks, "end": float(stones.back()["land"]) + REST}

## Einzelne zuerst, die Pflicht vor dem Überschuß, von links nach rechts.
static func seat_order(piece: Dictionary) -> int:
	var seat: Vector3i = piece["seat"]
	return int(piece["value"]) * 100000 + seat.z * 1000 + seat.x * 100 + seat.y

static func move_time(base: int, levels: int, need: int) -> float:
	return move(base, levels, need)["end"]

# --- Der Schacht -------------------------------------------------------------------

## So viele Stockwerke sind bei n Leveln versunken; ein volles bleibt oben, bis das nächste Level kommt.
static func storeys_full(n: int) -> int:
	return maxi(0, n - 1) / STOREY

## Winkel (Welt, 0 = Bild-oben) und Ring (0 außen, 1 innen) der Plätze eines Stockwerks in der Folge, in der sie sich füllen.
static func places() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for ring in RINGS.size():
		for i in RINGS[ring]:
			out.append(Vector2((float(i) + 0.5) / float(RINGS[ring]) * TAU, float(ring)))
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x if not is_equal_approx(a.x, b.x) else a.y < b.y)
	return out

## So dick steht Stockwerk j bei sunk versunkenen (1 = frei): je zehn volle pressen sich zu einem Pack.
static func thickness(j: int, sunk: float) -> float:
	return lerpf(1.0, 0.75 if j % 10 == 9 else 0.2, packed(j, sunk))

## Wie weit das Pack von Stockwerk j schon gepreßt ist (0 bis 1).
static func packed(j: int, sunk: float) -> float:
	return smoothstep(0.0, 1.0, sunk - 10.0 * float(j / 10 + 1))

## Die Tiefe jedes Stockwerks unter dem offenen, Index = Stockwerk; das letzte ist das offene. room = so tief reicht der Schacht.
static func depths(sunk: float, room: float, drop_max: float) -> PackedFloat32Array:
	var top := ceili(sunk - 0.0001)
	var sum := 0.0
	for j in top:
		sum += thickness(j, sunk) * clampf(sunk - float(j), 0.0, 1.0)
	var drop := clampf(room / maxf(sum, 0.1), 1.0, drop_max)
	var out := PackedFloat32Array()
	out.resize(top + 1)
	var deep := 0.0
	for j in range(top - 1, -1, -1):
		deep += thickness(j, sunk) * minf(1.0, sunk - float(j)) * drop
		out[j] = deep
	return out
