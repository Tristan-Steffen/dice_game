class_name StageRewards
extends RefCounted
## Würfelt, was eine Etappe auslegt und zahlt: die Arten der Mitte zu Beginn eines Durchgangs, Seltenheit und Inhalt
## erst, wenn der Abschnitt voll ist, dazu die Regel jedes Bosses. Stücke haben die Form von PotPrize.

## Der letzte Abschnitt eines Durchgangs ist der große: so viele Stücke seiner Art, ab selten, Module in Stufe II. [U]
const BIG_COUNT := 2
const BIG_TIER := Pack.RARITY_RARE
const BIG_PART_LEVEL := 2

## Arten der Mitte und ihr Gewicht.
const KIND_WEIGHTS := {PotPrize.ITEM_MONEY: 35, PotPrize.ITEM_ENERGY: 20, PotPrize.ITEM_STAMP: 20,
	PotPrize.ITEM_PART: 15, PotPrize.ITEM_SOUL: 10}
## Was eine Wette zahlen kann (geparkt).
const BET_KINDS: Array[String] = [PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_CHARM,
	PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY]
## Charm-Seltenheit auf der Skala der Stücke.
const CHARM_TIERS := {Charm.RARITY_COMMON: Pack.RARITY_COMMON, Charm.RARITY_UNCOMMON: Pack.RARITY_UNCOMMON,
	Charm.RARITY_RARE: Pack.RARITY_RARE, Charm.RARITY_EPIC: Pack.RARITY_EPIC,
	Charm.RARITY_LEGENDARY: Pack.RARITY_LEGENDARY}

## Gruppe BLOCK (nur fünf zählende Hände) kommt erst ab diesem Boss.
const BLOCK_RULES_FROM := 2
## Biß: so viele aller Seiten des Vorrats muß eine Augen-Regel mindestens und höchstens treffen. [U]
const BITE_MIN := 0.25
const BITE_MAX := 0.75

# --- Stücke --------------------------------------------------------------------------

## Die Arten des sichtbaren Durchgangs der Mitte, je Abschnitt {kind, big, count, bonus}: nach Gewicht, Wiederholungen
## erlaubt, nur solche mit Platz. Was ein Abschnitt ankündigt, nimmt den späteren den Platz; room trägt das über mehrere
## Durchgänge derselben Hand.
static func roll_kinds(run: GameRun, stage: Stage, rng: RandomNumberGenerator = null, room := {}) -> Array[Dictionary]:
	if room.is_empty():
		room = PotPrize.room_of(run)
	if run.charm_ids().has(Charm.COIN_SIEVE):
		(room.get_or_add("closed", {}) as Dictionary)[PotPrize.ITEM_MONEY] = true
	var sections := int(stage.bars[Stage.CENTER]["sections"])
	var out: Array[Dictionary] = []
	for k in sections:
		var big := k == sections - 1
		var slot := {"kind": _pick_kind(room, rng), "big": big, "count": BIG_COUNT if big else 1, "bonus": 0}
		out.append(slot)
		reserve(room, slot, rng)
	return out

## Hält Platz für alles frei, was dieser Abschnitt ankündigt.
static func reserve(room: Dictionary, slot: Dictionary, rng: RandomNumberGenerator = null) -> void:
	if String(slot.get("kind", "")) in [PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_ENERGY]:
		for n in Stage.pieces_of(slot):
			_earn(slot["kind"], slot["big"], 0.0, room, rng)

static func _pick_kind(room: Dictionary, rng: RandomNumberGenerator) -> String:
	var open := KIND_WEIGHTS.keys().filter(func(kind: String) -> bool: return kind_open(kind, room))
	var total := 0
	for kind: String in open:
		total += int(KIND_WEIGHTS[kind])
	var pick := _index(total, rng)
	for kind: String in open:
		pick -= int(KIND_WEIGHTS[kind])
		if pick < 0:
			return kind
	return PotPrize.ITEM_STAMP

## Hat diese Art gerade überhaupt Platz? Stempel und Chips immer. Ein Platz schrumpft nur: zu bleibt zu.
static func kind_open(kind: String, room: Dictionary) -> bool:
	var closed: Dictionary = room.get_or_add("closed", {})
	if not closed.has(kind) and not _has_room(kind, room):
		closed[kind] = true
	return not closed.has(kind)

