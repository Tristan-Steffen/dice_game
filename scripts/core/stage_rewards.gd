class_name StageRewards
extends RefCounted
## Würfelt, was eine Etappe auslegt und zahlt: die Arten der Mitte zu Beginn eines Durchgangs, Seltenheit und Inhalt
## erst, wenn der Abschnitt voll ist, dazu die nächsten Regeln der Balken. Stücke haben die Form von PotPrize.

## Der letzte Abschnitt eines Durchgangs ist der große: ab selten, Module in Stufe II, dazu Chips. [U]
const BIG_TIER := Pack.RARITY_RARE
const BIG_PART_LEVEL := 2
const BIG_MONEY := 20

const SECTION_KINDS: Array[String] = [PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_CHARM,
	PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY]
## Nur groß und ab dem zweiten Durchgang der Etappe; ihre Seltenheit steht fest.
const FIXED_KINDS: Array[String] = [PotPrize.ITEM_PROJECTOR, PotPrize.ITEM_POWERBANK]
## Charm-Seltenheit auf der Skala der Stücke; epische gibt es nicht.
const CHARM_TIERS := {Charm.RARITY_COMMON: Pack.RARITY_COMMON, Charm.RARITY_UNCOMMON: Pack.RARITY_COMMON,
	Charm.RARITY_RARE: Pack.RARITY_RARE, Charm.RARITY_LEGENDARY: Pack.RARITY_LEGENDARY}

const RULE_OPTIONS := 2
## Biß: so viele aller Seiten des Vorrats muß eine Augen-Regel mindestens und höchstens treffen. [U]
const BITE_MIN := 0.25
const BITE_MAX := 0.75

## Die Etappe ohne Regeln am Beginn; Arten und nächste Regeln jedes Balkens liegen schon aus.
static func roll_stage(run: GameRun, goal: int, quota: int, rng: RandomNumberGenerator = null) -> Stage:
	var stage := Stage.new(goal, quota)
	stage.set_kinds(roll_kinds(run, stage, rng))
	for i in Stage.BAR_COUNT:
		stage.deal_rules(i, roll_rules(run, stage, i, rng))
	return stage

# --- Stücke --------------------------------------------------------------------------

