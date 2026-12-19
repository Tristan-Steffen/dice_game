class_name ExpansionRig
extends RefCounted
## Die Regeln der Expansions und ihrer Patches als reine Logik (Plan
## docs/plan_apparate_und_topf.md, Abschnitte 2 und 4). Kennt GameRun nicht: Fakten
## kommen als Parameter. Gleiche Patches addieren sich, nur die Rekursions-Chancen
## schließen die Lücke multiplikativ.
##
## Schritt aus hand_steps: {expansion, patch, base, mult, x} — base/mult additiv, x ist ein
## Krit auf den Mult (1.0 = keiner). Schritt aus final_steps: x multipliziert die ganze Hand.

const MAX_OWNED := 2
const OFFER_COUNT := 2
## Harte Sicherung jeder Zufallskette; im Spiel nie erreicht.
const FUSE := 500

const FUMBLE_LOSS := 0.5
const UNDO_FUMBLE_LOSS := 1.0
## Kristall-Verlust je Fumble ohne bzw. mit Backup; ohne Backup fällt der Faktor um 1,0 (zwei halbe Schritte).
const FUMBLE_POT_LOSS := 0.5
const BACKUP_POT_LOSS := 0.25
const FUMBLE_KEEP_LOSS := 2
const CREDIT_BASE := 50
const FORGIVE_RATE := 20.0
const ABSOLUTE_CAP := 3
const SHADER_MULT := 0.5
const SHADER_BASE := 4.0
const GLOBAL_SHARE := 0.25
const MONO_FACTOR := 2.0
const MISS_SHARE := 0.5
const AUTOPILOT_FACTOR := 25.0
const ENSEMBLE_FACTOR := 2.0
const ENSEMBLE_CALLS := 3
const RECURSION_CHANCE := 0.2
const BINARY_TREE_CHANCE := 0.3
const LOOP_EVERY := 10
const VERSION_FULL := 100.0

## Prognose: Faktor eines Treffers nach Rang der Ansage.
const CALL_FACTORS := {
	DiceScoring.TWO_KIND: 2.0, DiceScoring.TWO_PAIR: 2.0, DiceScoring.THREE_KIND: 2.0,
	DiceScoring.SMALL_STRAIGHT: 3.0, DiceScoring.FOUR_KIND: 3.0, DiceScoring.FULL_HOUSE: 3.0,
	DiceScoring.THREE_PAIRS: 3.0, DiceScoring.DOUBLE_THREE_KIND: 3.0,
	DiceScoring.FOUR_KIND_AND_PAIR: 5.0, DiceScoring.LARGE_STRAIGHT: 5.0, DiceScoring.FIVE_KIND: 5.0,
	DiceScoring.SIX_KIND: 5.0,
}
## Autopilot sagt nie unter der Kleinen Straße an; Gewichte nach Erreichbarkeit.
const AUTOPILOT_WEIGHTS := {
	DiceScoring.SMALL_STRAIGHT: 6.0, DiceScoring.FULL_HOUSE: 5.0, DiceScoring.FOUR_KIND: 4.0,
	DiceScoring.THREE_PAIRS: 3.0, DiceScoring.DOUBLE_THREE_KIND: 3.0, DiceScoring.FOUR_KIND_AND_PAIR: 2.0,
	DiceScoring.LARGE_STRAIGHT: 2.0, DiceScoring.FIVE_KIND: 1.0, DiceScoring.SIX_KIND: 0.5,
}
const AUTOPILOT_BLOCKS := 8

var owned: Array[Expansion] = []

# --- Lauf ---
var version_charge := 0.0
var debt_streak := 0
var energy_carry := 0.0
var hit_streak := 0
var training_rounds := 0
var loop_count := 0
var mono_key := ""
# --- Etappe ---
var wrap_used := false
# --- Runde ---
var base_rollback_spent := false
var round_rollbacks := 0
var calls: Array[String] = []
var autopilot_calls: Array[String] = []
var ensemble_used: Array[String] = []
var round_hit := false
## Bootloader: {key, base, mult, index} je weitergebender Hand.
var boot_sources: Array[Dictionary] = []
var boot_hands := 0
var memo_longest := 0
var burned: Dictionary = {}
# --- Hand ---
## Hot-Swap-Guthaben der Hand: {base, mult, crits: Array[float]}.
var carry: Dictionary = _empty_carry()
var swap_count := 0
var swap_paid := false
var undo_used := false
var crash_mult := 0.0
var diff_base := 0.0

static func _empty_carry() -> Dictionary:
	return {"base": 0.0, "mult": 0.0, "crits": []}

# ============================================================ Bestand

func is_empty() -> bool:
	return owned.is_empty()

func has(expansion_id: String) -> bool:
	return get_expansion(expansion_id) != null

func get_expansion(expansion_id: String) -> Expansion:
	for e in owned:
		if e.id == expansion_id:
			return e
	return null

func owned_ids() -> Array[String]:
	var out: Array[String] = []
	for e in owned:
		out.append(e.id)
	return out

## Summe aller Exemplare eines Patches.
func sum(patch_id: String) -> float:
	var total := 0.0
	for e in owned:
		for p in e.slots:
			if p != null and p.id == patch_id:
				total += p.value
	return total

func copies(patch_id: String) -> int:
	var n := 0
	for e in owned:
		n += e.count(patch_id)
	return n

## Steckt diese Firmware?
func firmware(firmware_id: String) -> bool:
	for e in owned:
		var fw := e.firmware()
		if fw != null and fw.id == firmware_id:
			return true
	return false

func add(expansion_id: String) -> Expansion:
	if owned.size() >= MAX_OWNED or has(expansion_id):
		return null
	var e := Expansion.make(expansion_id)
	if e != null:
		owned.append(e)
	return e

## "" = erlaubt. slot −1 = erster freier Platz.
func install_error(patch: Patch, slot := -1) -> String:
	if patch == null:
		return "Kein Patch."
	var e := get_expansion(patch.expansion)
	if e == null:
		return "%s fehlt." % Expansion.name_of(patch.expansion)
	if slot < -1 or slot >= Expansion.SLOTS:
		return "Kein solcher Platz."
	var target := slot if slot >= 0 else e.free_slot()
	if target < 0:
		return "Alle Plätze belegt: wähle den Patch, der weicht."
	if patch.is_firmware:
		var fw := e.firmware()
		if fw != null and e.slots[target] != fw:
			return "Schon eine Firmware."
	return ""

