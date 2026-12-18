class_name GameRun
extends RefCounted
## Persistenter Zustand eines Spiellaufs: Geld, Würfel-Pool, Charms, Gravuren,
## Rundenfortschritt. Reine Daten + Ökonomie, keine Nodes; UI mutiert den
## Zustand nur über die Methoden hier und hört auf die Signale.

signal money_changed(money: int)
signal charms_changed
signal packs_changed
## Die Steckplätze einer Kombination haben sich geändert (Einbau, Umstecken,
## Stilllegung). Brücken lesen den Nachbarn - Anzeigen frischen darum alle auf.
signal combo_parts_changed(combo_key: String)
signal pending_parts_changed
signal side_bets_changed
signal clauses_changed
## Ein Pool-Würfel hat seinen Inhalt geändert (Kauf, Paket, Gravur, Nehmen-
## Effekt, Testmodus). EINZIGER Auffrischungs-Weg der Würfel-Anzeigen: die Trays,
## die Grubenwürfel und die Gravur-Station hängen alle hier - Instanzen werden
## NIE getauscht (become), also reicht ein Signal ohne Index.
signal pool_changed
signal energy_changed(value: int)
signal secret_stock_changed
signal projectors_changed
## Die Serie der Werkbank hat sich geändert (Prägen, Slots, verbrauchte Karten).
signal press_changed
## Topf: Inhalt, Reihe, nächste Ware oder gezahlte Balken haben sich geändert.
signal pot_changed
## Etappe, Boss-Angebot oder Boss-Runde haben sich geändert.
signal leg_changed
## Expansions und Patches (Welle 2).
signal expansions_changed
## Die STATION der Werkstatt hat gewechselt (station).
signal station_changed

const POOL_SIZE := 30
## Je PROJEKTOR ein Charm-Platz; jeder hängt an einem der USB-Ports des Tisches.
const START_PROJECTORS := 3
const MAX_PROJECTORS := 10
## ⚡-Preis je Projektor im Schwarzmarkt: Schritt × (schon dazugekommene + 1).
const PROJECTOR_PRICE_STEP := 5
const SECRET_PROJECTOR_CHANCE := 0.15
## Statisch, damit Tests die Auslage festhalten können.
static var secret_projector_chance := SECRET_PROJECTOR_CHANCE
const BASE_GOAL := 200
## Blind-Kurve: Wachstum beim Eintritt in eine normale Runde = BASE + STEP × (leg_round − 1).
const BLIND_GROWTH_BASE := 0.15
const BLIND_GROWTH_STEP := 0.05
## Gerundet wird nur das Ziel (abwärts auf Vielfache davon), nie der Akkumulator.
const BLIND_ROUNDING := 5
## Eine Etappe: so viele normale Runden, dann bietet sich der Boss an.
const LEG_ROUNDS := 4
## Der fünfte Boss beendet den Lauf.
const BOSS_COUNT := 5
## Boss-Ziel in Vielfachen des UNGERUNDETEN Blinds; Hohe Erwartungen verdoppelt es.
const BOSS_GOAL_FACTOR := 2.5
const BOSS_HIGH_GOAL_FACTOR := 5.0
## Der Boss-Sieg zahlt wie diese Überladung in den Topf, jeder Aufschub eine mehr.
const BOSS_POT_NUMBER := 6
## Laufwerte: typische Rundenpunkte über so viele Runden, der Trend über so viele.
const SCORE_WINDOW := 3
const TREND_WINDOW := 4
## Energie über dem Deckel wird beim Nehmen des Topfs zu so viel Geld je ⚡.
const POT_ENERGY_MONEY := 3

## Überladung: Stufe 1 ist der Blind, Stufe 2 ein halber, danach verdoppelt sich der Balken.
## Der Punktestand ist kumulativ; die Boss-Runde hat genau eine Stufe.
const OVERCHARGE_STAGES := 5

## FORTSCHRITTSSTUFE: aus der Rundenzahl gerechnet (progress_tier). Sie trägt jede
## Leiter, die mit dem Lauf wächst - Laden, Wetten, Börse.
const ROUNDS_PER_TIER := 3
const TIER_MAX := 10

## Feste Shop-Platzzahlen: drei Charms und vier Paket-Plätze in festen Bahnen
## (SHOP_PACK_LANES). Mit der Stufe wächst nur die Qualität.
const SHOP_CHARM_SLOTS := 3
const SHOP_PACK_PLACES := 4

## Ab dieser Fortschrittsstufe führt auch das normale Regal Sonderposten - vorher
## gibt es sie einzig im Hinterzimmer.
const SHOP_SPECIAL_TIER := 8
## Chance je Auslage, dass einer dabei ist; auf der letzten Stufe liegt öfter
## einer aus als nicht.
const SHOP_SPECIAL_CHANCE := {8: 0.25, 9: 0.4, 10: 0.55}

## Schwellen der Fortschrittsstufe.
const TIER_RARITY_UNCOMMON := 6
const TIER_CHEAP_FLIP := 8    # halbierte Blätter-Gebühr
const TIER_RARITY_RARE := 9
const TIER_RARITY_LEGENDARY := 10

var money: int = 0:
	set(value):
		money = value
		money_changed.emit(money)

var round_number: int = 1
var round_goal: int = BASE_GOAL
## Der Blind ungerundet - Wachstum und dauerhafte Hebungen multiplizieren HIER.
var blind_value: float = float(BASE_GOAL)
## Wirklich gespielter Blind je geschaffter Runde (Index = Runde − 1) für den Fahrplan.
var blind_history: Array[int] = []
## Erreichte Punkte je BEENDETER Runde, Index wie blind_history.
var round_scores: Array[int] = []
## Punkte der laufenden Runde - die EINE Quelle; scene_root bucht seine Hände hierher.
var round_points: int = 0
## Höchste Punktzahl einer einzelnen Hand im Lauf.
var best_hand: int = 0

## Wirkende Boss-Kondition als {id, round}; sie wirkt nur in ihrer Runde.
var active_clauses: Array[Dictionary] = []

# --- Rundenfolge: Etappen zu LEG_ROUNDS Runden, dann der Boss auf Ansage ---
var bosses_beaten := 0
## Normale Runde in der Etappe (1..); Boss-Runden zählen nicht.
var leg_round := 1
## Aufschübe der laufenden Etappe.
var postponed := 0
## Das liegende Angebot {clause, soul, number, goal}; leer = keins.
var boss_offer: Dictionary = {}
## Die laufende Runde ist eine angenommene Boss-Runde.
var in_boss_round := false
## Kondition und Seele der laufenden Boss-Runde ("" = keine).
var boss_clause := ""
var boss_soul := ""
## Nie zweimal hintereinander dieselbe Kondition.
var last_boss_clause := ""
## Der Lohn der laufenden Boss-Runde ist gebucht.
var boss_paid := false

# --- Der Topf ---
var pot := Pot.new()
## Höchste Überladung, die in dieser Runde schon eingezahlt hat.
var bars_paid := 0
## Schornsteinfeger: der punktfreie erste Fumble dieser Runde ist verbraucht.
var chimney_used_this_round := false

## Gedrosselte Kombinationen dieser Runde (leer = keine); nur Allrounder und
## Standardprotokoll lassen sie mit jeder genommenen Hand wachsen.
var throttled_combos: Array[String] = []

## Immer genau POOL_SIZE Einträge, jeder eine EIGENE DieDefinition-Instanz,
## damit eine Ätzung nie mehrere Würfel zugleich verändert.
var owned_pool: Array[DieDefinition] = []
var owned_charms: Array[Charm] = []
## Versiegelte Pakete im Werkstatt-Lager; sie warten dort beliebig lange. Eine
## Aufwertung existiert nur SO oder angewendet - einen losen Vorrat gibt es nicht.
## Es faßt STORE_CAPACITY; was nicht paßt, wartet in store_waiting.
var owned_packs: Array[Pack] = []
## Laufende Paket-Nummer: _stash_pack stempelt sie beim Einlagern. An ihr hängen
## Lager-Platz, Vormerkung und Körper - Indizes brechen beim Umsortieren.
var pack_serial: int = 0
## Platzierte Nebenwetten der kommenden Runde; am Rundenende geprüft und geleert.
var active_side_bets: Array[SideBet] = []
## Steckplätze je Kombination (Key -> Array aus ComboPart oder null, Länge =
## socket_count). Gelesen wird über parts_of, geschrieben nur hier.
var combo_parts: Dictionary = {}
## Gekaufte oder gewonnene Module, die noch ihren Steckplatz suchen (die Strecke bis
## zur Wahl, kein Lager).
var pending_parts: Array[ComboPart] = []

# Zustand der Effektkatalog-Charms:
## Echte Fumbles des Laufs (sinkt nie) und der laufenden Etappe.
var farkle_count: int = 0
var leg_fumbles: int = 0
var lumpensammler_value: int = 0  # Glückszahl, je Runde neu (0 = kein Lumpensammler)
var old_penny_payouts: int = 0  # Glücksgroschen: wächst erst NACH jeder Auszahlung
## Rampenlicht: die hervorgehobene Kombination dieser Runde ("" = keine) und ob
## sie schon kassiert wurde - je Runde höchstens EIN Wachstum.
var spotlight_combo: String = ""
var spotlight_claimed_this_round: bool = false
## Dauerhaftes Wachstum je Kombination (key -> Vector2i(Basispunkte, Mult)).
var combo_growth: Dictionary = {}
const SPOTLIGHT_POINTS := 5
const SPOTLIGHT_MULT := 1

## Speicher der Phosphoreszenz je Würfel-Exemplar (Instanz-id des DieDefinition):
## Basispunkte, und unter der Leuchtstoffröhre auch der Mult. Beide SAMMELN über
## den ganzen Run - sie sterben erst mit dem Run, nicht mit der Runde.
var essence_phosphor_store: Dictionary = {}
var essence_phosphor_mult: Dictionary = {}
## Auslösungen und Krits der bisherigen Hände DIESER Runde - Dunkelkammer und
## Gewitterfront schleppen sie in die nächste Hand mit.
var round_trigger_count: int = 0
var round_crit_count: int = 0
## Fumbles dieser Runde (Vulkanblitz) und der RUN-lange Zähler der Fumbles, bei
## denen ein Vulkanblitz in der Grube lag. Der zweite wird immer mitgeführt; ob
## er zählt, entscheidet allein die Aschewolke.
var round_fumbles: int = 0
var ash_fumbles: int = 0
## Materiallose Würfel, die diese Runde schon gewertet haben (Neonmarker).
var round_bare_dice: int = 0
## Würfel-Exemplare, die diese Runde schon gewertet haben - ihre nächste Wertung
## ist keine Erstwertung mehr (Sternschnuppe, Gammablitz).
var die_scored_this_round: Dictionary = {}

static func new_run() -> GameRun:
	var run := GameRun.new()
	for i in POOL_SIZE:
		run.owned_pool.append(DieDefinition.standard())
	run._roll_secret_stock()  # der Schwarzmarkt steht ab Runde 1 offen
	return run

## Wirkende Charm-ids für Wertungen: Totems (Papagei/Echo) liefern die id ihres
## Nachbarn statt der eigenen; ein Totem auf Totem/Leere bleibt wirkungslos.
func charm_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry in _resolved_charms():
		ids.append(entry["id"])
	return ids

## Besitz-Slot je Position aus charm_ids(). Ein Totem ohne Nachbarn fällt aus
## der Wirkungsliste heraus, dadurch verschieben sich die Positionen gegen die
## Besitz-Slots - wer einen Charm ANZEIGEN will (Vitrine, Dock-Pad), muss
## hierüber umrechnen.
func charm_slots() -> Array[int]:
	var slots: Array[int] = []
	for entry in _resolved_charms():
		slots.append(int(entry["slot"]))
	return slots

## Wirkende Charms als {id, slot}: ein Totem übernimmt die WIRKUNG des Nachbarn,
## behält aber SEINEN Besitz-Slot - dort steht seine Vitrine.
func _resolved_charms() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in owned_charms.size():
		var charm_id := owned_charms[i].id
		match charm_id:
			Charm.PARROT_TOTEM:
				charm_id = _neighbor_id(i - 1)
			Charm.ECHO_TOTEM:
				charm_id = _neighbor_id(i + 1)
		if charm_id != "":
			result.append({"id": charm_id, "slot": i})
	return result

## Rohe ids ohne Totem-Auflösung - für Besitz-Prüfungen und Anzeige.
func owned_charm_ids() -> Array[String]:
	var ids: Array[String] = []
	for charm in owned_charms:
		ids.append(charm.id)
	return ids

func _neighbor_id(index: int) -> String:
	if index < 0 or index >= owned_charms.size():
		return ""
	var neighbor_id := owned_charms[index].id
	if neighbor_id == Charm.PARROT_TOTEM or neighbor_id == Charm.ECHO_TOTEM:
		return ""  # Totems kopieren keine Totems
	return neighbor_id

## Jede Geld-Buchung des Laufs.
func add_money(amount: int) -> void:
	money += amount
	_check_wraparound()

## Rücknahme einer AUSGABE (Kleingedrucktes): keine Einnahme.
func refund_money(amount: int) -> void:
	money += maxi(0, amount)

# --- Kaufkraft: der EINE Weg jeder Kauf-Prüfung (Overflow hängt hier ein) ---

## Schuldenrahmen in Dollar (0 = keine Schulden erlaubt).
func credit_limit() -> int:
	return rig.credit_limit()

func can_afford(price: int) -> bool:
	return money - maxi(price, 0) >= -credit_limit()

# --- Fortschrittsstufe ---------------------------------------------------------

## 1..TIER_MAX aus der Rundenzahl: eine Stufe je ROUNDS_PER_TIER Runden.
func progress_tier() -> int:
	return tier_for_round(round_number)

static func tier_for_round(round_n: int) -> int:
	return clampi(1 + (round_n - 1) / ROUNDS_PER_TIER, 1, TIER_MAX)

func fumble_hint() -> String:
	var lines := fumble_readers()
	var head := "%d in dieser Etappe." % leg_fumbles
	if lines.is_empty():
		return head + " Noch liest nichts den Zähler."
	var nl := String.chr(10)
	return head + nl + nl.join(lines)

## --- Aus der Fortschrittsstufe abgeleitete Leitern ----------------------------
## Alles läuft über diese Abfragen, damit Aufrufer nie rohe Stufen vergleichen.

## Wirksame Zahl an Überladungs-Stufen: die Boss-Runde hat genau eine, ihr Ziel.
func max_overcharge_stages() -> int:
	return 1 if is_boss_round() else OVERCHARGE_STAGES

## Halbierte Nachschub-Gebühr ab TIER_CHEAP_FLIP (stapelt mit dem Wechselgeld-Charm).
func shop_flip_fee_factor() -> float:
	return 0.5 if progress_tier() >= TIER_CHEAP_FLIP else 1.0

## Die Fortschrittsstufe, mit der der LADEN würfelt (Seltenheit, Multiplikator,
## Sonderposten, Würfel-Augen).
func shop_tier() -> int:
	return progress_tier()

## Ob ein Paket-Platz belegt wird.
func shop_seat_offered(seat: int) -> bool:
	return seat >= 0 and seat < SHOP_PACK_PLACES

## Die Bahn (LANE_*) eines Paket-Platzes - fest, nie gewürfelt.
static func shop_pack_kind_for(seat: int) -> int:
	return SHOP_PACK_LANES[clampi(seat, 0, SHOP_PACK_LANES.size() - 1)]

## Raritäts-Stufe der Shop-Ware: 0 keine, 1 ungewöhnlich, 2 selten, 3 legendär.
## Steuert den garantierten Premium-Charm + die Gravur-Mindestrarität.
func shop_rarity_tier() -> int:
	var tier := shop_tier()
	if tier >= TIER_RARITY_LEGENDARY:
		return 3
	if tier >= TIER_RARITY_RARE:
		return 2
	if tier >= TIER_RARITY_UNCOMMON:
		return 1
	return 0

func shop_charm_slots() -> int:
	return SHOP_CHARM_SLOTS

func shop_pack_places() -> int:
	return SHOP_PACK_PLACES

## Chance auf EINEN Sonderposten in der Auslage (0 = keiner). Höchstens einer je
## Doppelseite: er ersetzt einen zufälligen Paket-Platz, statt einen dazuzustellen.
func shop_special_chance() -> float:
	var tier := shop_tier()
	if tier < SHOP_SPECIAL_TIER:
		return 0.0
	return float(SHOP_SPECIAL_CHANCE.get(tier, 0.0))

## Debug-Lieferung: count Regal-Karten je Sorte (Zahl, Material, Rune), gewürfelt wie
## aus Laden-Paketen auf dieser Fortschrittsstufe. Bucht nichts.
static func debug_cards(count: int, tier: int,
		rng: RandomNumberGenerator = null) -> Array[Pack]:
	tier = clampi(tier, 1, TIER_MAX)
	var qualities := CardPack.shop_quality_weights(tier)
	var out: Array[Pack] = []
	for sort in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL, CardPack.SORT_RUNE]:
		for i in count:
			var pack := CardPack.make(sort, CardPack._pick_index(qualities, rng))
			out.append(pack.front_card(rng))
	return out

## Boss geschafft (Buchung vor dem Licht): die Kondition verfällt, die Seelen-Karte geht ins
## Lager, verkaufte Schubfächer füllen sich nach, der Topf bekommt Überladung
## BOSS_POT_NUMBER + Aufschübe, danach steht die Topf-Entscheidung.
## {soul_card: Pack oder null, receipt, won: Lauf gewonnen, decision: Beleg von open_pot_decision}.
func grant_boss_reward(rng: RandomNumberGenerator = null) -> Dictionary:
	if not in_boss_round or boss_paid:
		return {}
	boss_paid = true
	var soul := boss_soul
	if soul == "":
		soul = DiceOffer.roll_essence(owned_essence_ids(), true, true)
	var card := Pack.essence_card(soul)
	if card != null:
		grant_pack(card)
	restock_sold_secret_offers()
	settle_clauses()
	var receipt := pot.deposit(BOSS_POT_NUMBER + postponed, pot.factor(), pot_deposit_bonus(), rng)
	bosses_beaten += 1
	rig.new_leg()
	_roll_rig_offers(rng)
	var decision := open_pot_decision()
	pot_changed.emit()
	leg_changed.emit()
	return {"soul_card": card, "receipt": receipt, "won": run_won(), "decision": decision}

## Kauft einen Charm - der Preis wird nur fällig, wenn der Dock ihn auch aufnimmt.
func purchase_charm(charm: Charm, price: int) -> bool:
	if charms_full():
		return false
	add_money(-price)
	return _grant_charm(charm)

var projectors: int = START_PROJECTORS

func charm_capacity() -> int:
	return projectors

## Sind alle Projektoren belegt, gibt es KEINE Warteschlange - ein weiterer Charm ist
## nicht kaufbar.
func charms_full() -> bool:
	return owned_charms.size() >= charm_capacity()

## -1 = alle Ports belegt.
func projector_price() -> int:
	if projectors >= MAX_PROJECTORS:
		return -1
	return PROJECTOR_PRICE_STEP * (projectors - START_PROJECTORS + 1)

func _add_projector() -> void:
	projectors += 1
	projectors_changed.emit()
	charms_changed.emit()  # ein Platz ist frei geworden: Läden und Reihe ziehen nach

## Einziger Einzug eines Charms - Laden wie Schwarzmarkt gehen hier durch, damit
## der Sonderfall Lumpensammler (Glückszahl sofort würfeln) nie auseinanderläuft.
## false = der Dock ist voll, der Charm ist NICHT eingezogen.
func _grant_charm(charm: Charm) -> bool:
	if charms_full():
		return false
	owned_charms.append(charm)
	if charm.id == Charm.RAG_COLLECTOR:
		_roll_lumpensammler_value()
	charms_changed.emit()
	return true

## Reihenfolge ist spielrelevant: Totems kopieren Nachbarn, sie bestimmt die
## Tisch-Plätze (CharmRowView).
func move_charm(from_index: int, to_index: int) -> void:
	if from_index == to_index \
			or from_index < 0 or from_index >= owned_charms.size() \
			or to_index < 0 or to_index >= owned_charms.size():
		return
	var fixed: Array[int] = []
	var order := _order_around(owned_charms.size(), from_index, to_index, fixed)
	if order.is_empty():
		return
	var next: Array[Charm] = []
	for i in order:
		next.append(owned_charms[i])
	owned_charms.assign(next)
	charms_changed.emit()

## Effektiver Verkaufserlös des Charms auf Platz index (Basis + Charm-Boni).
func charm_sell_value(index: int) -> int:
	if index < 0 or index >= owned_charms.size():
		return 0
	return CharmEffects.charm_sell_value(owned_charms[index].sell_value, charm_ids())

## Verkauft den Charm auf Platz index: entfernt ihn, Erlös aufs Konto.
func sell_charm(index: int) -> void:
	if index < 0 or index >= owned_charms.size():
		return
	var value := charm_sell_value(index)
	owned_charms.remove_at(index)
	add_money(value)
	charms_changed.emit()

# --- Pakete (Kauf im Laden, Öffnen in der Werkstatt) --------------------------

## Legt ein Fixinhalt-Paket mit genau dieser Gravur ins Lager - der Weg jeder
## Quelle, die eine Gravur schenkt.
func grant_engraving_pack(engraving: Engraving) -> Pack:
	if engraving == null:
		return null
	return grant_pack(Pack.fixed_engraving_pack(engraving))

## Fixinhalt-Paket zur Material-Gravur eines Materials. Liefert das Paket - die
## Zeremonien zielen ihre Kometen auf seine uid.
func grant_material_pack(material: DieMaterial) -> Pack:
	if material == null:
		return null
	return grant_engraving_pack(Engraving.material_engraving(material,
		Engraving.MATERIAL_RARITY.get(material.id, Engraving.Rarity.UNCOMMON)))

## Kauft ein versiegeltes Paket. Erst zahlen, dann würfelt das Kleingedruckte auf
## volle Rückerstattung - in dieser Reihenfolge, damit eine knappe Börse den Kauf
## weiter sperrt und der Erstattungswurf nie im Preis mitgerechnet wird. Liefert
## das zurückgegebene Geld (0 = keins); rng injizierbar, damit ein Test beide
## Ausgänge erzwingt.
func purchase_pack(pack: Pack, price: int, rng: RandomNumberGenerator = null) -> int:
	if pack == null or store_full():
		return -1  # nichts gebucht
	add_money(-price)
	grant_pack(pack)
	var chance := CharmEffects.pack_refund_chance(charm_ids())
	if price <= 0 or chance <= 0.0:
		return 0  # erst prüfen, dann würfeln: ohne Charm wird gar nicht gezogen
	if (rng.randf() if rng != null else randf()) >= chance:
		return 0
	refund_money(price)
	return price

## Was das Kleingedruckte beim letzten Paket-Kauf zurückgab (0 = nichts).
var last_card_pack_refund := 0

