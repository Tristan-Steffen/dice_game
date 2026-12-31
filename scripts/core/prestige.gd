class_name Prestige
extends RefCounted
## Der dauerhafte Stand zwischen den Läufen samt Datei (docs/plan_aufwertungskarten_prestige.md, 1.2 bis 1.4 und 2.6).

signal changed

## Abgeschaltet, nicht gelöscht: stärker wird man im Lauf (docs/plan_charm_ausbau_laden.md, 3). Tests stellen es selbst an.
## Aus zählt nur, was der Spieler sieht (Bestwerte, Startkosten, Startsatz); das übrige bleibt unberührt in der Datei stehen.
static var ENABLED := false

const PATH := "user://prestige.cfg"
const SECTION := "prestige"
const VERSION := 2

## Auszahlung = aufgerundet(Level² / LEVEL_DIVISOR · (1 + STEP_BONUS · Stufe der Startkosten) · DEAL_BONUS^erfüllte Angebote). Ungemessen.
const LEVEL_DIVISOR := 10.0
const STEP_BONUS := 0.4
const DEAL_BONUS := 1.5
## Startkosten je Stufe.
const STEP_SCALE := 3.0
## Der allererste Lauf zahlt mindestens die billigste Aufwertung, außer er wird aufgegeben.
const FIRST_PAYOUT := 4.0

## Deckel, damit Faktoren und Punkte endlich bleiben (auch aus einer verdorbenen Datei).
const MAX_POINTS := 1.0e300
const MAX_STEP := 200
const MAX_COUNT := 1000000000

## Version 1: die sechs alten Aufwertungen mit ihrer Grenze; ihr n-ter Preis war 5 · 2,5^n, der des Projektors 50 · 10^n.
const OLD_LIMITS := {"charm_mult": 700, "charm_base": 700, "parts": 700, "materials": 700, "stamps": 5, "projector": 3}

var points := 0.0
## Upgrade-id -> Stufe.
var levels: Dictionary = {}
## Zuletzt gewählte Stufe der Startkosten.
var step := 0
## Stufe der Startkosten -> höchstes Level.
var best: Dictionary = {}
## Stufe der Startkosten -> höchstes Level eines GEWONNENEN Laufs; er steht vor jedem verlorenen.
var wins: Dictionary = {}
## Stufen der Startkosten, die die nächste freigeben (Stufe -> true): seit den Vierteln erst ein Sieg, ältere Dateien
## haben sie schon mit dem ersten Ziel.
var cleared: Dictionary = {}
var runs := 0
## Upgrade-id -> gezahlter Betrag; davon lebt die Rückgabe.
var paid: Dictionary = {}
## Wege einzelner Dinge: ItemPath-Schlüssel -> Schritt.
var paths: Dictionary = {}
## Offene und genommene Wahlen des letzten Laufs (RunChoices.roll), sein Level und seine Punkte für die Kopfzeile.
var choices: Array[Dictionary] = []
var choice_seed := 0
var remixed := false
var choice_level := 0
var choice_points := 0.0
## Zugesagte Ware des nächsten Eröffnungsladens (ItemPath-Schlüssel).
var promised: Array[String] = []
## Gewählter Startsatz (StartSet-id).
var start_set := StartSet.NORMAL
## CharmWay-id -> [Läufe, in denen sie auslag; Läufe, in denen sie gekauft wurde]. Zeigt, ob eine Richtung immer gewinnt.
var way_stats: Dictionary = {}

## Was ohne Prestige zu sehen ist; nur das löscht dann „Fortschritt löschen“.
const SHOWN_FIELDS: Array[String] = ["best", "wins", "cleared", "runs", "step", "start_set", "way_stats"]

## Zurück auf den Stand des allerersten Starts; ohne Prestige bleibt sein verborgener Stand, denn die Rückfrage nennt ihn nicht.
func wipe() -> void:
	var blank := Prestige.new()
	for property in get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and (ENABLED or property["name"] in SHOWN_FIELDS):
			set(property["name"], blank.get(property["name"]))
	changed.emit()