## Steckt den Patch und gibt den verdrängten zurück (null bei leerem Platz oder Fehler).
func install(patch: Patch, slot := -1) -> Patch:
	if install_error(patch, slot) != "":
		return null
	var e := get_expansion(patch.expansion)
	var target := slot if slot >= 0 else e.free_slot()
	var old: Patch = e.slots[target]
	e.slots[target] = patch
	if old != null and old.is_firmware:
		_firmware_removed(old.id)
	if patch.is_firmware:
		_firmware_added(patch.id)
	return old

func _firmware_added(fw_id: String) -> void:
	match fw_id:
		Patch.MONOCHROME:
			mono_key = ""

func _firmware_removed(fw_id: String) -> void:
	match fw_id:
		Patch.MONOCHROME:
			mono_key = ""

## Liegt der Patch noch aus (keine steckende Firmware schafft ihn ab)?
func patch_offerable(patch_id: String) -> bool:
	for e in owned:
		var fw := e.firmware()
		if fw != null and Patch.abolished_by(fw.id).has(patch_id):
			return false
	return true

## Steckende Patches, die diese Firmware abschaffen würde (die Wahl sagt es vorher an).
func firmware_conflicts(firmware_id: String) -> Array[String]:
	var out: Array[String] = []
	for patch_id in Patch.abolished_by(firmware_id):
		if copies(patch_id) > 0:
			out.append(patch_id)
	return out

## Darf die Expansion nach dem Boss ausliegen? facts {materials, runes, retriggers}: Anzahlen im Besitz.
func expansion_offerable(expansion_id: String, facts: Dictionary = {}) -> bool:
	if has(expansion_id) or not Expansion.IDS.has(expansion_id):
		return false
	match expansion_id:
		Expansion.SHADER:
			return int(facts.get("materials", 0)) > 0
		Expansion.RUNTIME:
			return int(facts.get("runes", 0)) > 0
		Expansion.RECURSION:
			return int(facts.get("retriggers", 0)) > 0 or has(Expansion.HOT_SWAP)
	return true

func offers(facts: Dictionary = {}, rng: RandomNumberGenerator = null) -> Array[String]:
	var out: Array[String] = []
	if owned.size() >= MAX_OWNED:
		return out
	var pool: Array[String] = []
	for key in Expansion.IDS:
		if expansion_offerable(key, facts):
			pool.append(key)
	rng = _rng(rng)
	while not pool.is_empty() and out.size() < OFFER_COUNT:
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out

## Patch-Feld: jeder Platz würfelt für sich, nie zweimal dasselbe Paar aus Patch und Seltenheit.
func roll_patches(count: int, rng: RandomNumberGenerator = null) -> Array[Patch]:
	var out: Array[Patch] = []
	if owned.is_empty():
		return out
	rng = _rng(rng)
	var seen: Array[String] = []
	for i in count:
		for attempt in FUSE:
			var p := _roll_patch(rng)
			if p == null:
				break
			var pair := "%s:%d" % [p.id, p.rarity]
			if seen.has(pair):
				continue
			seen.append(pair)
			out.append(p)
			break
	return out

## Firmware-Wahl (Boss 4): je Expansion ohne Firmware ihre Firmware, verschieden.
func roll_firmware(count: int, rng: RandomNumberGenerator = null) -> Array[Patch]:
	var pool := _firmware_pool()
	var out: Array[Patch] = []
	rng = _rng(rng)
	while not pool.is_empty() and out.size() < count:
		out.append(Patch.make(pool.pop_at(rng.randi_range(0, pool.size() - 1))))
	return out

## Patch-Wahl nach dem Boss ohne neue Expansion: ab min_rarity, ohne Firmware, nie zweimal dasselbe Paar.
func roll_boss_patches(count: int, min_rarity: int, rng: RandomNumberGenerator = null) -> Array[Patch]:
	var out: Array[Patch] = []
	var ids: Array[String] = []
	for e in owned:
		ids.append_array(_offerable_ids(e.id))
	if ids.is_empty():
		return out
	rng = _rng(rng)
	var chances: Dictionary = {}
	for tier in range(min_rarity, Patch.Rarity.LEGENDARY + 1):
		chances[str(tier)] = int(Patch.OFFER_CHANCES[tier])
	var seen: Array[String] = []
	for i in count:
		for attempt in FUSE:
			var p := Patch.make(ids[rng.randi_range(0, ids.size() - 1)], int(_weighted_key(chances, rng)))
			var pair := "%s:%d" % [p.id, p.rarity]
			if seen.has(pair):
				continue
			seen.append(pair)
			out.append(p)
			break
	return out

func _firmware_pool() -> Array[String]:
	var out: Array[String] = []
	for e in owned:
		if e.firmware() == null:
			out.append_array(Patch.firmware_for(e.id))
	return out

func _roll_patch(rng: RandomNumberGenerator) -> Patch:
	var chances: Array = Patch.OFFER_CHANCES.duplicate()
	var fw_pool := _firmware_pool()
	if fw_pool.is_empty():
		chances[chances.size() - 1] = 0
	var total := 0
	for c in chances:
		total += int(c)
	var roll := rng.randi_range(0, total - 1)
	var tier := 0
	while roll >= int(chances[tier]):
		roll -= int(chances[tier])
		tier += 1
	if tier == chances.size() - 1:
		return Patch.make(fw_pool[rng.randi_range(0, fw_pool.size() - 1)])
	var exps: Array[Expansion] = []
	for e in owned:
		if not _offerable_ids(e.id).is_empty():
			exps.append(e)
	if exps.is_empty():
		return null
	var ids := _offerable_ids(exps[rng.randi_range(0, exps.size() - 1)].id)
	return Patch.make(ids[rng.randi_range(0, ids.size() - 1)], tier)

func _offerable_ids(expansion_id: String) -> Array[String]:
	var out: Array[String] = []
	for patch_id in Patch.ids_for(expansion_id):
		if patch_offerable(patch_id):
			out.append(patch_id)
	return out

# ============================================================ Runde, Hand, Etappe

