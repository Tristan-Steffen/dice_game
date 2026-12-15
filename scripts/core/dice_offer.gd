class_name DiceOffer
extends RefCounted
## Würfel-Vorlagen, der Augen-Rahmen der Fortschrittsstufe und der Zug der SEELEN
## (Seelen-Karten, Seelen-Pakete). Würfel werden nicht mehr verkauft.

## Vorlagen: values = erlaubte Augenzahlen je Seite; pasch=true erzeugt gehäufte hohe Seiten.
const TEMPLATES := [
	{"name": "Kraftwürfel", "style_id": "power", "count": 1, "price": 11, "values": [3, 4, 5, 6]},
	{"name": "Paschwürfel", "style_id": "pasch", "count": 1, "price": 12, "pasch": true},
	{"name": "Gerade Würfel", "style_id": "even", "count": 2, "price": 9, "values": [2, 4, 6]},
	{"name": "Ungerade Würfel", "style_id": "odd", "count": 2, "price": 7, "values": [1, 3, 5]},
	{"name": "Niedrige Serie", "style_id": "low", "count": 3, "price": 4, "values": [1, 2]},
	{"name": "Kleinserie", "style_id": "small", "count": 3, "price": 5, "values": [1, 2, 3]},
]

## Größte Augenzahl, die eine Vorlage von sich aus hergibt.
const MAX_TEMPLATE_FACE := 6
## Wachstum des Augen-Rahmens je Fortschrittsstufe: bis Stufe 10 verachtfacht er
## sich, aus einer 6 wird also eine ~48. Stufe 1 lässt den Würfel EXAKT so, wie er
## immer war - die besseren Würfel SIND der Fortschritt, deshalb bleibt der Preis,
## wo er ist. Für die Erkennung ändert sich nichts: die
## Kombinationsziffer ist seit jeher Wert % 10, eine 50 paart also als 0.
const TIER_FACE_GROWTH := 7.0 / 9.0
## Streuung um den Rahmen, damit nicht jeder Würfel dieselben runden Zahlen trägt.
const FACE_JITTER := 0.12

## Rahmen-Faktor der Augenzahlen auf dieser Fortschrittsstufe (Stufe 1 = 1.0).
static func tier_face_factor(tier: int) -> float:
	return 1.0 + TIER_FACE_GROWTH * float(clampi(tier, 1, GameRun.TIER_MAX) - 1)

## Größte Augenzahl, die auf dieser Stufe überhaupt fallen kann - die Obergrenze
## der Kurve, nicht ihr Regelfall. Kein Aufrufer im Spiel: sie ist das Orakel, an
## dem die Testreihe die echten Würfe misst, ohne die Formel nachzubauen.
static func max_face_for(tier: int) -> int:
	return maxi(MAX_TEMPLATE_FACE,
		int(round(float(MAX_TEMPLATE_FACE) * tier_face_factor(tier) * (1.0 + FACE_JITTER))))

## Chance von roll_essence ohne guaranteed.
const ESSENCE_CHANCE := 0.75

## Gewichte innerhalb der Träger - Handelsgase sind Flaschenware, Phänomene die
## Ausnahme.
const ESSENCE_RARITY_WEIGHTS := {
	Essence.Rarity.COMMON: 70,
	Essence.Rarity.RARE: 20,
	Essence.Rarity.EPIC: 8,
	Essence.Rarity.LEGENDARY: 2,
}

## Trägt der Würfel schon eine veredelte Seite?
static func has_doped_side(def: DieDefinition) -> bool:
	for f in def.levels.size():
		if def.levels[f] >= DieMaterial.MAX_LEVEL:
			return true
	return false

## Einzelner Würfel gemäß Vorlage: Seiten aus values, oder bei pasch=true
## 3..4 gleiche hohe Seiten plus Rest zufällig.
static func make_die(t: Dictionary, tier: int = 1) -> DieDefinition:
	var def := DieDefinition.new()
	var faces: Array[int] = []
	if t.get("pasch", false):
		var pasch_value: int = [3, 4, 5, 6].pick_random()
		var repeats: int = randi_range(3, 4)
		for i in 6:
			faces.append(pasch_value if i < repeats else randi_range(1, 6))
		faces.shuffle()
	else:
		var values: Array = t["values"]
		for i in 6:
			faces.append(int(values.pick_random()))
	# Der Laden wächst mit dem Casino; Stufe 1 läßt die Vorlage unverändert.
	var factor := tier_face_factor(tier)
	if factor > 1.0:
		for i in faces.size():
			faces[i] = _scaled_face(faces[i], factor)
	def.faces = faces
	def.style_id = t["style_id"]
	def.display_name = t["name"]
	return def