# --- Die PAKET-AUSWAHL -------------------------------------------------------------
# Ein Paket wird beim ÖFFNEN gewürfelt: Optionen und Zahl der Wahlen
# stehen ab da fest (Buchung vor dem Licht). Gebucht wird jede Wahl beim Bestätigen.

## Geöffnete Pakete, die noch auf ihre Wahl warten - eines nach dem anderen.
var pending_pack_choices: Array[PackChoice] = []
## In dieser Runde geöffnete Pakete.
var packs_opened_this_round: int = 0
## Neu gemischt (Charm): der Gratis-Neuwurf dieser Runde ist verbraucht.
var free_reshuffle_used_this_round: bool = false
## Neu mischen kostet so viel ⚡.
const PACK_RESHUFFLE_ENERGY := 1
## Sammelalbum: so viel Geld je geöffnetem Paket und Kopie.
const ALBUM_MONEY := 1

## Kauft ein KARTEN-PAKET (auch das Seelen-Paket): zahlen, Kleingedrucktes würfeln, sofort
## ÖFFNEN. null = nichts gebucht (auch bei vollem Lager).
func purchase_card_pack(card_pack: CardPack, price: int,
		rng: RandomNumberGenerator = null) -> PackChoice:
	if store_full():
		last_card_pack_refund = 0
		return null
	return _purchase_open(card_pack, price, rng)

# --- Das LAGER faßt STORE_CAPACITY Stempel ------------------------------------------
# Gemeinsame Plätze für jede Karte; eine offene Karten-/Seelen-Wahl und eine laufende Wette mit
# Karten-Lohn reservieren je einen. Freie Quellen (Charms, Boss-Prämie, Erstattung) legen
# trotzdem ein - Wegwerfen gibt es nicht.

const STORE_CAPACITY := 30
## Freie Lieferungen am vollen Lager (älteste zuerst); sie zählen nicht als Reservierung und
## rücken nach, sobald ein Platz frei wird (_admit_waiting).
var store_waiting: Array[Pack] = []
signal store_admitted(uid: int)

func store_waiting_count() -> int:
	return store_waiting.size()

## Nimmt diese Ware einen Platz im Lager (einzelne Karte, Karten- oder Seelen-Paket)?
static func takes_store_place(ware: Resource) -> bool:
	return ware is Pack or ware is CardPack

## Reservierte Plätze: offene Karten-Wahlen und laufende Wetten mit Karten-Lohn.
func store_reserved() -> int:
	var count := 0
	for choice in pending_pack_choices:
		if choice != null and choice.pack is CardPack:
			count += choice.picks
	for bet in active_side_bets:
		if bet.needs_store_place():
			count += 1
	return count

## Freie Plätze nach Bestand und Reservierungen.
func store_free() -> int:
	return maxi(0, STORE_CAPACITY - owned_packs.size() - store_reserved())

func store_full() -> bool:
	return store_free() < 1

## Altname: das Lager ist voll.
func packs_full() -> bool:
	return store_full()

func _purchase_open(pack: Resource, price: int, rng: RandomNumberGenerator) -> PackChoice:
	last_card_pack_refund = 0
	if pack == null:
		return null
	add_money(-price)
	_roll_purchase_refund(price, rng)
	return _open_pack(pack.duplicate(), false, rng)

## Das Kleingedruckte: volle Erstattung mit einer Chance (gemerkt in last_card_pack_refund).
func _roll_purchase_refund(price: int, rng: RandomNumberGenerator) -> void:
	var chance := CharmEffects.pack_refund_chance(charm_ids())
	if price > 0 and chance > 0.0 and (rng.randf() if rng != null else randf()) < chance:
		refund_money(price)
		last_card_pack_refund = price

## Kauft ein MODUL-PAKET: zahlen, drei Module würfeln - ALLE fallen nach pending_parts -,
## und genau eines darf EINGEBAUT werden (module_keeps; der Rest verfällt mit dem Beutel).
## Leer = nichts gekauft.
func purchase_module_pack(module_pack: ModulePack, price: int,
		rng: RandomNumberGenerator = null) -> Array[ComboPart]:
	var out: Array[ComboPart] = []
	last_card_pack_refund = 0
	if module_pack == null:
		return out
	add_money(-price)
	_roll_purchase_refund(price, rng)
	_note_pack_opened()
	for part in ModulePack.roll_contents(module_pack, PackChoice.OPTIONS, rng):
		stash_part(part, true)
		out.append(pending_parts[pending_parts.size() - 1])
	module_keeps += mini(PackChoice.PICKS, out.size())
	return out

## Wie viele Paket-Module noch EINGEBAUT werden dürfen (die Würfe aller offenen Beutel).
var module_keeps := 0
## Was der letzte Einbau verfallen ließ (der Wurf ist aufgebraucht) - für die Zeremonie.
var last_lapsed_parts: Array[ComboPart] = []

## Jedes geöffnete Paket zählt.
func _note_pack_opened() -> void:
	packs_opened_this_round += 1

# --- Die PAKET-ARTEN ---------------------------------------------------------------

const LANE_CARDS := 0
const LANE_SOULS := 1
const LANE_MODULES := 2
## Die festen Bahnen der Paket-Plätze, von links: Karten, Karten, Seelen, Module.
const SHOP_PACK_LANES: Array[int] = [LANE_CARDS, LANE_CARDS, LANE_SOULS, LANE_MODULES]

## Die Art eines Pakets (LANE_*).
static func pack_kind_of(pack: Resource) -> int:
	if pack is CardPack and (pack as CardPack).is_soul():
		return LANE_SOULS
	if pack is ModulePack:
		return LANE_MODULES
	return LANE_CARDS

## Ein Gewinn-Paket öffnet sofort.
func _award_pack(pack: Resource, rng: RandomNumberGenerator) -> PackChoice:
	if pack == null:
		return null
	return _open_pack(pack, true, rng)

## Öffnet ein Paket in die Warteschlange der Auswahl.
func _open_pack(pack: Resource, from_bet: bool, rng: RandomNumberGenerator) -> PackChoice:
	var choice := PackChoice.new()
	choice.pack = pack
	choice.from_bet = from_bet
	choice.options = _roll_pack_options(pack, PackChoice.OPTIONS, rng, from_bet)
	choice.picks = mini(PackChoice.PICKS, choice.options.size())
	return _queue_opened(choice)

func _queue_opened(choice: PackChoice) -> PackChoice:
	_note_pack_opened()
	pending_pack_choices.append(choice)
	var album := charm_ids().count(Charm.ALBUM)
	if album > 0:
		add_money(ALBUM_MONEY * album)
	return choice

## Die Optionen eines KARTEN-Pakets nach seiner Sorte. Seelen-Pakete würfelt DiceOffer:
## ohne Unikat im Besitz.
func _roll_pack_options(pack: Resource, count: int, rng: RandomNumberGenerator,
		_from_bet := false) -> Array:
	var out: Array = []
	if not (pack is CardPack):
		return out
	var card_pack := pack as CardPack
	if card_pack.is_soul():
		for card in DiceOffer.roll_soul_cards(card_pack, owned_essence_ids(), 0, rng):
			out.append(card)
		return out.slice(0, count)
	for card in CardPack.roll_contents(card_pack, rng, count):
		out.append(card)
	return out

## Die Güte-Gewichte der Karten- und Seelen-Pakete im Laden.
func shop_card_pack_quality_weights() -> Array:
	return CardPack.shop_quality_weights(shop_tier())

## Die Auswahl, die gerade dran ist (null = keine).
func current_pack_choice() -> PackChoice:
	return pending_pack_choices[0] if not pending_pack_choices.is_empty() else null

## Was Neu mischen gerade kostet (0 = gratis, -1 = nicht mehr erlaubt).
func pack_reshuffle_cost(choice: PackChoice) -> int:
	if choice == null or choice.rerolled:
		return -1
	if charm_ids().has(Charm.RESHUFFLE) and not free_reshuffle_used_this_round:
		return 0
	return PACK_RESHUFFLE_ENERGY

func can_reshuffle_pack(choice: PackChoice) -> bool:
	var cost := pack_reshuffle_cost(choice)
	return cost >= 0 and energy >= cost

## NEU MISCHEN: Karten-Pakete tauschen die Optionen (Zahl und Wahlen bleiben).
func reshuffle_pack_choice(choice: PackChoice, rng: RandomNumberGenerator = null) -> bool:
	if not can_reshuffle_pack(choice) or not pending_pack_choices.has(choice):
		return false
	var cost := pack_reshuffle_cost(choice)
	if cost == 0:
		free_reshuffle_used_this_round = true
	else:
		spend_energy(cost)
	choice.options = _roll_pack_options(choice.pack, choice.options.size(), rng, choice.from_bet)
	choice.picks = mini(choice.picks, choice.options.size())
	choice.rerolled = true
	return true

## BESTÄTIGEN eines Pakets: jede gewählte Karte geht ins Lager, Ungewähltes verfällt.
## Liefert {"cards": Array[Pack]} (leer bei ungültiger Wahl).
func confirm_pack_choice(choice: PackChoice, indices: Array) -> Dictionary:
	var result := {"cards": [] as Array[Pack]}
	if choice == null or not pending_pack_choices.has(choice) \
			or not choice.valid_selection(indices):
		return result
	pending_pack_choices.erase(choice)
	var sorted := indices.duplicate()
	sorted.sort()
	for index in sorted:
		var card := grant_pack(choice.options[int(index)] as Pack)
		if card != null:
			(result["cards"] as Array[Pack]).append(card)
	return result

## Der EINE Einlagerungsweg: stempelt die uid und legt das Paket an seinen Platz
## in der Lager-Ordnung - die ist IMMER nach Typ sortiert, eine Lieferung landet also mitten unter ihresgleichen.
## Bewusst ohne Signal: das setzt der Aufrufer, damit eine Sammellieferung nur
## einmal meldet. Ist das Lager voll, wartet das Paket (store_waiting).
func _stash_pack(pack: Pack) -> Pack:
	pack_serial += 1
	pack.pack_uid = pack_serial
	if owned_packs.size() >= STORE_CAPACITY:
		store_waiting.append(pack)  # volles Lager: die Lieferung wartet, nichts geht verloren
		return pack
	owned_packs.append(pack)
	_sort_packs()
	return pack

## Rückt wartende Lieferungen nach, solange Platz ist (älteste zuerst). Der EINE Schreiber der
## Warteschlange; meldet je Nachrücker store_admitted. true = es rückte einer nach.
func _admit_waiting() -> bool:
	var moved := false
	while not store_waiting.is_empty() and owned_packs.size() < STORE_CAPACITY:
		var pack: Pack = store_waiting.pop_front()
		owned_packs.append(pack)
		_sort_packs()
		moved = true
		store_admitted.emit(pack.pack_uid)
	return moved

# --- Das SORTEN-MODELL des Lagers -----------------------------------------------
# Je Sorte (Pack.SHELF_ORDER) EIN Tablett; eine Karte liegt IMMER im Tablett ihrer
# Sorte, ihr PLATZ ist ihr Rang unter den Paketen dieser Sorte in Listenordnung.

## Das TABLETT eines Pakets (-1 = liegt nicht im Lager).
func pack_tray_of(uid: int) -> int:
	var pack := pack_by_uid(uid)
	return Pack.shelf_rank(pack) if pack != null else -1

## Sein PLATZ im Tablett: der Rang unter den Paketen DERSELBEN Sorte.
func pack_cell_of(uid: int) -> int:
	var index := pack_index_of(uid)
	if index < 0:
		return -1
	var tray := Pack.shelf_rank(owned_packs[index])
	var cell := 0
	for i in index:
		if Pack.shelf_rank(owned_packs[i]) == tray:
			cell += 1
	return cell

## Wie viele Pakete im Tablett liegen.
func pack_tray_count(tray: int) -> int:
	var count := 0
	for pack in owned_packs:
		if Pack.shelf_rank(pack) == tray:
			count += 1
	return count

## Wohin die NÄCHSTE Lieferung DIESES Pakets fällt: {Tablett, Platz}; extra staffelt
## eine Salve derselben Sorte.
func next_pack_spot(pack: Pack, extra: int = 0) -> Vector2i:
	var tray := Pack.shelf_rank(pack)
	# Sortiert: sie landet HINTER allen ihres Typs (ihre uid ist die größte).
	var type_key := _type_key(pack)
	var before := 0
	for owned in owned_packs:
		if Pack.shelf_rank(owned) == tray and _type_key(owned) <= type_key:
			before += 1
	return Vector2i(tray, before + maxi(extra, 0))

## Das Paket zu einer uid (null = liegt nicht im Lager).
func pack_by_uid(uid: int) -> Pack:
	var index := pack_index_of(uid)
	return owned_packs[index] if index >= 0 else null

func pack_index_of(uid: int) -> int:
	if uid <= 0:
		return -1
	for i in owned_packs.size():
		if owned_packs[i].pack_uid == uid:
			return i
	return -1

## Räumt das Lager auf: nach Typ (_type_key), dann uid. Ändert nur etwas,
## wenn sich ein Stempel geändert hat.
func tidy_packs() -> void:
	if owned_packs.size() < 2:
		return
	_sort_packs()
	packs_changed.emit()

func _sort_packs() -> void:
	owned_packs.sort_custom(func(a: Pack, b: Pack) -> bool:
		return _tidy_key(a) < _tidy_key(b))

## Sortierschlüssel eines Pakets: Typ, dann uid - der explizite Endvergleich, weil
## sort_custom nicht stabil ist.
func _tidy_key(pack: Pack) -> Array:
	return _type_key(pack) + [pack.pack_uid]

## Der TYP eines Pakets: Sorten-Rang, Inhalts-id und - für Material- und Runen-Karten,
## deren Inhalt sonst gleich hieße - das häufigste Material bzw. die häufigste Rune
## ihres Stempels. So liegen Glas-Karten bei Glas-Karten. Seelen-Karten stehen hinter
## den übrigen Sonderkarten, nach Seltenheit, dann id.
func _type_key(pack: Pack) -> Array:
	var shelf_rank := Pack.SHELF_ORDER.find(Pack.shelf_of(pack))
	if shelf_rank < 0:
		shelf_rank = Pack.SHELF_ORDER.size()
	if pack.targets_die():
		return [shelf_rank, 1, pack.essence_rarity(), pack.essence_id, ""]
	var content := pack.type
	if pack.is_catalyst():
		content = pack.catalyst_id
	elif pack.is_operator():
		content = pack.operator_id
	elif pack.fixed_engraving != null:
		content = pack.fixed_engraving.id
	var cells: Array = []
	if pack.stamp != null:
		for entry in pack.stamp.cells:
			cells.append(entry["cell"])
	return [shelf_rank, 0, 0, content, _dominant_id(cells)]

## Die häufigste Material- bzw. Runen-id dieser Zellen ("" = keine); gleich häufige
## entscheidet die id selbst, damit der Schlüssel fest steht.
static func _dominant_id(net: Array) -> String:
	var counts := {}
	for cell in net:
		if cell is Dictionary and (cell.get("kind") == StampNet.KIND_MATERIAL
				or cell.get("kind") == StampNet.KIND_RUNE):
			var id := String(cell.get("id", ""))
			counts[id] = int(counts.get(id, 0)) + 1
	var best := ""
	var most := 0
	for id: String in counts:
		var count := int(counts[id])
		if count > most or (count == most and id < best):
			best = id
			most = count
	return best

## Legt ein Paket ohne Zahlung ins Lager und liefert es samt uid.
func grant_pack(pack: Pack) -> Pack:
	var stashed := _stash_pack(pack)
	packs_changed.emit()
	return stashed

## Eine ganze Lieferung auf einmal - EINE Bestandsmeldung, sonst baut das Regal
## bei einer Testlieferung achtzigmal neu. Liefert die Pakete in Lieferreihenfolge.
func grant_packs(packs: Array[Pack]) -> Array[Pack]:
	var landed: Array[Pack] = []
	for pack in packs:
		landed.append(_stash_pack(pack))
	if not landed.is_empty():
		packs_changed.emit()
	return landed

## --- EINE Prägung je Runde ---------------------------------------------------------
## Zurückgesetzt beim Rundenstart; die Erdungsklemme prägt, ohne sie zu verbrauchen -
## auch dann noch, wenn sie schon verbraucht ist.
var presses_this_round := 0

## Prägungen dieser Runde: eine.
func press_limit() -> int:
	return 1

func press_allowed() -> bool:
	return presses_this_round < press_limit()

## Zusätzliche Runen-Plätze aus dem Dock: die Glasglocke gibt dem Vakuum einen
## dritten.
func extra_rune_slots() -> int:
	return 1 if charm_ids().has(Charm.BELL_JAR) else 0

# --- Die PRÄGUNG mit KARTEN-STEMPELN (2026-12-09, Brett und Dock seit dem 2026-12-13) --
# Ein PLAN ist ein Array von Einträgen {uid, seat, col, row, cell, turns, die}: seat BOARD =
# genau aufs Brett (col = Würfel des Blocks, row = Seite), DOCK = entladen (oder ein
# Katalysator), SOUL = eine Seelen-Karte auf den Würfel die (Pool-Index). Die Reihenfolge im
# Array ist die Folge innerhalb einer Sitz-Art. Alter Plan ohne seat: mode PRESS_BLIND =
# Dock, Seele = SOUL, Katalysator = Dock, sonst Brett; "slice" ordnet weiter.

const PRESS_SEAT_BOARD := "board"
const PRESS_SEAT_DOCK := "dock"
const PRESS_SEAT_SOUL := "soul"
## Höchstens so viele Leser je Prägung (Brett, Seele, Erdungsklemme zusammen).
const PRESS_READERS := 4
## Entladen wird nur im ENTLADER, höchstens so viele Stempel (seine Schlitze); sie zählen nicht als Leser.
const PRESS_DOCK_SLOTS := Station.MAX_SLOTS
## Alte Leser zählen noch Scheiben.
const PRESS_SLICES := PRESS_READERS
const PRESS_PRECISE := "precise"
const PRESS_BLIND := "blind"

## Plan-Fehler der Seelen-Karte.
const PRESS_SOUL_NEEDS_DIE := "soul_needs_die"
const PRESS_SOUL_PRECISE_ONLY := "soul_precise_only"

## Blind entlädt alle Ladungen: Ladungen² Stempelungen.
static func blind_count(charges: int) -> int:
	return maxi(0, charges) * maxi(0, charges)

## Stempelungen einer entladenen Karte.
func discharge_shots(pack: Pack) -> int:
	return blind_count(pack.charges)

## Die Zulagen jeder Karten-Stempelung: Glasglocke und Lötkolben.
func card_stamp_terms() -> Dictionary:
	return {"extra_rune_slots": extra_rune_slots(),
		"pointer_add": charm_ids().has(Charm.SOLDERING_IRON)}