static func _has_room(kind: String, room: Dictionary) -> bool:
	match kind:
		PotPrize.ITEM_PART:
			return Pack.RARITIES.any(func(tier: int) -> bool: return not _parts_for(tier, 1, room, true).is_empty())
		PotPrize.ITEM_SOUL:
			return Pack.RARITIES.any(func(tier: int) -> bool: return not PotPrize._souls_of(tier, room).is_empty())
		PotPrize.ITEM_ENERGY:
			return int(room["energy"]) != 0
	return true

## Was ein voller Abschnitt zahlt: [{item, extra (aus der Menge)}], erst die Grundstücke, dann die aus der Menge; jedes
## würfelt für sich, mit den Anteilen von stage. Ein leerer Platz zahlt nichts. room läuft über alle Abschnitte mit.
static func roll_pieces(run: GameRun, stage: Stage, slot: Dictionary, rng: RandomNumberGenerator = null, room := {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if slot.is_empty():
		return out
	if room.is_empty():
		room = PotPrize.room_of(run)
	for n in Stage.pieces_of(slot):
		out.append({"item": _earn(String(slot["kind"]), bool(slot["big"]), stage.ratio(), room, rng),
			"extra": n >= int(slot["count"])})
	return out

## Eine Seltenheit ab from nach den Anteilen von Stage.shares; q = 0 bleibt bei from.
static func roll_tier(q: float, from: int, rng: RandomNumberGenerator = null) -> int:
	var odds := Stage.shares(q, from)
	var pick := rng.randf() if rng != null else randf()
	for tier in Pack.RARITIES:
		pick -= float(odds[tier])
		if pick < 0.0:
			return tier
	return from

## Ein Stück der angekündigten Art. Fehlt sie in der gewürfelten Seltenheit, gilt die nächstniedrigere, dann die höhere;
## ohne Platz fällt sie trotzdem und zahlt beim Nehmen ihren Ladenpreis.
static func _earn(kind: String, big: bool, q: float, room: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var rolled := roll_tier(q, BIG_TIER if big else Pack.RARITY_COMMON, rng)
	for tier in _tiers_from(rolled):
		for fits: bool in [true, false]:
			var item := _piece(kind, tier, BIG_PART_LEVEL if big else 1, room, fits, rng)
			if not item.is_empty():
				return item
	return _stamp(rolled, rng)

## Ein Stück genau dieser Seltenheit, seine Art gewürfelt aus denen, die Platz haben (Wetten).
static func roll_piece(run: GameRun, tier: int, rng: RandomNumberGenerator = null, room: Dictionary = {}) -> Dictionary:
	if room.is_empty():
		room = PotPrize.room_of(run)
	var kinds := BET_KINDS.duplicate()
	_shuffle(kinds, rng)
	for kind in kinds:
		var item := _piece(kind, tier, 1, room, true, rng)
		if not item.is_empty():
			return item
	return _stamp(tier, rng)

## Ein Stück genau dieser Art und Seltenheit; {} = gibt es nicht oder findet keinen Platz.
static func _piece(kind: String, tier: int, level: int, room: Dictionary, fits: bool, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		PotPrize.ITEM_STAMP:
			return _stamp(tier, rng)
		PotPrize.ITEM_MONEY:
			return PotPrize.money_piece(tier)
		PotPrize.ITEM_ENERGY:
			var amount := int(PotPrize.ENERGY_AMOUNTS[tier])
			# Überlauf verfiele: Platz hat sie nur, wenn sie ganz in den Speicher paßt.
			if fits and int(room["energy"]) >= 0 and int(room["energy"]) < amount:
				return {}
			if int(room["energy"]) > 0:
				room["energy"] = maxi(0, int(room["energy"]) - amount)
			return PotPrize.energy_piece(tier)
		PotPrize.ITEM_SOUL:
			var souls := PotPrize._souls_of(tier, room)
			if souls.is_empty():
				return {}
			var soul := souls[_index(souls.size(), rng)]
			(room["souls"] as Array[String]).append(soul)
			return {"kind": kind, "tier": tier, "pack": Pack.essence_card(soul)}
		PotPrize.ITEM_CHARM:
			var charms := _charms_of(tier, room)
			if charms.is_empty() or (fits and int(room["projectors"]) == 0):
				return {}
			var charm := _pick_charm(charms, rng)
			PotPrize._use(room, "projectors")
			(room["charms"] as Array[String]).append(charm.id)
			return {"kind": kind, "tier": tier, "charm": charm}
		PotPrize.ITEM_PART:
			return _part(tier, level, room, fits, rng)
	return {}

static func _stamp(tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var pack := Pack.number_pack(rng, tier) if _index(2, rng) == 0 else Pack.material_pack(rng, tier)
	return {"kind": PotPrize.ITEM_STAMP, "tier": tier, "pack": pack}

static func _part(tier: int, level: int, room: Dictionary, fits: bool, rng: RandomNumberGenerator) -> Dictionary:
	var parts := _parts_for(tier, level, room, fits)
	if parts.is_empty():
		return {}
	var picked := ComboPart.pick_weighted(parts, rng).instantiate()
	if not (room["parts"] as Dictionary).is_empty():
		ComboRows.claim(room["parts"], picked)
	return {"kind": PotPrize.ITEM_PART, "tier": tier, "part": picked}

## Die Module dieser Seltenheit; level gilt für die, die Stufen kennen.
static func _parts_for(tier: int, level: int, room: Dictionary, fits: bool) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	for part in PotPrize._parts_of(tier):
		if part.has_levels():
			part.level = level
		if not fits or (room["parts"] as Dictionary).is_empty() or ComboRows.fits(room["parts"], part):
			out.append(part)
	return out

static func _charms_of(tier: int, room: Dictionary) -> Array[Charm]:
	var out: Array[Charm] = []
	for charm: Charm in PotPrize.charm_pool(room):
		if int(CHARM_TIERS.get(charm.rarity, 0)) == tier and not (room["charms"] as Array[String]).has(charm.id):
			out.append(charm)
	return out

static func _pick_charm(pool: Array[Charm], rng: RandomNumberGenerator) -> Charm:
	var total := 0.0
	for charm in pool:
		total += charm.rarity_weight()
	var pick := (rng.randf() if rng != null else randf()) * total
	for charm in pool:
		pick -= charm.rarity_weight()
		if pick <= 0.0:
			return charm
	return pool.back()

## Suchfolge: die Seltenheit selbst, dann abwärts, dann aufwärts.
static func _tiers_from(tier: int) -> Array[int]:
	var out: Array[int] = []
	for t in range(tier, Pack.RARITY_COMMON - 1, -1):
		out.append(t)
	for t in range(tier + 1, Pack.RARITY_LEGENDARY + 1):
		out.append(t)
	return out

# --- Regeln ------------------------------------------------------------------------------

## Die Regel des Bosses Nummer boss (1..): eine, die noch nicht dran war, erst wenn alle dran waren wieder eine alte, nie
## zweimal hintereinander. null = keine beißt.
static func roll_boss_rule(run: GameRun, boss: int, rng: RandomNumberGenerator = null) -> BarRule:
	var sight := _sight(run)
	var open: Array[BarRule] = []
	for id in BarRule.ids():
		var rule := _biting(id, boss - 1, sight)
		if rule != null and (boss >= BLOCK_RULES_FROM or rule.group != BarRule.GROUP_BLOCK):
			open.append(rule)
	var fresh := open.filter(func(rule: BarRule) -> bool: return not run.boss_rules_seen.has(rule.id))
	if fresh.is_empty():
		fresh = open.filter(func(rule: BarRule) -> bool: return rule.id != run.boss_rules_seen.back())
	if fresh.is_empty():
		fresh = open
	return fresh[_index(fresh.size(), rng)] if not fresh.is_empty() else null

## Die Regel in dieser Stufe, sonst in der nächsten passenden: erst schärfer, dann milder (null = keine).
static func _biting(id: String, step: int, sight: Dictionary) -> BarRule:
	var last := BarRule.step_count(id) - 1
	var wanted := clampi(step, 0, last)
	for at: int in range(wanted, last + 1) + range(wanted - 1, -1, -1):
		var rule := BarRule.make(id, at)
		if _bites(rule, sight):
			return rule
	return null

## Was der Filter vom Vorrat sieht: je Block die gezeigten Augen seiner Würfel. Vor dem Boss spielt jeder.
static func _sight(run: GameRun) -> Dictionary:
	var charm_ids := run.charm_ids()
	var faces: Array = []
	var blocks: Array[Array] = []
	for k in run.block_count():
		var dice: Array = []
		for die in run.block_dice(k):
			var souls := {}
			for f in die.faces.size():
				souls[f] = die.essence_id
			var shown := DiceScoring.shown_values(die.faces, charm_ids,
				{DiceScoring.CTX_ESSENCES: souls} if die.essence_id != "" else {})
			faces.append(shown)
			dice.append({"faces": shown, "wild": EssenceEffects.is_wild(die.essence_id)})
		if not dice.is_empty():
			blocks.append(dice)
	return {"faces": faces, "blocks": blocks, "usual": run.usual_combos()}

## Biß-Filter: die Regel kostet etwas, und unter ihr kann noch ein Block werten.
static func _bites(rule: BarRule, sight: Dictionary) -> bool:
	if rule.group == BarRule.GROUP_PIPS:
		var ctx := Stage.ctx_of([rule])
		var hit := 0
		var total := 0
		for shown: Array[int] in sight["faces"]:
			total += shown.size()
			hit += shown.size() - DiceScoring.legal_indices(shown, ctx).size()
		if hit < BITE_MIN * total or hit > BITE_MAX * total:
			return false
	return (sight["blocks"] as Array).any(func(dice: Array) -> bool: return _block_can_score(dice, rule, sight["usual"]))

static func _block_can_score(dice: Array, rule: BarRule, usual: Array[String]) -> bool:
	if rule.id == BarRule.FULL_COUNT and dice.size() < rule.value():
		return false
	var most := rule.value() if rule.id == BarRule.NARROW else DieNet.LINE.size()
	var ctx := Stage.ctx_of([rule], usual)
	# Je Würfel die Kombinationsziffern, die er noch zeigen darf.
	var digits: Array[Dictionary] = []
	for die: Dictionary in dice:
		var own := {}
		for f in DiceScoring.legal_indices(die["faces"], ctx):
			own[DiceScoring._digit(die["faces"][f])] = true
			if die["wild"]:
				for d in DiceScoring.DIGIT_RING:
					own[d] = true
		digits.append(own)
	for d in DiceScoring.DIGIT_RING:
		var line: Array[int] = []
		for pattern: Array in [[DiceScoring.TWO_KIND, 2], [DiceScoring.THREE_KIND, 3], [DiceScoring.FOUR_KIND, 4],
				[DiceScoring.FIVE_KIND, 5], [DiceScoring.SIX_KIND, 6]]:
			line.resize(int(pattern[1]))
			line.fill(d)
			if _reachable(String(pattern[0]), line, digits, most, ctx):
				return true
		for other in range(d + 1, DiceScoring.DIGIT_RING):
			if _reachable(DiceScoring.TWO_PAIR, [d, d, other, other] as Array[int], digits, most, ctx) \
					or _reachable(DiceScoring.FULL_HOUSE, [d, d, d, other, other] as Array[int], digits, most, ctx) \
					or _reachable(DiceScoring.FULL_HOUSE, [d, d, other, other, other] as Array[int], digits, most, ctx):
				return true
		for pattern: Array in [[DiceScoring.SMALL_STRAIGHT, 5], [DiceScoring.LARGE_STRAIGHT, 6]]:
			line.clear()
			for k in int(pattern[1]):
				line.append((d + k) % DiceScoring.DIGIT_RING)
			if _reachable(String(pattern[0]), line, digits, most, ctx):
				return true
	return false

## Können die Würfel genau diese Ziffern zugleich zeigen?
static func _reachable(key: String, line: Array[int], digits: Array[Dictionary], most: int, ctx: Dictionary) -> bool:
	if line.size() > mini(most, digits.size()) or DiceScoring.is_throttled(key, ctx):
		return false
	var taken := {}
	for n in line.size():
		if not _seat_digit(n, line, digits, taken, {}):
			return false
	return true

## Verteilt Ziffer n auf einen Würfel und rückt dafür andere um. taken: Würfel -> Ziffernplatz.
static func _seat_digit(n: int, line: Array[int], digits: Array[Dictionary], taken: Dictionary, seen: Dictionary) -> bool:
	for die in digits.size():
		if seen.has(die) or not digits[die].has(line[n]):
			continue
		seen[die] = true
		if not taken.has(die) or _seat_digit(int(taken[die]), line, digits, taken, seen):
			taken[die] = n
			return true
	return false

static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k := _index(i + 1, rng)
		var held: Variant = list[i]
		list[i] = list[k]
		list[k] = held

static func _index(count: int, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, count - 1) if rng != null else randi_range(0, count - 1)