## Eine Seite auf den Stufen-Rahmen heben. Der Faktor gibt den Rahmen, die Streuung
## bricht die runden Zahlen auf; kleiner als vorher wird eine Seite nie.
static func _scaled_face(value: int, factor: float) -> int:
	var grown := float(value) * factor
	return maxi(value, int(round(grown + randf_range(-FACE_JITTER, FACE_JITTER) * grown)))

## Würfelt die Essenz eines Angebots-Würfels aus ("" = essenzlos). Schwarzmarkt-
## Essenzen liegen NIE im normalen Handel; Unikate nur einzeln und nur, solange
## der Spieler keins besitzt (dieselbe Ausschluss-Regel wie bei den Charms).
## guaranteed überspringt den Chancen-Wurf (Prämien-Würfel tragen immer eine
## Seele). Die Unikat-Sperre gilt weiter - läuft der Topf dadurch
## leer, rückt ein NICHT-Unikat nach, statt den Würfel seelenlos zu lassen.
## chance/boost: die Seelen-Regel des Ladens (Seelenmarkt, Seelenlos); boost hebt das
## Gewicht jeder Seele über "häufig".
static func roll_essence(owned_essences: Array[String] = [], allow_unique: bool = true,
		guaranteed: bool = false, chance: float = ESSENCE_CHANCE, boost: float = 1.0) -> String:
	if not guaranteed and randf() >= chance:
		return ""
	var pool: Array[Essence] = []
	for essence in Essence.tradeable():
		if essence.unique and (not allow_unique or owned_essences.has(essence.id)):
			continue
		pool.append(essence)
	if pool.is_empty() and guaranteed:
		for essence in Essence.tradeable():
			if not essence.unique:
				pool.append(essence)
	if pool.is_empty():
		return ""
	var total := 0.0
	for candidate in pool:
		total += _essence_weight(candidate, boost)
	var pick := randf() * total
	for candidate in pool:
		pick -= _essence_weight(candidate, boost)
		if pick < 0.0:
			return candidate.id
	return pool[pool.size() - 1].id

static func _essence_weight(essence: Essence, boost: float) -> float:
	var weight := float(ESSENCE_RARITY_WEIGHTS.get(essence.rarity, 1))
	return weight * boost if essence.rarity != Essence.Rarity.COMMON else weight

## Die Seltenheit einer gehobenen Seele: gewürfelt wie im Laden (boost hebt alles über
## gewöhnlich), dann um lift Stufen höher.
static func _lifted_rarity(lift: int = 1, boost: float = 1.0) -> int:
	var total := 0.0
	for key in ESSENCE_RARITY_WEIGHTS:
		total += _rarity_weight(int(key), boost)
	var pick := randf() * total
	var rarity := int(Essence.Rarity.COMMON)
	for key in ESSENCE_RARITY_WEIGHTS:
		pick -= _rarity_weight(int(key), boost)
		if pick < 0.0:
			rarity = int(key)
			break
	return mini(rarity + lift, int(Essence.Rarity.LEGENDARY))

static func _rarity_weight(rarity: int, boost: float) -> float:
	var weight := float(ESSENCE_RARITY_WEIGHTS[rarity])
	return weight * boost if rarity != int(Essence.Rarity.COMMON) else weight

## Wett-Gewinn: ab diesem Gewinnwert (in $) trägt die Seelen-Karte diese Seltenheit.
const BET_SOUL_STEPS := [[32, Essence.Rarity.LEGENDARY], [20, Essence.Rarity.EPIC],
	[12, Essence.Rarity.RARE]]

## Seltenheit der Seelen-Karte einer Wette zum Gewinnwert (-1 = gewöhnlich).
static func bet_soul_rarity(value: int) -> int:
	for step: Array in BET_SOUL_STEPS:
		if value >= int(step[0]):
			return int(step[1])
	return -1

## Eine handelbare Seele GENAU dieser Seltenheit; ist der Topf leer (Unikate im
## Besitz), eine Seltenheit tiefer.
static func roll_essence_of_rarity(owned_essences: Array[String], rarity: int) -> String:
	for r in range(rarity, -1, -1):
		var pool: Array[Essence] = []
		for essence in Essence.tradeable():
			if int(essence.rarity) != r:
				continue
			if essence.unique and owned_essences.has(essence.id):
				continue
			pool.append(essence)
		if not pool.is_empty():
			return pool.pick_random().id
	return ""

## Bis zu count verschiedene handelbare Seelen GENAU dieser Seltenheit, ohne exclude und ohne
## Unikate im Besitz (Seelenschmiede); weniger, wenn der Topf nicht reicht.
static func soul_options(owned_essences: Array[String], rarity: int, exclude: String, count: int,
		rng: RandomNumberGenerator = null) -> Array[String]:
	var pool: Array[String] = []
	for essence in Essence.tradeable():
		if int(essence.rarity) != rarity or essence.id == exclude:
			continue
		if essence.unique and owned_essences.has(essence.id):
			continue
		pool.append(essence.id)
	var out: Array[String] = []
	while out.size() < count and not pool.is_empty():
		var at := rng.randi_range(0, pool.size() - 1) if rng != null else randi_range(0, pool.size() - 1)
		out.append(pool[at])
		pool.remove_at(at)
	return out