# --- Wahlen nach dem Lauf -----------------------------------------------------------

func choices_open() -> int:
	return choices.filter(func(choice: Dictionary) -> bool: return int(choice["done"]) < 0).size() if ENABLED else 0

## Index der Wahl, die dran ist (-1 = keine).
func current_choice() -> int:
	if not ENABLED:
		return -1
	for i in choices.size():
		if int(choices[i]["done"]) < 0:
			return i
	return -1

## Nimmt Karte card der offenen Wahl; false = ungültig, nichts gebucht. Der erste Ausbau sagt das Ding dem nächsten Laden zu.
func take_choice(card: int) -> bool:
	var at := current_choice()
	if at < 0 or card < 0 or card >= (choices[at]["cards"] as Array).size():
		return false
	var taken: Dictionary = choices[at]["cards"][card]
	var key: String = taken["key"]
	paths[key] = int(taken["to"])
	if int(taken["from"]) == 0 and not promised.has(key):
		promised.append(key)
	choices[at]["done"] = card
	changed.emit()
	return true

## Einmal je Lauf, und nur wenn es etwas Neues gäbe.
func can_remix() -> bool:
	var at := current_choice()
	return not remixed and at >= 0 and not (choices[at]["spare"] as Array).is_empty()

func remix_choice() -> bool:
	if not can_remix():
		return false
	var choice := choices[current_choice()]
	choice["cards"] = choice["spare"]
	choice["spare"] = []
	remixed = true
	changed.emit()
	return true

## Die Zusage ist mit der ersten Etappe eingelöst; true = es gab eine.
func redeem_promises() -> bool:
	if promised.is_empty() or not ENABLED:
		return false
	promised.clear()
	changed.emit()
	return true

func choose_start_set(id: String) -> bool:
	if not start_sets_open() or not StartSet.CATALOG.has(id):
		return false
	start_set = id
	changed.emit()
	return true

## Mit Prestige ist die Wahl des Startsatzes eine Aufwertung, ohne steht sie jedem frei.
func start_sets_open() -> bool:
	return not ENABLED or level_of(Upgrade.START_SET) > 0

## Würfelt die Wahlen eines gebuchten Laufs. Offene alte bleiben vorn, ihre Karten liegen nicht noch einmal aus.
## Jede trägt die Marke, die sie brachte (mark; -1 = aus einer Datei von früher).
func _roll_choices(run: GameRun, marks: Array[int]) -> int:
	var open: Array[Dictionary] = choices.filter(func(choice: Dictionary) -> bool: return int(choice["done"]) < 0)
	var taken: Array[String] = []
	for choice in open:
		for card: Dictionary in choice["cards"] + choice["spare"]:
			taken.append(card["key"])
	choice_seed = randi()
	remixed = false
	var rng := RandomNumberGenerator.new()
	rng.seed = choice_seed
	var fresh := RunChoices.roll(run, paths, marks.size(), rng, taken)
	for i in fresh.size():
		fresh[i]["mark"] = marks[i]
	choices = open + fresh
	return fresh.size()

# --- Aufwertungen -------------------------------------------------------------------

func level_of(id: String) -> int:
	return int(levels.get(id, 0))

func can_buy(id: String) -> bool:
	var price := Upgrade.price(id, level_of(id))
	return ENABLED and price >= 0.0 and points >= price and Upgrade.needs(id).all(func(need: String) -> bool:
		return level_of(need) >= Upgrade.max_level(need))

func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var price := Upgrade.price(id, level_of(id))
	points -= price
	paid[id] = float(paid.get(id, 0.0)) + price
	levels[id] = level_of(id) + 1
	changed.emit()
	return true