## Die Arten des laufenden Durchgangs der Mitte, je Abschnitt {kind, big, money}: verschieden, soweit es reicht, und
## zuerst solche, die Platz haben.
static func roll_kinds(run: GameRun, stage: Stage, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var bar := stage.bars[Stage.CENTER]
	var room := PotPrize.room_of(run)
	var big_pool := SECTION_KINDS.duplicate()
	if int(bar["runs"]) > 0:
		big_pool.append_array(FIXED_KINDS.filter(func(kind: String) -> bool: return kind_open(kind, room)))
	var used: Array[String] = []
	var out: Array[Dictionary] = [{"kind": _pick_kind(big_pool, used, room, rng), "big": true, "money": BIG_MONEY}]
	for k in int(bar["sections"]) - 1:
		out.insert(k, {"kind": _pick_kind(SECTION_KINDS, used, room, rng), "big": false, "money": 0})
	return out

static func _pick_kind(pool: Array[String], used: Array[String], room: Dictionary, rng: RandomNumberGenerator) -> String:
	var fresh := pool.filter(func(kind: String) -> bool: return not used.has(kind))
	var open := fresh.filter(func(kind: String) -> bool: return kind_open(kind, room))
	for left: Array[String] in [open, fresh, pool]:
		if not left.is_empty():
			var kind := left[_index(left.size(), rng)]
			used.append(kind)
			return kind
	return PotPrize.ITEM_STAMP

## Hat diese Art gerade überhaupt Platz? Stempel und Chips immer.
static func kind_open(kind: String, room: Dictionary) -> bool:
	match kind:
		PotPrize.ITEM_PART:
			return Pack.RARITIES.any(func(tier: int) -> bool: return not _parts_for(tier, 1, room, true).is_empty())
		PotPrize.ITEM_SOUL:
			return Pack.RARITIES.any(func(tier: int) -> bool: return not PotPrize._souls_of(tier, room).is_empty())
		PotPrize.ITEM_CHARM:
			return int(room["projectors"]) != 0
		PotPrize.ITEM_ENERGY:
			return int(room["energy"]) != 0
		PotPrize.ITEM_PROJECTOR:
			return int(room["ports"]) != 0
		PotPrize.ITEM_POWERBANK:
			return int(room["rows"]) != 0
	return true

## Was ein voller Abschnitt zahlt: [{item, extra (ein Doppel der Menge)}], erst das Stück samt Doppeln, dann die
## Chips des großen. Gewürfelt wird mit den Chancen von stage; ein leerer Platz zahlt nichts.
static func roll_pieces(run: GameRun, stage: Stage, slot: Dictionary, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if slot.is_empty():
		return out
	var room := PotPrize.room_of(run)
	for n in _copies(stage.amount_chance(), rng):
		out.append({"item": _earn(String(slot["kind"]), bool(slot["big"]), stage.rise_chance(), room, rng), "extra": n > 0})
	if int(slot["money"]) > 0:
		for n in _copies(stage.amount_chance(), rng):
			out.append({"item": PotPrize.chips(int(slot["money"]), BIG_TIER), "extra": n > 0})
	return out

static func _copies(chance: float, rng: RandomNumberGenerator) -> int:
	var sure := floori(chance + PotPrize.EPS)
	return 1 + sure + int(_hits(chance - sure, rng))

## Die Treppe der Seltenheit: jeder Wurf unter p steigt eine Stufe, bis legendär (Stage.odds_at nennt die Anteile).
static func roll_tier(p: float, from: int, rng: RandomNumberGenerator = null) -> int:
	var tier := from
	while tier < Pack.RARITY_LEGENDARY and _hits(p, rng):
		tier += 1
	return tier

## Ein Stück der angekündigten Art. Fehlt sie in der gewürfelten Seltenheit, gilt die nächstniedrigere, dann die höhere;
## ohne Platz fällt sie trotzdem und zahlt beim Nehmen ihren Ladenpreis.
static func _earn(kind: String, big: bool, p: float, room: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	match kind:
		PotPrize.ITEM_PROJECTOR:
			PotPrize._use(room, "ports")
			return PotPrize.projector_piece()
		PotPrize.ITEM_POWERBANK:
			PotPrize._use(room, "rows")
			return PotPrize.powerbank_piece()
	var rolled := roll_tier(p, BIG_TIER if big else Pack.RARITY_COMMON, rng)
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
	var kinds := SECTION_KINDS.duplicate()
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
	for charm: Charm in room["charm_pool"]:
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

static func _hits(chance: float, rng: RandomNumberGenerator) -> bool:
	return (rng.randf() if rng != null else randf()) < chance

# --- Regeln ------------------------------------------------------------------------------

## Was auf den laufenden Durchgang von Balken i folgt: zwei verschiedene Regeln zur Wahl; aus
## Gruppen, die der Balken nicht hat, erst danach eine vorhandene in schärferer Stufe. Leer = es gibt keine mehr.
static func roll_rules(run: GameRun, stage: Stage, i: int, rng: RandomNumberGenerator = null) -> Array[BarRule]:
	var rules: Array = stage.bars[i]["rules"]
	var held := rules.map(func(rule: BarRule) -> String: return rule.group)
	var sight := _sight(run)
	# Das Ziel darf nie am Einsatz eines Blocks scheitern: gilt die Regel vor ihm, fehlt die Gruppe BLOCK.
	var keeps_blocks := i == Stage.CENTER and int(stage.bars[i]["runs"]) + 1 < stage.quota
	var open := {}
	for group in BarRule.GROUPS:
		if held.has(group) or (keeps_blocks and group == BarRule.GROUP_BLOCK):
			continue
		var offers: Array[BarRule] = []
		for id in BarRule.ids_of(group):
			var rule := _first_biting(BarRule.make(id), rules, sight)
			if rule != null:
				offers.append(rule)
		if not offers.is_empty():
			open[group] = offers
	var out: Array[BarRule] = []
	var fresh: Array = open.keys()
	while out.size() < RULE_OPTIONS and not open.is_empty():
		if fresh.is_empty():
			fresh = open.keys()
		var group: String = fresh.pop_at(_index(fresh.size(), rng))
		var offers: Array[BarRule] = open[group]
		out.append(offers.pop_at(_index(offers.size(), rng)))
		if offers.is_empty():
			open.erase(group)
	var sharper: Array[BarRule] = []
	for rule: BarRule in rules:
		if rule.can_tighten() and _bites(rule.tightened(), rules, sight):
			sharper.append(rule.tightened())
	while out.size() < RULE_OPTIONS and not sharper.is_empty():
		out.append(sharper.pop_at(_index(sharper.size(), rng)))
	return out

## Die mildeste Stufe, die etwas kostet (null = keine).
static func _first_biting(rule: BarRule, rules: Array, sight: Dictionary) -> BarRule:
	while not _bites(rule, rules, sight):
		if not rule.can_tighten():
			return null
		rule = rule.tightened()
	return rule

## Was der Filter vom Vorrat sieht: je Block, der noch spielt, die gezeigten Augen seiner Würfel.
static func _sight(run: GameRun) -> Dictionary:
	var charm_ids := run.charm_ids()
	var faces: Array = []
	var blocks: Array[Dictionary] = []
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
		if run.uses_left(k) > 0:
			blocks.append({"dice": dice, "fresh": run.is_first_use(k)})
	return {"faces": faces, "blocks": blocks, "usual": run.usual_combos()}

## Biß-Filter: die Regel kostet etwas, und mit allen Regeln des Balkens kann noch ein Block werten.
static func _bites(rule: BarRule, rules: Array, sight: Dictionary) -> bool:
	if rule.group == BarRule.GROUP_PIPS:
		var ctx := Stage.ctx_of([rule])
		var hit := 0
		var total := 0
		for shown: Array[int] in sight["faces"]:
			total += shown.size()
			hit += shown.size() - DiceScoring.legal_indices(shown, ctx).size()
		if hit < BITE_MIN * total or hit > BITE_MAX * total:
			return false
	var all: Array = rules.filter(func(held: BarRule) -> bool: return held.id != rule.id)
	all.append(rule)
	for block: Dictionary in sight["blocks"]:
		if _block_can_score(block, all, sight["usual"]):
			return true
	return false

static func _block_can_score(block: Dictionary, rules: Array, usual: Array[String]) -> bool:
	var most := DieNet.LINE.size()
	for rule: BarRule in rules:
		match rule.id:
			BarRule.NARROW:
				most = rule.value()
			BarRule.FULL_COUNT:
				if (block["dice"] as Array).size() < rule.value():
					return false
			BarRule.FRESH:
				if not block["fresh"]:
					return false
	var ctx := Stage.ctx_of(rules, usual)
	# Je Würfel die Kombinationsziffern, die er noch zeigen darf.
	var digits: Array[Dictionary] = []
	for die: Dictionary in block["dice"]:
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