## Der Plan, normalisiert und geordnet: [{slice, uid, pack, seat, mode, die, col, row, cell, turns}].
## Ein Eintrag ohne Karte bleibt mit pack = null stehen, damit die Prüfung ihn nennt.
func _press_entries(plan: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in plan.size():
		var raw: Variant = plan[i]
		if not (raw is Dictionary) or (raw as Dictionary).is_empty():
			continue
		var entry: Dictionary = raw
		var uid := int(entry.get("uid", 0))
		var pack := pack_by_uid(uid)
		var mode := String(entry.get("mode", ""))
		var seat := String(entry.get("seat", _legacy_seat(pack, mode)))
		if mode == "":
			mode = PRESS_BLIND if seat == PRESS_SEAT_DOCK else PRESS_PRECISE
		out.append({"slice": int(entry.get("slice", i)), "index": i, "uid": uid, "pack": pack, "seat": seat,
			"mode": mode, "die": int(entry.get("die", -1)),
			"col": int(entry.get("col", -1)), "row": int(entry.get("row", -1)),
			"cell": int(entry.get("cell", 0)), "turns": int(entry.get("turns", 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["slice"]) != int(b["slice"]):
			return int(a["slice"]) < int(b["slice"])
		return int(a["index"]) < int(b["index"]))
	return out

## Der Sitz eines alten Eintrags ohne seat.
static func _legacy_seat(pack: Pack, mode: String) -> String:
	if mode == PRESS_BLIND:
		return PRESS_SEAT_DOCK
	if pack != null and pack.targets_die():
		return PRESS_SEAT_SOUL
	if pack != null and pack.is_catalyst():
		return PRESS_SEAT_DOCK
	return PRESS_SEAT_BOARD

## Die Einträge eines Sitzes, in Reihenfolge.
static func _seated(entries: Array[Dictionary], seat: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in entries:
		if String(entry["seat"]) == seat:
			out.append(entry)
	return out

## Pool-Indizes des Blocks row.
func _block_indices(row: int) -> Array[int]:
	var out: Array[int] = []
	for i in range(row * BLOCK_SIZE, mini((row + 1) * BLOCK_SIZE, owned_pool.size())):
		if i >= 0:
			out.append(i)
	return out

## Der Fehler EINES Eintrags ("" = er taugt), ohne Runden- und Überlappungs-Prüfung.
func _press_entry_error(entry: Dictionary, block: Array[int]) -> String:
	var pack: Pack = entry["pack"]
	if pack == null:
		return "unknown_card"
	if pack.charges < 1:
		return "no_charges"
	var mode := String(entry["mode"])
	if mode != PRESS_PRECISE and mode != PRESS_BLIND:
		return "mode"
	var seat := String(entry["seat"])
	if pack.targets_die():
		if seat == PRESS_SEAT_DOCK:
			return PRESS_SOUL_PRECISE_ONLY
		if seat != PRESS_SEAT_SOUL:
			return "seat"
		if not block.has(int(entry["die"])):
			return PRESS_SOUL_NEEDS_DIE
		return ""
	if pack.is_catalyst():
		return "" if seat == PRESS_SEAT_DOCK else "seat"
	if seat == PRESS_SEAT_DOCK:
		if not pack.blind_allowed():
			return "blind_forbidden"
		return "" if pack.stamp != null else "no_stamp"
	if seat != PRESS_SEAT_BOARD:
		return "seat"
	if pack.stamp == null:
		return "no_stamp"
	if int(entry["col"]) < 0 or int(entry["row"]) < 0:
		return "die"
	if _board_fields(pack.stamp, entry, block).is_empty():
		return "placement"
	return ""

## Die Brettfelder eines Eintrags; leer = ungültig oder über den Block hinaus.
static func _board_fields(stamp: BossStamp, entry: Dictionary, block: Array[int]) -> Array[Vector2i]:
	var fields := stamp.board_cells(int(entry["col"]), int(entry["row"]),
		int(entry["cell"]), int(entry["turns"]))
	for field in fields:
		if field.x >= block.size():
			fields.clear()
			break
	return fields

## Ist dieser Plan jetzt prägbar? "" = ja, sonst ein Grund-Schlüssel.
func press_plan_error(plan: Array, row: int) -> String:
	var block := _block_indices(row)
	if row < 0 or block.is_empty():
		return "row"
	var entries := _press_entries(plan)
	if entries.is_empty():
		return "empty"
	var discharging := 0
	for entry in _seated(entries, PRESS_SEAT_DOCK):
		var pack: Pack = entry["pack"]
		discharging += 0 if pack != null and pack.is_catalyst() else 1
	if entries.size() - discharging > PRESS_READERS:
		return "readers"
	if discharging > 0 and station != Station.DISCHARGER:
		return "no_station"
	if discharging > PRESS_DOCK_SLOTS:
		return "too_many"
	var uids: Array[int] = []
	var souls: Array[int] = []
	var grounded := false
	var stamps := false
	for entry in entries:
		if uids.has(int(entry["uid"])):
			return "duplicate"
		uids.append(int(entry["uid"]))
		var err := _press_entry_error(entry, block)
		if err != "":
			return err
		var pack: Pack = entry["pack"]
		if pack.catalyst_id == Pack.CATALYST_GROUND:
			grounded = true
		elif not pack.is_catalyst():
			stamps = true
		match String(entry["seat"]):
			PRESS_SEAT_SOUL:
				if souls.has(int(entry["die"])):
					return "soul_twice"
				souls.append(int(entry["die"]))
	if not stamps:
		return "empty"
	if not press_allowed() and not grounded:
		return "spent"
	return ""

## Brettfeld -> uid für jeden gültigen Brett-Eintrag des Plans; Stempel stapeln, der zuletzt
## gelegte (oberste) gewinnt.
func press_board_fields(plan: Array, row: int) -> Dictionary:
	var block := _block_indices(row)
	var out := {}
	for entry in _seated(_press_entries(plan), PRESS_SEAT_BOARD):
		if _press_entry_error(entry, block) != "":
			continue
		for field in _board_fields((entry["pack"] as Pack).stamp, entry, block):
			out[field] = int(entry["uid"])
	return out

## Paßt die Karte uid in dieser Lage aufs Brett? Andere Stempel darunter stören nicht (sie stapeln).
func press_fits(_plan: Array, row: int, uid: int, col: int, row_at: int, cell: int, turns: int) -> bool:
	var pack := pack_by_uid(uid)
	if pack == null or pack.stamp == null:
		return false
	var fields := _board_fields(pack.stamp,
		{"col": col, "row": row_at, "cell": cell, "turns": turns}, _block_indices(row))
	return not fields.is_empty()

## VORSCHAU: Kopien der Block-Würfel nach allen Brett-Einträgen in Reihenfolge, dann den
## Seelen; das Dock fällt aus, ungültige Einträge ebenso. {dice, steps}; steps wie bei press_cards.
func press_preview(plan: Array, row: int) -> Dictionary:
	var block := _block_indices(row)
	var dice: Array[DieDefinition] = []
	for i in block:
		dice.append(owned_pool[i].instantiate())
	var steps: Array[Dictionary] = []
	var terms := card_stamp_terms()
	var entries := _press_entries(plan)
	for entry in _seated(entries, PRESS_SEAT_BOARD):
		if _press_entry_error(entry, block) == "":
			steps.append(_stamp_step(dice, block, (entry["pack"] as Pack).stamp, entry,
				PRESS_PRECISE, terms))
	for entry in _seated(entries, PRESS_SEAT_SOUL):
		if _press_entry_error(entry, block) == "":
			var at := block.find(int(entry["die"]))
			steps.append(_soul_step(dice[at], entry["pack"], entry, false))
	return {"dice": dice, "steps": steps}

## Eine Stempelung aufs Brett samt Bericht für die Zeremonie; dice = die Würfel des Blocks
## in Spalten-Reihenfolge, block = ihre Pool-Indizes. Jeder Treffer nennt Spalte (slot),
## Seite und Pool-Index (die).
func _stamp_step(dice: Array, block: Array[int], stamp: BossStamp, shot: Dictionary,
		mode: String, terms: Dictionary) -> Dictionary:
	var col := int(shot["col"])
	var row := int(shot["row"])
	var cell := int(shot["cell"])
	var turns := int(shot["turns"])
	var result := CardStamping.apply_board(dice, stamp, col, row, cell, turns, terms)
	var hits: Array[Dictionary] = []
	for hit: Dictionary in result["hits"]:
		hits.append({"slot": hit["slot"], "face": hit["face"], "die": block[int(hit["slot"])]})
	return {"slice": int(shot["slice"]), "uid": int(shot["uid"]), "mode": mode,
		"col": col, "row": row, "cell": cell, "turns": turns, "hits": hits,
		"targets": result["targets"], "touched": result["touched"],
		"fizzled": result["fizzled"]}

## Eine Seelen-Prägung samt Bericht: die neue Seele, die alte ist verloren. book = auf
## dem echten Würfel (dann leert sich sein Laufzustand).
func _soul_step(die: DieDefinition, pack: Pack, entry: Dictionary, book: bool) -> Dictionary:
	var replaced := CardStamping.apply_essence(die, pack.essence_id)
	if book:
		clear_essence_state(die)
	return {"slice": int(entry["slice"]), "uid": int(entry["uid"]), "mode": PRESS_PRECISE,
		"die": int(entry["die"]), "essence": pack.essence_id, "replaced": replaced,
		"col": -1, "row": -1, "cell": 0, "turns": 0, "hits": [] as Array[Dictionary],
		"targets": [] as Array[Dictionary], "touched": [] as Array[Dictionary],
		"fizzled": [] as Array[Dictionary]}

## Leert den Laufzustand einer Seele an diesem Würfel (Phosphor-Speicher).
func clear_essence_state(die: DieDefinition) -> void:
	if die == null:
		return
	essence_phosphor_store.erase(die.get_instance_id())
	essence_phosphor_mult.erase(die.get_instance_id())

## Eine zufällige Stempelung: eine gültige Lage auf dem Brett, gleichverteilt (ein kurzer
## Block nimmt nur Lagen auf seinen Spalten).
func _blind_shot(stamp: BossStamp, block: Array[int], entry: Dictionary,
		rng: RandomNumberGenerator) -> Dictionary:
	var lages: Array[Dictionary] = []
	for lage in stamp.board_placements():
		var fits := true
		for field: Vector2i in lage["cells"]:
			fits = fits and field.x < block.size()
		if fits:
			lages.append(lage)
	var lage: Dictionary = lages[_rand_index(rng, lages.size())] if not lages.is_empty() \
		else {"col": 0, "row": 0, "cell": 0, "turns": 0}
	return {"slice": entry["slice"], "uid": entry["uid"], "col": lage["col"],
		"row": lage["row"], "cell": lage["cell"], "turns": lage["turns"]}

static func _rand_index(rng: RandomNumberGenerator, count: int) -> int:
	if count <= 1:
		return 0
	return rng.randi_range(0, count - 1) if rng != null else randi_range(0, count - 1)

## DIE PRÄGUNG: bucht den ganzen Plan atomar - erst das Brett in Reihenfolge (jede Stempelung
## auf den Stand der vorigen, je eine Ladung), dann die Seelen (sie brennen IMMER aus), zuletzt
## die Schlitze des ENTLADERS in ihrer Reihenfolge (alle Ladungen als discharge_shots zufällige
## Stempelungen); das verbraucht den Entlader. Die Erdungsklemme läßt die Prägung stehen.
## Ungültig = {} und nichts gebucht. {steps, free, burned: uids, kept: uids (Zwinge)}.
func press_cards(plan: Array, row: int, rng: RandomNumberGenerator = null) -> Dictionary:
	if press_plan_error(plan, row) != "":
		return {}
	var block := _block_indices(row)
	var block_dice: Array = []
	for i in block:
		block_dice.append(owned_pool[i])
	var terms := card_stamp_terms()

	var steps: Array[Dictionary] = []
	var used := {}
	var grounded := false
	var entries := _press_entries(plan)
	for entry in _seated(entries, PRESS_SEAT_BOARD):
		var pack: Pack = entry["pack"]
		steps.append(_stamp_step(block_dice, block, pack.stamp, entry, PRESS_PRECISE, terms))
		used[pack] = 1
	for entry in _seated(entries, PRESS_SEAT_SOUL):
		var pack: Pack = entry["pack"]
		steps.append(_soul_step(owned_pool[int(entry["die"])], pack, entry, true))
		used[pack] = 1
	for entry in _seated(entries, PRESS_SEAT_DOCK):
		var pack: Pack = entry["pack"]
		if pack.is_catalyst():
			grounded = grounded or pack.catalyst_id == Pack.CATALYST_GROUND
			used[pack] = 1
			continue
		for k in discharge_shots(pack):
			steps.append(_stamp_step(block_dice, block, pack.stamp,
				_blind_shot(pack.stamp, block, entry, rng), PRESS_BLIND, terms))
		used[pack] = pack.charges
	var burned: Array[int] = []
	var kept: Array[int] = []
	var survive := CharmEffects.pack_survive_chance(charm_ids())
	for pack: Pack in used:
		pack.charges -= int(used[pack])
		if pack.charges > 0:
			continue
		if pack.targets_die():
			burned.append(pack.pack_uid)  # die Zwinge rettet keine Seele
			continue
		var roll := rng.randf() if rng != null else randf()
		if survive > 0.0 and roll < survive:
			pack.charges = 1  # Zwinge: die letzte Ladung bleibt
			kept.append(pack.pack_uid)
		else:
			burned.append(pack.pack_uid)
	for uid in burned:
		owned_packs.remove_at(pack_index_of(uid))
	_admit_waiting()
	if not grounded:
		presses_this_round += 1
	if _discharges(entries):
		_close_station()  # der Entlader ist mit dieser Prägung verbraucht
	packs_changed.emit()
	press_changed.emit()
	note_pool_changed()
	return {"steps": steps, "free": grounded, "burned": burned, "kept": kept}

## Steckt im Plan ein entladener Stempel (kein Katalysator)?
static func _discharges(entries: Array[Dictionary]) -> bool:
	for entry in _seated(entries, PRESS_SEAT_DOCK):
		var pack: Pack = entry["pack"]
		if pack != null and not pack.is_catalyst():
			return true
	return false

# --- Steckplätze: Module auf den Kombinations-Chips -------------------------

## Grundzahl der Steckplätze je Chip - alle ab Runde 1 offen.
const SOCKETS_PER_COMBO := 3

## Steckplätze eines Chips: fest drei.
func socket_count(_combo_key: String) -> int:
	return SOCKETS_PER_COMBO

## Belegung eines Chips, auf socket_count aufgefüllt (null = frei). NUR lesen -
## geschrieben wird über install_pending_part/move_part.
func parts_of(combo_key: String) -> Array:
	if not DiceScoring.HAND_PRIORITY.has(combo_key):
		return []
	var fitted := _fit_sockets(combo_parts.get(combo_key, []))
	combo_parts[combo_key] = fitted
	return fitted

## Freie Steckplätze über alle Chips.
func free_socket_count() -> int:
	var free := 0
	for key: String in DiceScoring.HAND_PRIORITY:
		free += socket_count(key) - ComboPartEffects.part_count(combo_parts.get(key, []))
	return free

## Hat ein weiteres Modul noch Platz? Die wartenden zählen schon mit.
func parts_room() -> bool:
	return free_socket_count() - pending_parts.size() >= 1

## Die Belegung, mit der gewertet wird.
func scoring_parts() -> Dictionary:
	return combo_parts

## Ein echter Fumble scharft jeden gesteckten Nachbrenner (counter 1 = scharf).
func _arm_afterburners() -> void:
	for key in combo_parts:
		for part in combo_parts[key]:
			if part != null and part.id == ComboPart.AFTERBURNER and part.counter == 0:
				part.counter = 1
				combo_parts_changed.emit(String(key))

## Was den Fumble-Zähler gerade liest, je Zeile "Name: Wirkung" - für den Hub-Hinweis.
func fumble_readers() -> Array[String]:
	var lines: Array[String] = []
	var ids := charm_ids()
	var mult := CharmEffects.unlucky_bird_mult(farkle_count) * ids.count(Charm.UNLUCKY_BIRD)
	if mult > 0:
		lines.append("Pechvogel: +%d Mult" % mult)
	if ids.has(Charm.BROKEN_MIRROR) and farkle_count > 0:
		lines.append("Zerbrochener Spiegel: +%d Mult" % (farkle_count * ids.count(Charm.BROKEN_MIRROR)))
	var pension := CharmEffects.fumble_pension(farkle_count) * ids.count(Charm.FUMBLE_PENSION)
	if pension > 0:
		lines.append("Fumble-Rente: +$%d am Rundenende" % pension)
	var cat := CharmEffects.black_cat_discount(farkle_count, ids)
	if cat > 0.0:
		lines.append("Schwarze Katze: Ladenpreise −%d%%" % roundi(cat * 100.0))
	if ids.has(Charm.GALLOWS_REPRIEVE) and round_fumbles > 0:
		lines.append("Galgenfrist: Blind dieser Runde −%d%%" % roundi((1.0 - _round_goal_factor_reprieve()) * 100.0))
	return lines

func _round_goal_factor_reprieve() -> float:
	var reprieve := charm_ids().count(Charm.GALLOWS_REPRIEVE)
	return pow(1.0 - CharmEffects.GALLOWS_REPRIEVE_CUT, round_fumbles * reprieve)

## Ladenpreis eines Modul-Pakets in $ (Supraleiter wie bei Modulen, dann der Ladenfaktor).
func module_pack_shop_price(module_pack: ModulePack) -> int:
	return shop_price(CharmEffects.part_price(module_pack.price, charm_ids()))

## Die Stufen-Gewichte der Modul-Pakete im Laden.
func shop_module_pack_grade_weights() -> Array:
	return ModulePack.shop_grade_weights(shop_tier())

## Bucht ein Modul in pending_parts - als EIGENE Instanz (Zählwerk-Zustand).
## from_pack = aus einem Modul-Paket: sein Einbau darf ein steckendes VERDRÄNGEN.
func stash_part(part: ComboPart, from_pack := false) -> void:
	var own := part.instantiate()
	own.from_pack = from_pack
	pending_parts.append(own)
	pending_parts_changed.emit()

## Was der Einbau des nächsten Teils auf diesem Platz verdrängt (null = nichts) -
## und ob es dabei VERLOREN geht (Modul aus einem Paket).
func install_displaces(combo_key: String, slot: int, pending_index := 0) -> ComboPart:
	if pending_index < 0 or pending_index >= pending_parts.size() \
			or not _valid_socket(combo_key, slot):
		return null
	return parts_of(combo_key)[slot]

func install_loses_displaced(pending_index := 0) -> bool:
	return pending_index >= 0 and pending_index < pending_parts.size() \
		and pending_parts[pending_index].from_pack

## Baut das nächste wartende Teil ein (Wett- und Rampenlicht-Module gehen der Reihe nach).
func install_pending_part(combo_key: String, slot: int) -> bool:
	return install_pending_part_at(0, combo_key, slot)

## Baut das wartende Teil pending_index in combo_key/slot ein. Ein belegter Platz
## tauscht: das alte Teil wird zum nächsten offenen Einbau - kommt das neue aus
## einem Modul-Paket, ist das alte VERLOREN (sonst kreiste es ewig).
func install_pending_part_at(pending_index: int, combo_key: String, slot: int) -> bool:
	if pending_index < 0 or pending_index >= pending_parts.size() \
			or not _valid_socket(combo_key, slot):
		return false
	var part := pending_parts[pending_index]
	var sockets := parts_of(combo_key).duplicate()
	var displaced: ComboPart = sockets[slot]
	sockets[slot] = part
	combo_parts[combo_key] = _fit_sockets(sockets)
	var from_pack := part.from_pack
	part.from_pack = false
	pending_parts.remove_at(pending_index)
	if displaced != null and not from_pack:
		pending_parts.insert(0, displaced)
	last_lapsed_parts.clear()
	# Nur ein Wurf zählt herunter (direkt gestashte Paket-Module kennen keinen).
	if from_pack and module_keeps > 0:
		module_keeps -= 1
		if module_keeps == 0:
			_lapse_pack_parts()
	_settle_module_keeps()
	_release_guarded(combo_key)
	pending_parts_changed.emit()
	combo_parts_changed.emit(combo_key)
	return true

## VERWERFEN: ein neues Paket-Modul zurück in den Beutel - es ist dann weg.
## Nur from_pack-Module; ein verdrängtes oder gewonnenes bleibt.
func discard_pending_part(index: int) -> bool:
	if index < 0 or index >= pending_parts.size() or not pending_parts[index].from_pack:
		return false
	pending_parts.remove_at(index)
	_settle_module_keeps()
	pending_parts_changed.emit()
	return true

## Der Wurf ist aufgebraucht: jedes übrige Paket-Modul verfällt mit dem Beutel.
func _lapse_pack_parts() -> void:
	for i in range(pending_parts.size() - 1, -1, -1):
		if pending_parts[i].from_pack:
			last_lapsed_parts.insert(0, pending_parts[i])
			pending_parts.remove_at(i)

## Ohne wartendes Paket-Modul gibt es auch nichts mehr einzubauen.
func _settle_module_keeps() -> void:
	for part in pending_parts:
		if part.from_pack:
			return
	module_keeps = 0

## Der erste freie Steckplatz eines Chips (-1 = keiner).
func first_free_socket(combo_key: String) -> int:
	return parts_of(combo_key).find(null)

## Wohin ein Tipp beim EINBAU steckt (-1 = nirgends): ein freier Platz immer, ein
## belegter nur im Bearbeitungs-Fenster (sonst wäre der Tausch ein Umstecken
## mitten in der Runde); slot -1 = der Chip selbst, also sein erster freier.
func install_target(combo_key: String, slot: int, editable: bool) -> int:
	if not DiceScoring.HAND_PRIORITY.has(combo_key):
		return -1
	if slot < 0:
		return first_free_socket(combo_key)
	if not _valid_socket(combo_key, slot):
		return -1
	if parts_of(combo_key)[slot] == null or editable:
		return slot
	return -1

## Kann ein wartendes Teil jetzt überhaupt stecken? Ohne freien Platz nur per
## Tausch, und der braucht das Bearbeitungs-Fenster.
func can_install_pending(editable: bool) -> bool:
	if pending_parts.is_empty():
		return false
	return free_socket_count() > 0 or editable

## Steckt ein Teil um; ein belegtes Ziel tauscht. editable = das Bearbeitungs-
## Fenster des Aufrufers (Laden, vor dem ersten Wurf) - zu, dann bleibt alles.
func move_part(from_key: String, from_slot: int, to_key: String, to_slot: int, editable: bool = true) -> bool:
	if not editable or not _valid_socket(from_key, from_slot) or not _valid_socket(to_key, to_slot):
		return false
	if from_key == to_key and from_slot == to_slot:
		return false
	var part: ComboPart = parts_of(from_key)[from_slot]
	if part == null:
		return false
	if from_key == to_key:
		var sockets := parts_of(from_key).duplicate()
		sockets[from_slot] = sockets[to_slot]
		sockets[to_slot] = part
		combo_parts[from_key] = sockets
	else:
		var from_sockets := parts_of(from_key).duplicate()
		var to_sockets := parts_of(to_key).duplicate()
		from_sockets[from_slot] = to_sockets[to_slot]
		to_sockets[to_slot] = part
		combo_parts[from_key] = from_sockets
		combo_parts[to_key] = to_sockets
		_release_guarded(to_key)
		combo_parts_changed.emit(to_key)
	_release_guarded(from_key)
	combo_parts_changed.emit(from_key)
	return true

## Was eine Wertung dieser Kombination mitzündet (sie selbst zuerst, dann die Brücken,
## soweit die Energie reicht - gefragt VOR dem Abbuchen der Hand).
func chain_keys(combo_key: String) -> Array[String]:
	return ComboPartEffects.chain_keys(scoring_parts(), combo_key, throttled_combos, energy)

## Alle Steckplätze dieser Kette - das, womit die Würfel der Hand zünden.
func chain_chip(combo_key: String) -> Array:
	return ComboPartEffects.merged_chip(scoring_parts(), chain_keys(combo_key), energy)

## Die Kette wurde gewertet: Zählwerke und Schwingkreise wachsen, Münzprüfer zahlen.
## Gebucht beim Nehmen, VOR der Zeremonie. Liefert das gezahlte Geld.
func book_combo_scored(combo_key: String) -> int:
	var money_gain := 0
	var parts := scoring_parts()
	for key in chain_keys(combo_key):
		var sockets: Array = parts.get(key, [])
		var grew := false
		for part in sockets:
			if part != null and (part.id == ComboPart.COUNTER or part.id == ComboPart.RESONATOR):
				part.counter += ComboPartEffects.weight(sockets, part)  # die Kopplung zählt mit
				grew = true
			elif part != null and part.id == ComboPart.AFTERBURNER and part.counter > 0:
				part.counter = 0  # der Nachbrenner hat gezündet
				grew = true
		money_gain += ComboPartEffects.scoring_money(sockets)
		if grew:
			combo_parts_changed.emit(key)
	if money_gain > 0:
		add_money(money_gain)
	return money_gain

## Stromabnehmer: Energie je Wertung; was über den Deckel läuft, verfällt.
## Liefert, was wirklich im Speicher ankam - so viele Lichter fliegen.
func book_part_energy(combo_key: String) -> int:
	return book_copper_energy(ComboPartEffects.scoring_energy(chain_chip(combo_key)))

## Sperrdiode: dieser Chip wird nie gedrosselt und verliert beim Hitzestau kein Modul.
func _chip_guarded(combo_key: String) -> bool:
	return ComboPartEffects.has_part(combo_parts.get(combo_key, []), ComboPart.BLOCKING_DIODE)

## Eine frisch gesteckte Sperrdiode hebt auf, was den Chip schon getroffen hat.
func _release_guarded(combo_key: String) -> void:
	if not _chip_guarded(combo_key):
		return
	throttled_combos.erase(combo_key)

func _valid_socket(combo_key: String, slot: int) -> bool:
	return DiceScoring.HAND_PRIORITY.has(combo_key) and slot >= 0 and slot < socket_count(combo_key)

## Bringt eine Belegung auf die drei Plätze: auffüllen mit null, was darüber liegt, rückt
## in freie Plätze davor (alte Belegungen mit mehr Plätzen).
func _fit_sockets(sockets: Array) -> Array:
	var out := sockets.duplicate()
	while out.size() < SOCKETS_PER_COMBO:
		out.append(null)
	while out.size() > SOCKETS_PER_COMBO:
		var tail = out.pop_back()
		var free := out.find(null)
		if tail != null and free >= 0:
			out[free] = tail
	return out

## Rundenbeginn: Runden-Marken zurücksetzen, Lumpensammler würfelt seine Glückszahl neu,
## Rampenlicht wählt seine Kombination, der Topf zieht die Ware der ersten Überladung.
## Läuft NACH der Boss-Entscheidung, denn die Kondition steht dann.
func apply_round_start_charms() -> void:
	roll_essence_round_state()
	var ids := charm_ids()
	if ids.has(Charm.RAG_COLLECTOR):
		_roll_lumpensammler_value()
	throttled_combos = [] as Array[String]
	spotlight_claimed_this_round = false
	packs_opened_this_round = 0
	free_reshuffle_used_this_round = false
	chimney_used_this_round = false
	bars_paid = 0
	pot_decision_pending = false
	_pot_decided = false
	_begin_rig_round()
	pot_changed.emit()
	if presses_this_round > 0:
		presses_this_round = 0
		press_changed.emit()
	if CharmEffects.has_spotlight(ids):
		spotlight_combo = DiceScoring.HAND_PRIORITY.pick_random()
	else:
		spotlight_combo = ""

func is_boss_round() -> bool:
	return in_boss_round

## Meldet eine genommene Hand an die Boss-Konditionen: Allrounder sperrt genau
## diese Kombination, das Standardprotokoll alle anderen. Liefert true, wenn die
## Drossel dadurch gewachsen ist (die Chips müssen dann neu gezeichnet werden).
func note_hand_taken(combo_key: String) -> bool:
	var before := throttled_combos.size()
	if _clause_active(DealClause.ALL_ROUNDER) and not throttled_combos.has(combo_key) and not _chip_guarded(combo_key):
		throttled_combos.append(combo_key)
	if _clause_active(DealClause.STANDARD_PROTOCOL):
		for key: String in DiceScoring.HAND_PRIORITY:
			if key != combo_key and not throttled_combos.has(key) and not _chip_guarded(key):
				throttled_combos.append(key)
	return throttled_combos.size() > before

## Strafgebühr (Boss): Platz des Charms, den dieser Fumble zerstört (-1 = keiner).
## Gewählt wird hier, entfernt erst mit destroy_charm - die Diskette muss vorher heraus.
func fumble_charm_loss(rng: RandomNumberGenerator = null) -> int:
	if not _clause_active(DealClause.PENALTY_FEE):
		return -1
	var slots: Array[int] = []
	for i in owned_charms.size():
		slots.append(i)
	if slots.is_empty():
		return -1
	return slots[rng.randi_range(0, slots.size() - 1) if rng != null \
		else randi_range(0, slots.size() - 1)]

## Entfernt den Charm auf Platz index ersatzlos.
func destroy_charm(index: int) -> void:
	if index < 0 or index >= owned_charms.size():
		return
	owned_charms.remove_at(index)
	charms_changed.emit()

## Paritäts-Filter der Boss-Konditionen (DiceScoring.PARITY_*).
func parity_filter() -> int:
	if _clause_active(DealClause.TILTED_FLOOR):
		return DiceScoring.PARITY_ODD
	if _clause_active(DealClause.BALANCED_SCALES):
		return DiceScoring.PARITY_EVEN
	return DiceScoring.PARITY_ANY

## All in: so viele Hände dürfen diese Runde genommen werden.
func max_hands_this_round() -> int:
	return 1 if _clause_active(DealClause.ALL_IN) else POOL_SIZE

# --- Blind-Kurve und Ampel --------------------------------------------------------
## Ampel des Rundenschnitts gegen einen Blind: über dem 1,5-fachen „gut“, ab dem Blind
## „knapp“, darunter „rot“ ("" = noch kein Schnitt).
const MARGIN_GOOD_FACTOR := 1.5
const MARGIN_GOOD := "gut"
const MARGIN_TIGHT := "knapp"
const MARGIN_SHORT := "rot"

## Wachstum des Blinds beim Eintritt in die normale Runde leg der Etappe (1-basiert).
static func blind_growth(leg: int) -> float:
	return BLIND_GROWTH_BASE + BLIND_GROWTH_STEP * float(maxi(leg, 1) - 1)

## Projektion des Blinds der Runde k ohne Aufschub, gerundet (die Boss-Runde nennt den Blind).
func projected_blind(k: int) -> int:
	var value := blind_value
	var leg := leg_round
	var boss := in_boss_round
	for n in range(round_number + 1, k + 1):
		if boss:
			boss = false
			leg = 1
			value *= 1.0 + blind_growth(leg)
		elif leg >= LEG_ROUNDS:
			boss = true
		else:
			leg += 1
			value *= 1.0 + blind_growth(leg)
	return floor_to_blind(value)

## Blind der Runde n: gespielt (Historie), laufend (wirksam) oder projiziert.
func roadmap_goal(n: int) -> int:
	if n < round_number:
		if n >= 1 and n - 1 < blind_history.size():
			return blind_history[n - 1]
		return floor_to_blind(float(BASE_GOAL))
	if n == round_number:
		return effective_goal()
	return projected_blind(n)

## Ampel des Rundenschnitts gegen einen Blind.
static func margin_of(typical: float, blind: int) -> String:
	if typical <= 0.0 or blind <= 0:
		return ""
	if typical > float(blind) * MARGIN_GOOD_FACTOR:
		return MARGIN_GOOD
	return MARGIN_TIGHT if typical >= float(blind) else MARGIN_SHORT

# --- Laufwerte: bin ich dem Haus noch voraus? ----------------------------------

## Rundenschnitt: geometrisches Mittel der letzten SCORE_WINDOW beendeten Runden
## (0 = noch keine beendete Runde). Nullrunden zählen als 1.
func typical_score() -> float:
	if round_scores.is_empty():
		return 0.0
	var recent := round_scores.slice(-SCORE_WINDOW)
	var logs := 0.0
	for score: int in recent:
		logs += log(float(maxi(1, score)))
	return exp(logs / float(recent.size()))

func has_typical_score() -> bool:
	return not round_scores.is_empty()

## Rundenschnitt / Blind (0 = kein Wert) - nur noch intern für den Trend.
func cushion(blind: int) -> float:
	if not has_typical_score() or blind <= 0:
		return 0.0
	return typical_score() / float(blind)

## Der Blind, gegen den die Startseite mißt: der dieser Runde.
func cushion_blind() -> int:
	return effective_goal()

## Wachstum je Runde: geometrisches Mittel der Verhältnisse über die letzten TREND_WINDOW
## Runden (0 = weniger als zwei beendete Runden).
func score_growth() -> float:
	if round_scores.size() < 2:
		return 0.0
	var recent := round_scores.slice(-TREND_WINDOW)
	var first := float(maxi(1, int(recent[0])))
	var last := float(maxi(1, int(recent[-1])))
	return pow(last / first, 1.0 / float(recent.size() - 1))

## Wachstum des Hauses: der Schritt in die nächste normale Runde.
func house_growth() -> float:
	return 1.0 + blind_growth(1 if in_boss_round else leg_round + 1)

## Runden, bis der Rundenschnitt bei diesem Tempo unter den Blind fällt (−1 = voraus oder kein Wert).
func rounds_until_caught() -> int:
	var du := score_growth()
	var pad := cushion(cushion_blind())
	var haus := house_growth()
	if du <= 0.0 or pad <= 0.0 or haus <= du:
		return -1
	if pad < 1.0:
		return 0
	return maxi(1, ceili(log(pad) / log(haus / du)))

## Hover des Rundenschnitts: die Rechnung in einem Satz.
func round_average_hint() -> String:
	if not has_typical_score():
		return "Deine typischen Punkte je Runde - stehen nach der ersten geschafften Runde."
	return "Mittel deiner letzten %d Runden, gemessen gegen den Blind dieser Runde (%s): grün über dem 1,5-fachen, gelb knapp darüber, rot darunter." \
		% [mini(SCORE_WINDOW, round_scores.size()), BigNumber.short(cushion_blind())]

## Hover des Trends: wer schneller wächst und, wenn das Haus, wann es dich einholt.
func trend_hint() -> String:
	if score_growth() <= 0.0:
		return "Wie schnell deine Rundenpunkte wachsen gegen den Schritt des Blinds - steht nach zwei geschafften Runden."
	var head := "Deine Rundenpunkte wachsen je Runde %s, der Blind %s" \
		% [BigNumber.factor(score_growth(), 2), BigNumber.factor(house_growth(), 2)]
	var caught := rounds_until_caught()
	if caught < 0:
		return head + " - du bist dem Haus voraus."
	if caught == 0:
		return head + " - das Haus hat dich schon eingeholt."
	return head + " - bei diesem Tempo holt dich das Haus in %d %s ein." % [caught, "Runde" if caught == 1 else "Runden"]

# --- Boss auf Ansage --------------------------------------------------------------

## Liegt ein Boss-Angebot, das angenommen oder aufgeschoben werden muß?
func boss_pending() -> bool:
	return not boss_offer.is_empty()

## Der Lauf ist gewonnen: der letzte Boss ist geschafft.
func run_won() -> bool:
	return bosses_beaten >= BOSS_COUNT

## Boss-Ziel zum laufenden Blind: 250 %, mit Hohen Erwartungen 500 %.
func boss_goal(clause_id := "") -> int:
	if clause_id == "":
		clause_id = boss_clause if in_boss_round else String(boss_offer.get("clause", ""))
	var factor := BOSS_HIGH_GOAL_FACTOR if clause_id == DealClause.HIGH_EXPECTATIONS else BOSS_GOAL_FACTOR
	return floor_to_blind(blind_value * factor)

## Würfelt das Angebot: EINE Kondition (nie die vorige) und EINE Seele, beide jedes Mal neu.
func _roll_boss_offer() -> void:
	var pool: Array[String] = []
	for clause_id in DealClause.boss_ids():
		if clause_id != last_boss_clause and _clause_offerable(clause_id):
			pool.append(clause_id)
	if pool.is_empty():
		pool = DealClause.boss_ids()
	var clause_id: String = pool.pick_random()
	last_boss_clause = clause_id
	boss_offer = {"clause": clause_id,
		"soul": DiceOffer.roll_essence(owned_essence_ids(), true, true),
		"number": BOSS_POT_NUMBER + postponed, "goal": boss_goal(clause_id)}

## Kondition ohne Ziel liegt nicht aus.
func _clause_offerable(clause_id: String) -> bool:
	match clause_id:
		DealClause.PENALTY_FEE:
			return not owned_charms.is_empty()
	return true

## ANNEHMEN: die Boss-Runde beginnt, der Blind wächst nicht. Wetten auf mehr Überladungen,
## als die Boss-Runde hat, fallen mit erstattetem Einsatz.
func accept_boss() -> bool:
	if not boss_pending():
		return false
	in_boss_round = true
	boss_paid = false
	boss_clause = String(boss_offer["clause"])
	boss_soul = String(boss_offer["soul"])
	boss_offer = {}
	round_goal = boss_goal()
	sign_clauses([boss_clause] as Array[String])
	_drop_impossible_bets()
	leg_changed.emit()
	return true

## AUFSCHIEBEN: eine weitere normale Runde, der Blind wächst; danach ein neues Angebot.
func postpone_boss() -> bool:
	if not boss_pending():
		return false
	boss_offer = {}
	postponed += 1
	_enter_normal_round(leg_round + 1)
	leg_changed.emit()
	return true

func _enter_normal_round(leg: int) -> void:
	leg_round = leg
	blind_value *= 1.0 + blind_growth(leg_round)
	round_goal = floor_to_blind(blind_value)

func _drop_impossible_bets() -> void:
	last_side_bet_refund = {"money": 0, "energy": 0, "packs": [] as Array[Pack]}
	var kept: Array[SideBet] = []
	for bet in active_side_bets:
		if bet.condition == SideBet.Condition.OVERCHARGE and bet.target > max_overcharge_stages():
			_refund_side_bet(bet)
		else:
			kept.append(bet)
	if kept.size() != active_side_bets.size():
		active_side_bets = kept
		side_bets_changed.emit()

## Die Etappe für Hub und Boss-Karte als reine Werte.
func leg_state() -> Dictionary:
	var offer := {}
	if boss_pending():
		offer = {"clause": _clause_view(String(boss_offer["clause"])),
			"soul": _soul_view(String(boss_offer["soul"])),
			"number": int(boss_offer["number"]), "goal": int(boss_offer["goal"])}
	return {"round": round_number, "bosses_beaten": bosses_beaten, "boss_count": BOSS_COUNT,
		"leg": bosses_beaten + 1, "leg_round": leg_round, "leg_rounds": LEG_ROUNDS,
		"postponed": postponed, "rounds_to_offer": maxi(0, LEG_ROUNDS - leg_round),
		"boss_round": in_boss_round, "boss_pending": boss_pending(), "offer": offer,
		"clause": _clause_view(boss_clause) if in_boss_round else {},
		"soul": _soul_view(boss_soul) if in_boss_round else {},
		"blind": effective_goal(), "growth_percent": roundi(blind_growth(leg_round) * 100.0),
		"next_growth_percent": roundi((house_growth() - 1.0) * 100.0), "won": run_won()}

func _soul_view(soul_id: String) -> Dictionary:
	var essence := Essence.by_id(soul_id)
	if essence == null:
		return {}
	return {"id": essence.id, "name": essence.display_name, "rarity": int(essence.rarity)}

func _clause_view(clause_id: String) -> Dictionary:
	var clause := DealClause.find(clause_id)
	if clause == null:
		return {}
	return {"id": clause.id, "name": clause.display_name,
		"tag": clause.tags[0] if not clause.tags.is_empty() else "", "text": clause.text}

## Setzt Boss-Konditionen in Kraft. Einziger Weg in active_clauses.
func sign_clauses(clause_ids: Array[String]) -> void:
	for clause_id in clause_ids:
		if DealClause.is_valid_id(clause_id):
			active_clauses.append({"id": clause_id, "round": round_number})
	clauses_changed.emit()

## Abrechnung nach dem Boss: seine Kondition verfällt.
func settle_clauses() -> void:
	if active_clauses.is_empty():
		return
	active_clauses.clear()
	clauses_changed.emit()

## Einzige Auflösung "wirkt diese Klausel gerade?": nur in ihrer Boss-Runde.
func _clause_active(clause_id: String) -> bool:
	for entry in active_clauses:
		if entry["id"] == clause_id and int(entry["round"]) == round_number:
			return true
	return false

## Wirkende Konditionen als {id, bonus, scope, text} für die Zeilen am Hub.
func active_clause_sides() -> Array[Dictionary]:
	var sides: Array[Dictionary] = []
	for entry in active_clauses:
		var clause := DealClause.find(entry["id"])
		if clause == null or int(entry["round"]) != round_number:
			continue
		sides.append({"id": clause.id, "bonus": false, "scope": clause.scope, "text": clause.text})
	return sides

# --- Blind und Laden ---------------------------------------------------------------

## Tatsächliches Rundenziel: das GESETZTE Ziel × Galgenfrist.
func effective_goal() -> int:
	return roundi(round_goal * _round_goal_factor_reprieve())

## Abwärts auf Vielfache von BLIND_ROUNDING, mindestens eines davon.
static func floor_to_blind(value: float) -> int:
	var steps := int(floor(value / float(BLIND_ROUNDING) + 0.000001))
	return maxi(BLIND_ROUNDING, steps * BLIND_ROUNDING)

## Ladenpreis-Faktor (Schwarze Katze, Rabattcode).
func shop_price_factor() -> float:
	return (1.0 - CharmEffects.black_cat_discount(farkle_count, charm_ids())) * rig.shop_price_factor(money)

## Ladenpreis einer Ware; jeder Preisschild-Aufrufer geht hier durch.
func shop_price(base: int) -> int:
	if base <= 0:
		return base
	return maxi(1, roundi(base * shop_price_factor()))

## Fälliger Bar-Einsatz einer Wette.
func side_bet_stake(bet: SideBet) -> int:
	return bet.stake

## Fälliger Paket-Einsatz einer Wette.
func side_bet_stake_packs(bet: SideBet) -> int:
	return bet.stake_packs

## Fälliger Energie-Einsatz einer Wette (⚡).
func side_bet_stake_energy(bet: SideBet) -> int:
	return bet.stake_energy

## Lauf-Daten, mit denen eine Wette ihren Gewinn würfelt; overcharge_max sperrt Wetten auf
## mehr Überladungen, als die Runde hat.
func side_bet_context() -> Dictionary:
	return {"charm_ids": charm_ids(), "owned_essences": owned_essence_ids(),
		"tier": progress_tier(), "overcharge_max": max_overcharge_stages()}

## Frankiermaschine: so viele 1er-Pakete prägt sie am Rundenende - je eines pro
## Meteor der Rundenende-Zeremonie (scene_root treibt Flug und grant).
const STAMP_PACKS := 1

## Würfelt EIN 1er-Gravur-Paket der Frankiermaschine aus (Sorte nach den
## Regal-Gewichten) - noch ohne grant: es liegt erst im Lager, wenn sein Meteor
## angekommen ist.
func roll_stamp_pack() -> Pack:
	return Pack.roll_engraving_pack()

## Neue Glückszahl würfeln und sie in die Beschreibung jedes Lumpensammlers
## schreiben (die Karten-Instanzen, die der Dock live liest).
func _roll_lumpensammler_value() -> void:
	lumpensammler_value = randi_range(1, 6)
	for charm in owned_charms:
		if charm.id == Charm.RAG_COLLECTOR:
			charm.description = Charm.rag_collector_description(lumpensammler_value)

## Füllhorn: räumt die Rundenauszahlung mindestens so viele Überladungs-Stufen,
## fällt je Exemplar ein versiegelter Sonderposten an. Gezählt wird der BALKEN
## (wie beim Überflieger), und der Ort erledigt das "einmal je Runde".
const ENCORE_STAGES := 5

## Bucht die Prämie und liefert je Exemplar sein Paket (leer = nichts). Die Plätze bleiben stehen,
## damit die Zeremonie ihr Exemplar am Dock weiter wiederfindet.
func apply_encore(cleared_stages: int) -> Array[Pack]:
	var granted: Array[Pack] = []
	if cleared_stages < ENCORE_STAGES:
		return granted
	for _i in charm_ids().count(Charm.ENCORE):
		# Das Füllhorn verspricht einen SONDERPOSTEN - kein Katalysator.
		var pack := Pack.roll_special_engraving_pack()
		pack.price = 0  # gefunden, nicht gekauft
		granted.append(pack)
	return grant_packs(granted)

## Schmuckkästchen: je Vorkommen und übrigem Würfel 10% Chance auf ein
## Fixinhalt-Mini-Paket des gefundenen Materials - nie auf den Würfel selbst.
## Liefert je Fund {material_id, copy, pack} für die Zeremonie; "copy" ist das
## Exemplar, dem er gehört (der Dock-Platz, von dem er ausgeht), "pack" das
## gelandete Paket.
func apply_jewelry_box(unused_dice: Array[DieDefinition]) -> Array[Dictionary]:
	var grants: Array[Dictionary] = []
	for i in charm_ids().count(Charm.JEWELRY_BOX):
		for _die in unused_dice:
			if randf() < 0.1:
				var material: DieMaterial = DieMaterial.all().pick_random()
				var pack := grant_material_pack(material)
				grants.append({"material_id": material.id, "copy": i, "pack": pack})
	return grants

## Rampenlicht: Wird die hervorgehobene Kombination gewertet, wächst sie
## dauerhaft um +5 Basispunkte und +1 Mult - höchstens einmal je Runde.
## true = eingelöst (der Aufrufer spielt die Zeremonie, siehe scene_root).
func claim_spotlight(combo_key: String) -> bool:
	if spotlight_claimed_this_round or combo_key == "" or combo_key != spotlight_combo:
		return false
	spotlight_claimed_this_round = true
	combo_growth[combo_key] = growth_of(combo_key) + Vector2i(SPOTLIGHT_POINTS, SPOTLIGHT_MULT)
	return true

## Ernte: die genommene Kombination wächst dauerhaft um points Basispunkte.
func harvest_combo(combo_key: String, points: int) -> void:
	if combo_key == "" or points <= 0:
		return
	combo_growth[combo_key] = growth_of(combo_key) + Vector2i(points, 0)

## Bucht die Ernte eines Zuges.
func book_take_runes(report: MaterialEffects.TakeReport, combo_key: String) -> void:
	harvest_combo(combo_key, report.harvest)

## Dauerhaftes Wachstum einer Kombination (Basispunkte, Mult).
func growth_of(combo_key: String) -> Vector2i:
	return combo_growth.get(combo_key, Vector2i.ZERO)

## Was die Wertung als Grundwert-Zuwachs liest.
func scoring_combo_growth() -> Dictionary:
	return combo_growth.duplicate()

## Wachstum einer Kombination - für die Chip-Anzeige.
func combo_bonus_of(combo_key: String) -> Vector2i:
	return scoring_combo_growth().get(combo_key, Vector2i.ZERO)

## Midashandschuh: jede oben liegende Seite der gewerteten Würfel wird dauerhaft
## Gold (Pool-Instanzen). Liefert die vergoldeten Slots - leer, wenn die Hand
## nicht alle sechs Würfel nutzt oder alles schon Gold war.
func apply_midas_glove(defs: Array[DieDefinition], face_indices: Array[int], participating: Array[int]) -> Array[int]:
	var gilded: Array[int] = []
	if not CharmEffects.midas_applies(charm_ids(), participating.size()):
		return gilded
	for i in participating:
		if i >= defs.size() or i >= face_indices.size():
			continue
		var face: int = face_indices[i]
		if face < 0 or face >= defs[i].materials.size() or defs[i].materials[face] == DieMaterial.GOLD:
			continue
		defs[i].set_face_material(face, DieMaterial.GOLD)
		gilded.append(i)
	if not gilded.is_empty():
		pool_changed.emit()
	return gilded

## Lasurpinsel: läuft die Firnis-Schicht ins Leere, weil die obere Seite schon
## veredelt ist, fällt stattdessen ein versiegeltes Veredelungs-Paket an - einmal
## je gewertetem Firnis-Würfel und Zug. Liefert die Zahl der Pakete.
func apply_glaze_brush(defs: Array[DieDefinition], face_indices: Array[int],
		participating: Array[int]) -> int:
	if not charm_ids().has(Charm.GLAZE_BRUSH):
		return 0
	var copied := 0
	for i in participating:
		if i >= defs.size() or i >= face_indices.size() or defs[i] == null:
			continue
		if defs[i].essence_id != Essence.VARNISH:
			continue
		var face: int = face_indices[i]
		if face < 0 or face >= defs[i].materials.size():
			continue
		if defs[i].material_level(face) < DieMaterial.MAX_LEVEL:
			continue
		grant_engraving_pack(Engraving.by_id(Engraving.DOPING))
		copied += 1
	return copied

## Rundenzustand der Essenzen: die Hand-Zähler der Runde fangen neu an. Der Phosphor-Speicher NICHT - er sammelt über den ganzen Run.
## Alles hängt am Würfel-Exemplar, also an seiner Instanz-id - eine Def wandert
## nie zwischen Pool-Plätzen.
func roll_essence_round_state() -> void:
	die_scored_this_round.clear()
	round_trigger_count = 0
	round_crit_count = 0
	round_fumbles = 0
	round_bare_dice = 0

## Gespeicherte Basispunkte dieses Würfel-Exemplars (0 = leer).
func phosphor_store(die: DieDefinition) -> int:
	if die == null or die.essence_id != Essence.PHOSPHORESCENCE:
		return 0
	return int(essence_phosphor_store.get(die.get_instance_id(), 0))

## Gespeicherter Mult dieses Würfel-Exemplars - nur die Leuchtstoffröhre füllt ihn.
func phosphor_mult(die: DieDefinition) -> float:
	if die == null or die.essence_id != Essence.PHOSPHORESCENCE:
		return 0.0
	return float(essence_phosphor_mult.get(die.get_instance_id(), 0.0))

## Bucht die Speicher nach dem Zug: der Beitrag DIESES Zuges kommt oben drauf -
## der Speicher wird nie geleert, er wächst. Der ausgezahlte Stand steckt nicht im
## Beitrag (die Schrittliste misst nach der Auszahlung), er zahlt sich also nie
## selbst nach. breakdown ist die auf echte Slots umgerechnete Schrittliste.
func note_phosphor_stores(defs: Array[DieDefinition], breakdown: Dictionary) -> void:
	var keeps_mult := charm_ids().has(Charm.FLUORESCENT_TUBE)
	for step: Dictionary in breakdown.get("die_steps", []):
		var slot := int(step.get("slot", -1))
		if slot < 0 or slot >= defs.size() or defs[slot] == null:
			continue
		if defs[slot].essence_id != Essence.PHOSPHORESCENCE:
			continue
		var key := defs[slot].get_instance_id()
		essence_phosphor_store[key] = int(essence_phosphor_store.get(key, 0)) \
			+ int(step.get("base_contribution", 0))
		if keeps_mult:
			essence_phosphor_mult[key] = float(essence_phosphor_mult.get(key, 0.0)) \
				+ float(step.get("mult_contribution", 0.0))

## Schreibt die Hand-Zähler der Runde fort (Dunkelkammer, Gewitterfront) und die beste Hand des Laufs.
func note_hand_counters(breakdown: Dictionary) -> void:
	round_trigger_count += maxi(0, int(breakdown.get("triggers", 0)))
	round_crit_count += maxi(0, int(breakdown.get("crits", 0)))
	best_hand = maxi(best_hand, int(breakdown.get("total", 0)))

# --- Der Fumble (docs/plan_apparate_und_topf.md, Abschnitt 5) ------------------------

## Anteil der gesammelten Punkte, den ein Fumble kostet (Undo, Fallback, Puffer).
func fumble_loss() -> float:
	return rig.fumble_loss()

## Rundenpunkte nach einem Fumble: halbiert, nie unter dem letzten vollen Balken.
func fumble_points(points: int) -> int:
	var after := points - int(floor(float(points) * fumble_loss()))
	var floor_at := cumulative_threshold(stages_cleared(points)) if stages_cleared(points) > 0 else 0
	return maxi(after, mini(points, floor_at))

## DIE Buchung eines echten Fumbles: Zähler, Aschewolke, Nachbrenner, Trostpreis, Narbe,
## Scherbengeld, Strafgebühr (gewählt, entfernt der Aufrufer per destroy_charm), Punkte, Kristalle
## und Faktor. Schornsteinfeger: der erste der Runde ist punktfrei, der Faktor hält, die Kristalle
## halbieren sich. Standuhr: die Punkte verdoppeln sich, dadurch erreichte Balken zahlen ein.
## ctx {dice: Array[DieDefinition], faces: Array[int], rng}.
func book_fumble(volcanic: bool, ctx: Dictionary = {}) -> Dictionary:
	var ids := charm_ids()
	var rng: RandomNumberGenerator = ctx.get("rng", null)
	var dice: Array[DieDefinition] = []
	dice.assign(ctx.get("dice", []))
	var faces: Array[int] = []
	faces.assign(ctx.get("faces", []))
	round_fumbles += 1
	farkle_count += 1
	leg_fumbles += 1
	if volcanic:
		ash_fumbles += 1
	_arm_afterburners()
	var minted := CharmEffects.fumble_energy(ids)
	if minted > 0:
		add_energy(minted)
	scar_fumble_dice(dice, faces)
	var shards := CharmEffects.farkle_shard_income(dice.size(), ids)
	if shards > 0:
		add_money(shards)
	var charm_loss := fumble_charm_loss(rng)
	var point_free := CharmEffects.first_fumble_point_free(ids) and not chimney_used_this_round
	if point_free:
		chimney_used_this_round = true
	var before := round_points
	var after := before
	var receipts: Array[Dictionary] = []
	if CharmEffects.farkle_doubles_points(ids) and before > 0:
		after = before * 2
	elif not point_free:
		after = fumble_points(before)
	var factor_before := pot.factor()
	var pot_lost := pot.shatter(minf(CHIMNEY_POT_LOSS, pot_loss()) if point_free else pot_loss())
	if not point_free:
		pot.lower(rig.fumble_keep_loss(pot.keeps))
	round_points = after
	if after > before:
		receipts = pay_overcharge(before, after, rng)
	pot_changed.emit()
	return {"points": after, "lost_points": maxi(0, before - after), "pot_lost": pot_lost,
		"factor_before": factor_before, "factor": pot.factor(), "point_free": point_free,
		"energy": minted, "money": shards, "charm_loss": charm_loss, "receipts": receipts}

## Schornsteinfeger: der verziehene Fumble halbiert die Kristalle.
const CHIMNEY_POT_LOSS := 0.5

## Anteil der Kristalle, den ein Fumble zerstört.
func pot_loss() -> float:
	return rig.pot_loss()

## Wertet dieses Würfel-Exemplar in dieser Runde zum ersten Mal? Die Marke hängt
## am Exemplar wie jede andere Runden-Marke.
func first_scoring(die: DieDefinition) -> bool:
	return die != null and not die_scored_this_round.has(die.get_instance_id())

## Merkt die gewerteten Würfel als "hat diese Runde gewertet" - beim Buchen des
## Zuges, nie schon in der Vorschau.
func note_dice_scored(defs: Array[DieDefinition], participating: Array[int]) -> void:
	for i in participating:
		if i >= 0 and i < defs.size() and defs[i] != null:
			die_scored_this_round[defs[i].get_instance_id()] = true

## Neonmarker: die materiallosen Würfel dieses Zuges wachsen in den Rundenzähler.
func note_bare_dice(count: int) -> void:
	round_bare_dice += maxi(0, count)

## Fumble: die Narbe wächst an der oberen Seite um +1 (faces = obere Seite je Slot).
func scar_fumble_dice(defs: Array[DieDefinition], faces: Array[int] = []) -> void:
	var scarred := false
	for i in defs.size():
		var die: DieDefinition = defs[i]
		if die == null:
			continue
		var face: int = faces[i] if i < faces.size() else -1
		if EssenceEffects.scars_on_fumble(die.essence_id) and face >= 0 and face < die.faces.size():
			die.faces[face] += EssenceEffects.SCAR_GROWTH
			scarred = true
	if scarred:
		note_pool_changed()

## Erster beteiligter Löschgas-Würfel (-1 = keiner). Er schluckt JEDEN Fumble,
## an dem er beteiligt war - kein Rundenlimit, kein Preis.
func smother_slot(defs: Array[DieDefinition], slots: Array[int]) -> int:
	for i in slots:
		if i >= defs.size() or defs[i] == null:
			continue
		if EssenceEffects.smothers_farkle(defs[i].essence_id):
			return i
	return -1

## Material-Seiten im GANZEN Würfelpool (Inventur) - gezählt wird jede bemalte
## Seite, nicht der Würfel.
func pool_material_faces() -> int:
	var count := 0
	for def: DieDefinition in owned_pool:
		if def == null:
			continue
		for material in def.materials:
			if material != "":
				count += 1
	return count

## Alle Seelen im Besitz - auf Würfeln UND als Seelen-Karte im Lager; Grundlage der
## Unikat-Sperre im Angebot.
func owned_essence_ids() -> Array[String]:
	var ids := pool_essence_ids()
	for pack in owned_packs:
		if pack.targets_die() and not ids.has(pack.essence_id):
			ids.append(pack.essence_id)
	return ids

## Die Seelen auf den Würfeln des Vorrats (Essenz-Charms liegen nur mit ihrer Seele im Pool aus).
func pool_essence_ids() -> Array[String]:
	var ids: Array[String] = []
	for die in owned_pool:
		if die.essence_id != "" and not ids.has(die.essence_id):
			ids.append(die.essence_id)
	return ids

func note_pool_changed() -> void:
	pool_changed.emit()

## Die Ordnung nach einem Umlegen from → to (alte Indizes), wobei die Plätze in fixed
## stehen bleiben. Leer = from oder to ist fest.
static func _order_around(count: int, from: int, to: int, fixed: Array[int]) -> Array[int]:
	var free: Array[int] = []
	for i in count:
		if not fixed.has(i):
			free.append(i)
	var from_at := free.find(from)
	var to_at := free.find(to)
	if from_at < 0 or to_at < 0:
		return [] as Array[int]
	var moved := free[from_at]
	free.remove_at(from_at)
	free.insert(to_at, moved)
	var order: Array[int] = []
	var k := 0
	for i in count:
		if fixed.has(i):
			order.append(i)
		else:
			order.append(free[k])
			k += 1
	return order

## Die Inventar-Sicht der Wett-Auslage: Sorte+Größe -> Anzahl, reine Daten. Nur
## würfelbare Gravur-Pakete zählen - ein Fixinhalt oder Katalysator ist kein Einsatz.
func pack_stock() -> Dictionary:
	var out: Dictionary = {}
	for pack in owned_packs:
		if not _stakeable(pack):
			continue
		var key := SideBet.pack_stock_key(pack.type, pack.tier)
		out[key] = int(out.get(key, 0)) + 1
	return out

## Was ein Paket-Einsatz nehmen darf: Regalware mit Größe.
static func _stakeable(pack: Pack) -> bool:
	return Pack.tierable(pack)

## Welche Pakete ein Paket-Einsatz WIRKLICH verzehrt: die letzten passenden, typ- und
## größengenau. EINE Auswahl - die Buchung nimmt sie, und die Wurf-Anker der Zeremonie
## fragen dieselbe VOR der Buchung.
func stake_packs_for(bet: SideBet) -> Array[Pack]:
	var out: Array[Pack] = []
	if bet.stake_kind != SideBet.Stake.PACKS:
		return out
	var wanted := side_bet_stake_packs(bet)
	for i in range(owned_packs.size() - 1, -1, -1):
		if out.size() >= wanted:
			break
		var pack := owned_packs[i]
		if _stakeable(pack) and pack.type == bet.stake_pack_type \
				and pack.tier == bet.stake_pack_tier:
			out.append(pack)
	return out

## Ob der Einsatz einer Wette bezahlbar ist. Steuerwetten sind immer platzierbar -
## sie kosten erst beim Nehmen (und reißen dort ab, siehe tax_side_bets).
func can_place_side_bet(bet: SideBet) -> bool:
	if side_bet_store_blocked(bet):
		return false
	if bet.condition == SideBet.Condition.OVERCHARGE and bet.target > max_overcharge_stages():
		return false
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			# Der Knopf NENNT seine Ware, also wird genau sie geprüft - die Werkstatt
			# kann sie mitten in der Wettannahme verbraucht haben.
			return stake_packs_for(bet).size() >= side_bet_stake_packs(bet)
		SideBet.Stake.ENERGY:
			return energy >= side_bet_stake_energy(bet)
		SideBet.Stake.MONEY_PER_HAND, SideBet.Stake.MONEY_PER_DIE:
			return true
	return can_afford(side_bet_stake(bet))

## Zahlt die Wette einen Stempel, braucht sie einen freien Platz im Lager. Ein Paket-Einsatz
## gibt seine Plätze erst beim Setzen frei - er zählt hier mit.
func side_bet_store_blocked(bet: SideBet) -> bool:
	if bet == null or not bet.needs_store_place():
		return false
	var freed := stake_packs_for(bet).size() if bet.stake_kind == SideBet.Stake.PACKS else 0
	return STORE_CAPACITY - owned_packs.size() - store_reserved() + freed < 1

## Platziert eine Nebenwette: Einsatz sofort fällig (Geld, geopferte Pakete
## oder Energie), Auswertung am Rundenende. Ein volles Lager sperrt Wetten mit Karten-Lohn.
func place_side_bet(bet: SideBet) -> void:
	if side_bet_store_blocked(bet):
		return
	bet.paid_money = 0
	bet.paid_energy = 0
	bet.paid_packs.clear()
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			var packs := stake_packs_for(bet)
			bet.paid_packs.assign(packs)
			_consume_packs(packs)
		SideBet.Stake.ENERGY:
			bet.paid_energy = mini(energy, side_bet_stake_energy(bet))
			spend_energy(side_bet_stake_energy(bet))
		SideBet.Stake.MONEY_PER_HAND, SideBet.Stake.MONEY_PER_DIE:
			pass  # Steuerwette: die Rechnung kommt Hand für Hand
		_:
			bet.paid_money = side_bet_stake(bet)
			add_money(-side_bet_stake(bet))
	active_side_bets.append(bet)
	side_bets_changed.emit()

## Zieht die laufende Steuer der Steuerwetten für EINE genommene Hand ein
## (hand_dice = Würfel dieser Hand). Reicht das Geld nicht, verfällt die Wette:
## sie zahlt nichts mehr und ist verloren. Liefert das insgesamt Gezahlte.
func tax_side_bets(hand_dice: int) -> int:
	var paid := 0
	var changed := false
	for bet in active_side_bets:
		if bet.voided:
			continue
		var due := 0
		match bet.stake_kind:
			SideBet.Stake.MONEY_PER_HAND:
				due = side_bet_stake(bet)
			SideBet.Stake.MONEY_PER_DIE:
				due = side_bet_stake(bet) * maxi(hand_dice, 0)
		if due <= 0:
			continue
		changed = true
		if money < due:
			bet.voided = true
			continue
		add_money(-due)
		bet.paid_money += due
		paid += due
	if changed:
		side_bets_changed.emit()
	return paid

## Opfert GENAU diese Pakete (Einsatz einer Paket-Wette). Welche es sind, sagt
## stake_packs_for - hier wird nichts zweitgewählt.
func _consume_packs(packs: Array[Pack]) -> void:
	var removed := false
	for pack in packs:
		var index := owned_packs.find(pack)
		if index >= 0:
			owned_packs.remove_at(index)
			removed = true
	if removed:
		_admit_waiting()
		packs_changed.emit()

## Wertet alle platzierten Wetten gegen die Rundenbilanz aus, schüttet die
## Gewinne aus (Gravuren oder Bargeld je payout_kind) und leert die Auslage.
## Liefert die gewonnenen Wetten für die Auszahlungs-Anzeige.
## Was die Rückversicherung bei der letzten Abrechnung erstattet hat (Anzeige).
var last_side_bet_refund: Dictionary = {}

func resolve_side_bets(result: Dictionary) -> Array[SideBet]:
	var won: Array[SideBet] = []
	last_side_bet_refund = {"money": 0, "energy": 0, "packs": [] as Array[Pack]}
	for bet in active_side_bets:
		if bet.evaluate(result):
			won.append(bet)
			_pay_side_bet(bet, 1.0)
	active_side_bets.clear()
	side_bets_changed.emit()
	return won

## Rückversicherung: Geld, ⚡ und gezahlte Steuer zurück, die geopferten Karten
## (dieselben Exemplare) zurück ins Lager. Eine Erstattung ist keine Einnahme.
func _refund_side_bet(bet: SideBet) -> void:
	if bet.paid_money > 0:
		refund_money(bet.paid_money)
		last_side_bet_refund["money"] = int(last_side_bet_refund["money"]) + bet.paid_money
	if bet.paid_energy > 0:
		var overflow := add_energy(bet.paid_energy)
		last_side_bet_refund["energy"] = int(last_side_bet_refund["energy"]) \
			+ bet.paid_energy - overflow
	if not bet.paid_packs.is_empty():
		var back: Array[Pack] = last_side_bet_refund["packs"]
		for pack in grant_packs(bet.paid_packs):
			if pack != null:
				back.append(pack)
	bet.paid_money = 0
	bet.paid_energy = 0
	bet.paid_packs.clear()

## Schüttet EINEN gewonnenen Einsatz in seiner Ware aus; factor hebt den
## Gewinnwert. JEDES gewährte Paket wird in awarded_packs GEMERKT: die Auszahlungs-Seite hält die Karten
## bis zum Kassieren zurück und zielt dann auf ihre uids.
func _pay_side_bet(bet: SideBet, factor: float) -> void:
	bet.awarded_choice = null
	bet.awarded_packs.clear()
	bet.awarded_pack = null
	match bet.payout_kind:
		SideBet.Payout.MONEY:
			# Quotenblatt hebt NUR das Bargeld.
			add_money(CharmEffects.side_bet_money(bet.reward_money(factor), charm_ids()))
		SideBet.Payout.ENERGY:
			add_energy(bet.reward_energy(factor))  # was nicht paßt, verfällt
		SideBet.Payout.PART:
			var part := bet.reward_part()
			if part != null:
				stash_part(part)
		SideBet.Payout.CARD_PACK:
			bet.awarded_choice = _award_pack(bet.reward_card_pack(factor), null)
		SideBet.Payout.DICE_PACK:
			bet.awarded_choice = _award_pack(bet.reward_soul_pack(factor), null)
		_:
			# Genau die Karten, die in der Grube lagen.
			for pack in bet.reward_cards(factor):
				bet.awarded_packs.append(grant_pack(pack))
			if not bet.awarded_packs.is_empty():
				bet.awarded_pack = bet.awarded_packs[0]

## Nächste Runde (nur nach einer geschafften, beim Schließen des Ladens): Blind merken, dann
## nach einem Boss eine neue Etappe, nach LEG_ROUNDS Runden das Boss-Angebot (der Blind wächst
## erst mit der Entscheidung), sonst die nächste normale Runde.
func advance_round() -> void:
	if pot_decision_pending:
		return
	while blind_history.size() < round_number - 1:
		blind_history.append(floor_to_blind(float(BASE_GOAL)))
	blind_history.append(effective_goal())
	while round_scores.size() < blind_history.size() - 1:
		round_scores.append(0)
	round_scores.append(round_points)
	round_points = 0
	round_number += 1
	if in_boss_round:
		settle_clauses()
		in_boss_round = false
		boss_clause = ""
		boss_soul = ""
		postponed = 0
		leg_fumbles = 0
		_begin_rig_leg()
		_enter_normal_round(1)
	elif leg_round >= LEG_ROUNDS:
		_roll_boss_offer()
	else:
		_enter_normal_round(leg_round + 1)
	leg_changed.emit()

## --- Überladung (Overcharge) --------------------------------------------------

## Punktebedarf der Stufe (1-basiert): der Blind, dann die Hälfte, dann je das Doppelte.
func stage_size(stage: int) -> int:
	var goal := effective_goal()
	if stage <= 1:
		return goal
	return roundi(goal * 0.5 * pow(2.0, stage - 2))

## Kumulative Punktschwelle zum ABSCHLUSS der Stufe (bei Blind 400: 400, 600, 1000, 1800, 3400).
func cumulative_threshold(stage: int) -> int:
	var total := 0
	for s in range(1, stage + 1):
		total += stage_size(s)
	return total

## Anzahl vollständig gefüllter Überladungs-Stufen bei points (0..max_overcharge_stages).
func stages_cleared(points: int) -> int:
	var cap := max_overcharge_stages()
	var cleared := 0
	while cleared < cap and points >= cumulative_threshold(cleared + 1):
		cleared += 1
	return cleared

## Kumulative Stufen-Schwellen im Intervall (old_points, new_points], bis zum Deckel.
func thresholds_crossed(old_points: int, new_points: int) -> Array[int]:
	var crossed: Array[int] = []
	for stage in range(1, max_overcharge_stages() + 1):
		var t := cumulative_threshold(stage)
		if t > new_points:
			break
		if t > old_points:
			crossed.append(t)
	return crossed

## Balken-Fortschritt bei points: aktuelle Stufe (1-basiert), gefüllte Stufen,
## Punkte IN der aktuellen Stufe und deren Größe. Alles geräumt -> letzte Stufe voll.
func stage_progress(points: int) -> Dictionary:
	var cap := max_overcharge_stages()
	var cleared := stages_cleared(points)
	if cleared >= cap:
		var full := stage_size(cap)
		return {"stage": cap, "cleared": cleared, "into_stage": full, "stage_size": full}
	var current := cleared + 1
	return {"stage": current, "cleared": cleared,
		"into_stage": points - cumulative_threshold(cleared), "stage_size": stage_size(current)}

# --- Der Topf (docs/plan_topf_kristalle.md) ----------------------------------------

## Gesetzt, sobald die Runde geschafft endet; gelöscht von take_pot / keep_pot.
var pot_decision_pending := false
## Die Entscheidung dieser Runde ist gefallen (open_pot_decision ist idempotent).
var _pot_decided := false

## Anteil Kristalle obendrauf beim Einzahlen (Inkrement).
func pot_deposit_bonus() -> float:
	return rig.deposit_bonus()

## Zahlt jede in (old_points, new_points] erreichte Überladung EINMAL je Runde ein, mit dem
## Faktor der Runde. Die Boss-Runde zahlt erst beim Sieg.
func pay_overcharge(old_points: int, new_points: int,
		rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var receipts: Array[Dictionary] = []
	if is_boss_round():
		return receipts
	var reached := stages_cleared(new_points)
	for number in range(maxi(bars_paid, stages_cleared(old_points)) + 1, reached + 1):
		receipts.append(pot.deposit(number, pot.factor(), pot_deposit_bonus(), rng))
	if reached > bars_paid:
		bars_paid = reached
	if not receipts.is_empty():
		pot_changed.emit()
	return receipts

## Die geschaffte Runde endet: die Entscheidung steht. Live-System und gesperrtes Cold Storage
## lassen selbst stehen; dann der Beleg von keep_pot samt auto, sonst {} und die Flagge steht.
func open_pot_decision() -> Dictionary:
	if _pot_decided or pot_decision_pending:
		return {}
	if rig.pot_auto_keep(in_boss_round):
		_pot_decided = true
		var receipt := _keep_pot()
		receipt["auto"] = true
		return receipt
	pot_decision_pending = true
	pot_changed.emit()
	return {}

## Warum jetzt nicht nehmen ("" = es geht).
func pot_take_refusal() -> String:
	if not pot_decision_pending:
		return "no_decision"
	return rig.pot_locked(in_boss_round)

## NEHMEN: je Sorte die ganzen Stücke (Snapshot obendrauf), der Rest bleibt, alle Münzen gehen mit,
## der Faktor fällt auf ×1. Geld durch add_money, Energie über dem Deckel × POT_ENERGY_MONEY als Geld,
## Stempel ins Lager (voll: store_waiting), Module nach pending_parts. {} = nichts gebucht.
func take_pot(rng: RandomNumberGenerator = null) -> Dictionary:
	if pot_take_refusal() != "":
		return {}
	var factor_before := pot.factor()
	var result := pot.take(rig.take_bonus())
	pot_decision_pending = false
	_pot_decided = true
	var got: Dictionary = result["pieces"]
	var coins := int(result["coins"])
	var overflow := add_energy(int(got[Pot.WARE_ENERGY]))
	var energy_money := overflow * POT_ENERGY_MONEY
	add_money(int(got[Pot.WARE_MONEY]) + energy_money)
	station_coins += coins
	var packs: Array[Pack] = []
	var parts: Array[ComboPart] = []
	var uids: Array[int] = []
	for i in int(got[Pot.WARE_GOODS]):
		if (rng.randf() if rng != null else randf()) < Pot.GOODS_STAMP_CHANCE:
			var pack := Pack.roll_engraving_pack(Pack.TIER_NORMAL, rng)
			packs.append(pack)
			var stored := _stash_pack(pack)
			if stored != null:
				uids.append(stored.pack_uid)
		else:
			var part := ComboPart.roll_shop(rng).instantiate()
			parts.append(part)
			stash_part(part)
	if not packs.is_empty():
		packs_changed.emit()
	if not parts.is_empty():
		pending_parts_changed.emit()
	if coins > 0:
		station_changed.emit()
	pot_changed.emit()
	return {"money": int(got[Pot.WARE_MONEY]), "energy": int(got[Pot.WARE_ENERGY]),
		"energy_money": energy_money, "coins": coins, "packs": packs, "parts": parts,
		"uids": uids, "pieces": got, "left": result["left"], "factor_before": factor_before}

## STEHEN LASSEN: Faktor +0,5 (bis ×3), Wartungsvertrag zahlt. {} = keine Entscheidung offen.
func keep_pot() -> Dictionary:
	if not pot_decision_pending:
		return {}
	pot_decision_pending = false
	_pot_decided = true
	return _keep_pot()

func _keep_pot() -> Dictionary:
	var factor_before := pot.factor()
	pot.keep()
	var income := rig.keep_income()
	if income > 0:
		add_money(income)
	pot_changed.emit()
	return {"factor_before": factor_before, "factor": pot.factor(), "money": income}

## Topf für Körper und Anzeigen: Kristalle, Münzen, Stücke, Faktor, nächste Einzahlung, Entscheidung.
func pot_state() -> Dictionary:
	var next_number := 0
	if is_boss_round():
		next_number = 0 if boss_paid else BOSS_POT_NUMBER + postponed
	elif bars_paid < max_overcharge_stages():
		next_number = bars_paid + 1
	var bonus := pot_deposit_bonus()
	var missing := -1
	if next_number > 0 and not is_boss_round():
		missing = maxi(0, cumulative_threshold(next_number) - round_points)
	var refusal := pot_take_refusal()
	return {"crystals": pot.crystals.duplicate(), "coins": pot.coins, "pieces": pot.pieces(rig.take_bonus()),
		"left": pot.left_after(rig.take_bonus()), "total": pot.total(),
		"factor": pot.factor(), "factor_next": Pot.factor_of(pot.keeps + 1), "keeps": pot.keeps,
		"max_keeps": Pot.MAX_KEEPS, "next_number": next_number,
		"next_range": Pot.range_for(next_number, pot.factor(), bonus) if next_number > 0 else Vector2i.ZERO,
		"prices": Pot.PRICE.duplicate(), "decision": pot_decision_pending,
		"take_refusal": refusal,
		"missing": missing, "bars_paid": bars_paid, "bars": max_overcharge_stages(),
		"boss_number": BOSS_POT_NUMBER + postponed}

## --- Energie (⚡) & Schwarzmarkt -----------------------------------------------
## Die Börse ist GEDECKELT; Überlauf verfällt, nur beim Nehmen des Topfs wird er Geld.

## Der Deckel wächst NUR in Fünferschritten, damit eine neue Stufe als "eine Gruppe
## des Energie-Rings erwacht" lesbar ist - nie als krumme Zahl.
const ENERGY_ROW := 5
## Mehr fasst der Ring nicht, was immer den Deckel künftig hebt.
const ENERGY_CAP_LIMIT := 50

## Preise der Schwarzmarkt-Ware in Energie. Der Charm kostet genau eine volle
## Reihe: schon der Grunddeckel (5) deckt den ganzen Laden ab.
const SECRET_CHARM_PRICE := 5

## Stärken der Sonderposten-Karte: Zellen auf EINER Karte, ⚡-Preis und
## Ziehgewicht. Der Schwarzmarkt verkauft nie mehr als eine Karte auf einmal - je
## stärker, desto seltener.
const SECRET_SPECIAL_GRADES := [
	{"cells": 2, "price": 4, "weight": 3},
	{"cells": 3, "price": 6, "weight": 2},
	{"cells": 4, "price": 8, "weight": 1},
]
## Dasselbe für den POINTER: er kopiert eine ganze Seite, darum fast immer nur ein Pfeil.
const SECRET_POINTER_GRADES := [
	{"cells": 1, "price": 3, "weight": 12},
	{"cells": 2, "price": 5, "weight": 4},
	{"cells": 3, "price": 7, "weight": 1},
]
## Preis des Neuwurfs EINES Fachs - flach, jedes Mal derselbe (seit 2026-11-26 je Fach).
const SECRET_REROLL_BASE := 1
## Aufteilung des Wildcard-Platzes: ein Drittel Seelen-Paket „Hinterzimmer“, sonst Sonderbestand.
const SECRET_WILDCARD_SOUL_CHANCE := 0.34
## ⚡-Preis des Seelen-Pakets „Hinterzimmer“ (vorläufig).
const SECRET_SOUL_PACK_ENERGY := 6

## Schlüssel eines Angebots (Single Source of Truth wie die id-Konstanten).
const OFFER_KIND := "kind"
const OFFER_ITEM := "item"
const OFFER_PRICE := "price"
const OFFER_SOLD := "sold"
const KIND_CHARM := "charm"
const KIND_ENGRAVING := "engraving"
## Das Seelen-Paket „Hinterzimmer“ (CardPack, secret); gekauft öffnet es sofort.
const KIND_SOUL_PACK := "soul_pack"
## Katalysator-Karte: die zweite Familie des Sonderbestands, also auch die
## zweite Ware des Sonderposten-Platzes.
const KIND_CATALYST := "catalyst"
## Ein Modul (nur die vervielfachenden Schwarzmarkt-Teile).
const KIND_PART := "part"
## Ein Charm-Projektor: Ware wie jede andere auf Platz 1 oder 2, OFFER_ITEM ist null.
const KIND_PROJECTOR := "projector"
## Eine Powerbank (+1 Fünfergruppe Energie-Deckel) auf dem Wildcard-Platz, OFFER_ITEM ist null.
const KIND_POWERBANK := "powerbank"
const POWERBANK_PRICE_BASE := 4
const SECRET_POWERBANK_CHANCE := 0.25
## Statisch, damit Tests die Auslage festhalten können.
static var secret_powerbank_chance := SECRET_POWERBANK_CHANCE

## Umrechnungskurs des Hinterzimmers: zehn Dollar auf die Energie. Jede Ware, die
## beide Läden führen (die Katalysatoren), preist sich danach, statt eine zweite
## Tabelle zu pflegen.
const SECRET_MONEY_PER_ENERGY := 10
## Anteil der Katalysatoren am Sonderposten-Platz - die Gravur bleibt die Regel.
const SECRET_CATALYST_CHANCE := 0.35

## Eigene Ziehchance eines Moduls im Sonderbestand-Platz.
const SECRET_PART_CHANCE := 0.25

## ⚡-Preis eines Dollar-Preises im Hinterzimmer, aufgerundet und nie unter 1.
static func secret_energy_price(money_price: int) -> int:
	return maxi(1, ceili(float(money_price) / float(SECRET_MONEY_PER_ENERGY)))

var energy: int = 0:
	set(value):
		if energy == value:
			return
		energy = value
		energy_changed.emit(energy)

var secret_rerolls: int = 0

var secret_stock: Array[Dictionary] = []

## Deckel der Börse: eine Fünfergruppe, plus eine je Powerbank.
func energy_cap() -> int:
	return mini(energy_cap_rows() * ENERGY_ROW, ENERGY_CAP_LIMIT)

func energy_cap_rows() -> int:
	return 1 + storage_rows

## Zusätzliche Fünfergruppen der Börse: Powerbanks des Schwarzmarkts und der Große Speicher.
var storage_rows: int = 0

## ⚡-Preis der nächsten Powerbank, nie über dem Deckel (-1 = der Speicher ist voll ausgebaut).
func powerbank_price() -> int:
	if energy_cap() >= ENERGY_CAP_LIMIT:
		return -1
	return POWERBANK_PRICE_BASE + storage_rows

func _split_energy(minted: int) -> Dictionary:
	var stored := mini(minted, maxi(energy_cap() - energy, 0))
	return {"stored": stored, "overflow": minted - stored}

## Prägt count ⚡ bis zum Deckel und liefert, was nicht mehr hineinpasste -
## dieser Überlauf verfällt (⚡ wird nie zu Geld).
func add_energy(count: int) -> int:
	var split := _split_energy(maxi(count, 0))
	energy += int(split["stored"])
	return int(split["overflow"])

func spend_energy(count: int) -> void:
	energy = maxi(0, energy - count)

## Bucht die Kupfer-Energie eines Zuges: was in die Börse passt, wird geprägt,
## der Rest verfällt. Liefert, was wirklich ankam.
func book_copper_energy(count: int) -> int:
	if count <= 0:
		return 0
	return count - add_energy(count)

## Preis des nächsten Neuwurfs - immer derselbe. Die Hehlerware drückt ihn NICHT.
func secret_reroll_cost() -> int:
	return SECRET_REROLL_BASE

## Fälliger ⚡-Preis EINES Angebots (Hehlerware drückt ihn, nie unter 1). Einzige
## Quelle für Anzeige, Bezahlbarkeit und Abbuchung.
func secret_offer_price(offer: Dictionary) -> int:
	var price := int(offer.get(OFFER_PRICE, 0))
	if price <= 0:
		return price
	if offer.get(OFFER_KIND) == KIND_PART:
		price = CharmEffects.part_price(price, charm_ids())
	price -= CharmEffects.secret_price_cut(charm_ids())

	return maxi(1, price)

## Würfelt NUR Platz index neu, auch einen verkauften; false, wenn die Energie nicht reicht.
func reroll_secret_offer(index: int) -> bool:
	if index < 0 or index >= secret_stock.size():
		return false
	var cost := secret_reroll_cost()
	if energy < cost:
		return false
	spend_energy(cost)

	secret_rerolls += 1
	secret_stock[index] = _secret_offer_for(index)
	secret_stock_changed.emit()
	return true

## Nach einer bestandenen Boss-Runde: verkaufte Schubfächer werden gratis neu bestückt,
## unverkaufte behalten ihre Ware. Liefert, wie viele nachgefüllt wurden.
func restock_sold_secret_offers() -> int:
	var count := 0
	for index in secret_stock.size():
		if bool(secret_stock[index][OFFER_SOLD]):
			secret_stock[index] = _secret_offer_for(index)
			count += 1
	if count > 0:
		secret_stock_changed.emit()
	return count

## Ein Stempel oder Seelen-Paket des Schwarzmarkts braucht einen freien Platz im Lager.
func secret_offer_store_blocked(offer: Dictionary) -> bool:
	var item: Variant = offer.get(OFFER_ITEM)
	return item is Resource and takes_store_place(item) and store_full()

## Kauft Platz index; je Auslage einmal, der verkaufte Platz bleibt leer.
func buy_secret_offer(index: int) -> bool:
	if index < 0 or index >= secret_stock.size():
		return false
	var offer := secret_stock[index]
	var price := secret_offer_price(offer)
	if bool(offer[OFFER_SOLD]) or energy < price:
		return false
	# Voller Dock: der Charm-Platz bleibt liegen, die Energie wird nicht abgebucht.
	if offer[OFFER_KIND] == KIND_CHARM and charms_full():
		return false
	if offer[OFFER_KIND] == KIND_PART and not parts_room():
		return false
	if offer[OFFER_KIND] == KIND_PROJECTOR and projectors >= MAX_PROJECTORS:
		return false
	if offer[OFFER_KIND] == KIND_POWERBANK and powerbank_price() < 0:
		return false
	if secret_offer_store_blocked(offer):
		return false
	spend_energy(price)
	match offer[OFFER_KIND]:
		KIND_POWERBANK:
			storage_rows += 1
			energy_changed.emit(energy)  # der Deckel ist gewachsen
		KIND_PROJECTOR:
			_add_projector()
		KIND_CHARM:
			var charm: Charm = offer[OFFER_ITEM]
			_grant_charm(charm)
		KIND_SOUL_PACK:
			# Öffnet sofort; die Wahl wartet in pending_pack_choices.
			_open_pack((offer[OFFER_ITEM] as CardPack).duplicate(), false, null)
		KIND_PART:
			stash_part(offer[OFFER_ITEM] as ComboPart)
		_:
			# Jede versiegelte Ware liegt als fertige Karte im Angebot - sie geht,
			# wie sie ist, also bekommt der Spieler genau das gezeigte Netz.
			grant_pack(offer[OFFER_ITEM] as Pack)
	offer[OFFER_SOLD] = true
	secret_stock_changed.emit()
	return true

## Feste Plätze: legendärer Charm, Sonderbestand, Wildcard - immer genau drei.
func _roll_secret_stock() -> void:
	secret_stock.clear()
	for index in 3:
		secret_stock.append(_secret_offer_for(index))

## Die Ware EINES Platzes; auf Platz 1 und 2 kann statt ihrer der Projektor liegen.
func _secret_offer_for(index: int) -> Dictionary:
	if index == 0:
		return _secret_charm_offer()
	if projectors < MAX_PROJECTORS and not _secret_projector_listed() \
			and randf() < secret_projector_chance:
		return _secret_offer(KIND_PROJECTOR, null, projector_price())
	return _secret_special_offer() if index == 1 else _secret_wildcard_offer()

## Liegt schon ein Projektor aus? Nie zwei zugleich.
func _secret_projector_listed() -> bool:
	for offer in secret_stock:
		if offer.get(OFFER_KIND) == KIND_PROJECTOR:
			return true
	return false

## Der Sonderposten-Platz führt beide Familien des Sonderbestands: meist ein
## starke Gravur-Karte, manchmal eine Katalysator-Karte.
## EIN Eingang, damit der Wildcard-Platz dieselbe Auswahl bekommt.
func _secret_special_offer() -> Dictionary:
	if randf() < SECRET_PART_CHANCE:
		return _secret_part_offer()
	if randf() < SECRET_CATALYST_CHANCE:
		var card := _secret_catalyst_offer()
		if not card.is_empty():
			return card
	return _secret_engraving_offer()

## Eine Katalysator-Karte, die nicht schon in der Auslage liegt - zwei gleiche
## Plätze lesen sich als Fehler. Liegen alle, weicht der Platz auf eine
## Gravur aus statt leer zu bleiben.
func _secret_catalyst_offer() -> Dictionary:
	var listed := _secret_catalyst_listed()
	var pool: Array[String] = []
	for id in Pack.catalyst_ids():
		if not listed.has(id):
			pool.append(id)
	if pool.is_empty():
		return {}
	return _secret_catalyst_card(String(pool.pick_random()))

## Die Katalysator-ids, die schon in der Auslage liegen.
func _secret_catalyst_listed() -> Array[String]:
	var listed: Array[String] = []
	for offer in secret_stock:
		if offer[OFFER_KIND] == KIND_CATALYST:
			var shown: Pack = offer[OFFER_ITEM]
			listed.append(shown.catalyst_id)
	return listed

func _secret_catalyst_card(id: String) -> Dictionary:
	return _secret_offer(KIND_CATALYST, Pack.catalyst(id),
		secret_energy_price(Pack.catalyst_price(id)))

## Ein vervielfachendes Modul - nur hier zu haben, Preis in ⚡ aus seinem
## Grundpreis (Supraleiter drückt ihn in secret_offer_price).
func _secret_part_offer() -> Dictionary:
	var part := ComboPart.roll_secret()
	return _secret_offer(KIND_PART, part, secret_energy_price(part.price))

## Der dritte Platz würfelt nur noch WARE: Seelen-Paket „Hinterzimmer“ oder Sonderbestand.
## Das Paket ist der EINZIGE Weg an eine Schwarzmarkt-Seele - im normalen Handel
## liegen sie nie. Kein Charm-Zweig mehr: das Hinterzimmer hat genau EINEN
## Karten-Sitz, und der gehört dem legendären Platz - nie zwei Karten, nie null
## (nur der Erschöpfungs-Rückfall des legendären Topfes lässt ihn leer).
func _secret_wildcard_offer() -> Dictionary:
	if powerbank_price() >= 0 and randf() < secret_powerbank_chance:
		return _secret_offer(KIND_POWERBANK, null, powerbank_price())
	if randf() < SECRET_WILDCARD_SOUL_CHANCE:
		return _secret_offer(KIND_SOUL_PACK, CardPack.secret_soul_pack(), SECRET_SOUL_PACK_ENERGY)
	return _secret_special_offer()

## Legendärer Charm, den der Spieler weder besitzt noch schon in der Auslage
## liegen hat. Ist der Topf leer, rückt eine Spezial-Gravur nach - die sind
## beliebig oft kaufbar, die Auslage kann also nie tot sein.
func _secret_charm_offer() -> Dictionary:
	var taken := owned_charm_ids()
	for offer in secret_stock:
		if offer[OFFER_KIND] == KIND_CHARM:
			var listed: Charm = offer[OFFER_ITEM]
			taken.append(listed.id)
	var pool: Array[Charm] = []
	# Auch das Hinterzimmer führt keinen Essenz-Charm, dessen Seele fehlt.
	for charm in Charm.offerable(Charm.all(), pool_essence_ids()):
		if charm.rarity == Charm.RARITY_LEGENDARY and not taken.has(charm.id):
			pool.append(charm)
	if pool.is_empty():
		return _secret_engraving_offer()
	return _secret_offer(KIND_CHARM, Charm.pick_weighted(pool), SECRET_CHARM_PRICE)

## Eine Gravur aus dem Sonderbestand (Engraving.SPECIAL_IDS), die nicht schon in
## der Auslage liegt - zwei gleiche Plätze zum selben Preis lesen sich als Fehler.
## Sind alle Sonderposten gelistet, sind Wiederholungen erlaubt: ein leerer Platz
## wäre schlechter (wie beim Charm-Platz).
func _secret_engraving_offer() -> Dictionary:
	var listed: Array[String] = []
	for offer in secret_stock:
		if offer[OFFER_KIND] == KIND_ENGRAVING:
			var shown: Pack = offer[OFFER_ITEM]
			listed.append(shown.fixed_engraving.id)
	var pool: Array = []
	for id in Engraving.SPECIAL_IDS:
		if not listed.has(id):
			pool.append(id)
	# Das Netz wird HIER gewürfelt, nicht beim Kauf: gekauft wird, was ausliegt.
	var engraving := Engraving.by_id(Engraving.roll_special_id(pool))
	var grades := SECRET_POINTER_GRADES if engraving.id == Engraving.POINTER \
		else SECRET_SPECIAL_GRADES
	var grade := _roll_special_grade(grades)
	var card := Pack.fixed_engraving_pack(engraving, 1, 0, null, int(grade["cells"]))
	return _secret_offer(KIND_ENGRAVING, card, int(grade["price"]))

## Gewichteter Griff in eine Grad-Tabelle - die stärkste Karte ist der Fund,
## nicht der Regelfall.
func _roll_special_grade(grades: Array = SECRET_SPECIAL_GRADES) -> Dictionary:
	var total := 0
	for grade: Dictionary in grades:
		total += int(grade["weight"])
	var pick := randi() % maxi(total, 1)
	for grade: Dictionary in grades:
		pick -= int(grade["weight"])
		if pick < 0:
			return grade
	return grades[0]

func _secret_offer(kind: String, item: Resource, price: int) -> Dictionary:
	return {OFFER_KIND: kind, OFFER_ITEM: item, OFFER_PRICE: price, OFFER_SOLD: false}

# --- Testhilfen (Testmodus im Einstellungs-Menü) -----------------------------

## Chance, eine Seite im Testmodus veredelt auszuliefern - sonst wäre der
## veredelte Zustand nur über die Gravur zu sehen.
const TEST_LEVEL_CHANCE := 0.34

## Belegt jede Seite aller Pool-Würfel mit zufälligen Materialien und veredelt
## einen Teil davon. Jeder Würfel bekommt frische Arrays (nie geteilt).
func randomize_all_materials() -> void:
	var ids: Array[String] = []
	for material in DieMaterial.all():
		ids.append(material.id)
	for die in owned_pool:
		var mats: Array[String] = []
		var levels: Array[int] = []
		for i in die.materials.size():
			mats.append(ids.pick_random())
			var level := 1
			while level < DieMaterial.MAX_LEVEL and randf() < TEST_LEVEL_CHANCE:
				level += 1
			levels.append(level)
		die.materials = mats
		die.levels = levels
	pool_changed.emit()

func clear_all_materials() -> void:
	for die in owned_pool:
		var mats: Array[String] = []
		var levels: Array[int] = []
		for i in die.materials.size():
			mats.append("")
			levels.append(0)  # ohne Material kein Zustand
		die.materials = mats
		die.levels = levels
	pool_changed.emit()

## Debug: jede Seite jedes Pool-Würfels bekommt eine zufällige Rune (Slot 0).
func debug_rune_all_dice(rng: RandomNumberGenerator = null) -> void:
	var ids: Array[String] = []
	for rune in Rune.all():
		ids.append(rune.id)
	for die in owned_pool:
		for face in die.runes.size():
			var pick := rng.randi_range(0, ids.size() - 1) if rng != null else randi() % ids.size()
			die.set_rune(face, ids[pick])
	pool_changed.emit()

## Debug: jede Seite jedes Pool-Würfels bekommt eine Zufallszahl 1..2000.
func debug_randomize_faces(rng: RandomNumberGenerator = null) -> void:
	for die in owned_pool:
		for face in die.faces.size():
			die.faces[face] = rng.randi_range(1, 2000) if rng != null else randi_range(1, 2000)
	pool_changed.emit()

## Verteilt Seelen über den ganzen Pool. Der EINZIGE Weg im Spiel, der eine
## bestehende Essenz überschreibt - angeboren heißt sonst angeboren (siehe
## test_essence_immutability). Ausgeteilt statt gewürfelt: der gemischte Katalog
## wird reihum vergeben, damit alle Raritätsstufen nebeneinander liegen; 30
## Zufallszüge zeigten womöglich keine einzige legendäre Animationsstufe.
func randomize_all_essences() -> void:
	var deck: Array[Essence] = Essence.all()
	deck.shuffle()
	var repeatable: Array[Essence] = []
	for essence in deck:
		if not essence.unique:
			repeatable.append(essence)
	for i in owned_pool.size():
		# Mehr Würfel als Seelen: Unikate bleiben Unikate, der Rest wiederholt.
		var essence: Essence = deck[i] if i < deck.size() else repeatable.pick_random()
		owned_pool[i].essence_id = essence.id
	pool_changed.emit()

## Nimmt jedem Pool-Würfel die Seele - und mit dem Vakuum den zweite Rune,
## den allein seine Schale trägt (rune_slots).
func clear_all_essences() -> void:
	for die in owned_pool:
		die.essence_id = ""
		die.second_runes = ["", "", "", "", "", ""] as Array[String]
	pool_changed.emit()

# --- Blöcke: Pool-Sitz i liegt in Block i / BLOCK_SIZE, ein Block ist eine Hand ----
const BLOCK_SIZE := 6

static func block_of(pool_index: int) -> int:
	return pool_index / BLOCK_SIZE

func block_count() -> int:
	return (owned_pool.size() + BLOCK_SIZE - 1) / BLOCK_SIZE

## Die Würfel eines Blocks in Sitz-Ordnung.
func block_dice(block: int) -> Array[DieDefinition]:
	var out: Array[DieDefinition] = []
	var from := block * BLOCK_SIZE
	for i in range(from, mini(from + BLOCK_SIZE, owned_pool.size())):
		if i >= 0:
			out.append(owned_pool[i])
	return out

## Der Pool-Block, den Hand k (0-basiert) spielt; -1 = keine.
func hand_block(k: int) -> int:
	if k < 0 or k >= block_count():
		return -1
	return k

## Der Stapel einer Runde: je Hand die Würfel ihres Blocks, leere Blöcke fehlen.
func round_blocks() -> Array:
	var out: Array = []
	for k in block_count():
		var b := hand_block(k)
		if b < 0:
			continue
		var dice := block_dice(b)
		if not dice.is_empty():
			out.append(dice)
	return out

## Zwei Würfel DESSELBEN Blocks tauschen die Sitze (Anordnung, nie Ersetzung).
func swap_pool(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= owned_pool.size() or b >= owned_pool.size():
		return false
	if block_of(a) != block_of(b):
		return false
	var held := owned_pool[a]
	owned_pool[a] = owned_pool[b]
	owned_pool[b] = held
	pool_changed.emit()
	return true

## Zwei ganze Blöcke tauschen die Plätze.
func swap_blocks(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= block_count() or b >= block_count():
		return false
	var from_a := a * BLOCK_SIZE
	var from_b := b * BLOCK_SIZE
	if from_a + BLOCK_SIZE > owned_pool.size() or from_b + BLOCK_SIZE > owned_pool.size():
		return false
	for k in BLOCK_SIZE:
		var held := owned_pool[from_a + k]
		owned_pool[from_a + k] = owned_pool[from_b + k]
		owned_pool[from_b + k] = held
	pool_changed.emit()
	return true

# --- Die STATION der Werkstatt: nur mit Stations-Münzen (Plan Abschnitt 3) ------------
# Eine Münze öffnet die Bucht für EINE Benutzung: drei zufällige Stationen mit Ziel stehen zur
# Wahl, die gewählte wartet, bis sie benutzt ist, dann schließt das Gitter. Die Münze ist der Preis.

## Münzen im Besitz; sie kommen nur aus dem Topf und verfallen nicht.
var station_coins := 0
## Die Wahl nach dem Einwurf (leer = keine offen).
var station_offers: Array[String] = []
## Die geöffnete Station ("" = die Bucht ist zu).
var station := ""
const STATION_OFFER_COUNT := 3

## Wirft eine Münze ein und legt drei Stationen mit Ziel aus. Leer = nichts gebucht (keine
## Münze, schon eine Wahl offen, eine Station wartet oder keine hat ein Ziel).
func insert_station_coin(rng: RandomNumberGenerator = null) -> Array[String]:
	var out: Array[String] = []
	if station_coins <= 0 or not station_offers.is_empty() or station != "":
		return out
	out = _roll_station_offers(rng)
	if out.is_empty():
		return out
	station_coins -= 1
	station_offers = out.duplicate()
	station_changed.emit()
	return out

## Nimmt eine der ausgelegten Stationen; sie bleibt offen, bis sie benutzt ist.
func choose_station(station_id: String) -> bool:
	if not station_offers.has(station_id):
		return false
	station_offers.clear()
	station = station_id
	clear_station_options()
	station_changed.emit()
	return true

## Hat diese Station gerade ein Ziel?
func station_offerable(station_id: String) -> bool:
	match station_id:
		Station.SOULFORGE:
			for i in owned_pool.size():
				if not soulforge_candidates(i, 1).is_empty():
					return true
			return false
		Station.FUSER:
			var sorts := {}
			for pack in owned_packs:
				var sort := Pack.station_sort(pack)
				if sort != "":
					sorts[sort] = int(sorts.get(sort, 0)) + 1
					if int(sorts[sort]) >= 3:
						return true
			return false
		Station.RESHAPER:
			return _sortable_count() >= 2
		Station.MILL, Station.CONVERTER:
			return _sortable_count() >= 1
		Station.CHARGER:
			for pack in owned_packs:
				if Pack.station_sort(pack) != "" and pack.charges < STATION_CHARGE_CAP:
					return true
			return false
		Station.COPIER:
			if store_free() < 1:
				return false
			for pack in owned_packs:
				if pack.stamp != null and not pack.targets_die():
					return true
			return false
		Station.DISCHARGER:
			if not press_allowed():
				return false
			for pack in owned_packs:
				if discharge_refusal(pack) == "":
					return true
			return false
		Station.SHREDDER:
			return not owned_packs.is_empty()
	return false

func _sortable_count() -> int:
	var count := 0
	for pack in owned_packs:
		if Pack.station_sort(pack) != "":
			count += 1
	return count

## Die benutzte Station schließt ihr Gitter.
func _close_station() -> void:
	if station == "":
		return
	station = ""
	clear_station_options()
	station_changed.emit()

func station_view() -> Dictionary:
	return Station.view(station)

# --- Die HANDLUNGEN der Stationen (Welle 3/4) ----------------------------------------
# Jede Handlung: reine Vorschau station_preview, Buchung station_book (prüft und bucht atomar,
# ungültig = {} und nichts gebucht). Eine Benutzung je Münze; Wandler und Seelenschmiede
# schließen erst mit der Wahl.

## Die Ladestation lädt höchstens bis hierhin.
const STATION_CHARGE_CAP := 3
## Seelenschmiede: so viele Seelen zur Wahl.
const STATION_SOUL_OPTIONS := 3

## Die gewürfelten Optionen des Wandlers (Zellen) und der Stempel, dem sie gelten.
var station_options: Array[Dictionary] = []
var station_option_uid := 0
## Der Pool-Index, dem die Seelen-Optionen der Seelenschmiede gelten (-1 = keiner).
var station_option_die := -1

## Energie aus dem Schredder: ceil(Zellen × Ladungen / 3), mindestens 1.
static func shred_energy(pack: Pack) -> int:
	var cells := pack.stamp.size() if pack != null and pack.stamp != null else 1
	var charges := maxi(pack.charges, 1) if pack != null else 1
	return maxi(1, ceili(float(cells * charges) / 3.0))

## Die Stempel zu den uids (null für fehlende).
func _station_packs(uids: Array) -> Array[Pack]:
	var out: Array[Pack] = []
	for uid in uids:
		out.append(pack_by_uid(int(uid)))
	return out

## Wandler-Optionen gelten nur ihrem Stempel; alles andere räumt sie.
func clear_station_options() -> void:
	station_options.clear()
	station_option_uid = 0
	station_option_die = -1

## Reine Vorschau: {ok, error, gain, consumes, result (Pack-Kopie oder null), new_shape,
## options, soul}. uids in Schlitz-Reihenfolge (-1/0 = leer); arg je Station:
## Formfräse {cell: Vector2i, add: bool}, Wandler {option: int}, Seelenschmiede {die, option}.
## Kosten gibt es keine: die Münze war der Preis. Der Entlader bucht nie selbst.
func station_preview(uids: Array, arg: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "error": "", "gain": 0,
		"consumes": [] as Array[int], "result": null, "new_shape": false, "options": [], "soul": {}}
	if station == "":
		out["error"] = "none"
		return out
	var packs := _station_packs(uids)
	match station:
		Station.CHARGER:
			_preview_charge(packs, out)
		Station.SHREDDER:
			_preview_shred(packs, out)
		Station.COPIER:
			_preview_copy(packs, out)
		Station.CONVERTER:
			_preview_convert(packs, arg, out)
		Station.FUSER:
			_preview_fuse(packs, out)
		Station.RESHAPER:
			_preview_reshape(packs, out)
		Station.MILL:
			_preview_mill(packs, arg, out)
		Station.DISCHARGER:
			_preview_discharge(packs, out)
		Station.SOULFORGE:
			_preview_soulforge(arg, out)
		_:
			out["error"] = "none"
	if out["error"] == "" and station == Station.DISCHARGER and not press_allowed():
		out["error"] = "used"
	out["ok"] = out["error"] == ""
	return out

func _first(packs: Array[Pack], out: Dictionary) -> Pack:
	var pack: Pack = packs[0] if not packs.is_empty() else null
	if pack == null:
		out["error"] = "empty"
	return pack

func _preview_charge(packs: Array[Pack], out: Dictionary) -> void:
	var pack := _first(packs, out)
	if pack == null:
		return
	if Pack.station_sort(pack) == "":
		out["error"] = "sort"
		return
	if pack.charges >= STATION_CHARGE_CAP:
		out["error"] = "max"
		return
	var after := _station_copy_of(pack)
	after.charges = pack.charges + 1
	after.charges_max = maxi(pack.charges_max, after.charges)
	out["result"] = after

func _preview_shred(packs: Array[Pack], out: Dictionary) -> void:
	var pack := _first(packs, out)
	if pack == null:
		return
	out["gain"] = mini(shred_energy(pack), energy_cap())
	out["consumes"] = [pack.pack_uid] as Array[int]

func _preview_copy(packs: Array[Pack], out: Dictionary) -> void:
	var pack := _first(packs, out)
	if pack == null:
		return
	if pack.stamp == null or pack.targets_die():
		out["error"] = "sort"
		return
	if store_free() < 1:
		out["error"] = "store"
		return
	var copy := Pack.copied(pack)
	copy.charges = 1
	copy.charges_max = 1
	out["result"] = copy

func _preview_convert(packs: Array[Pack], arg: Dictionary, out: Dictionary) -> void:
	var pack := _first(packs, out)
	if pack == null:
		return
	if Pack.station_sort(pack) == "":
		out["error"] = "sort"
		return
	if not station_options.is_empty() and station_option_uid != pack.pack_uid:
		out["error"] = "rolled"  # gewürfelt ist für einen anderen Stempel
		return
	var rolled := not station_options.is_empty()
	out["options"] = station_options.duplicate() if rolled else []
	out["repick"] = rolled
	if not rolled:
		return
	var pick := int(arg.get("option", -1))
	if pick < 0 or pick >= station_options.size():
		out["error"] = "pick"
		return
	var after := _station_copy_of(pack)
	_fill_uniform(after.stamp, station_options[pick])
	out["result"] = after

func _preview_fuse(packs: Array[Pack], out: Dictionary) -> void:
	for i in 3:
		if i >= packs.size() or packs[i] == null:
			out["error"] = "empty"
			return
	var sort := Pack.station_sort(packs[0])
	var rank := 0
	var budget := 0
	var charges := 0
	for pack in packs.slice(0, 3):
		if Pack.station_sort(pack) == "":
			out["error"] = "sort"
			return
		if Pack.station_sort(pack) != sort:
			out["error"] = "mixed"
			return
		rank = maxi(rank, BossStamp.class_rank(pack.stamp.klass()))
		budget += pack.stamp.budget()
		charges = maxi(charges, pack.charges)
	var klass := BossStamp.next_class(BossStamp.CLASS_ORDER[rank])
	var after := _station_copy_of(packs[0])
	after.charges = charges
	after.charges_max = maxi(charges, after.charges_max)
	Pack.retier(after, Pack.tier_of_class(klass))
	after.set_meta("fuse_class", klass)
	after.set_meta("fuse_budget", budget)
	out["result"] = after
	out["new_shape"] = true
	out["consumes"] = [packs[0].pack_uid, packs[1].pack_uid, packs[2].pack_uid] as Array[int]

func _preview_reshape(packs: Array[Pack], out: Dictionary) -> void:
	var donor: Pack = packs[0] if packs.size() > 0 else null
	var form: Pack = packs[1] if packs.size() > 1 else null
	if donor == null or form == null:
		out["error"] = "empty"
		return
	if Pack.station_sort(donor) == "":
		out["error"] = "donor"
		return
	if Pack.station_sort(form) == "":
		out["error"] = "form"
		return
	var after := _reshaped(donor, form)
	out["result"] = after
	out["consumes"] = [donor.pack_uid] as Array[int]

func _preview_mill(packs: Array[Pack], arg: Dictionary, out: Dictionary) -> void:
	var pack := _first(packs, out)
	if pack == null:
		return
	if Pack.station_sort(pack) == "":
		out["error"] = "sort"
		return
	if not arg.has("cell"):
		out["error"] = "cell"
		return
	var cell: Vector2i = arg["cell"]
	var adding := bool(arg.get("add", true))
	var spots := pack.stamp.add_spots() if adding else pack.stamp.remove_spots()
	if not spots.has(cell):
		out["error"] = "cell"
		return
	var offs: Array = pack.stamp.base_offsets()
	if adding:
		offs.append(cell)
	else:
		offs.erase(cell)
	var budget := pack.stamp.budget()
	var effect := pack.stamp.cell_at(0).duplicate(true)
	if StampNet.kind_of(effect) == StampNet.KIND_VALUE:
		effect = StampNet.value_cell(BossStamp.card_value(budget, offs.size()))
	var after := _station_copy_of(pack)
	after.stamp = BossStamp.of_offsets(offs, effect, pack.stamp.tier)
	after.set_meta("budget", budget)
	out["result"] = after

## Entlader: jeder Stempel im Schlitz muß entladbar sein; gebucht wird mit dem Prägen.
func _preview_discharge(packs: Array[Pack], out: Dictionary) -> void:
	var count := 0
	for pack in packs:
		if pack == null:
			continue
		var err := discharge_refusal(pack)
		if err != "":
			out["error"] = err
			return
		count += 1
	if count == 0:
		out["error"] = "empty"
		return
	var shots := 0
	for pack in packs:
		if pack != null:
			shots += discharge_shots(pack)
	out["gain"] = shots

## Warum dieser Stempel nicht in den Entlader darf ("" = er darf).
static func discharge_refusal(pack: Pack) -> String:
	if pack == null:
		return "empty"
	if pack.targets_die():
		return "soul"
	if pack.is_catalyst() or pack.stamp == null or not pack.blind_allowed():
		return "blind_forbidden"
	return ""

## Seelenschmiede: das Ziel ist ein beseelter Würfel; gewürfelt wird einmal, für ihn.
func _preview_soulforge(arg: Dictionary, out: Dictionary) -> void:
	var index := int(arg.get("die", -1))
	if index < 0 or index >= owned_pool.size():
		out["error"] = "die"
		return
	var die := owned_pool[index]
	var old := Essence.by_id(die.essence_id) if Essence.is_valid_id(die.essence_id) else null
	if old == null:
		out["error"] = "soulless"
		return
	if not station_options.is_empty() and station_option_die != index:
		out["error"] = "rolled"
		return
	var rolled := not station_options.is_empty()
	out["options"] = station_options.duplicate() if rolled else []
	out["repick"] = rolled
	if not rolled:
		if soulforge_candidates(index).is_empty():
			out["error"] = "no_souls"
		return
	var pick := int(arg.get("option", -1))
	if pick < 0 or pick >= station_options.size():
		out["error"] = "pick"
		return
	out["soul"] = {"die": index, "old": die.essence_id, "new": String(station_options[pick]["essence"])}

## Die Seelen gleicher Seltenheit, die der Würfel bekommen könnte (ohne seine, ohne Unikate im Besitz).
func soulforge_candidates(index: int, count := 99, rng: RandomNumberGenerator = null) -> Array[String]:
	if index < 0 or index >= owned_pool.size():
		return []
	var essence_id := owned_pool[index].essence_id
	if not Essence.is_valid_id(essence_id):
		return []
	return DiceOffer.soul_options(owned_essence_ids(), int(Essence.by_id(essence_id).rarity), essence_id,
		count, rng)

## Kopie mit DERSELBEN uid (eine Veränderung am Ort).
func _station_copy_of(pack: Pack) -> Pack:
	var copy := Pack.copied(pack)
	copy.pack_uid = pack.pack_uid
	return copy

## Jede Zelle trägt cell (gleichförmig).
static func _fill_uniform(stamp: BossStamp, cell: Dictionary) -> void:
	for entry in stamp.cells:
		entry["cell"] = cell.duplicate(true)

## Die Wirkung des Spenders auf der Form; Zahl = Spender-Budget / Zellen der Form.
func _reshaped(donor: Pack, form: Pack) -> Pack:
	var after := Pack.copied(donor)
	after.pack_uid = form.pack_uid
	after.stamp = form.stamp.copy()
	var effect := donor.stamp.cell_at(0).duplicate(true)
	if StampNet.kind_of(effect) == StampNet.KIND_VALUE:
		effect = StampNet.value_cell(BossStamp.card_value(donor.stamp.budget(), form.stamp.size()))
	_fill_uniform(after.stamp, effect)
	after.charges = form.charges
	after.charges_max = form.charges_max
	Pack.retier(after, form.tier)
	return after

## Bucht die Handlung der offenen Station und schließt sie. {} = ungültig, nichts gebucht. Sonst
## {result: Pack (verändert oder neu, null beim Schredder), consumed: [uid], gain, options} -
## result.pack_uid ist der Platz im Lager.
func station_book(uids: Array, arg: Dictionary = {}, rng: RandomNumberGenerator = null) -> Dictionary:
	if station == Station.CONVERTER:
		return _book_convert(uids, arg, rng)
	if station == Station.SOULFORGE:
		return _book_soulforge(arg, rng)
	if station == Station.DISCHARGER:
		return {}  # der Entlader bucht mit dem Prägen (press_cards)
	var preview := station_preview(uids, arg)
	if not bool(preview["ok"]):
		return {}
	var packs := _station_packs(uids)
	var result: Pack = preview["result"]
	var consumed: Array[int] = preview["consumes"]
	match station:
		Station.FUSER:
			var klass := String(result.get_meta("fuse_class"))
			var budget := int(result.get_meta("fuse_budget"))
			result.remove_meta("fuse_class")
			result.remove_meta("fuse_budget")
			var effect := packs[0].stamp.cell_at(0).duplicate(true)
			var shape := BossStamp.roll_class_shape(klass, rng)
			var offsets: Array = BossStamp.SHAPES[shape]
			if StampNet.kind_of(effect) == StampNet.KIND_VALUE:
				effect = StampNet.value_cell(BossStamp.card_value(budget, offsets.size()))
			result.stamp = BossStamp.of_offsets(offsets, effect, packs[0].stamp.tier)
			result.pack_uid = 0
		Station.MILL:
			result.remove_meta("budget")
	_station_remove(consumed)
	var gain := 0
	if station == Station.SHREDDER:
		gain = int(preview["gain"]) - add_energy(int(preview["gain"]))
		result = null
	elif result != null and result.pack_uid > 0:
		_station_replace(result)
	elif result != null:
		result = _stash_pack(result)
	_sort_packs()
	packs_changed.emit()
	_close_station()
	return {"result": result, "consumed": consumed, "gain": gain, "options": []}

func _station_remove(uids: Array[int]) -> void:
	for uid in uids:
		var index := pack_index_of(uid)
		if index >= 0:
			owned_packs.remove_at(index)
	if not uids.is_empty():
		_admit_waiting()

## Ersetzt den Stempel derselben uid (Ort bleibt, Inhalt neu).
func _station_replace(pack: Pack) -> void:
	var index := pack_index_of(pack.pack_uid)
	if index >= 0:
		owned_packs[index] = pack

## Wandler: erst WÜRFELN (einmal, für diesen Stempel), dann WÄHLEN - das schließt die Station.
func _book_convert(uids: Array, arg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var preview := station_preview(uids, arg)
	var packs := _station_packs(uids)
	var pack: Pack = packs[0] if not packs.is_empty() else null
	if pack == null:
		return {}
	if station_options.is_empty():
		if not bool(preview["ok"]):
			return {}
		station_options = pack.stamp.effect_options(rng)
		station_option_uid = pack.pack_uid
		station_changed.emit()
		return {"result": null, "consumed": [] as Array[int], "gain": 0,
			"options": station_options.duplicate()}
	if not bool(preview["ok"]):
		return {}
	var result: Pack = preview["result"]
	_station_replace(result)
	_sort_packs()
	packs_changed.emit()
	_close_station()
	return {"result": result, "consumed": [] as Array[int], "gain": 0, "options": []}

## Seelenschmiede: erst WÜRFELN (einmal, für diesen Würfel), dann WÄHLEN - die neue Seele ersetzt
## die alte und die Station schließt. Ergebnis wie station_book, dazu soul {die, old, new}.
func _book_soulforge(arg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var preview := station_preview([], arg)
	if not bool(preview["ok"]):
		return {}
	var index := int(arg.get("die", -1))
	if station_options.is_empty():
		for essence_id in soulforge_candidates(index, STATION_SOUL_OPTIONS, rng):
			station_options.append({"essence": essence_id})
		station_option_die = index
		station_changed.emit()
		return {"result": null, "consumed": [] as Array[int], "gain": 0,
			"options": station_options.duplicate(), "soul": {}}
	var soul: Dictionary = preview["soul"]
	var die := owned_pool[index]
	CardStamping.apply_essence(die, String(soul["new"]))
	clear_essence_state(die)
	note_pool_changed()
	_close_station()
	return {"result": null, "consumed": [] as Array[int], "gain": 0, "options": [], "soul": soul}

## Drei verschiedene Stationen mit Ziel, gleichverteilt.
func _roll_station_offers(rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array = []
	for station_id in Station.IDS:
		if station_offerable(station_id):
			pool.append(station_id)
	var offers: Array[String] = []
	while offers.size() < STATION_OFFER_COUNT and not pool.is_empty():
		var picked: Variant = _rng_pick(pool, rng)
		pool.erase(picked)
		offers.append(String(picked))
	return offers

func _rng_pick(pool: Array, rng: RandomNumberGenerator) -> Variant:
	if pool.is_empty():
		return null
	var i := rng.randi_range(0, pool.size() - 1) if rng != null else randi_range(0, pool.size() - 1)
	return pool[i]

# --- Expansions (docs/plan_apparate_und_topf_bau.md) ------------------------------------
# Aufrufreihe je Hand, für RoundEngine und scene_root gleich:
#   begin_hand() → note_throw(pit) → [Neuwurf ohne Verbesserung: Anker, Löschgas, Ankerklausel,
#   Flickenteppich, dann resolve_failed_reroll(...)] → roll_hand_chance(...) → note_take(...).

var rig := ExpansionRig.new()
## Wahl nach Boss 1–2 (ids), nach Boss 3 (gehobene Patches) und Boss 4 (Firmware); leer = keine Wahl offen.
var expansion_offers: Array[String] = []
var firmware_offers: Array[Patch] = []
## Dauerhaftes Shader-Wachstum je Kombination: key -> Vector2(Basis, Mult), mit Bruchteilen.
var shader_growth: Dictionary = {}
## Bericht des letzten Rundenbeginns: {forgiven, money, energy, pot_growth, pot_crystals: {Sorte → int}, pot_added}.
var rig_round_begin: Dictionary = {}
## Block der laufenden Hand in der Runde (0..; −1 vor dem ersten Wurf) - der Autopilot liest ihn.
var rig_block := -1
## Der erste Wurf der Runde ist gefallen: die Ansage steht fest.
var rig_round_thrown := false
var _rig_round_ended := false
## Rig-Stand vor dem letzten Neuwurf (Rollback, Undo); {} = kein Neuwurf liegt.
var _throw_snapshot: Dictionary = {}
## Beleg des Topfs, den das Live-System zur neuen Etappe geleert hat ({} = keiner).
var last_leg_pot_cleared: Dictionary = {}
## Münzen, die das Live-System beim Leeren ausgab.
var last_leg_pot_coins := 0
## Letzter Wraparound {from, to} ({} = keiner seit Rundenbeginn).
var last_wraparound: Dictionary = {}

## Zufall des Rigs: aus dem globalen Generator geseedet, damit seed(n) einen Lauf wiederholt.
static func _rig_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var fresh := RandomNumberGenerator.new()
	fresh.seed = randi()
	return fresh

func _check_wraparound() -> void:
	if not rig.wraparound_ready(money):
		return
	var before := money
	money = rig.apply_wraparound(money)
	last_wraparound = {"from": before, "to": money}
	expansions_changed.emit()

## Hand-weite ctx-Schlüssel der Expansions; {} ohne Expansion - dann kostet die Wertung nichts.
func rig_score_ctx() -> Dictionary:
	if rig.is_empty():
		return {}
	return {DiceScoring.CTX_RIG: rig, DiceScoring.CTX_RIG_FACTS: {"crystals": pot.total(),
		"keeps": pot.keeps, "money": money, "block": maxi(0, rig_block), "shader": shader_growth}}

# --- Erwerb ---

## Fakten für die Wahl nach dem Boss: Material-Seiten, Runen-Seiten und Quellen erneuter Auslösungen.
func expansion_facts() -> Dictionary:
	var materials := 0
	var runes := 0
	var retriggers := 0
	for def: DieDefinition in owned_pool:
		if def == null:
			continue
		if EssenceEffects.activation_factor(def.essence_id) > 1 or RETRIGGER_SOULS.has(def.essence_id):
			retriggers += 1
		for face in def.faces.size():
			if face < def.materials.size() and def.materials[face] != "":
				materials += 1
			var on_face := def.runes_on(face)
			runes += on_face.size()
			retriggers += on_face.count(Rune.ECHO)
	for charm_id in owned_charm_ids():
		if RETRIGGER_CHARMS.has(charm_id):
			retriggers += 1
	for key in combo_parts:
		for part in parts_of(key):
			if part != null and (RETRIGGER_PARTS.has(part.id) or part.overtime > 0):
				retriggers += 1
	return {"materials": materials, "runes": runes, "retriggers": retriggers}

const RETRIGGER_CHARMS: Array[String] = [Charm.ECHO_CHAMBER, Charm.TAIL_LIGHT, Charm.SIX_PACK,
	Charm.MAGIC_CARD, Charm.RABBITS_FOOT, Charm.FOUR_LEAF_CLOVER, Charm.AMALGAM, Charm.CAMOUFLAGE]
const RETRIGGER_SOULS: Array[String] = [Essence.OXYGEN, Essence.SOLAR_WIND, Essence.LIGHT_PILLAR,
	Essence.MIDNIGHT_SUN]
const RETRIGGER_PARTS: Array[String] = [ComboPart.RELAY, ComboPart.OUTPUT_STAGE, ComboPart.PARALLEL_CIRCUIT]
## Firmware-Wahl nach Boss 4.
const FIRMWARE_OFFERS := 3
## Bis zu diesem Boss gibt es eine Expansion (eine je Boss bis zum Höchstbesitz).
const EXPANSION_BOSSES := ExpansionRig.MAX_OWNED
## Dieser Boss bietet einen Patch gehobener Seltenheit (ab BOSS_PATCH_RARITY) über den Weg der Firmware.
const PATCH_BOSS := EXPANSION_BOSSES + 1
const BOSS_PATCH_RARITY := Patch.Rarity.RARE
const FIRMWARE_BOSS := PATCH_BOSS + 1

func _roll_rig_offers(rng: RandomNumberGenerator) -> void:
	expansion_offers.clear()
	firmware_offers.clear()
	if bosses_beaten <= EXPANSION_BOSSES:
		expansion_offers = rig.offers(expansion_facts(), _rig_rng(rng))
	elif bosses_beaten == PATCH_BOSS:
		firmware_offers = rig.roll_boss_patches(FIRMWARE_OFFERS, BOSS_PATCH_RARITY, _rig_rng(rng))
	elif bosses_beaten == FIRMWARE_BOSS:
		firmware_offers = rig.roll_firmware(FIRMWARE_OFFERS, _rig_rng(rng))
	expansions_changed.emit()

## Was der Boss k als Wahl gibt: "expansion", "patch", "firmware" oder "" (Finale).
static func boss_choice_kind(boss: int) -> String:
	if boss <= EXPANSION_BOSSES:
		return "expansion"
	if boss == PATCH_BOSS:
		return "patch"
	if boss == FIRMWARE_BOSS:
		return "firmware"
	return ""

## Der Lohn-Name des Bosses k für Karte und Hub.
static func boss_reward_name(boss: int) -> String:
	if boss < 1:
		return ""
	match boss_choice_kind(boss):
		"expansion":
			return "Expansion"
		"patch":
			return "Seltener Patch"
		"firmware":
			return "Firmware"
	return "Finale"

func take_expansion(expansion_id: String) -> bool:
	if not expansion_offers.has(expansion_id) or rig.add(expansion_id) == null:
		return false
	expansion_offers.clear()
	expansions_changed.emit()
	return true

## Firmware der Boss-Wahl stecken; bei voller Expansion muß slot den Patch nennen, der weicht.
func take_firmware(index: int, slot := -1) -> bool:
	if index < 0 or index >= firmware_offers.size():
		return false
	var patch := firmware_offers[index]
	if rig.install_error(patch, slot) != "":
		return false
	rig.install(patch, slot)
	firmware_offers.clear()
	expansions_changed.emit()
	return true

## Grund, warum dieser Patch nicht steckt ("" = er steckt; für Kauf und Wahl).
func patch_refusal(patch: Patch, slot := -1) -> String:
	return rig.install_error(patch, slot)

## Kauf aus dem Patch-Feld: zahlen und sofort stecken (voll: slot nennt den, der weicht).
func buy_patch(patch: Patch, price: int, slot := -1) -> bool:
	if patch == null or not can_afford(price) or rig.install_error(patch, slot) != "":
		return false
	add_money(-maxi(price, 0))
	rig.install(patch, slot)
	expansions_changed.emit()
	return true

# --- Runde, Etappe, Hand ---

func _begin_rig_round() -> void:
	rig_block = -1
	rig_round_thrown = false
	_rig_round_ended = false
	_throw_snapshot = {}
	last_wraparound = {}
	rig_round_begin = {}
	if rig.is_empty():
		rig.begin_round()
		return
	var report := rig.begin_round({"money": money, "pot_filled": not pot.is_empty()}, _rig_rng(null))
	var credit := int(report["forgiven"]) + int(report["money"])
	if credit != 0:
		add_money(credit)
	if int(report["energy"]) > 0:
		add_energy(int(report["energy"]))
	var growth := float(report["pot_growth"])
	var grown := Pot.empty_crystals()
	var added := 0
	for ware in Pot.WARES:
		grown[ware] = floori(int(pot.crystals[ware]) * growth + 0.000001)
		pot.crystals[ware] = int(pot.crystals[ware]) + int(grown[ware])
		added += int(grown[ware])
	report["pot_crystals"] = grown
	report["pot_added"] = added
	if added > 0:
		pot_changed.emit()
	rig_round_begin = report
	expansions_changed.emit()

## Geld der Expansions am Rundenende, EINMAL je Runde gebucht: [{patch, expansion, name, money}].
## blocks_left = Blöcke, die in dieser Runde nie geworfen wurden (Standby).
func round_end_rig_income(blocks_left: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _rig_round_ended or rig.is_empty():
		return out
	_rig_round_ended = true
	for entry in rig.end_round({"blocks_left": maxi(0, blocks_left)}):
		var patch := Patch.make(String(entry["patch"]))
		out.append({"patch": entry["patch"], "expansion": patch.expansion if patch != null else "",
			"name": Patch.name_of(String(entry["patch"])), "money": int(entry["money"])})
		add_money(int(entry["money"]))
	expansions_changed.emit()
	return out

## Neue Etappe nach dem Boss: das Live-System beginnt mit leerem Topf und Faktor ×1; seine Münzen
## gehen an den Spieler, denn genommen wird dort nie.
func _begin_rig_leg() -> void:
	last_leg_pot_cleared = {}
	last_leg_pot_coins = 0
	if rig.pot_clears_on_leg() and (not pot.is_empty() or pot.keeps > 0):
		last_leg_pot_cleared = pot.clear()
		last_leg_pot_coins = pot.coins
		station_coins += pot.coins
		pot.coins = 0
		pot.keeps = 0
		if last_leg_pot_coins > 0:
			station_changed.emit()
		pot_changed.emit()

## Vor dem ersten Wurf jedes Blocks.
func begin_hand() -> void:
	rig.begin_hand()
	_throw_snapshot = {}

# --- Wurf: Hot-Swap, Plug and Play, Dauerlast ---

## Ein Wurf ist gelandet, VOR der Fumble-Prüfung. pit: {defs: Array (je Platz), faces_before, faces:
## Array[int] (je Platz, −1 = leer), thrown, kept: Array[int], first_throw, anchored: bool,
## order: Array[int], rng}. Bucht die Auslösungen (Geld, Energie, Wachstum, Guthaben der Hand).
## {fires: [{slot, face, value, value_after, base, mult, crit, money, energy, chained}],
##  booking: {money, energy, base, mult, crits, growth: {slot: augen}, carry}}.
func note_throw(pit: Dictionary) -> Dictionary:
	var first := bool(pit.get("first_throw", false))
	if first:
		rig_block += 1
		rig_round_thrown = true
		_throw_snapshot = {}
	else:
		_throw_snapshot = rig.snapshot()
	var fires: Array[Dictionary] = []
	var out := {"fires": fires, "booking": {}}
	if not rig.has(Expansion.HOT_SWAP) or bool(pit.get("anchored", false)):
		return out
	var thrown: Array[int] = []
	thrown.assign(pit.get("thrown", []))
	var kept: Array[int] = []
	kept.assign(pit.get("kept", []))
	var slots := rig.reroll_slots(thrown, kept, first)
	if slots.is_empty() and first:
		return out
	var defs: Array = pit.get("defs", [])
	var faces_before: Array = pit.get("faces_before", [])
	var faces_now: Array = pit.get("faces", [])
	var order: Array = pit.get("order", [])
	if order.is_empty():
		order = slots
	var rng := _rig_rng(pit.get("rng", null))
	var chain: Dictionary = {}
	if rig.has(Expansion.RECURSION) and not slots.is_empty():
		var retriggers := {}
		for s in slots:
			retriggers[s] = 1
		chain = rig.roll_recursion(retriggers, order, rng)
	var none: Array[String] = []
	var swaps: Array = []
	var money_in := 0
	var energy_in := 0
	var growth := {}
	var changed := false
	for s in slots:
		var def: DieDefinition = defs[s] if s < defs.size() else null
		var face := int((faces_now if first or kept.has(s) else faces_before)[s]) if s < faces_now.size() else -1
		if def == null or face < 0 or face >= def.faces.size():
			continue
		var repeats := 1 + int(chain.get("extra", {}).get(s, 0)) + int(chain.get("all_again", 0))
		for k in repeats:
			var value: int = def.faces[face]
			var material: String = def.materials[face] if face < def.materials.size() else ""
			var level := MaterialEffects.face_level(def, face)
			var base := value + MaterialEffects.base_once_for(material, none, level, value)
			var mult := float(MaterialEffects.mult_once_for(material, value, none, level))
			var crit := MaterialEffects.mult_crit_once_for(material, value, none, level)
			var gold := MaterialEffects.gold_money_once_for(material, level, 0, MaterialEffects.gold_neighbors(def, face), none)
			var copper := MaterialEffects.copper_energy_once_for(material, level, none)
			def.faces[face] = MaterialEffects.mutate_value_once(value, material, none, level, none, def.runes_on(face))
			changed = changed or def.faces[face] != value
			money_in += gold
			energy_in += copper
			swaps.append({"slot": s, "base": base, "mult": mult, "crits": [crit] if not is_equal_approx(crit, 1.0) else [],
				"eyes": value, "die": def.get_instance_id()})
			fires.append({"slot": s, "face": face, "value": value, "value_after": def.faces[face], "base": base,
				"mult": mult, "crit": crit, "money": gold, "energy": copper, "chained": k > 0})
	var booking := rig.note_swap(swaps, 0 if first else thrown.size())
	money_in += int(booking["money"])
	for s in booking["growth"]:
		growth[s] = int(growth.get(s, 0)) + int(booking["growth"][s])
	if not chain.is_empty():
		var depth := rig.sum(Patch.STACK_DEPTH) * int(chain.get("links", 0))
		rig.carry["mult"] += depth
		booking["mult"] = float(booking["mult"]) + depth
		rig.loop_count += int(chain.get("counted", 0))
		for links in chain.get("chains", []):
			money_in += floori(rig.sum(Patch.RETURN_VALUE) * maxi(0, int(links) - 2) + 0.000001)
		var grow := floori(rig.sum(Patch.BASE_CASE) + 0.000001)
		var misses: Dictionary = chain.get("misses", {})
		for s in misses:
			if grow > 0:
				growth[s] = int(growth.get(s, 0)) + grow * int(misses[s])
	for s in growth:
		var def: DieDefinition = defs[s] if int(s) < defs.size() else null
		var face := int((faces_now if first or kept.has(int(s)) else faces_before)[s])
		if def != null and face >= 0 and face < def.faces.size():
			def.faces[face] += int(growth[s])
			changed = true
	if money_in != 0:
		add_money(money_in)
	if energy_in > 0:
		add_energy(energy_in)
	if changed:
		note_pool_changed()
	out["booking"] = {"money": money_in, "energy": energy_in, "base": booking["base"], "mult": booking["mult"],
		"crits": booking["crits"], "growth": growth, "carry": rig.carry.duplicate(true)}
	expansions_changed.emit()
	return out

# --- Fumble: Undo, Rollback, echter Fumble ---

## Der Neuwurf hat nicht verbessert und nichts davor hat verziehen. Undo vor Rollback, sonst der
## echte Fumble (book_fumble). ctx wie book_fumble, dazu thrown_eyes (Augen der neu geworfenen
## Würfel, für Diff). {kind: "undo" | "rollback" | "fumble", ...}: bei undo/rollback stellt der
## Aufrufer Werte, Seiten und gehaltene Würfel wie VOR dem Neuwurf her und hängt bei fork den Block
## hinten an; {money, fork, pot_lost: {Sorte → int}, factor_before, factor, base, mult}.
## Bei fumble: der Beleg von book_fumble.
func resolve_failed_reroll(volcanic: bool, ctx: Dictionary = {}) -> Dictionary:
	var facts := {"thrown_eyes": int(ctx.get("thrown_eyes", 0))}
	var kind := ""
	var result := {}
	if rig.undo_ready():
		rig.restore(_throw_snapshot)
		result = rig.use_undo(true, facts)
		kind = "undo"
	elif rig.rollback_ready():
		rig.restore(_throw_snapshot)
		result = rig.use_rollback(facts)
		kind = "rollback"
	if kind == "":
		var booking := book_fumble(volcanic, ctx)
		booking["kind"] = "fumble"
		return booking
	_throw_snapshot = {}
	var factor_before := pot.factor()
	var pot_lost := pot.shatter(ROLLBACK_POT_SHARE if bool(result["pot_halves"]) else 0.0)
	if int(result["money"]) > 0:
		add_money(int(result["money"]))
	pot_changed.emit()
	expansions_changed.emit()
	return {"kind": kind, "money": int(result["money"]), "fork": bool(result["fork"]), "pot_lost": pot_lost,
		"factor_before": factor_before, "factor": pot.factor(),
		"base": float(result["base"]), "mult": float(result["mult"])}

## Der zurückgerollte Fumble halbiert die Kristalle, der Faktor bleibt.
const ROLLBACK_POT_SHARE := 0.5

## Darf der letzte Neuwurf von Hand zurückgenommen werden (Firmware Undo)?
func undo_available() -> bool:
	return not _throw_snapshot.is_empty() and rig.undo_ready()

## Undo von Hand: kostet nichts, Kristalle und Faktor bleiben. Der Aufrufer stellt den Tisch wie vor
## dem Neuwurf her. {} = nicht erlaubt, sonst {kind: "undo", manual: true, money: 0}.
func undo_reroll() -> Dictionary:
	if not undo_available():
		return {}
	rig.restore(_throw_snapshot)
	_throw_snapshot = {}
	rig.use_undo(false)
	expansions_changed.emit()
	return {"kind": "undo", "manual": true, "money": 0}

# --- Nehmen ---

## Würfelt beim Nehmen EINMAL Threading und Rekursion; das Ergebnis reist als
## ctx[DiceScoring.CTX_RIG_PLAN] durch alle gespiegelten Läufe. Parameter und Slots wie
## best_hand (Auswahl). {} ohne Rig, sonst {extra: {slot: n}, chain, threads}.
func roll_hand_chance(key: String, values: Array[int], materials: Array[String], ctx: Dictionary,
		rng: RandomNumberGenerator = null) -> Dictionary:
	if DiceScoring.rig_of(ctx) == null or key == DiceScoring.NO_HAND:
		return {}
	var counts := DiceScoring.firing_counts(key, values, charm_ids(), materials, scoring_parts(), ctx)
	var order: Array = counts["order"]
	rng = _rig_rng(rng)
	var threads := rig.thread_echoes(counts["hits"], rng)
	var retriggers := {}
	for slot in order:
		retriggers[slot] = int(counts["counts"].get(slot, 1)) - 1 + int(threads.get(slot, 0))
	var chain := rig.roll_recursion(retriggers, order, rng)
	var extra := {}
	for slot in order:
		var n := int(threads.get(slot, 0)) + int(chain["extra"].get(slot, 0)) + int(chain["all_again"])
		if n > 0:
			extra[slot] = n
	return {"extra": extra, "chain": chain, "threads": threads}

## Nach apply_take_effects: schreibt den Rig-Zustand fort und bucht Geld (Belohnung, Rückgabewert),
## Basisfall-Wachstum, Installer-Runen und dauerhaftes Shader-Wachstum. breakdown ist auf echte
## Slots umgerechnet, defs/faces gelten je Platz. {money, growth: {slot: augen}, rune_copies, shader}.
func note_take(key: String, breakdown: Dictionary, defs: Array[DieDefinition], faces: Array[int]) -> Dictionary:
	var out := {"money": 0, "growth": {}, "rune_copies": [], "shader": {}}
	_throw_snapshot = {}
	if rig.is_empty():
		return out
	var info: Dictionary = breakdown.get("rig", {})
	var facts := {"block": maxi(0, rig_block), "chain": info.get("chain", {}), "install": info.get("install", {})}
	var noted := rig.note_hand(key, float(breakdown.get("base", 0)), float(breakdown.get("mult", 1.0)), facts)
	out["money"] = int(noted["money"])
	if out["money"] > 0:
		add_money(out["money"])
	var changed := false
	for slot in noted["growth"]:
		var i := int(slot)
		if i < defs.size() and defs[i] != null and i < faces.size() and faces[i] >= 0:
			defs[i].faces[faces[i]] += int(noted["growth"][slot])
			out["growth"][i] = int(noted["growth"][slot])
			changed = true
	for copy: Dictionary in noted["rune_copies"]:
		var i := int(copy["slot"])
		if i < defs.size() and defs[i] != null and i < faces.size() and defs[i].runes_on(faces[i]).is_empty():
			if defs[i].set_rune(faces[i], String(copy["rune"])):
				out["rune_copies"].append({"slot": i, "rune": copy["rune"]})
				changed = true
	var growth_all: Dictionary = info.get("growth_all", {})
	for k in growth_all:
		shader_growth[k] = shader_growth.get(k, Vector2.ZERO) + growth_all[k]
	out["shader"] = growth_all.duplicate()
	if changed:
		note_pool_changed()
	expansions_changed.emit()
	return out

## Kombinations-Wachstum fürs Anzeigen: dauerhaft (Rampenlicht, Ernte) plus Shader, als Vector2.
func shader_growth_of(combo_key: String) -> Vector2:
	return shader_growth.get(combo_key, Vector2.ZERO)

# --- Ansage (Prognose, Monochrom) ---

func call_needed() -> int:
	return rig.call_needed()

## Fehlt die Ansage? Dann darf der erste Wurf der Runde nicht fallen.
func call_pending() -> bool:
	return rig.call_pending()

## Ansage per Kombi-Chip, änderbar bis zum ersten Wurf; gedrosselte Kombinationen gehen nicht.
func announce(keys: Array) -> bool:
	if rig_round_thrown or rig.call_needed() == 0:
		return false
	for k in keys:
		if throttled_combos.has(String(k)):
			return false
	if not rig.set_calls(keys):
		return false
	expansions_changed.emit()
	return true

## Ansage des Autopiloten für die laufende Hand ("" ohne).
func autopilot_call() -> String:
	return rig.autopilot_call(maxi(0, rig_block))

func monochrome_pending() -> bool:
	return rig.mono_needed()

## Monochrom wählt einmal, beim Einstecken, und bleibt dann stehen.
func choose_monochrome(key: String) -> bool:
	if not rig.mono_needed() or not rig.set_mono(key):
		return false
	expansions_changed.emit()
	return true

# --- Anzeige ---

## Die drei Plätze rechts der Grube: {id ("" = Deckel), slots: [{id, rarity, firmware} | {}], armed, digits, alarm}.
func expansion_field_state() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in ExpansionRig.MAX_OWNED:
		if i >= rig.owned.size():
			out.append({"id": "", "slots": [], "armed": false, "digits": "", "alarm": false})
			continue
		var e := rig.owned[i]
		var slots: Array = []
		for p in e.slots:
			slots.append({} if p == null else {"id": p.id, "rarity": p.rarity, "firmware": p.is_firmware})
		var armed := false
		var digits := ""
		var alarm := false
		match e.id:
			Expansion.ROLLBACK:
				armed = rig.rollback_ready() or rig.undo_ready()
			Expansion.OVERFLOW:
				digits = str(money) if money < 0 else ""
				alarm = money < 0
			Expansion.PROGNOSE:
				alarm = rig.call_pending()
			Expansion.SHADER:
				alarm = rig.mono_needed()
			Expansion.BACKUP:
				armed = rig.pot_locked(in_boss_round) == ""
		out.append({"id": e.id, "slots": slots, "armed": armed, "digits": digits, "alarm": alarm})
	return out