## Gibt zurück, was wirklich gezahlt wurde, nicht was es heute kostete; liefert die Summe.
func refund_all() -> float:
	var sum := 0.0
	if not ENABLED:
		return sum
	for id: String in paid:
		sum += float(paid[id])
	paid.clear()
	levels.clear()
	start_set = StartSet.NORMAL
	points = minf(points + sum, MAX_POINTS)
	changed.emit()
	return sum

# --- Startkosten --------------------------------------------------------------------

## Höchste wählbare Stufe: die nächste nach der höchsten freigebenden.
func open_steps() -> int:
	var top := 0
	for key: int in cleared:
		top = maxi(top, key + 1)
	return mini(top, MAX_STEP)

func choose_step(value: int) -> bool:
	if value < 0 or value > open_steps():
		return false
	step = value
	changed.emit()
	return true

static func start_scale(cost_step: int) -> float:
	return pow(STEP_SCALE, clampi(cost_step, 0, MAX_STEP))

static func step_bonus(cost_step: int) -> float:
	return 1.0 + STEP_BONUS * clampi(cost_step, 0, MAX_STEP)

static func deal_bonus(deals: int) -> float:
	return minf(pow(DEAL_BONUS, maxi(0, deals)), MAX_POINTS)

# --- Auszahlung ---------------------------------------------------------------------

static func payout(level: int, cost_step: int, deals: int) -> float:
	var raw := level_worth(level) * step_bonus(cost_step) * deal_bonus(deals)
	# 10 × 1,4 ist genau 14: ohne den Abzug höbe die Rundung es auf 15.
	return minf(ceilf(raw * (1.0 - 1.0e-12)), MAX_POINTS)

static func level_worth(level: int) -> float:
	return pow(maxi(0, level), 2.0) / LEVEL_DIVISOR

static func level_of_run(run: GameRun) -> int:
	return run.run_level() if run != null else 0

## Der Bestwert einer Stufe: {level, won}.
func record_of(cost_step: int) -> Dictionary:
	return {"level": int(wins.get(cost_step, best.get(cost_step, 0))), "won": wins.has(cost_step)}

## Alle Bestwerte: Stufe -> {level, won}.
func records() -> Dictionary:
	var out := {}
	for key: int in best:
		out[key] = record_of(key)
	return out

static func reached_first_goal(run: GameRun) -> bool:
	return run != null and run.stages_won >= Stage.STAGES_PER_GOAL

## Was der Lauf jetzt zahlte: aufgegeben vor dem ersten geschafften Viertel nichts. Den Mindestbetrag des allerersten Laufs kennt nur book_run.
static func worth_of(run: GameRun, given_up: bool) -> float:
	if not ENABLED or run == null or (given_up and not reached_first_goal(run)):
		return 0.0
	return payout(level_of_run(run), run.cost_step, run.prestige_deals)

## Bucht das Ende des Laufs genau einmal, samt seinen Wahlen; {} = schon gebucht oder kein Lauf. Der Beleg überlebt den Lauf:
## step_best und step_won sind der Bestwert der Stufe nach ihm, quarters die Level je geschafftem Viertel, ways seine Ausbauten (jeder einmal).
func book_run(run: GameRun, given_up: bool) -> Dictionary:
	if run == null or run.prestige_paid:
		return {}
	run.prestige_paid = true
	var level := level_of_run(run)
	var won := run.run_won()
	var before := record_of(run.cost_step)
	var record: bool = level > int(before["level"]) if won == bool(before["won"]) else won
	best[run.cost_step] = maxi(level, int(best.get(run.cost_step, 0)))
	if won:
		wins[run.cost_step] = maxi(level, int(wins.get(run.cost_step, 0)))
		cleared[run.cost_step] = true
	if best[run.cost_step] == 0:
		best.erase(run.cost_step)
	var ways := _count_ways(run)
	var out := {"level": level, "step": run.cost_step, "best": record, "step_best": int(record_of(run.cost_step)["level"]), "step_won": wins.has(run.cost_step),
		"given_up": given_up, "won": won, "quarters": run.quarter_levels.duplicate(), "run_goal": run.run_goal(), "ways": ways, "total": 0.0, "choices": 0}
	if ENABLED:
		out.merge(_pay_run(run, given_up, level), true)
	runs += 1
	changed.emit()
	return out