## Rundenbeginn (bei Annahme der Runde). facts {money, pot_filled}.
## forgiven = erlassene Dollar, money = Geld OBENDRAUF (Überschuß über 100 %, Absolutwert-Zins);
## das Konto ändert sich um forgiven + money. pot_growth = Anteil, um den die Kristalle im Topf wachsen.
func begin_round(facts: Dictionary = {}, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {"forgiven": 0, "money": 0, "energy": 0, "pot_growth": 0.0}
	base_rollback_spent = false
	round_rollbacks = 0
	calls.clear()
	autopilot_calls.clear()
	ensemble_used.clear()
	round_hit = false
	boot_sources.clear()
	boot_hands = 0
	memo_longest = 0
	burned.clear()
	begin_hand()
	if owned.is_empty():
		return out
	var money := int(facts.get("money", 0))
	if has(Expansion.OVERFLOW):
		var rate := forgive_rate()
		if money < 0:
			debt_streak += 1
			var debt := -money
			var forgiven := mini(debt, ceili(debt * rate - 0.000001))
			out["forgiven"] = forgiven
			out["money"] = floori(debt * maxf(rate - 1.0, 0.0) + 0.000001)
			energy_carry += forgiven * sum(Patch.REBOOKING) / 100.0
			var energy := floori(energy_carry + 0.000001)
			energy_carry = maxf(0.0, energy_carry - energy)
			out["energy"] = energy
		else:
			debt_streak = 0
			if money > 0 and firmware(Patch.ABSOLUTE):
				out["money"] = floori(mini(money, ABSOLUTE_CAP * credit_limit()) * rate + 0.000001)
	if has(Expansion.BACKUP) and bool(facts.get("pot_filled", false)):
		out["pot_growth"] = sum(Patch.ARCHIVE) / 100.0
	if has(Expansion.ROLLBACK):
		version_charge += sum(Patch.VERSIONING)
	if has(Expansion.PROGNOSE) and firmware(Patch.AUTOPILOT):
		rng = _rng(rng)
		for i in AUTOPILOT_BLOCKS:
			autopilot_calls.append(_weighted_key(AUTOPILOT_WEIGHTS, rng))
	return out

## Rundenende. Je Eintrag {patch, money}.
func end_round() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if owned.is_empty():
		return out
	if has(Expansion.ROLLBACK) and round_rollbacks == 0:
		_pay(out, Patch.CLEAN_RUN, sum(Patch.CLEAN_RUN))
	if has(Expansion.PROGNOSE) and round_hit:
		training_rounds += 1
		round_hit = false
	return out

func _pay(out: Array[Dictionary], patch_id: String, amount: float) -> void:
	var money := floori(amount + 0.000001)
	if money > 0:
		out.append({"patch": patch_id, "money": money})

## Vor jedem ersten Wurf eines Blocks (auch nach einem Fumble).
func begin_hand() -> void:
	carry = _empty_carry()
	swap_count = 0
	swap_paid = false
	undo_used = false
	crash_mult = 0.0
	diff_base = 0.0

## Neue Etappe = nach einem Boss-Sieg. Live-System leert dort den Topf (pot_clears_on_leg).
func new_leg() -> void:
	wrap_used = false

## Zustand der Hand für Rollback und Undo (Hot-Swap-Guthaben, Warteschlange, Einbrennen).
func snapshot() -> Dictionary:
	return {"carry": carry.duplicate(true), "swap_count": swap_count, "swap_paid": swap_paid,
		"burned": burned.duplicate()}

func restore(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	carry = snap["carry"].duplicate(true)
	swap_count = snap["swap_count"]
	swap_paid = snap["swap_paid"]
	burned = snap["burned"].duplicate()

# ============================================================ Ansage (Prognose, Monochrom)

## Wie viele Kombinationen der Spieler zu Rundenbeginn ansagt: 0, 1 oder 3.
func call_needed() -> int:
	if not has(Expansion.PROGNOSE) or firmware(Patch.AUTOPILOT):
		return 0
	return ENSEMBLE_CALLS if firmware(Patch.ENSEMBLE) else 1

## Fehlt die Ansage noch (sperrt den ersten Wurf)?
func call_pending() -> bool:
	return calls.size() < call_needed()

func set_calls(keys: Array) -> bool:
	var need := call_needed()
	if need == 0 or keys.size() != need:
		return false
	var typed: Array[String] = []
	for k in keys:
		if not CALL_FACTORS.has(k) or typed.has(k):
			return false
		typed.append(k)
	calls = typed
	return true

## Ansage des Autopiloten für Block block ("" ohne Autopilot).
func autopilot_call(block: int) -> String:
	if autopilot_calls.is_empty():
		return ""
	return autopilot_calls[posmod(block, autopilot_calls.size())]

func mono_needed() -> bool:
	return firmware(Patch.MONOCHROME) and mono_key == ""

func set_mono(key: String) -> bool:
	if not firmware(Patch.MONOCHROME) or not CALL_FACTORS.has(key):
		return false
	mono_key = key
	return true

static func call_factor(key: String) -> float:
	return CALL_FACTORS.get(key, 1.0)

## Steht a in der Rangfolge über b?
static func ranks_above(a: String, b: String) -> bool:
	var ia := DiceScoring.HAND_PRIORITY.find(a)
	var ib := DiceScoring.HAND_PRIORITY.find(b)
	return ia >= 0 and ib >= 0 and ia < ib

## Ausgang einer Hand gegen die Ansage: {active, hit, x, call}.
func call_outcome(key: String, block := 0) -> Dictionary:
	var out := {"active": false, "hit": false, "x": 1.0, "call": ""}
	if not has(Expansion.PROGNOSE):
		return out
	out["active"] = true
	var model := sum(Patch.MODEL_SIZE)
	if firmware(Patch.AUTOPILOT):
		var call := autopilot_call(block)
		out["call"] = call
		if call == "":
			out["active"] = false
		elif key == call:
			out["hit"] = true
			out["x"] = AUTOPILOT_FACTOR + model
		elif ranks_above(key, call):
			out["x"] = 1.0 + sum(Patch.OVERSHOOT) / 100.0
		return out
	if firmware(Patch.ENSEMBLE):
		if calls.has(key) and not ensemble_used.has(key):
			out["hit"] = true
			out["call"] = key
			out["x"] = ENSEMBLE_FACTOR * (call_factor(key) + model)
		else:
			out["x"] = 0.0
		return out
	if calls.is_empty():
		out["active"] = false
		return out
	var called: String = calls[0]
	out["call"] = called
	if key == called:
		out["hit"] = true
		out["x"] = call_factor(called) + model
	else:
		var share := MISS_SHARE + sum(Patch.FAULT_TOLERANCE) / 100.0
		if ranks_above(key, called):
			share += sum(Patch.OVERSHOOT) / 100.0
		out["x"] = share
	return out

# ============================================================ Fumble, Rollback, Undo, Topf

## Anteil der Rundenpunkte, den ein echter Fumble kostet (Undo 100 %, sonst 50 %; Fallback, Puffer).
func fumble_loss() -> float:
	var base := UNDO_FUMBLE_LOSS if firmware(Patch.UNDO) else FUMBLE_LOSS
	return clampf(base - (sum(Patch.FALLBACK) + sum(Patch.BUFFER)) / 100.0, 0.0, 1.0)

## Ladestand der Versionierung in Prozent.
func version_percent() -> float:
	return version_charge

func rollback_ready() -> bool:
	if not has(Expansion.ROLLBACK):
		return false
	return not base_rollback_spent or version_charge >= VERSION_FULL - 0.000001

## Rollt den Fumble zurück. Aufrufer stellt vorher restore(snapshot) her.
## {money, fork, pot_halves, base, mult}: base/mult gehen über hand_steps in die Hand.
func use_rollback(facts: Dictionary = {}) -> Dictionary:
	if not rollback_ready():
		return {}
	if not base_rollback_spent:
		base_rollback_spent = true
	else:
		version_charge -= VERSION_FULL
	return _rolled_back(facts)

func _rolled_back(facts: Dictionary) -> Dictionary:
	round_rollbacks += 1
	var crash := sum(Patch.CRASHDUMP)
	var diff := float(facts.get("thrown_eyes", 0)) * sum(Patch.DIFF) / 100.0
	crash_mult += crash
	diff_base += diff
	return {"money": floori(sum(Patch.ERROR_BOUNTY) + 0.000001), "fork": firmware(Patch.FORK),
		"pot_halves": not firmware(Patch.COLD_STORAGE), "base": diff, "mult": crash}

func undo_ready() -> bool:
	return firmware(Patch.UNDO) and not undo_used

## Undo: von Hand kostet und bringt es nichts; nimmt es einen Fumble zurück, zählt es als Rollback.
func use_undo(fumbled := false, facts: Dictionary = {}) -> Dictionary:
	if not undo_ready():
		return {}
	undo_used = true
	if fumbled:
		return _rolled_back(facts)
	return {"money": 0, "fork": false, "pot_halves": false, "base": 0.0, "mult": 0.0}

## Anteil der Kristalle, den ein Fumble zerstört: Backup ein Viertel (minus Redundanz), Cold Storage 0.
func pot_loss() -> float:
	if not has(Expansion.BACKUP):
		return FUMBLE_POT_LOSS
	if firmware(Patch.COLD_STORAGE):
		return 0.0
	return clampf(BACKUP_POT_LOSS - sum(Patch.REDUNDANCY) / 100.0, 0.0, 1.0)

## Halbe Schritte des Faktors, die ein Fumble kostet: Backup keine, Cold Storage alle.
func fumble_keep_loss(keeps: int) -> int:
	if firmware(Patch.COLD_STORAGE):
		return keeps
	if has(Expansion.BACKUP):
		return 0
	return FUMBLE_KEEP_LOSS

## Anteil Kristalle obendrauf je Einzahlung (Inkrement).
func deposit_bonus() -> float:
	return sum(Patch.INCREMENT) / 100.0

## Anteil Kristalle obendrauf vor dem Umwandeln (Snapshot).
func take_bonus() -> float:
	return sum(Patch.SNAPSHOT) / 100.0

## Geld fürs Stehenlassen (Wartungsvertrag).
func keep_income() -> int:
	if not has(Expansion.BACKUP):
		return 0
	return floori(sum(Patch.MAINTENANCE) + 0.000001)

## Grund, warum der Topf jetzt nicht genommen wird, oder "". boss_win: Entscheidung nach einem Boss-Sieg.
func pot_locked(boss_win := false) -> String:
	if firmware(Patch.LIVE_SYSTEM):
		return "Live-System: der Topf wird nie genommen."
	if firmware(Patch.COLD_STORAGE) and not boss_win:
		return "Cold Storage: Nehmen nur nach einem Boss."
	return ""

## Läßt der Topf am Rundenende von selbst stehen (keine Entscheidung)?
func pot_auto_keep(boss_win := false) -> bool:
	return pot_locked(boss_win) != ""

## Leert der Topf sich zu Beginn jeder Etappe (Live-System)?
func pot_clears_on_leg() -> bool:
	return firmware(Patch.LIVE_SYSTEM)

# ============================================================ Overflow

func credit_limit() -> int:
	if not has(Expansion.OVERFLOW):
		return 0
	return CREDIT_BASE + floori(sum(Patch.ADDRESS_SPACE) + 0.000001)

## Erlaß-Satz als Anteil (0,2 + Unterlauf); über 1 gibt es Geld.
func forgive_rate() -> float:
	return (FORGIVE_RATE + sum(Patch.UNDERFLOW)) / 100.0

## Faktor auf Regal-Preise (Rabattcode, nur mit Schulden).
func shop_price_factor(money: int) -> float:
	if money >= 0 or not has(Expansion.OVERFLOW):
		return 1.0
	return maxf(0.0, 1.0 - sum(Patch.DISCOUNT_CODE) / 100.0)

func wraparound_ready(money: int) -> bool:
	return firmware(Patch.WRAPAROUND) and not wrap_used and money < 0 and money == -credit_limit()

## Kontostand nach dem Wraparound (bucht ihn, falls er greift; sonst money unverändert).
func apply_wraparound(money: int) -> int:
	if not wraparound_ready(money):
		return money
	wrap_used = true
	return -money

# ============================================================ Hot-Swap

## Welche Plätze beim Wurf auslösen. first_throw: erster Wurf des Blocks (nur Plug and Play).
## Aufrufer ruft es nur für Neuwürfe, die fumblen können (und nicht unter dem Anker).
func reroll_slots(thrown: Array[int], kept: Array[int], first_throw := false) -> Array[int]:
	var out: Array[int] = []
	if not has(Expansion.HOT_SWAP):
		return out
	if first_throw:
		if firmware(Patch.PLUG_AND_PLAY):
			out.assign(thrown)
		return out
	out.assign(kept if firmware(Patch.SUSTAINED_LOAD) else thrown)
	return out

## Bucht die Auslösungen eines Neuwurfs ins Guthaben der Hand.
## fires: [{slot, base, mult, crits, eyes?, die?}] — eyes für Durchsatz (sonst base), die = Würfel-Schlüssel
## für Einbrennen (sonst slot). Rückgabe {money, growth: {slot: augen}, base, mult, crits}.
func note_swap(fires: Array, thrown_count: int) -> Dictionary:
	var out := {"money": 0, "growth": {}, "base": 0.0, "mult": 0.0, "crits": []}
	if not has(Expansion.HOT_SWAP):
		return out
	var through := sum(Patch.THROUGHPUT) / 100.0
	var burn := floori(sum(Patch.BURN_IN) + 0.000001)
	for fire: Dictionary in fires:
		var base := float(fire.get("base", 0.0))
		out["base"] += base + float(fire.get("eyes", base)) * through
		out["mult"] += float(fire.get("mult", 0.0))
		var crits = fire.get("crits", [])
		if crits is Array:
			for c in crits:
				out["crits"].append(float(c))
		elif float(crits) > 0.0 and not is_equal_approx(float(crits), 1.0):
			out["crits"].append(float(crits))
		var die = fire.get("die", fire.get("slot", -1))
		if burn > 0 and not burned.has(die):
			burned[die] = true
			out["growth"][int(fire.get("slot", -1))] = burn
	var queue := sum(Patch.QUEUE)
	for i in thrown_count:
		out["mult"] += queue * (swap_count + i + 1)
	swap_count += thrown_count
	if thrown_count >= 4:
		out["mult"] += sum(Patch.BURST)
	if thrown_count > 0 and not swap_paid:
		swap_paid = true
		out["money"] = floori(sum(Patch.SWAP_BONUS) + 0.000001)
	carry["base"] += out["base"]
	carry["mult"] += out["mult"]
	carry["crits"].append_array(out["crits"])
	return out

# ============================================================ Runtime

## Weitergabe der Runen entlang der Spieler-Reihe. runes: {slot: Array[String]} der oben liegenden Seiten.
## {runes: {slot: eigene + weitergegebene}, passed: {slot: weitergegebene}, hits: [{rune, slot, passed}],
##  install: {slot, rune} oder {} (Installer-Vorschlag, gebucht über note_hand facts.install)}.
func pass_runes(order: Array, runes: Dictionary) -> Dictionary:
	var out_runes := {}
	var passed := {}
	var hits: Array[Dictionary] = []
	for slot in order:
		var own: Array[String] = []
		own.assign(runes.get(slot, []))
		out_runes[slot] = own.duplicate()
		passed[slot] = [] as Array[String]
		for r in own:
			hits.append({"rune": r, "slot": slot, "passed": false})
	var result := {"runes": out_runes, "passed": passed, "hits": hits, "install": {}}
	if not has(Expansion.RUNTIME):
		return result
	if firmware(Patch.BROADCAST):
		var kinds: Array[String] = []
		for slot in order:
			for r: String in runes.get(slot, []):
				if kinds.has(r):
					continue
				kinds.append(r)
				for other in order:
					if other != slot:
						_pass(out_runes, passed, hits, other, r)
	else:
		for i in order.size() - 1:
			for r: String in runes.get(order[i], []):
				_pass(out_runes, passed, hits, order[i + 1], r)
	if firmware(Patch.INSTALLER):
		for i in order.size() - 1:
			var src: Array = runes.get(order[i], [])
			var dst: Array = runes.get(order[i + 1], [])
			if not src.is_empty() and dst.is_empty():
				result["install"] = {"slot": order[i + 1], "rune": src[0]}
				break
	return result

func _pass(out_runes: Dictionary, passed: Dictionary, hits: Array[Dictionary], slot, rune: String) -> void:
	out_runes[slot].append(rune)
	passed[slot].append(rune)
	hits.append({"rune": rune, "slot": slot, "passed": true})

## Threading: zusätzliche Seiten-Auslösungen je Platz aus weitergegebenen Echos.
## Ohne rng nur der sichere Teil (je volle 100 %).
func thread_echoes(hits: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {}
	var chance := sum(Patch.THREADING) / 100.0
	if chance <= 0.0:
		return out
	var sure := floori(chance + 0.000001)
	var rest := chance - sure
	for hit: Dictionary in hits:
		if not hit.get("passed", false) or hit.get("rune", "") != Rune.ECHO:
			continue
		var n := sure
		if rng != null and rest > 0.000001 and rng.randf() < rest:
			n += 1
		if n > 0:
			out[hit["slot"]] = int(out.get(hit["slot"], 0)) + n
	return out

## Ernte-Prozent einer Rune; weitergegebene wachsen um Heap stärker.
func harvest_percent(passed: bool) -> float:
	return RuneEffects.HARVEST_PERCENT + (sum(Patch.HEAP) if passed else 0.0)

# ============================================================ Rekursion

func recursion_chance(is_last := false) -> float:
	if not has(Expansion.RECURSION):
		return 0.0
	if firmware(Patch.BINARY_TREE):
		return BINARY_TREE_CHANCE
	var gap := 1.0 - RECURSION_CHANCE
	for e in owned:
		for p in e.slots:
			if p == null:
				continue
			if p.id == Patch.BRANCHING or (is_last and p.id == Patch.TAIL_CALL):
				gap *= 1.0 - p.value / 100.0
	return 1.0 - gap

## Würfelt die Ketten. retriggers: {slot: Zahl ERNEUTER Auslösungen}, order: Spieler-Reihe.
## {extra: {slot: n} weitere Auslösungen, chains: Array[int] Glieder je Kette, misses: {slot: n},
##  longest, links (Summe der Glieder), counted (für den Schleifenzähler), all_again (Extra-Runden aller Würfel)}.
func roll_recursion(retriggers: Dictionary, order: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {"extra": {}, "chains": [] as Array[int], "misses": {}, "longest": 0, "links": 0,
		"counted": 0, "all_again": 0}
	if not has(Expansion.RECURSION) or order.is_empty():
		return out
	rng = _rng(rng)
	var last = order[order.size() - 1]
	var tree := firmware(Patch.BINARY_TREE)
	var budget := FUSE
	var total_retriggers := 0
	for slot in order:
		var n := int(retriggers.get(slot, 0))
		total_retriggers += n
		for k in n:
			var links := 0
			var queue: Array = [slot]
			while not queue.is_empty() and budget > 0:
				budget -= 1
				var s = queue.pop_front()
				if rng.randf() < recursion_chance(s == last):
					if tree:
						for j in 2:
							var t = order[rng.randi_range(0, order.size() - 1)]
							out["extra"][t] = int(out["extra"].get(t, 0)) + 1
							queue.append(t)
							links += 1
					else:
						out["extra"][s] = int(out["extra"].get(s, 0)) + 1
						queue.append(s)
						links += 1
				else:
					out["misses"][s] = int(out["misses"].get(s, 0)) + 1
			out["chains"].append(links)
			out["links"] += links
			out["longest"] = maxi(out["longest"], links)
	out["counted"] = total_retriggers + int(out["links"])
	if firmware(Patch.LOOP_COUNTER):
		out["all_again"] = (loop_count + int(out["counted"])) / LOOP_EVERY - loop_count / LOOP_EVERY
	return out

# ============================================================ Entlader

## Energie je entladenem Stempel.
const DISCHARGE_ENERGY := 1
## Flächenbrand: Prägungen je Ladung statt Ladungen².
const WILDFIRE_PER_CHARGE := 2

func discharge_allowed() -> bool:
	return has(Expansion.ENTLADER)

## Prägungen eines Stempels mit charges Ladungen: Ladungen² (Flächenbrand × 2, Überspannung ³) + Kondensator.
func discharge_shots(charges: int) -> int:
	var c := maxi(0, charges)
	if c == 0:
		return 0
	var base := c * c
	if firmware(Patch.OVERVOLTAGE):
		base = c * c * c
	elif firmware(Patch.WILDFIRE):
		base = c * WILDFIRE_PER_CHARGE
	return base + floori(sum(Patch.CAPACITOR) + 0.000001)

## Blöcke, die eine Prägung NEBEN der Bank trifft: Flächenbrand alle, sonst mit Überschlag-Chance
## einen zufälligen. blocks = alle Blöcke des Vorrats, bench = die auf der Bank.
func discharge_extra_blocks(blocks: Array, bench: Array, rng: RandomNumberGenerator = null) -> Array[int]:
	var out: Array[int] = []
	var others: Array[int] = []
	for b in blocks:
		if not bench.has(int(b)):
			others.append(int(b))
	if others.is_empty():
		return out
	if firmware(Patch.WILDFIRE):
		return others
	if _chance(sum(Patch.FLASHOVER) / 100.0, rng):
		out.append(others[rng.randi_range(0, others.size() - 1) if rng != null else randi_range(0, others.size() - 1)])
	return out

## Nachglühen: Zuschlag einer Seite, die schon earlier mal entladen getroffen wurde.
func afterglow_bonus(earlier: int) -> int:
	return floori(sum(Patch.AFTERGLOW) + 0.000001) * maxi(0, earlier)

## Behält der entladene Stempel 1 Ladung (Restladung)?
func residual_keeps(rng: RandomNumberGenerator = null) -> bool:
	return _chance(sum(Patch.RESIDUAL) / 100.0, rng)

## Zündet eine Prägung eine weitere (Nachzündung)?
func reignites(rng: RandomNumberGenerator = null) -> bool:
	return _chance(sum(Patch.REIGNITION) / 100.0, rng)

## Geld je entladenem Stempel (Rückgewinnung).
func recovery_money() -> int:
	return floori(sum(Patch.RECOVERY) + 0.000001)

## Überspannung: setzt der erste Bank-Block die nächste Runde aus?
func overvoltage() -> bool:
	return firmware(Patch.OVERVOLTAGE)

static func _chance(chance: float, rng: RandomNumberGenerator) -> bool:
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	return (rng.randf() if rng != null else randf()) < chance

# ============================================================ Wertung (rein)

## Additive Schritte am Ende der Wertung. facts: {hands_taken, scored, materials, rune_hits, crystals,
## keeps, money, block, chain (Ergebnis von roll_recursion)}.
func hand_steps(key: String, facts: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if owned.is_empty():
		return out
	if has(Expansion.ROLLBACK):
		_step(out, Expansion.ROLLBACK, Patch.DIFF, diff_base, 0.0)
		_step(out, Expansion.ROLLBACK, Patch.CRASHDUMP, 0.0, crash_mult)
	if has(Expansion.BACKUP):
		_step(out, Expansion.BACKUP, Patch.RELEASE, 0.0, sum(Patch.RELEASE) * int(facts.get("keeps", 0)))
	if has(Expansion.BOOTLOADER):
		var boot := boot_bonus(key)
		_step(out, Expansion.BOOTLOADER, "", 0.0, boot["mult"])
		_step(out, Expansion.BOOTLOADER, Patch.CLOCK_RATE, 0.0, boot["clock"])
		_step(out, Expansion.BOOTLOADER, Patch.DRIVER, boot["base"], 0.0)
		_step(out, Expansion.BOOTLOADER, Patch.SIGNATURE, boot["signature_base"], boot["signature_mult"])
	if has(Expansion.OVERFLOW):
		_step(out, Expansion.OVERFLOW, Patch.UPTIME, 0.0, sum(Patch.UPTIME) * debt_streak)
	if has(Expansion.PROGNOSE):
		var outcome := call_outcome(key, int(facts.get("block", 0)))
		if outcome["hit"]:
			_step(out, Expansion.PROGNOSE, Patch.LEARNING_RATE, 0.0, sum(Patch.LEARNING_RATE) * (hit_streak + 1))
		_step(out, Expansion.PROGNOSE, Patch.TRAINING_DATA, 0.0, sum(Patch.TRAINING_DATA) * training_rounds)
	if has(Expansion.HOT_SWAP):
		_step(out, Expansion.HOT_SWAP, "", carry["base"], carry["mult"])
		for c in carry["crits"]:
			out.append({"expansion": Expansion.HOT_SWAP, "patch": "", "base": 0.0, "mult": 0.0, "x": float(c)})
	if has(Expansion.RUNTIME):
		var hits: Array = facts.get("rune_hits", [])
		var n := hits.size()
		_step(out, Expansion.RUNTIME, Patch.LOGBOOK, 0.0, sum(Patch.LOGBOOK) * n * (n + 1) / 2.0)
		var shields := 0
		for hit: Dictionary in hits:
			if hit.get("passed", false) and hit.get("rune", "") == Rune.SHIELD:
				shields += 1
		_step(out, Expansion.RUNTIME, Patch.FIREWALL, sum(Patch.FIREWALL) * shields, 0.0)
	if has(Expansion.RECURSION):
		var chain: Dictionary = facts.get("chain", {})
		_step(out, Expansion.RECURSION, Patch.STACK_DEPTH, 0.0, sum(Patch.STACK_DEPTH) * int(chain.get("links", 0)))
		_step(out, Expansion.RECURSION, Patch.MEMOIZATION, 0.0, sum(Patch.MEMOIZATION) * memo_longest)
	return out

func _step(out: Array[Dictionary], expansion_id: String, patch_id: String, base: float, mult: float) -> void:
	if is_zero_approx(base) and is_zero_approx(mult):
		return
	out.append({"expansion": expansion_id, "patch": patch_id, "base": base, "mult": mult, "x": 1.0})

## Schluß-Faktoren auf die ganze Hand, in dieser Folge: Prognose, Live-System, Bootloader (erste Hand).
func final_steps(key: String, facts: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if owned.is_empty():
		return out
	if has(Expansion.PROGNOSE):
		var outcome := call_outcome(key, int(facts.get("block", 0)))
		if outcome["active"] and not is_equal_approx(outcome["x"], 1.0):
			out.append({"expansion": Expansion.PROGNOSE, "patch": "", "base": 0.0, "mult": 0.0, "x": outcome["x"]})
	if firmware(Patch.LIVE_SYSTEM):
		var x := 1.0 + Patch.LIVE_PER_CRYSTAL / 100.0 * float(facts.get("crystals", 0))
		if not is_equal_approx(x, 1.0):
			out.append({"expansion": Expansion.BACKUP, "patch": Patch.LIVE_SYSTEM, "base": 0.0, "mult": 0.0, "x": x})
	if has(Expansion.BOOTLOADER) and boot_hands == 0:
		out.append({"expansion": Expansion.BOOTLOADER, "patch": Patch.QUICKSTART if sum(Patch.QUICKSTART) > 0 else "",
			"base": 0.0, "mult": 0.0, "x": sum(Patch.QUICKSTART) / 100.0})
	return out

## Was der Bootloader dieser Hand gibt: {mult, clock, base, signature_base, signature_mult}.
func boot_bonus(key: String) -> Dictionary:
	var out := {"mult": 0.0, "clock": 0.0, "base": 0.0, "signature_base": 0.0, "signature_mult": 0.0}
	if not has(Expansion.BOOTLOADER) or boot_sources.is_empty():
		return out
	var clock := sum(Patch.CLOCK_RATE) / 100.0
	var driver := sum(Patch.DRIVER) / 100.0
	for src in boot_sources:
		var between := boot_hands - int(src["index"]) - 1
		out["mult"] += float(src["mult"])
		out["clock"] += float(src["mult"]) * clock * between
		out["base"] += float(src["base"]) * driver
	if key != "" and key == boot_sources[0]["key"]:
		var sig := sum(Patch.SIGNATURE) / 100.0
		out["signature_base"] = out["base"] * sig
		out["signature_mult"] = (out["mult"] + out["clock"]) * sig
	return out

## Wachstum der Kombinationen durch Shader: {key: Vector2(basis, mult)}. facts.materials: Material je
## gewertetem Würfel ("" = keins), facts.rune_hits für Relief.
func shader_growth(key: String, facts: Dictionary = {}) -> Dictionary:
	var out := {}
	if owned.is_empty() or not has(Expansion.SHADER):
		return out
	var counts := {}
	var plain := 0
	for m in facts.get("materials", []):
		if m == null or str(m) == "":
			continue
		counts[m] = int(counts.get(m, 0)) + 1
		plain += 1
	var amount := plain + sum(Patch.RELIEF) / 100.0 * Array(facts.get("rune_hits", [])).size()
	if amount <= 0.0:
		return out
	var mult := amount * (SHADER_MULT + sum(Patch.SATURATION))
	var base := amount * (SHADER_BASE + sum(Patch.PRIMER))
	for m in counts:
		if counts[m] >= 3:
			mult += sum(Patch.CONTRAST)
	var depth := 1.0 + sum(Patch.COLOR_DEPTH) / 100.0 * counts.size()
	var growth := Vector2(base, mult) * depth
	if firmware(Patch.MONOCHROME):
		if mono_key != "":
			out[mono_key] = growth * MONO_FACTOR
	elif firmware(Patch.GLOBAL_ILLUMINATION):
		for k in DiceScoring.HAND_PRIORITY:
			out[k] = growth * GLOBAL_SHARE
	elif key != DiceScoring.NO_HAND:
		out[key] = growth
	return out

# ============================================================ Nach der Hand

## Schreibt allen Zustand nach einer genommenen Hand fort. total_base/total_mult: die Endwerte der Hand.
## facts wie hand_steps, dazu install (aus pass_runes). {money, growth: {slot: augen}, rune_copies: [{slot, rune}]}.
func note_hand(key: String, total_base: float, total_mult: float, facts: Dictionary = {}) -> Dictionary:
	var out := {"money": 0, "growth": {}, "rune_copies": []}
	if owned.is_empty():
		return out
	if has(Expansion.BOOTLOADER):
		var got := boot_bonus(key)
		if boot_hands == 0 or firmware(Patch.CONTINUOUS):
			var own_mult: float = total_mult - got["mult"] - got["clock"] - got["signature_mult"]
			var own_base: float = total_base - got["base"] - got["signature_base"]
			boot_sources.append({"key": key, "base": maxf(0.0, own_base), "mult": maxf(0.0, own_mult), "index": boot_hands})
		boot_hands += 1
	if has(Expansion.PROGNOSE):
		var outcome := call_outcome(key, int(facts.get("block", 0)))
		if outcome["active"]:
			if outcome["hit"]:
				hit_streak += 1
				round_hit = true
				out["money"] += floori(sum(Patch.REWARD) + 0.000001)
				if firmware(Patch.ENSEMBLE):
					ensemble_used.append(key)
			else:
				hit_streak = 0
	if has(Expansion.RECURSION):
		var chain: Dictionary = facts.get("chain", {})
		memo_longest = maxi(memo_longest, int(chain.get("longest", 0)))
		loop_count += int(chain.get("counted", 0))
		var ret := sum(Patch.RETURN_VALUE)
		for links in chain.get("chains", []):
			out["money"] += floori(ret * maxi(0, int(links) - 2) + 0.000001)
		var grow := floori(sum(Patch.BASE_CASE) + 0.000001)
		if grow > 0:
			var misses: Dictionary = chain.get("misses", {})
			for slot in misses:
				out["growth"][slot] = int(out["growth"].get(slot, 0)) + grow * int(misses[slot])
	if has(Expansion.RUNTIME) and firmware(Patch.INSTALLER):
		var install: Dictionary = facts.get("install", {})
		if not install.is_empty():
			out["rune_copies"].append(install)
	return out

# ============================================================ Tooltip

## Zeilen für den Tooltip: Regel, Zustand, dann die Patches (gleiche summiert).
## facts optional: {money, crystals, keeps}.
func explain(expansion, facts: Dictionary = {}) -> Array[String]:
	var e: Expansion = expansion if expansion is Expansion else get_expansion(str(expansion))
	var lines: Array[String] = []
	if e == null:
		var key := str(expansion)
		if Expansion.RULES.has(key):
			lines.append(Expansion.RULES[key])
		return lines
	lines.append(e.rule)
	lines.append_array(_state_lines(e.id, facts))
	var seen: Array[String] = []
	for p in e.slots:
		if p == null or seen.has(p.id):
			continue
		seen.append(p.id)
		if p.is_firmware:
			lines.append("Firmware %s: %s" % [p.display_name, p.text()])
			continue
		var n := e.count(p.id)
		var label := ("%d× %s" % [n, p.display_name]) if n > 1 else p.display_name
		if p.id == Patch.BRANCHING:
			lines.append("%s: Chance %s %%." % [label, _pct(recursion_chance(false))])
		elif p.id == Patch.TAIL_CALL:
			lines.append("%s: letzter Würfel %s %%." % [label, _pct(recursion_chance(true))])
		else:
			lines.append("%s: %s" % [label, Patch.text_for(p.id, sum(p.id))])
	return lines

static func _pct(chance: float) -> String:
	return Patch.number(roundf(chance * 1000.0) / 10.0)

func _state_lines(expansion_id: String, facts: Dictionary) -> Array[String]:
	var out: Array[String] = []
	match expansion_id:
		Expansion.ROLLBACK:
			out.append("Rollback bereit." if rollback_ready() else "Rollback dieser Runde verbraucht.")
			if version_charge > 0.0 or sum(Patch.VERSIONING) > 0.0:
				out.append("Versionierung %s %%" % Patch.number(version_charge))
			if firmware(Patch.UNDO):
				out.append("Undo bereit." if undo_ready() else "Undo dieser Hand verbraucht.")
		Expansion.BACKUP:
			out.append("Kristall-Verlust beim Fumble %s %%" % _pct(pot_loss()))
			var locked := pot_locked()
			if locked != "":
				out.append(locked)
		Expansion.BOOTLOADER:
			if boot_sources.is_empty():
				out.append("Erste Hand steht noch aus.")
			else:
				out.append("Zuschlag: +%s Mult" % Patch.number(snappedf(boot_bonus("")["mult"], 0.01)))
		Expansion.OVERFLOW:
			var limit := credit_limit()
			if facts.has("money") and int(facts["money"]) < 0:
				out.append("Schulden −$%d / −$%d" % [-int(facts["money"]), limit])
			else:
				out.append("Schuldenrahmen −$%d" % limit)
			out.append("Erlaß %s %%" % Patch.number(forgive_rate() * 100.0))
			if debt_streak > 0:
				out.append("Mit Schulden in Folge: %d" % debt_streak)
			if firmware(Patch.WRAPAROUND):
				out.append("Wraparound verbraucht." if wrap_used else "Wraparound bereit.")
		Expansion.PROGNOSE:
			if firmware(Patch.AUTOPILOT):
				out.append("Autopilot sagt je Block an.")
			elif calls.is_empty():
				out.append("Ansage fehlt.")
			else:
				var names: Array[String] = []
				for k in calls:
					names.append(DiceScoring.label_for(k) + (" ✓" if ensemble_used.has(k) else ""))
				out.append("Ansage: " + ", ".join(names))
			if hit_streak > 0:
				out.append("Treffer in Folge: %d" % hit_streak)
			if training_rounds > 0:
				out.append("Runden mit Treffer: %d" % training_rounds)
		Expansion.SHADER:
			if firmware(Patch.MONOCHROME):
				out.append("Monochrom: " + (DiceScoring.label_for(mono_key) if mono_key != "" else "Wahl fehlt."))
			out.append("Je Material: +%s Mult, +%s Basis" % [Patch.number(SHADER_MULT + sum(Patch.SATURATION)),
				Patch.number(SHADER_BASE + sum(Patch.PRIMER))])
		Expansion.HOT_SWAP:
			if not is_zero_approx(carry["base"]) or not is_zero_approx(carry["mult"]):
				out.append("Guthaben der Hand: +%s Basis, +%s Mult" % [Patch.number(snappedf(carry["base"], 0.01)),
					Patch.number(snappedf(carry["mult"], 0.01))])
		Expansion.RECURSION:
			out.append("Chance %s %%" % _pct(recursion_chance(false)))
			if firmware(Patch.LOOP_COUNTER):
				out.append("Schleifenzähler %d / %d" % [loop_count % LOOP_EVERY, LOOP_EVERY])
			if memo_longest > 0:
				out.append("Längste Kette der Runde: %d" % memo_longest)
		Expansion.ENTLADER:
			out.append("Ein Stempel mit 3 Ladungen prägt %d mal." % discharge_shots(3))
			if int(facts.get("sitting_out", -1)) >= 0:
				out.append("Block %d setzt diese Runde aus." % (int(facts["sitting_out"]) + 1))
			if int(facts.get("sitting_out_next", -1)) >= 0:
				out.append("Block %d setzt die nächste Runde aus." % (int(facts["sitting_out_next"]) + 1))
	return out

# ============================================================ Helfer

static func _rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var fresh := RandomNumberGenerator.new()
	fresh.randomize()
	return fresh

static func _weighted_key(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var roll := rng.randf() * total
	for k in weights:
		roll -= float(weights[k])
		if roll < 0.0:
			return k
	return weights.keys()[weights.size() - 1]