# --- SEELEN-PAKETE ---------------------------------------------------------------------

## Edel hebt jede Karte mit dieser Chance um eine Seltenheit.
const SOUL_FINE_LIFT_CHANCE := 0.5

## Die Seltenheiten der Optionen eines Seelen-Pakets: Standard nach ESSENCE_RARITY_WEIGHTS,
## Edel hebt je Karte mit 50 % um eine Stufe, Royal garantiert eine ab episch, das
## Hinterzimmer würfelt ab selten; lift (Seelenmarkt) hebt danach jede Karte.
static func soul_pack_rarities(card_pack: CardPack, lift: int = 0,
		rng: RandomNumberGenerator = null) -> Array[int]:
	var out: Array[int] = []
	var floor_rarity := int(Essence.Rarity.RARE) if card_pack.secret else int(Essence.Rarity.COMMON)
	for i in CardPack.OPTIONS:
		var rarity := _roll_rarity(floor_rarity, rng)
		if not card_pack.secret and card_pack.quality == CardPack.QUALITY_FINE \
				and _unit(rng) < SOUL_FINE_LIFT_CHANCE:
			rarity += 1
		out.append(rarity)
	if not card_pack.secret and card_pack.quality == CardPack.QUALITY_ROYAL \
			and out.max() < int(Essence.Rarity.EPIC):
		out[mini(int(_unit(rng) * out.size()), out.size() - 1)] = _roll_rarity(int(Essence.Rarity.EPIC), rng)
	for i in out.size():
		out[i] = mini(out[i] + maxi(lift, 0), int(Essence.Rarity.LEGENDARY))
	return out

## Die drei Seelen-Karten eines Seelen-Pakets: ohne Dublette, kein Unikat aus owned und
## keines zweimal. owned = GameRun.owned_essence_ids (Würfel UND Karten).
static func roll_soul_cards(card_pack: CardPack, owned: Array[String], lift: int = 0,
		rng: RandomNumberGenerator = null) -> Array[Pack]:
	var out: Array[Pack] = []
	if card_pack == null:
		return out
	var taken: Array[String] = owned.duplicate()
	var chosen: Array[String] = []
	var floor_rarity := int(Essence.Rarity.RARE) if card_pack.secret else int(Essence.Rarity.COMMON)
	for rarity in soul_pack_rarities(card_pack, lift, rng):
		var soul := _soul_for(rarity, floor_rarity, card_pack.secret, taken, chosen, rng)
		if soul == "":
			continue
		chosen.append(soul)
		if Essence.by_id(soul).unique:
			taken.append(soul)
		out.append(Pack.essence_card(soul))
	return out

## Eine Seelen-Karte genau dieser Seltenheit (Wett-Gewinn); null = Topf leer.
static func soul_card_of_rarity(owned: Array[String], rarity: int) -> Pack:
	var soul := roll_essence_of_rarity(owned, rarity)
	return Pack.essence_card(soul) if soul != "" else null

## Eine Seele dieser Seltenheit; leer weicht sie nach unten bis floor, dann nach oben aus.
static func _soul_for(rarity: int, floor_rarity: int, secret: bool, taken: Array[String],
		chosen: Array[String], rng: RandomNumberGenerator) -> String:
	var order: Array[int] = []
	for r in range(rarity, floor_rarity - 1, -1):
		order.append(r)
	for r in range(rarity + 1, int(Essence.Rarity.LEGENDARY) + 1):
		order.append(r)
	for r in order:
		var pool: Array[Essence] = []
		for essence in (Essence.all() if secret else Essence.tradeable()):
			if int(essence.rarity) != r or chosen.has(essence.id):
				continue
			if essence.unique and taken.has(essence.id):
				continue
			pool.append(essence)
		if not pool.is_empty():
			return pool[mini(int(_unit(rng) * pool.size()), pool.size() - 1)].id
	return ""

## Eine Seltenheit nach ESSENCE_RARITY_WEIGHTS, ab floor_rarity.
static func _roll_rarity(floor_rarity: int, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for key in ESSENCE_RARITY_WEIGHTS:
		if int(key) >= floor_rarity:
			total += float(ESSENCE_RARITY_WEIGHTS[key])
	var pick := _unit(rng) * total
	for key in ESSENCE_RARITY_WEIGHTS:
		if int(key) < floor_rarity:
			continue
		pick -= float(ESSENCE_RARITY_WEIGHTS[key])
		if pick < 0.0:
			return int(key)
	return int(Essence.Rarity.LEGENDARY)

static func _unit(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()