## Punkte und Wahlen eines gebuchten Laufs.
func _pay_run(run: GameRun, given_up: bool, level: int) -> Dictionary:
	var total := worth_of(run, given_up)
	var first := runs == 0 and not given_up and total < FIRST_PAYOUT
	if first:
		total = FIRST_PAYOUT
	var nothing := given_up and not reached_first_goal(run)
	var marks: Array[int] = []
	if not nothing:
		marks = RunChoices.earned(level, runs == 0)
	var rolled := _roll_choices(run, marks)
	choice_level = level
	choice_points = total
	points = minf(points + total, MAX_POINTS)
	return {"deals": run.prestige_deals, "base": level_worth(level), "step_bonus": step_bonus(run.cost_step),
		"deal_bonus": deal_bonus(run.prestige_deals), "total": total, "first": first, "choices": rolled}

## Zählt je Richtung den Lauf einmal; liefert die gekauften ohne Doppelte.
func _count_ways(run: GameRun) -> Array[String]:
	var bought: Array[String] = []
	for way in run.ways_bought:
		if CharmWay.CATALOG.has(way) and not bought.has(way):
			bought.append(way)
	for way: String in CharmWay.CATALOG:
		if run.ways_seen.has(way) or bought.has(way):
			var stat: Array = way_stats.get(way, [0, 0])
			way_stats[way] = [int(stat[0]) + int(run.ways_seen.has(way)), int(stat[1]) + int(bought.has(way))]
	return bought

# --- Datei --------------------------------------------------------------------------

enum FileState { MISSING, BROKEN, LOCKED, NEWER, GOOD }

## Die Datei, sonst die Sicherung, sonst ein leerer Stand. Eine kaputte Datei wird beiseite gelegt.
static func load_saved(path := PATH) -> Prestige:
	var out := Prestige.new()
	for candidate: String in [path, _beside(path, "bak")]:
		var config := ConfigFile.new()
		match _open(config, candidate):
			FileState.GOOD, FileState.NEWER:
				out._read(config)
				return out
			FileState.BROKEN:
				_set_aside(candidate, path)
	return out

## Schreibt daneben, prüft es und tauscht erst dann. false = nicht gespeichert, die alte Datei steht noch.
## Die Datei einer neueren Fassung bleibt unberührt: dann speichert diese hier nicht.
func save(path := PATH) -> bool:
	var tmp := _beside(path, "tmp")
	var bak := _beside(path, "bak")
	var state := _open(ConfigFile.new(), path)
	if state == FileState.NEWER or state == FileState.LOCKED or _open(ConfigFile.new(), bak) == FileState.NEWER:
		return false
	if _config().save(tmp) != OK or _open(ConfigFile.new(), tmp) != FileState.GOOD:
		return false
	# Kaputtes darf die gute Sicherung nicht verdrängen.
	if state == FileState.BROKEN and not _set_aside(path, path):
		return false
	if state == FileState.GOOD and DirAccess.rename_absolute(path, bak) != OK:
		return false
	if DirAccess.rename_absolute(tmp, path) != OK:
		if state == FileState.GOOD:
			DirAccess.rename_absolute(bak, path)
		return false
	return true

static func _beside(path: String, extension: String) -> String:
	return path.get_basename() + "." + extension

static func _open(config: ConfigFile, path: String) -> FileState:
	if not FileAccess.file_exists(path):
		return FileState.MISSING
	if FileAccess.open(path, FileAccess.READ) == null:
		return FileState.LOCKED
	if config.load(path) != OK:
		return FileState.BROKEN
	var version := _number(config.get_value(SECTION, "version", 0), MAX_COUNT)
	if version > VERSION:
		return FileState.NEWER
	# runs steht als Letztes: fehlt es, ist die Datei abgeschnitten.
	return FileState.GOOD if version >= 1.0 and config.has_section_key(SECTION, "runs") else FileState.BROKEN

## Legt source als .defekt neben path; ein schon belegter Name wird nie überschrieben.
static func _set_aside(source: String, path: String) -> bool:
	var target := _beside(path, "defekt")
	var n := 2
	while FileAccess.file_exists(target):
		target = _beside(path, "defekt%d" % n)
		n += 1
	return DirAccess.rename_absolute(source, target) == OK

func _config() -> ConfigFile:
	var config := ConfigFile.new()
	config.set_value(SECTION, "version", VERSION)
	config.set_value(SECTION, "points", points)
	config.set_value(SECTION, "levels", levels)
	config.set_value(SECTION, "paid", paid)
	config.set_value(SECTION, "paths", paths)
	config.set_value(SECTION, "choices", choices)
	config.set_value(SECTION, "choice_seed", choice_seed)
	config.set_value(SECTION, "remixed", remixed)
	config.set_value(SECTION, "choice_level", choice_level)
	config.set_value(SECTION, "choice_points", choice_points)
	config.set_value(SECTION, "promised", promised)
	config.set_value(SECTION, "start_set", start_set)
	config.set_value(SECTION, "step", step)
	config.set_value(SECTION, "best", best)
	config.set_value(SECTION, "wins", wins)
	config.set_value(SECTION, "cleared", cleared.keys())
	config.set_value(SECTION, "way_stats", way_stats)
	config.set_value(SECTION, "runs", runs)
	return config

func _read(config: ConfigFile) -> void:
	points = _number(config.get_value(SECTION, "points", 0.0), MAX_POINTS)
	runs = int(_number(config.get_value(SECTION, "runs", 0), MAX_COUNT))
	if int(_number(config.get_value(SECTION, "version", 0), MAX_COUNT)) == 1:
		points = minf(points + _old_worth(_dictionary(config, "levels")), MAX_POINTS)
	else:
		_read_upgrades(config)
		_read_choices(config)
	var saved: Variant = config.get_value(SECTION, "best", {})
	if saved is Dictionary:
		for key: Variant in saved:
			var level := int(_number(saved[key], MAX_COUNT))
			if _is_step(key) and level > 0:
				best[int(key)] = level
	var won := _dictionary(config, "wins")
	for key: Variant in won:
		var level := int(_number(won[key], MAX_COUNT))
		if _is_step(key) and level > 0:
			wins[int(key)] = level
	saved = config.get_value(SECTION, "cleared", [])
	if saved is Array:
		for key: Variant in saved:
			if _is_step(key):
				cleared[int(key)] = true
	step = mini(int(_number(config.get_value(SECTION, "step", 0), MAX_STEP)), open_steps())
	var stats := _dictionary(config, "way_stats")
	for way: String in CharmWay.CATALOG:
		var pair := _array(stats.get(way))
		if pair.size() == 2 and _number(pair[0], MAX_COUNT) + _number(pair[1], MAX_COUNT) > 0.0:
			way_stats[way] = [int(_number(pair[0], MAX_COUNT)), int(_number(pair[1], MAX_COUNT))]

## Was die Aufwertungen einer Datei von Version 1 gekostet haben.
static func _old_worth(old: Dictionary) -> float:
	var sum := 0.0
	for id: String in OLD_LIMITS:
		for n in int(_number(old.get(id), OLD_LIMITS[id])):
			sum += 50.0 * pow(10.0, n) if id == Upgrade.PROJECTOR else floorf(5.0 * pow(2.5, n))
	return sum

func _read_upgrades(config: ConfigFile) -> void:
	var saved := _dictionary(config, "levels")
	var amounts := _dictionary(config, "paid")
	for id in Upgrade.ids():
		var level := int(_number(saved.get(id), Upgrade.max_level(id)))
		if level <= 0:
			continue
		levels[id] = level
		paid[id] = _number(amounts.get(id), MAX_POINTS)
	var chosen: Variant = config.get_value(SECTION, "start_set", StartSet.NORMAL)
	if chosen is String and StartSet.CATALOG.has(chosen) and start_sets_open():
		start_set = chosen

func _read_choices(config: ConfigFile) -> void:
	var saved := _dictionary(config, "paths")
	for key in ItemPath.keys():
		var done := int(_number(saved.get(key), ItemPath.last(key)))
		if done > 0:
			paths[key] = done
	for key: Variant in _array(config.get_value(SECTION, "promised", [])):
		if key is String and ItemPath.has(key) and not promised.has(key):
			promised.append(key)
	for entry: Variant in _array(config.get_value(SECTION, "choices", [])):
		var choice := _checked_choice(entry)
		if not choice.is_empty():
			choices.append(choice)
	choice_seed = int(_number(config.get_value(SECTION, "choice_seed", 0), 0xFFFFFFFF))
	var mixed: Variant = config.get_value(SECTION, "remixed", false)
	remixed = mixed is bool and mixed
	choice_level = int(_number(config.get_value(SECTION, "choice_level", 0), MAX_COUNT))
	choice_points = _number(config.get_value(SECTION, "choice_points", 0.0), MAX_POINTS)

## {} = unbrauchbar. Offene Karten zeigen immer den Schritt nach dem heutigen Stand.
func _checked_choice(entry: Variant) -> Dictionary:
	if not entry is Dictionary or not entry.get("done") is int:
		return {}
	var raw := _array(entry.get("cards"))
	var taken: int = entry["done"]
	if taken < -1 or taken >= raw.size():
		return {}
	var done := taken
	var cards: Array[Dictionary] = []
	for i in raw.size():
		var card := _checked_card(raw[i], taken < 0)
		if not card.is_empty():
			cards.append(card)
		elif i == taken:
			return {}
		elif i < taken:
			done -= 1
	var spare: Array[Dictionary] = []
	for value: Variant in _array(entry.get("spare")):
		var card := _checked_card(value, true)
		if taken < 0 and not card.is_empty():
			spare.append(card)
	var mark: int = entry["mark"] if entry.get("mark") is int else -1
	return {"cards": cards, "done": done, "spare": spare, "mark": mark} if not cards.is_empty() else {}

func _checked_card(value: Variant, open: bool) -> Dictionary:
	if not value is Dictionary or not value.get("key") is String or not ItemPath.has(value["key"]) \
			or not value.get("role") in [RunChoices.CARRIER, RunChoices.HELPER, RunChoices.NEWCOMER]:
		return {}
	var key: String = value["key"]
	var last := ItemPath.last(key)
	var from := ItemPath.step_in(paths, key) if open else int(_number(value.get("from"), last))
	var to := ItemPath.next_step(key, from) if open else int(_number(value.get("to"), last))
	if to <= from:
		return {}
	return {"key": key, "role": value["role"], "hands": int(_number(value.get("hands"), MAX_COUNT)),
		"share": _number(value.get("share"), 1.0), "from": from, "to": to}

static func _dictionary(config: ConfigFile, key: String) -> Dictionary:
	var value: Variant = config.get_value(SECTION, key, {})
	return value if value is Dictionary else {}

static func _array(value: Variant) -> Array:
	return value if value is Array else []

static func _is_step(key: Variant) -> bool:
	return key is int and key >= 0 and key <= MAX_STEP

## Eine gelesene Zahl zwischen 0 und most; alles andere (fremder Typ, NaN, negativ) ist 0.
static func _number(value: Variant, most: float) -> float:
	if not (value is int or value is float) or is_nan(float(value)):
		return 0.0
	return clampf(float(value), 0.0, most)
