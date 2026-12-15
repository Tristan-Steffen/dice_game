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
signal deals_changed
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
## Pfandflasche: so viel ⚡ ist gerade gebucht worden - scene_root schickt das Licht.
signal deposit_energy(count: int)
## Akt- oder dauerhafte Schaltungen, Karte oder Löt-Wahl haben sich geändert.
signal circuits_changed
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
const BASE_GOAL := 225
## Blind-Kurve: Wachstum je Runde = BLIND_GROWTH_BASE + BLIND_GROWTH_STEP × Block.
const BLIND_GROWTH_BASE := 0.15
const BLIND_GROWTH_STEP := 0.05
## Gerundet wird nur das Ziel (abwärts auf Vielfache davon), nie der Akkumulator.
const BLIND_ROUNDING := 5
## Blocklänge: die sechste Runde ist die Boss-Runde.
const GOAL_BLOCK := 6
## Laufwerte: typische Rundenpunkte über so viele Runden, der Trend über so viele.
const SCORE_WINDOW := 3
const TREND_WINDOW := 4
## Anzeige-Name der Boss-Runde (Hub-Kopfzeile).
const STRESS_NAME := "Boss-Runde"

## --- Verträge mit dem Haus ----------------------------------------------------
## Deals je Auslage (Standard, Risiko, Knebel).
const ROUTE_OFFER_COUNT := 3
const OFFER_TIERS := [DealClause.Tier.ONE, DealClause.Tier.TWO, DealClause.Tier.THREE]

## Zahlen der Klausel-Wirkungen - hier, nicht in DealClause: dort stehen Daten
## und Texte, die Wirkung lösen die Abfragen unten auf.
const ADVANCE_PAYMENT_MONEY := 12
const BLANK_CHEQUE_MONEY := 40
const SAVINGS_DIE_BONUS := 1
const SEED_CAPITAL_ENERGY := 1
const DISCHARGE_ENERGY := 2
const INSURANCE_FRAUD_MONEY := 15
const SERVICE_FEE_MONEY := 3
const RIP_OFF_PER_DIE := 1
const GOLD_VEIN_MONEY := 10
const WORK_HARDENING_GROWTH := 1
const INTEREST_PER := 10
const STAGE_CAP_LIMIT := 2
const HIGH_VOLTAGE_STAGES := 3
const HAND_WAGE_MONEY := 2
const DEPOSIT_ENERGY := 1
const OVERTIME_RETRIGGERS := 1
const EXCHANGE_MONEY_PER_ENERGY := 3
## Eichung: −10 % auf den Blind IHRER Runde (der Winkeladvokat wendet sie zweimal an).
const CALIBRATION_FACTOR := 0.9
## Skalierung der Überladungs-Stufen: der Sicherungsfall schlägt das Netzbrummen.
const FUSE_FAILURE_SCALE := 4.0
const MAINS_HUM_SCALE := 3.0
const SHOP_INFLATION_FACTOR := 1.25
const SHOP_DISCOUNT_FACTOR := 0.8
## Stammkunde: Ladenpreise −15 % bis zur Abrechnung.
const REGULAR_CUSTOMER_FACTOR := 0.85
## Blind-Aufschläge der Deals: sie heben nur den Blind IHRER Runde, blind_value bleibt.
const BLIND_RAISE := {
	DealClause.QUOTA_SURCHARGE: 0.10,
	DealClause.QUOTA_SURCHARGE_II: 0.20,
	DealClause.QUOTA_SHOCK: 0.35,
	DealClause.USURY_CLAUSE: 0.50,
}
## Rundenweise Blind-Aufschläge (nur die Boss-Kondition) - nur sie bewacht _quota_blocked.
const QUOTA_MALUS := {
	DealClause.HIGH_EXPECTATIONS: 5.0,
}
## Pechsträhne: jeder echte Fumble hebt den Blind der laufenden Runde.
const BAD_STREAK_RAISE := 0.05
## Freier Nachschub: so oft gratis.
const FREE_FLIPS := 3

## Überladung: das Rundenziel lässt sich bis zu OVERCHARGE_STAGES-mal füllen,
## jede Stufe fordert die doppelte Punktzahl der vorigen (150 / 300 / 600 / …).
## Der Punktestand ist kumulativ, Überschuss trägt automatisch weiter. Wie viele
## Stufen tatsächlich zählen, deckelt max_overcharge_stages.
const OVERCHARGE_STAGES := 5
## Supraleiter hebt den Deckel ganz auf; die Stufengrößen verdoppeln sich, ein
## großer Platzhalter begrenzt sich also von selbst.
const UNLIMITED_OVERCHARGE_STAGES := 99

## FORTSCHRITTSSTUFE: aus der Rundenzahl gerechnet (progress_tier). Sie trägt jede
## Leiter, die mit dem Lauf wächst - Laden, Wetten, Börse.
const ROUNDS_PER_TIER := 3
const TIER_MAX := 10

## Feste Shop-Platzzahlen: drei Charms und vier Paket-Plätze in festen Bahnen
## (SHOP_PACK_LANES). Mit der Stufe wächst nur die Qualität.
const SHOP_CHARM_SLOTS := 3
const SHOP_PACK_PLACES := 4
## Leere Regale lassen die zweite und vierte Bahn leer.
const EMPTY_SHELVES_SEATS: Array[int] = [1, 3]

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

## Unterschriebene Klauseln des laufenden Blocks als {id, round}; round entscheidet,
## wie lange die Klausel wirkt (_scope_reaches). Geleert erst bei der Abrechnung: die
## abgelaufenen Einträge sperren ihre Klausel für den Rest des Blocks.
var active_deals: Array[Dictionary] = []
## Auslage der laufenden Runde als Deal-Karten (CARD_*); leer = unterschrieben.
var route_offers: Array[Dictionary] = []

## Die Seele der unterschriebenen Boss-Kondition ("" = keine); bestanden zahlt sie
## grant_stress_reward als Seelen-Karte.
var signed_soul: String = ""
## Gewählte Deals des laufenden Blocks: Runde -> {tier}; leert mit dem Blockwechsel.
var block_log: Dictionary = {}

## Gedrosselte Kombinationen dieser Runde (leer = keine). Steht mit Rundenbeginn
## fest; nur die Boss-Konditionen (Allrounder, Standardprotokoll) lassen sie mit
## jeder genommenen Hand weiterwachsen.
var throttled_combos: Array[String] = []
## Hausgutschein: der nächste Charm im Laden ist gratis (verbraucht sich).
var free_charm_pending: bool = false
## Freier Nachschub: verbrauchte Gratis-Nachschübe dieser Runde.
var free_flips_used: int = 0

## Immer genau POOL_SIZE Einträge, jeder eine EIGENE DieDefinition-Instanz,
## damit eine Ätzung nie mehrere Würfel zugleich verändert.
var owned_pool: Array[DieDefinition] = []
var owned_charms: Array[Charm] = []
## Versiegelte Pakete im Werkstatt-Lager; sie warten dort beliebig lange. Eine
## Aufwertung existiert nur SO oder angewendet - einen losen Vorrat gibt es nicht.
## Das Magazin ist UNBEGRENZT: je Sorte ein Tablett, und jede Reihe rollt.
var owned_packs: Array[Pack] = []
## Laufende Paket-Nummer: _stash_pack stempelt sie beim Einlagern. An ihr hängen
## Magazin-Platz, Vormerkung und Körper - Indizes brechen beim Umsortieren.
var pack_serial: int = 0
## Platzierte Nebenwetten der kommenden Runde; am Rundenende geprüft und geleert.
var active_side_bets: Array[SideBet] = []
## Steckplätze je Kombination (Key -> Array aus ComboPart oder null, Länge =
## socket_count). Gelesen wird über parts_of, geschrieben nur hier.
var combo_parts: Dictionary = {}
## Gekaufte oder gewonnene Module, die noch ihren Steckplatz suchen (die Strecke bis
## zur Wahl, kein Lager).
var pending_parts: Array[ComboPart] = []
## Bestandene Stresstests - jeder hebt den Energie-Deckel um eine Fünfergruppe.
var stress_tests_passed: int = 0

# Zustand der Effektkatalog-Charms:
## Echte Fumbles des Laufs (sinkt nie) und des laufenden Blocks.
var farkle_count: int = 0
var block_fumbles: int = 0
## Hitzestau: das Modul, das der letzte Fumble zerstört hat (null = keins) - für die Anzeige.
var last_fumble_lost_part: ComboPart = null
## Schrottpresse: das Modul, das die letzte Unterschrift zerstört hat (null = keins).
var last_scrapped_part: ComboPart = null
## Projektor-Ausfall: der Charm, der diese Runde nicht wirkt (gewählt bei der Unterschrift).
var dark_charm: Charm = null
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
## Goldener Handschlag: die Klausel vergoldet je Runde genau EINEN Würfel.
var golden_handshake_used_this_round: bool = false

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
	run.roll_path_map()
	run.roll_route_offers()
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
	var dark := dark_charm_slot()
	for i in owned_charms.size():
		if i == dark:
			continue
		var charm_id := owned_charms[i].id
		match charm_id:
			Charm.PARROT_TOTEM:
				charm_id = _neighbor_id(i - 1)
			Charm.ECHO_TOTEM:
				charm_id = _neighbor_id(i + 1)
		if charm_id != "":
			result.append({"id": charm_id, "slot": i})
	return result

## Besitz-Platz des Charms, den der Projektor-Ausfall diese Runde abschaltet (−1 = keiner).
func dark_charm_slot() -> int:
	if dark_charm == null or not _clause_active(DealClause.PROJECTOR_FAILURE):
		return -1
	return owned_charms.find(dark_charm)

## Rohe ids ohne Totem-Auflösung - für Besitz-Prüfungen und Anzeige.
func owned_charm_ids() -> Array[String]:
	var ids: Array[String] = []
	for charm in owned_charms:
		ids.append(charm.id)
	return ids

func _neighbor_id(index: int) -> String:
	if index < 0 or index >= owned_charms.size() or index == dark_charm_slot():
		return ""
	var neighbor_id := owned_charms[index].id
	if neighbor_id == Charm.PARROT_TOTEM or neighbor_id == Charm.ECHO_TOTEM:
		return ""  # Totems kopieren keine Totems
	return neighbor_id

## Jede Geld-Buchung des Laufs. Happy Hour/Alles auf Rot vervielfachen NUR
## Einnahmen - ein Faktor auf Ausgaben würde Preise heimlich verteuern.
func add_money(amount: int) -> void:
	if amount > 0:
		amount = roundi(amount * money_gain_factor())
	money += amount

## Faktor auf jede positive Geld-Buchung der Runde (Happy Hour, Alles auf Rot, Blackout).
## Bewusst hingenommen: ein verdoppelter Vorschuss läuft unter verdoppelter Happy
## Hour durch add_money und wird dort ein zweites Mal gehoben - der Winkeladvokat
## bearbeitet jede Klausel einzeln, nicht die Summe am Ende.
func money_gain_factor() -> float:
	if _clause_active(DealClause.BLACKOUT):
		return 0.0
	var factor := 1.0
	var boost := deal_bonus_factor()
	if _clause_active(DealClause.HAPPY_HOUR):
		factor *= 2.0 * boost
	if _clause_active(DealClause.ALL_ON_RED):
		factor *= 3.0 * boost
	return factor

## Rücknahme einer AUSGABE (Kleingedrucktes): das Geld hat den Lauf nie verlassen,
## also greift kein Einnahme-Faktor. Liefe eine Erstattung durch add_money, machte
## die Happy Hour aus jedem Paketkauf ein Geschäft - $6 hin, $24 zurück.
func refund_money(amount: int) -> void:
	money += maxi(0, amount)

# --- Fortschrittsstufe ---------------------------------------------------------

## 1..TIER_MAX aus der Rundenzahl: eine Stufe je ROUNDS_PER_TIER Runden.
func progress_tier() -> int:
	return tier_for_round(round_number)

static func tier_for_round(round_n: int) -> int:
	return clampi(1 + (round_n - 1) / ROUNDS_PER_TIER, 1, TIER_MAX)

func fumble_hint() -> String:
	var lines := fumble_readers()
	var head := "%d in diesem Akt." % block_fumbles
	if lines.is_empty():
		return head + " Noch liest nichts den Zähler."
	var nl := String.chr(10)
	return head + nl + nl.join(lines)

## --- Aus der Fortschrittsstufe abgeleitete Leitern ----------------------------
## Alles läuft über diese Abfragen, damit Aufrufer nie rohe Stufen vergleichen.

## Wirksame Zahl an Überladungs-Stufen: der Rahmen steht fest, Klauseln
## verschieben ihn. Erst der Deckel, dann der Bonus - Stufendeckel UND
## Hochspannung zusammen ergeben also Stufe 5, nicht 2. Hochspannung wird
## bewusst NICHT auf OVERCHARGE_STAGES geklemmt; die Stufengrößen bremsen selbst.
func max_overcharge_stages() -> int:
	var stages := overcharge_frame()
	if _clause_active(DealClause.STAGE_CAP):
		stages = mini(stages, STAGE_CAP_LIMIT)
	if _clause_active(DealClause.HIGH_VOLTAGE):
		stages += HIGH_VOLTAGE_STAGES * deal_bonus_factor()
	if _clause_active(DealClause.SUPERCONDUCTOR):
		stages = UNLIMITED_OVERCHARGE_STAGES
	return stages

## Rahmen OHNE Klausel-Wirkungen: fest ab Runde 1.
func overcharge_frame() -> int:
	return OVERCHARGE_STAGES

## Halbierte Nachschub-Gebühr ab TIER_CHEAP_FLIP (stapelt mit dem Wechselgeld-Charm);
## Freier Nachschub macht sie 0, solange Gratis-Nachschübe übrig sind, der Aufschlag verdoppelt sie.
func shop_flip_fee_factor() -> float:
	if free_flips_left() > 0:
		return 0.0
	var factor := 0.5 if progress_tier() >= TIER_CHEAP_FLIP else 1.0
	if _clause_active(DealClause.FLIP_SURCHARGE):
		factor *= 2.0
	return factor

func free_flips_left() -> int:
	if not _clause_active(DealClause.FREE_FLIP):
		return 0
	return maxi(0, FREE_FLIPS * deal_bonus_factor() - free_flips_used)

## Ein Nachschub ist gezogen: ein Gratis-Nachschub verbraucht, falls übrig.
func note_shop_flip() -> void:
	if free_flips_left() > 0:
		free_flips_used += 1

## Die Fortschrittsstufe, mit der der LADEN würfelt (Seltenheit, Multiplikator,
## Sonderposten, Würfel-Augen).
func shop_tier() -> int:
	return progress_tier()

## Kennerblick: so viele legendäre Charms führt jede Auslage sicher (0 = keine Garantie).
func shop_guaranteed_legendaries() -> int:
	return deal_bonus_factor() if _clause_active(DealClause.CONNOISSEUR_EYE) else 0

## Ladenhüter: der Laden führt nur gewöhnliche Charms.
func shop_common_charms_only() -> bool:
	return _clause_active(DealClause.SHELF_WARMER)

## Seelenmarkt: die Seelen-Pakete des Ladens sind so viele Seltenheiten höher (0 = keine).
func shop_soul_lift() -> int:
	return deal_bonus_factor() if _clause_active(DealClause.SOUL_MARKET) else 0

## Seelenlos: der Laden führt diese Runde kein Seelen-Paket.
func shop_souls_offered() -> bool:
	return not _clause_active(DealClause.SOULLESS)

## Ob ein Paket-Platz belegt wird - die Plätze bleiben stehen, Leere Regale lassen
## ihre Bahnen leer wie verkauft.
func shop_seat_offered(seat: int) -> bool:
	if shop_closed() or seat < 0 or seat >= SHOP_PACK_PLACES:
		return false
	if shop_pack_kind_for(seat) == LANE_SOULS and not shop_souls_offered():
		return false
	return not (_clause_active(DealClause.EMPTY_SHELVES) and EMPTY_SHELVES_SEATS.has(seat))

## Wie viele Paket-Plätze der Laden belegt.
func shop_packs_offered() -> int:
	var count := 0
	for seat in SHOP_PACK_PLACES:
		if shop_seat_offered(seat):
			count += 1
	return count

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
	return 0 if shop_closed() else SHOP_CHARM_SLOTS

## Ladenschluss: der Laden dieser Runde führt nichts, Nachschub bringt nichts Neues.
func shop_closed() -> bool:
	return _clause_active(DealClause.SHOP_CLOSED)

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

## Bestandene Boss-Runde: die Seelen-Karte der unterschriebenen Boss-Kondition geht ins
## Magazin (Buchung vor dem Licht); verkaufte Schubfächer füllen sich nach. null = keine Seele.
func grant_stress_reward() -> Pack:
	stress_tests_passed += 1
	var soul := signed_soul
	signed_soul = ""
	if soul == "":
		soul = DiceOffer.roll_essence(owned_essence_ids(), true, true)
	var card := Pack.essence_card(soul)
	if card != null:
		grant_pack(card)
	restock_sold_secret_offers()
	if path_enabled:
		solder_pending = not solder_candidates().is_empty() and permanent_circuits.has("")
		if not solder_pending:
			_end_akt_circuits()
		circuits_changed.emit()
	return card

## Ist die laufende Runde geschafft (mindestens die erste Überladungs-Stufe)?
func round_cleared() -> bool:
	return stages_cleared(round_points) >= 1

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
	var value := CharmEffects.charm_sell_value(owned_charms[index].sell_value, charm_ids())
	if _clause_active(DealClause.BUYBACK):
		value = maxi(value, owned_charms[index].price)  # Rückkaufrecht: voller Preis
	return value

## Verkauft den Charm auf Platz index: entfernt ihn, Erlös aufs Konto.
func sell_charm(index: int) -> void:
	if index < 0 or index >= owned_charms.size():
		return
	var value := charm_sell_value(index)
	owned_charms.remove_at(index)
	add_money(value)
	charms_changed.emit()

# --- Pakete (Kauf im Laden, Öffnen in der Werkstatt) --------------------------

## Legt ein Fixinhalt-Paket mit genau dieser Gravur ins Magazin - der Weg jeder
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

const STORE_CAPACITY := 24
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

## Jedes geöffnete Paket zählt; die Pfandflasche bucht ihr ⚡ sofort.
func _note_pack_opened() -> void:
	packs_opened_this_round += 1
	if not _clause_active(DealClause.DEPOSIT):
		return
	var before := energy
	add_energy(DEPOSIT_ENERGY * deal_bonus_factor())
	if energy > before:
		deposit_energy.emit(energy - before)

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
## ohne Unikat im Besitz, der Seelenmarkt hebt nur Laden-Pakete.
func _roll_pack_options(pack: Resource, count: int, rng: RandomNumberGenerator,
		from_bet := false) -> Array:
	var out: Array = []
	if not (pack is CardPack):
		return out
	var card_pack := pack as CardPack
	if card_pack.is_soul():
		var lift := 0 if from_bet or card_pack.secret else shop_soul_lift()
		for card in DiceOffer.roll_soul_cards(card_pack, owned_essence_ids(), lift, rng):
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

## BESTÄTIGEN eines Pakets: jede gewählte Karte geht ins Magazin, Ungewähltes verfällt.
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
## in der Magazin-Ordnung - die ist IMMER nach Typ sortiert, eine Lieferung landet also mitten unter ihresgleichen.
## Bewusst ohne Signal: das setzt der Aufrufer, damit eine Sammellieferung nur
## einmal meldet. Das Magazin ist unbegrenzt - null kommt hier nie mehr zurück.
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

# --- Das SORTEN-MODELL des Magazins -----------------------------------------------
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

## Räumt das Magazin auf: nach Typ (_type_key), dann uid. Seit die Ordnung immer
## sortiert ist (2026-10-28), ändert das nur noch etwas, wenn sich ein Netz geändert
## hat.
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

## Legt ein Paket ohne Zahlung ins Magazin und liefert es samt uid.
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
## Meisterprägung: so gut wie unbegrenzt.
const UNLIMITED_PRESSES := 999

## Prägungen dieser Runde: eine, Probelauf mehr, Meisterprägung unbegrenzt, Werkstattsperre keine.
func press_limit() -> int:
	if press_banned():
		return 0
	if _clause_active(DealClause.MASTER_PRESS):
		return UNLIMITED_PRESSES
	var limit := 1
	if _clause_active(DealClause.TRIAL_RUN):
		limit += deal_bonus_factor()
	if circuit_active(Circuit.SECOND_PRESS):
		limit += 1
	return limit

## Werkstattsperre: diese Runde prägt nichts, auch keine Erdungsklemme.
func press_banned() -> bool:
	return _clause_active(DealClause.WORKSHOP_BAN)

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

## Entladen kostet je Stempel-Karte so viel Energie.
const PRESS_DISCHARGE_ENERGY := 1

## Plan-Fehler der Seelen-Karte.
const PRESS_SOUL_NEEDS_DIE := "soul_needs_die"
const PRESS_SOUL_PRECISE_ONLY := "soul_precise_only"

## Blind entlädt alle Ladungen: Ladungen² Stempelungen.
static func blind_count(charges: int) -> int:
	return maxi(0, charges) * maxi(0, charges)

## Stempelungen einer entladenen Karte; die Überspannung gibt ihr eine Ladung mehr.
func discharge_shots(pack: Pack) -> int:
	var extra := Circuit.OVERLOAD_CHARGES if circuit_active(Circuit.OVERLOAD) else 0
	return blind_count(pack.charges + extra)

## Die Energie, die dieser Plan beim Prägen kostet: je Stempel-Karte im Dock eine.
func discharge_cost(plan: Array) -> int:
	var per_card := PRESS_DISCHARGE_ENERGY
	if circuit_active(Circuit.OVERLOAD):
		per_card += Circuit.OVERLOAD_ENERGY
	var cost := 0
	for entry in _press_entries(plan):
		var pack: Pack = entry["pack"]
		var stamp_card := pack != null and pack.needs_placement() and not pack.targets_die()
		if stamp_card and String(entry["seat"]) == PRESS_SEAT_DOCK:
			cost += per_card
	return cost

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
	if press_banned():
		return "banned"
	if not press_allowed() and not grounded:
		return "spent"
	if energy < discharge_cost(plan):
		return "energy"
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
## Stempelungen, je Stempel PRESS_DISCHARGE_ENERGY). Die Erdungsklemme läßt die Prägung stehen.
## Ungültig = {} und nichts gebucht. {steps, free, burned: uids, kept: uids (Zwinge), energy, ash}.
func press_cards(plan: Array, row: int, rng: RandomNumberGenerator = null) -> Dictionary:
	if press_plan_error(plan, row) != "":
		return {}
	var block := _block_indices(row)
	var block_dice: Array = []
	for i in block:
		block_dice.append(owned_pool[i])
	var terms := card_stamp_terms()
	var cost := discharge_cost(plan)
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
	if cost > 0:
		spend_energy(cost)
	var ash := burned.size() * Circuit.ASH_MONEY if circuit_active(Circuit.ASH_PAYS) else 0
	if ash > 0:
		add_money(ash)
	packs_changed.emit()
	press_changed.emit()
	note_pool_changed()
	return {"steps": steps, "free": grounded, "burned": burned, "kept": kept,
		"energy": cost, "ash": ash}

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
	_stamp_clause_parts()
	return combo_parts

## Vollbestückung und Überstunden schreiben ihre Wirkung an die gesteckten Module -
## gelesen wird sie in ComboPartEffects (weight, die_retriggers) wie die Kopplung.
func _stamp_clause_parts() -> void:
	var boost := deal_bonus_factor() if _clause_active(DealClause.FULL_LOADOUT) else 0
	var overtime := OVERTIME_RETRIGGERS * deal_bonus_factor() \
		if _clause_active(DealClause.OVERTIME) else 0
	for key in combo_parts:
		var sockets: Array = combo_parts[key]
		var full := ComboPartEffects.part_count(sockets) >= SOCKETS_PER_COMBO
		for part in sockets:
			if part != null:
				part.weight_bonus = boost
				part.overtime = overtime if full else 0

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

## Ladenpreis eines Modul-Pakets in $ (Supraleiter wie bei Modulen, dann Inflation/Skonto).
func module_pack_shop_price(module_pack: ModulePack) -> int:
	var price := CharmEffects.part_price(module_pack.price, charm_ids())
	if circuit_active(Circuit.MODULE_DISCOUNT):
		price = maxi(1, roundi(price * Circuit.MODULE_DISCOUNT_FACTOR))
	return shop_price(price)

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
## Fenster des Aufrufers (Laden, vor der Unterschrift) - zu, dann bleibt alles.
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

## Rundenbeginn: Runden-Marken zurücksetzen, Lumpensammler würfelt seine
## Glückszahl neu - je Vorkommen einmal. Auch Drossel und Rampenlicht werden hier
## gesetzt; die Klauseln der Runde stehen zu diesem Zeitpunkt schon
## (unterschrieben wird VOR dem Rundenstart).
func apply_round_start_charms() -> void:
	roll_essence_round_state()
	var ids := charm_ids()
	if ids.has(Charm.RAG_COLLECTOR):
		_roll_lumpensammler_value()
	throttled_combos = _round_throttled_combos()
	spotlight_claimed_this_round = false
	golden_handshake_used_this_round = false
	packs_opened_this_round = 0
	free_reshuffle_used_this_round = false
	if presses_this_round > 0:
		presses_this_round = 0
		press_changed.emit()
	station_used_this_round = false
	clear_station_options()
	# Rampenlicht per Charm ODER Klausel - nie auf einem gedrosselten Chip
	# (der wertet nicht, das Licht wäre verschenkt).
	if CharmEffects.has_spotlight(ids) or _clause_active(DealClause.SPOTLIGHT):
		var pool := DiceScoring.HAND_PRIORITY.filter(
			func(key: String) -> bool: return not throttled_combos.has(key))
		spotlight_combo = pool.pick_random() if not pool.is_empty() else ""
	else:
		spotlight_combo = ""

# --- Stresstest ---------------------------------------------------------------

## Boss-Runde: die letzte Runde jedes Blocks (Runde 6, 12, ...).
static func is_stress_round(n: int) -> bool:
	return n % GOAL_BLOCK == 0

## Block-Nummer einer Runde (0-basiert) - Klauseln laufen bis zum Blockende.
static func block_of_round(n: int) -> int:
	return (n - 1) / GOAL_BLOCK

func is_boss_round() -> bool:
	return is_stress_round(round_number)

## Die heißesten Chips zuerst: die meisten Module, bei Gleichstand der
## ranghöhere (HAND_PRIORITY). Deterministisch, damit der Spieler im Shop davor
## planen kann.
func hottest_combos(count: int) -> Array[String]:
	var keys: Array[String] = []
	for key: String in DiceScoring.HAND_PRIORITY:
		if not _chip_guarded(key):
			keys.append(key)
	# Gleichstand ausdrücklich über den Rang brechen: sort_custom sortiert nicht
	# stabil, die Reihenfolge aus HAND_PRIORITY allein trägt also nicht.
	keys.sort_custom(func(a: String, b: String) -> bool:
		var parts_a := ComboPartEffects.part_count(parts_of(a))
		var parts_b := ComboPartEffects.part_count(parts_of(b))
		if parts_a != parts_b:
			return parts_a > parts_b
		return DiceScoring.HAND_PRIORITY.find(a) < DiceScoring.HAND_PRIORITY.find(b))
	return keys.slice(0, maxi(0, count))

## Der heißeste Chip ("" = keiner) - Kurzform von hottest_combos.
## Gedrosselte Chips beim Rundenbeginn: nur noch die Hitzewarnung drosselt von
## sich aus - der Stresstest hat dafür seine eigenen Konditionen.
func _round_throttled_combos() -> Array[String]:
	if _clause_active(DealClause.HEAT_WARNING):
		return hottest_combos(1)
	return [] as Array[String]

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

## Hitzestau: ein echter Fumble zerstört ein zufälliges Modul - Chips mit Sperrdiode
## bleiben verschont. Liefert das zerstörte Modul (null = keins).
func destroy_fumble_part(rng: RandomNumberGenerator = null) -> ComboPart:
	if not _clause_active(DealClause.HEAT_BUILDUP):
		return null
	return _destroy_random_part(rng)

## Zerstört ein zufälliges gestecktes Modul (Sperrdiode schützt ihren Chip).
func _destroy_random_part(rng: RandomNumberGenerator = null) -> ComboPart:
	var spots: Array[Array] = []
	for key: String in DiceScoring.HAND_PRIORITY:
		if _chip_guarded(key):
			continue
		var sockets: Array = combo_parts.get(key, [])
		for slot in sockets.size():
			if sockets[slot] != null:
				spots.append([key, slot])
	if spots.is_empty():
		return null
	var at := rng.randi_range(0, spots.size() - 1) if rng != null else randi_range(0, spots.size() - 1)
	var key := String(spots[at][0])
	var slot := int(spots[at][1])
	var part: ComboPart = combo_parts[key][slot]
	combo_parts[key][slot] = null
	combo_parts_changed.emit(key)
	return part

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

## Wachstum des Blinds beim Eintritt in Runde n: 10 % im ersten Block, je Block +5 %.
static func blind_growth(n: int) -> float:
	return BLIND_GROWTH_BASE + BLIND_GROWTH_STEP * float(block_of_round(n))

## Projektion des Blinds der Runde k (ohne künftige Deals), gerundet.
func projected_blind(k: int) -> int:
	var value := blind_value
	for n in range(round_number + 1, k + 1):
		value *= 1.0 + blind_growth(n)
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

## Wachstum des Hauses: der Schritt in die nächste Runde.
func house_growth() -> float:
	return 1.0 + blind_growth(round_number + 1)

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

# --- Die Deals: Auslage, Unterschrift ----------------------------------------------
## Eine Deal-Karte: Risiko-Stufe, die Seele (nur Boss) und die Klausel-Listen.
const CARD_TIER := "tier"
const CARD_SOUL := "soul"
const CARD_BONUS := "bonus"
const CARD_MALUS := "malus"
const CARD_BOSS := "boss"
## Zustände eines Stops im Block-Streifen.
const STOP_DONE := "done"
const STOP_NOW := "now"
const STOP_AHEAD := "ahead"

## Würfelt die Auslage der Runde: nur die Boss-Runde legt Karten aus (drei Boss-Konditionen),
## Runde 1-5 wählt einen Knoten der Leiterbahn (path_pending).
func roll_route_offers() -> void:
	route_offers.clear()
	if is_stress_round(round_number):
		_roll_boss_offers()

## Drei Boss-Konditionen, ohne einen zweiten rundenweisen Blind-Aufschlag - jede mit einer
## eigenen, garantierten Seele (bestanden: ihre Seelen-Karte).
func _roll_boss_offers() -> void:
	var pool: Array[String] = []
	for clause_id in DealClause.ids_for(DealClause.Tier.BOSS):
		if not _quota_blocked(clause_id):
			pool.append(clause_id)
	pool.shuffle()
	var souls: Array[String] = []
	for i in mini(ROUTE_OFFER_COUNT, pool.size()):
		var soul := _roll_boss_soul(souls)
		souls.append(soul)
		route_offers.append({CARD_TIER: DealClause.Tier.BOSS, CARD_BOSS: true,
			CARD_SOUL: soul, CARD_BONUS: [] as Array[String], CARD_MALUS: [pool[i]] as Array[String]})

## Eine Seele, die noch keine andere Boss-Karte trägt; läuft der Topf leer, darf sie sich wiederholen.
func _roll_boss_soul(taken: Array[String]) -> String:
	var soul := ""
	for attempt in 40:
		soul = DiceOffer.roll_essence(owned_essence_ids(), true, true)
		if not taken.has(soul):
			return soul
	return soul

## Gewichteter Zug nach DealClause.weight ("" = leerer Topf).
static func pick_weighted_clause(pool: Array[String]) -> String:
	var total := 0
	for clause_id in pool:
		total += DealClause.find(clause_id).weight
	if total <= 0:
		return ""
	var roll := randi_range(1, total)
	for clause_id in pool:
		roll -= DealClause.find(clause_id).weight
		if roll <= 0:
			return clause_id
	return pool.back()

## Ob die Klausel in diesem Block schon unterschrieben wurde - sie liegt dann nicht erneut aus.
func _taken_this_block(clause_id: String) -> bool:
	for entry in active_deals:
		if entry["id"] == clause_id:
			return true
	return false

## Alle Klauseln einer Karte, Bonus vor Malus.
static func card_clauses(card: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for key in [CARD_BONUS, CARD_MALUS]:
		for clause_id in card.get(key, []):
			if String(clause_id) != "":
				ids.append(String(clause_id))
	return ids

## Unterschreibt die Karte index der Auslage; eine Boss-Karte merkt ihre Seele.
func take_route(index: int) -> bool:
	if index < 0 or index >= route_offers.size():
		return false
	var card := route_offers[index]
	var ids := card_clauses(card)
	block_log[round_number] = {"tier": int(card.get(CARD_TIER, DealClause.Tier.ONE))}
	route_offers.clear()
	signed_soul = String(card.get(CARD_SOUL, ""))
	sign_clauses(ids)
	return true

## Der Blind dieser Runde, wenn die Karte index unterschrieben wird - dieselbe Rechnung
## wie die Wirkung: Aufschläge und Eichung der Runde, Galgenfrist.
func blind_after_offer(index: int) -> int:
	if index < 0 or index >= route_offers.size():
		return effective_goal()
	var round_factor := 1.0
	var boost := deal_bonus_factor()
	for clause_id in card_clauses(route_offers[index]):
		round_factor *= round_blind_factor(clause_id, boost)
	return roundi(floor_to_blind(blind_value) * round_factor * _round_goal_factor_reprieve()
		* circuit_blind_factor())

## Der Block-Streifen des Hubs als reine Werte: je Runde des Blocks Blind, Zustand,
## Boss-Marke und gespielte Deal-Stufe (-1 = keine).
func block_strip_state() -> Dictionary:
	var block := block_of_round(round_number)
	var first := block * GOAL_BLOCK + 1
	var stops: Array[Dictionary] = []
	for r in range(first, first + GOAL_BLOCK):
		var state := STOP_DONE if r < round_number else (STOP_NOW if r == round_number else STOP_AHEAD)
		var entry: Dictionary = block_log.get(r, {})
		# Eine geschaffte Runde nennt den Blind, gegen den sie wirklich lief.
		var faced := blind_history[r - 1] if r < round_number and r - 1 < blind_history.size() else roadmap_goal(r)
		stops.append({"round": r, "blind": faced, "state": state,
			"boss": is_stress_round(r), "tier": int(entry.get("tier", -1)),
			"score": round_scores[r - 1] if r < round_number and r - 1 < round_scores.size() else -1})
	var now: Dictionary = block_log.get(round_number, {})
	return {"stops": stops, "block": block + 1, "tier": int(now.get("tier", -1)),
		"pending": not route_offers.is_empty() or path_pending(), "round": round_number, "blind": effective_goal(),
		"step_percent": roundi(blind_growth(round_number) * 100.0),
		"boss_round": is_stress_round(round_number)}

## Die Auslage fertig für die Ansicht: je Karte Stufe, Seele, Boni und Malus
## mit Namen und vollem Text (Boni mit dem Faktor des Winkeladvokats), Blind danach samt
## Ampel. Die Ansicht rechnet nichts.
func route_view_state() -> Dictionary:
	var boost := deal_bonus_factor()
	var typical := typical_score()
	var cards: Array[Dictionary] = []
	for i in route_offers.size():
		var card := route_offers[i]
		var after := blind_after_offer(i)
		cards.append({"index": i, "tier": int(card.get(CARD_TIER, DealClause.Tier.ONE)),
			"soul": _soul_view(String(card.get(CARD_SOUL, ""))),
			"boss": bool(card.get(CARD_BOSS, false)),
			"bonus": _clause_views(card.get(CARD_BONUS, []), boost),
			"malus": _clause_views(card.get(CARD_MALUS, []), 1),
			"blind_after": after, "typical": typical, "margin": margin_of(typical, after)})
	return {"cards": cards, "boss": is_stress_round(round_number), "round": round_number}

func _soul_view(soul_id: String) -> Dictionary:
	var essence := Essence.by_id(soul_id)
	if essence == null:
		return {}
	return {"id": essence.id, "name": essence.display_name, "rarity": int(essence.rarity)}

func _clause_views(ids: Array, factor: int) -> Array[Dictionary]:
	var views: Array[Dictionary] = []
	for clause_id in ids:
		var clause := DealClause.find(String(clause_id))
		if clause == null:
			continue
		views.append({"id": clause.id, "name": clause.display_name,
			"tag": clause.tags[0] if not clause.tags.is_empty() else "",
			"text": DealClause.text_for(clause.id, factor)})
	return views

## Der Winkeladvokat liest jede BONUS-Klausel doppelt - linear auf ihrer Zahl, bei
## den Nachlässen (Skonto, Stammkunde, Eichung) als zweite Anwendung. Bewusst ohne
## Stapelung: zwei Exemplare wirken wie eines.
func deal_bonus_factor() -> int:
	return 2 if charm_ids().has(Charm.SHYSTER) else 1

## Ob die Klausel als zweiter RUNDENWEISER Blind-Aufschlag ausgeschlossen ist -
## dauerhafte Hebungen dürfen sich stapeln.
func _quota_blocked(clause_id: String) -> bool:
	return QUOTA_MALUS.has(clause_id) and _quota_already_raised()

## Zieht Klauseln in den Vertrag ein und feuert ihre SOFORT-Wirkungen. Einziger
## Weg in active_deals - Auslage wie Test gehen hier durch.
func sign_clauses(clause_ids: Array[String]) -> void:
	for clause_id in clause_ids:
		if not DealClause.is_valid_id(clause_id):
			continue
		active_deals.append({"id": clause_id, "round": round_number})
		_apply_instant_clause(clause_id)
	deals_changed.emit()

## Wirkungen, die mit der Unterschrift verfallen (Scope.INSTANT) - plus die
## Zähler, die eine Runden-Klausel beim Einzug aufstellt.
func _apply_instant_clause(clause_id: String) -> void:
	var boost := deal_bonus_factor()
	match clause_id:
		DealClause.ADVANCE_PAYMENT:
			add_money(ADVANCE_PAYMENT_MONEY * boost)
		DealClause.BLANK_CHEQUE:
			add_money(BLANK_CHEQUE_MONEY * boost)
		DealClause.SEED_CAPITAL:
			add_energy(instant_clause_energy(clause_id, boost))
		DealClause.DISCHARGE:
			spend_energy(DISCHARGE_ENERGY)
		DealClause.FREE_CHARM:
			free_charm_pending = true
		DealClause.BIG_STORAGE:
			storage_rows = mini(storage_rows + boost, max_storage_rows())
			energy_changed.emit(energy)  # der Deckel ist gewachsen
		DealClause.BETTING_TAX:
			repay_side_bet_stakes()
		DealClause.TRIAL_RUN, DealClause.MASTER_PRESS, DealClause.WORKSHOP_BAN:
			press_changed.emit()  # der Präge-Sitz zieht nach
		DealClause.SEIZURE:
			add_money(-money / 2)
		DealClause.FORCED_AUCTION:
			sell_charm(auction_charm_index())
		DealClause.SCRAP_PRESS:
			last_scrapped_part = _destroy_random_part()
		DealClause.PROJECTOR_FAILURE:
			dark_charm = owned_charms.pick_random() if not owned_charms.is_empty() else null

## Faktor einer Klausel auf den Blind IHRER Runde (1 = keiner) - Wirkung und Vorschau
## teilen ihn. Die Eichung ist ein Nachlass: mit dem Winkeladvokat zweimal angewandt.
static func round_blind_factor(clause_id: String, boost: int = 1) -> float:
	if BLIND_RAISE.has(clause_id):
		return 1.0 + float(BLIND_RAISE[clause_id])
	if QUOTA_MALUS.has(clause_id):
		return 1.0 + float(QUOTA_MALUS[clause_id])
	if clause_id == DealClause.CALIBRATION:
		return pow(CALIBRATION_FACTOR, boost)
	return 1.0

## Zwangsversteigerung: der teuerste Charm (Gleichstand: der linke), −1 = keiner.
func auction_charm_index() -> int:
	var best := -1
	for i in owned_charms.size():
		if best < 0 or owned_charms[i].price > owned_charms[best].price:
			best = i
	return best

## Klauseln ohne Ziel liegen nicht aus - ein Malus, der nichts trifft, wäre geschenkt.
func _clause_offerable(clause_id: String) -> bool:
	match clause_id:
		DealClause.BIG_STORAGE:
			return storage_rows < max_storage_rows()
		DealClause.FORCED_AUCTION:
			return auction_charm_index() >= 0
		DealClause.PROJECTOR_FAILURE:
			return not owned_charms.is_empty()
		DealClause.SCRAP_PRESS:
			return free_socket_count() < SOCKETS_PER_COMBO * DiceScoring.HAND_PRIORITY.size()
		DealClause.SEIZURE:
			return money > 1
	return true

## Energie, die diese Klausel mit der Unterschrift prägt (0 = keine). Eine Quelle
## für Buchung und Zeremonie: scene_root schickt je ⚡ einen Kometen zur Bank.
static func instant_clause_energy(clause_id: String, bonus_factor: int = 1) -> int:
	match clause_id:
		DealClause.SEED_CAPITAL:
			return SEED_CAPITAL_ENERGY * bonus_factor
	return 0

## Abrechnung: die Boss-Runde ist überstanden, alle Klauseln des Blocks verfallen.
func settle_block_deals() -> void:
	if active_deals.is_empty():
		return
	active_deals.clear()
	free_charm_pending = false
	deals_changed.emit()

func _quota_already_raised() -> bool:
	for clause_id: String in QUOTA_MALUS:
		if _clause_active(clause_id):
			return true
	return false

## Ob eine Klausel mit dieser Laufzeit in Runde n noch wirkt: INSTANT verfällt mit
## der Unterschrift, ROUND gilt nur in ihrer eigenen Runde, BLOCK bis zur Abrechnung
## am Ende des Blocks (der Stammkunde). Der Eintrag bleibt trotzdem bis zur
## Abrechnung in active_deals - er sperrt die Klausel im Block.
func _scope_reaches(entry: Dictionary, scope: DealClause.Scope, n: int) -> bool:
	var signed := int(entry["round"])
	match scope:
		DealClause.Scope.INSTANT:
			return false
		DealClause.Scope.ROUND:
			return n == signed
	return n >= signed and block_of_round(n) == block_of_round(signed)

## Einzige Auflösung "wirkt diese Klausel gerade?" - Bonus wie Malus, denn die
## Art steckt in der Klausel selbst.
func _clause_active(clause_id: String, n: int = -1) -> bool:
	var clause := DealClause.find(clause_id)
	if clause == null:
		return false
	var round_at := round_number if n < 0 else n
	for entry in active_deals:
		if entry["id"] == clause_id and _scope_reaches(entry, clause.scope, round_at):
			return true
	return false

## Wirkende Klauseln als {id, bonus, scope, text} - Grundlage der Deal-Zeilen am Hub.
## Der Text kommt fertig mit: so bleibt die Ansicht ohne GameRun und zeigt
## trotzdem die Zahlen, die der Winkeladvokat wirklich bucht.
func active_deal_sides() -> Array[Dictionary]:
	var sides: Array[Dictionary] = []
	var boost := deal_bonus_factor()
	for entry in active_deals:
		var clause := DealClause.find(entry["id"])
		if clause == null or not _scope_reaches(entry, clause.scope, round_number):
			continue
		var is_bonus := clause.kind == DealClause.Kind.BONUS
		sides.append({"id": clause.id, "bonus": is_bonus, "scope": clause.scope,
			"text": DealClause.text_for(clause.id, boost if is_bonus else 1)})
	return sides

# --- Klausel-Wirkungen (einzige Auflösung der ids) ----------------------------

## Tatsächliches Rundenziel: das GESETZTE Grundziel × rundenweise Faktoren (Hohe
## Erwartungen, Galgenfrist). Über round_goal, damit ein direkt gesetztes Ziel zählt.
func effective_goal() -> int:
	return roundi(round_goal * _round_goal_factor())

## Rundenweise Faktoren auf den Blind DIESER Runde - blind_value bleibt unberührt.
func _round_goal_factor() -> float:
	var factor := 1.0
	for entry in active_deals:
		var clause := DealClause.find(entry["id"])
		if clause == null or not _scope_reaches(entry, clause.scope, round_number):
			continue
		factor *= round_blind_factor(clause.id, deal_bonus_factor())
		if clause.id == DealClause.BAD_STREAK:
			factor *= pow(1.0 + BAD_STREAK_RAISE, round_fumbles)
	return factor * _round_goal_factor_reprieve() * circuit_blind_factor()

## Abwärts auf Vielfache von BLIND_ROUNDING, mindestens eines davon.
static func floor_to_blind(value: float) -> int:
	var steps := int(floor(value / float(BLIND_ROUNDING) + 0.000001))
	return maxi(BLIND_ROUNDING, steps * BLIND_ROUNDING)

## Faktor auf die GESAMTE Rundenauszahlung (Bank + übrige Würfel). Happy Hour und
## Alles auf Rot stehen bewusst NICHT hier, sondern in money_gain_factor - sonst
## zahlte die Runde doppelt.
func round_payout_factor() -> float:
	var factor := 1.0
	if _clause_active(DealClause.DEDUCTION):
		factor *= 0.75
	if _clause_active(DealClause.HALF_PAYOUT):
		factor *= 0.5
	if _clause_active(DealClause.BLACKOUT):
		factor = 0.0
	if circuit_active(Circuit.PAYOUT_BONUS):
		factor *= Circuit.PAYOUT_BONUS_FACTOR
	return factor

## Sparprämie: Aufschlag je übrigem Würfel (zusätzlich zum Sparschwein-Charm).
func deal_unused_die_bonus() -> int:
	var bonus := SAVINGS_DIE_BONUS * deal_bonus_factor() if _clause_active(DealClause.SAVINGS_BONUS) else 0
	if circuit_active(Circuit.LEFTOVER):
		bonus += Circuit.LEFTOVER_MONEY
	return bonus

## Kaltverfestigung: ein Knochen auf Zeit - jede ausgelöste Seite (obere Seite
## wie deterministisches Glied) wächst dauerhaft um so viele Augen.
func clause_face_growth() -> int:
	return WORK_HARDENING_GROWTH * deal_bonus_factor() if _clause_active(DealClause.WORK_HARDENING) else 0

## Leergut/Blackout: übrige Würfel zahlen gar nichts.
func unused_dice_pay() -> bool:
	return not (_clause_active(DealClause.EMPTIES) or _clause_active(DealClause.BLACKOUT))

## Ankerklausel: der erste Farkle der Runde ist verziehen (scene_root merkt sich,
## ob er schon verbraucht wurde).
func deal_anchor_active() -> bool:
	return _clause_active(DealClause.ANCHOR_CLAUSE)

## Versicherungsbetrug: Trostgeld für jeden Farkle.
func farkle_consolation() -> int:
	return INSURANCE_FRAUD_MONEY * deal_bonus_factor() if _clause_active(DealClause.INSURANCE_FRAUD) else 0

## Lohnfortzahlung: Geld je genommener Hand.
func hand_wage() -> int:
	var wage := HAND_WAGE_MONEY * deal_bonus_factor() if _clause_active(DealClause.HAND_WAGE) else 0
	if circuit_active(Circuit.family_id(Circuit.WAGE, Circuit.WAGE_HAND)):
		wage += Circuit.wage_money(Circuit.WAGE_HAND)
	return wage

## Wechselstube: Rundenende-Ertrag je gehaltener Energie.
func exchange_income() -> int:
	if not _clause_active(DealClause.EXCHANGE_OFFICE):
		return 0
	return energy * EXCHANGE_MONEY_PER_ENERGY * deal_bonus_factor()

## Anlaufzeit: die erste Hand der Runde wertet halb.
func slow_start_active() -> bool:
	return _clause_active(DealClause.SLOW_START)

## Servicegebühr: Abzug je genommener Hand.
func hand_fee() -> int:
	return SERVICE_FEE_MONEY if _clause_active(DealClause.SERVICE_FEE) else 0

## Abzocke: Abzug je gewertetem Würfel einer genommenen Hand.
func scored_die_fee() -> int:
	return RIP_OFF_PER_DIE if _clause_active(DealClause.RIP_OFF) else 0

## Zinsen: Rundenende-Ertrag auf das gehaltene Guthaben.
func interest_income() -> int:
	var income := (money / INTEREST_PER) * deal_bonus_factor() if _clause_active(DealClause.INTEREST) else 0
	if circuit_active(Circuit.INTEREST):
		income += money / Circuit.INTEREST_PER
	return income

## Goldader: Geld je geräumter Überladungs-Stufe (0 = die Klausel ruht).
func gold_vein_income() -> int:
	return GOLD_VEIN_MONEY * deal_bonus_factor() if _clause_active(DealClause.GOLD_VEIN) else 0

## Doppellader: wie viele ⚡ eine geräumte Überladungs-Stufe prägt.
func energy_per_stage() -> int:
	var per_stage := 2 * deal_bonus_factor() if _clause_active(DealClause.DOUBLE_LOADER) else 1
	if circuit_active(Circuit.OVERSHOOT):
		per_stage += Circuit.OVERSHOOT_ENERGY
	return per_stage

## Ladenpreis-Faktor (Inflation ×1,25, Skonto ×0,8, Stammkunde ×0,85 - multiplikativ -,
## Schwarze Katze).
func shop_price_factor() -> float:
	var factor := 1.0
	if _clause_active(DealClause.INFLATION):
		factor *= SHOP_INFLATION_FACTOR
	if _clause_active(DealClause.CASH_DISCOUNT):
		# Nachlass wie die Eichung: zweimal angewandt statt verdoppelt.
		factor *= pow(SHOP_DISCOUNT_FACTOR, deal_bonus_factor())
	if _clause_active(DealClause.REGULAR_CUSTOMER):
		factor *= pow(REGULAR_CUSTOMER_FACTOR, deal_bonus_factor())
	factor *= 1.0 - CharmEffects.black_cat_discount(farkle_count, charm_ids())
	return factor

## Ladenpreis einer Ware; jeder Preisschild-Aufrufer geht hier durch.
func shop_price(base: int) -> int:
	if base <= 0:
		return base
	return maxi(1, roundi(base * shop_price_factor()))

## Hausgutschein: der nächste Charm im Laden ist gratis.
func charm_is_free() -> bool:
	return free_charm_pending and _clause_active(DealClause.FREE_CHARM)

func consume_free_charm() -> void:
	free_charm_pending = false

## Faktor auf den GEWINNWERT gewonnener Nebenwetten (Quotenbonus).
func side_bet_payout_factor() -> float:
	var factor := 2.0 * deal_bonus_factor() if _clause_active(DealClause.ODDS_BONUS) else 1.0
	if circuit_active(Circuit.BET_BONUS):
		factor *= Circuit.BET_BONUS_FACTOR
	return factor

## Faktor auf den Einsatz - Anzeige UND Abbuchung lesen das hier, gerundet wird
## aufwärts (SideBet.scaled). Keine Klausel dreht mehr daran.
func side_bet_stake_factor() -> float:
	return 1.0

## Wettsteuer: jede laufende Wette zahlt ihren Einsatz noch einmal. Was nicht reicht,
## entfällt - die Wette läuft trotzdem weiter, als wäre gezahlt. Steuerwetten zahlen
## beim Setzen nichts und hier darum auch nichts.
func repay_side_bet_stakes() -> void:
	var changed := false
	for bet in active_side_bets:
		if bet.voided:
			continue
		match bet.stake_kind:
			SideBet.Stake.PACKS:
				var packs := stake_packs_for(bet)
				if not packs.is_empty():
					bet.paid_packs.append_array(packs)
					_consume_packs(packs)
					changed = true
			SideBet.Stake.ENERGY:
				var due := mini(energy, side_bet_stake_energy(bet))
				if due > 0:
					spend_energy(due)
					bet.paid_energy += due
					changed = true
			SideBet.Stake.MONEY_PER_HAND, SideBet.Stake.MONEY_PER_DIE:
				pass
			_:
				var due := mini(maxi(money, 0), side_bet_stake(bet))
				if due > 0:
					add_money(-due)
					bet.paid_money += due
					changed = true
	if changed:
		side_bets_changed.emit()

## Fälliger Bar-Einsatz einer Wette.
func side_bet_stake(bet: SideBet) -> int:
	return SideBet.scaled(bet.stake, side_bet_stake_factor())

## Fälliger Paket-Einsatz einer Wette.
func side_bet_stake_packs(bet: SideBet) -> int:
	return SideBet.scaled(bet.stake_packs, side_bet_stake_factor())

## Fälliger Ladungs-Einsatz einer Wette (⚡).
func side_bet_stake_energy(bet: SideBet) -> int:
	return SideBet.scaled(bet.stake_energy, side_bet_stake_factor())

## Lauf-Daten, mit denen eine Wette ihren Würfel-Gewinn würfelt (reine Daten).
func side_bet_context() -> Dictionary:
	return {"charm_ids": charm_ids(), "owned_essences": owned_essence_ids(),
		"tier": progress_tier(), "overcharge_max": OVERCHARGE_STAGES}

## Rückversicherung: verlorene Wetten geben ihren Einsatz zurück.
func side_bet_reinsured() -> bool:
	return _clause_active(DealClause.REINSURANCE)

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

## Bucht die Prämie und liefert je Exemplar seinen Platz (leer = nichts, null =
## volles Magazin, das Paket ist zu Geld zerfallen). Die Plätze bleiben stehen,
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
## gelandete Paket - null heißt volles Magazin, der Fund ist zu Geld zerfallen.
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

## Was die Wertung als Grundwert-Zuwachs liest: Wachstum plus Kombinations-Schaltungen.
## Gebucht wird in combo_growth nur das Wachstum.
func scoring_combo_growth() -> Dictionary:
	var out := combo_growth.duplicate()
	for circuit_id in active_circuits():
		var family := Circuit.family_of(circuit_id)
		var key := Circuit.param_of(circuit_id)
		var add := Vector2i.ZERO
		if family == Circuit.COMBO_MULT:
			add = Vector2i(0, Circuit.combo_mult_amount(key))
		elif family == Circuit.COMBO_BASE:
			add = Vector2i(Circuit.combo_base_amount(key), 0)
		else:
			continue
		out[key] = out.get(key, Vector2i.ZERO) + add
	return out

## Wachstum samt Schaltungen einer Kombination - für die Chip-Anzeige.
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

## Goldener Handschlag: schafft EINE Hand die Quota im Alleingang, wird ihr
## erster Würfel ganz Gold - je Runde einmal.
func apply_golden_handshake(def: DieDefinition, hand_points: int) -> bool:
	if def == null or golden_handshake_used_this_round:
		return false
	if not _clause_active(DealClause.GOLDEN_HANDSHAKE) or hand_points < effective_goal():
		return false
	for face in def.materials.size():
		def.set_face_material(face, DieMaterial.GOLD)
	golden_handshake_used_this_round = true
	pool_changed.emit()
	return true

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

## Ein Fumble ist gefallen. volcanic = ein Vulkanblitz lag dabei in der Grube;
## dieser Zähler läuft IMMER mit, gelesen wird er nur unter der Aschewolke.
## Liefert die Energie, die der Trostpreis dabei geprägt hat - HIER gebucht, das
## Licht fliegt erst hinterher (book first, fly afterwards).
func note_fumble(volcanic: bool) -> int:
	round_fumbles += 1
	farkle_count += 1
	block_fumbles += 1
	if volcanic:
		ash_fumbles += 1
	_arm_afterburners()
	last_fumble_lost_part = destroy_fumble_part()
	var minted := CharmEffects.fumble_energy(charm_ids())
	if minted > 0:
		add_energy(minted)
	if circuit_active(Circuit.family_id(Circuit.WAGE, Circuit.WAGE_FUMBLE)):
		add_money(Circuit.wage_money(Circuit.WAGE_FUMBLE))
	return minted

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

## Alle Seelen im Besitz - auf Würfeln UND als Seelen-Karte im Magazin; Grundlage der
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
	match bet.stake_kind:
		SideBet.Stake.PACKS:
			# Der Knopf NENNT seine Ware, also wird genau sie geprüft - die Werkstatt
			# kann sie mitten in der Wettannahme verbraucht haben.
			return stake_packs_for(bet).size() >= side_bet_stake_packs(bet)
		SideBet.Stake.ENERGY:
			return energy >= side_bet_stake_energy(bet)
		SideBet.Stake.MONEY_PER_HAND, SideBet.Stake.MONEY_PER_DIE:
			return true
	return money >= side_bet_stake(bet)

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
	var factor := side_bet_payout_factor()
	var reinsured := side_bet_reinsured()
	last_side_bet_refund = {"money": 0, "energy": 0, "packs": [] as Array[Pack]}
	for bet in active_side_bets:
		if bet.evaluate(result):
			won.append(bet)
			_pay_side_bet(bet, factor)
		elif reinsured:
			_refund_side_bet(bet)
	active_side_bets.clear()
	side_bets_changed.emit()
	return won

## Rückversicherung: Geld, ⚡ und gezahlte Steuer zurück, die geopferten Karten
## (dieselben Exemplare) zurück ins Magazin. Eine Erstattung ist keine Einnahme.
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
## Gewinnwert. JEDES gewährte Paket wird in awarded_packs GEMERKT: die Auszahlungs-Seite hält die Kassetten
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


## Nächste Runde (läuft nur nach einer geschafften): gespielten Blind merken,
## Blind wachsen lassen und die Deal-Auslage würfeln.
func advance_round() -> void:
	while blind_history.size() < round_number - 1:
		blind_history.append(floor_to_blind(float(BASE_GOAL)))
	blind_history.append(effective_goal())
	while round_scores.size() < blind_history.size() - 1:
		round_scores.append(0)
	round_scores.append(round_points)
	round_points = 0
	dark_charm = null
	free_flips_used = 0
	free_secret_rerolls_used = 0
	var old_block := block_of_round(round_number)
	round_number += 1
	blind_value *= 1.0 + blind_growth(round_number)
	round_goal = floor_to_blind(blind_value)
	if block_of_round(round_number) != old_block:
		block_fumbles = 0
		block_log.clear()
		_end_akt_circuits()
		if path_enabled:
			roll_path_map()
	signed_soul = ""
	roll_route_offers()

## --- Überladung (Overcharge) --------------------------------------------------

## Punktebedarf der Stufe (1-basiert): Basisziel × Skalierung^(stufe-1) → 150,
## 300, 600 … Basis ist das WIRKSAME Ziel, damit ein Quota-Malus den ganzen
## Balken mitzieht (Stufen, Schwellen, Sieg-Prüfung).
func stage_size(stage: int) -> int:
	return roundi(effective_goal() * pow(stage_scale(), stage - 1))

## Sicherungsfall ×4, Netzbrummen ×3, sonst ×2 - der schärfere Malus gewinnt.
func stage_scale() -> float:
	if _clause_active(DealClause.FUSE_FAILURE):
		return FUSE_FAILURE_SCALE
	if _clause_active(DealClause.MAINS_HUM):
		return MAINS_HUM_SCALE
	return 2.0

## Kumulative Punktschwelle zum ABSCHLUSS der Stufe (Summe der Stufengrößen);
## bei ×2 und ohne Aufschlag ergibt das die alten 150, 450, 1050, 2250, 4650.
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

## Kumulative Stufen-Schwellen, die im Intervall (old_points, new_points] liegen
## - die Rollover-Punkte, an denen der Drain kurz innehält. Bis zum Deckel.
func thresholds_crossed(old_points: int, new_points: int) -> Array[int]:
	var crossed: Array[int] = []
	for stage in range(1, max_overcharge_stages() + 1):
		var t := cumulative_threshold(stage)
		if t > new_points:
			break  # Schwellen wachsen monoton - der Rest liegt erst recht darüber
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

## --- Energie (⚡) & Schwarzmarkt -----------------------------------------------
## Geräumte Überladungs-Stufen zahlen kein Geld mehr, sie prägen je eine Energie in
## eine GEDECKELTE Börse; was nicht mehr hineinpasst, fällt zum alten Satz als Geld
## an. GameRun rechnet nur die Aufteilung (energy_split), gebucht wird in der
## Auszahlungs-Zeremonie.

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
## Katalysator-Kassette: die zweite Familie des Sonderbestands, also auch die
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
## Freier Neuwurf: gratis genutzte Neuwürfe dieser Runde (zurück in advance_round).
var free_secret_rerolls_used: int = 0
var secret_stock: Array[Dictionary] = []

## Deckel der Börse: eine Fünfergruppe, plus eine je Powerbank.
func energy_cap() -> int:
	return mini(energy_cap_rows() * ENERGY_ROW, ENERGY_CAP_LIMIT)

func energy_cap_rows() -> int:
	return 1 + storage_rows

## Zusätzliche Fünfergruppen der Börse: Powerbanks des Schwarzmarkts und der Große Speicher.
var storage_rows: int = 0

## So viele Powerbanks passen höchstens in die Börse.
func max_storage_rows() -> int:
	return ENERGY_CAP_LIMIT / ENERGY_ROW - 1

## ⚡-Preis der nächsten Powerbank, nie über dem Deckel (-1 = der Speicher ist voll ausgebaut).
func powerbank_price() -> int:
	if energy_cap() >= ENERGY_CAP_LIMIT:
		return -1
	return POWERBANK_PRICE_BASE + storage_rows

## Aufteilung von stages in Börse und Überlauf - reine Vorschau gegen den
## aktuellen Stand, damit die Zeremonie ihre Kometen vorab planen kann.
## stages sind ÜBERLADUNGS-STUFEN, nicht ⚡: der Doppellader prägt zwei je
## Stufe. Was gebucht wird, zählt add_energy in ⚡.
func energy_split(stages: int) -> Dictionary:
	return _split_energy(maxi(stages, 0) * energy_per_stage())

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

## Preis des nächsten Neuwurfs - immer derselbe. Die Hehlerware drückt ihn NICHT:
## ein Neuwurf ist keine Ware.
func secret_reroll_cost() -> int:
	if circuit_active(Circuit.FREE_REROLL) and free_secret_rerolls_used == 0:
		return 0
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
	if _clause_active(DealClause.BACK_ROOM_CONTACT):
		price -= deal_bonus_factor()  # Hinterzimmer-Kontakt
	if circuit_active(Circuit.FENCE):
		price -= Circuit.FENCE_CUT
	return maxi(1, price)

## Würfelt NUR Platz index neu, auch einen verkauften; false, wenn die Energie nicht reicht.
func reroll_secret_offer(index: int) -> bool:
	if index < 0 or index >= secret_stock.size():
		return false
	var cost := secret_reroll_cost()
	if energy < cost:
		return false
	spend_energy(cost)
	if cost == 0:
		free_secret_rerolls_used += 1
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
			# Jede versiegelte Ware liegt als fertige Kassette im Angebot - sie geht,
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
## starke Gravur-Karte, manchmal eine Katalysator-Kassette.
## EIN Eingang, damit der Wildcard-Platz dieselbe Auswahl bekommt.
func _secret_special_offer() -> Dictionary:
	if randf() < SECRET_PART_CHANCE:
		return _secret_part_offer()
	if randf() < SECRET_CATALYST_CHANCE:
		var card := _secret_catalyst_offer()
		if not card.is_empty():
			return card
	return _secret_engraving_offer()

## Eine Katalysator-Kassette, die nicht schon in der Auslage liegt - zwei gleiche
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

## Der Pool-Block, den Hand k (0-basiert) spielt; -1 = keine. Doppelblock: Block 1 zweimal,
## dann 2, 3, 4 - der letzte ruht.
func hand_block(k: int) -> int:
	var count := block_count()
	if k < 0 or k >= count:
		return -1
	if circuit_active(Circuit.BLOCK_TWICE) and count > 1:
		return maxi(0, k - 1)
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

## Kurzarbeit: so viele Blöcke am Ende des Stapels ruhen diese Runde.
func short_time_blocks() -> int:
	return 1 if _clause_active(DealClause.SHORT_TIME) else 0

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

# --- Die LEITERBAHN: je Akt eine Karte aus 5 × 3 Knoten, jeder zahlt eine SCHALTUNG ----

## Aus = Runde 1-5 hat keine Wahl (nur Tests ohne Karte); new_run spielt immer die Leiterbahn.
var path_enabled: bool = true
## {akt, nodes: [Reihe][Bahn] = {circuit, malus, links: [Bahnen der nächsten Reihe]}}; leer = keine.
var path_map: Dictionary = {}
## Zuletzt genommener Knoten (Reihe, Bahn); Reihe -1 = Start.
var path_at := Vector2i(-1, -1)
## Genommene Bahn je Reihe (-1 = keine).
var path_lanes: Array[int] = [-1, -1, -1, -1, -1]
## Schaltung je Runde des Akts ("" = leer).
var akt_circuits: Array[String] = ["", "", "", "", ""]
## Gelötete Schaltungen, ein Platz je Boss vor dem letzten ("" = leer).
var permanent_circuits: Array[String] = ["", "", "", ""]
## Nach bestandener Boss-Runde: eine Akt-Schaltung wartet aufs Löten.
var solder_pending: bool = false

const PATH_ROWS := 5
const PATH_LANES := 3
## Gewichte der Malus-Stufen 1/2/3 je Bahn: ihre eigene Stufe ist die Regel, die daneben der
## Glücksgriff bzw. der Haken. Schaltung und Vertragsname hängen weiter allein an der Bahn.
const PATH_MALUS_WEIGHTS := [[75, 25, 0], [20, 60, 20], [0, 25, 75]]
## Reihe 4 (Index 3) trägt STATIONEN statt Schaltungen und führt nur geradeaus weiter.
const STATION_ROW := 3

# --- Die STATION der Werkstatt (Plan docs/plan_stationen.md) -----------------------

## Die stehende Station ("" = keine, die Bucht ist zu).
var station := ""
## Die drei Stationen der Reihe 4 dieses Akts, je Bahn eine.
var station_offers: Array[String] = []
## Eine Benutzung je Runde, zurück am Rundenbeginn wie die Prägung.
var station_used_this_round := false

func set_station(station_id: String) -> void:
	if station == station_id:
		return
	station = station_id
	clear_station_options()
	station_changed.emit()

func station_view() -> Dictionary:
	return Station.view(station)

## Darf die Station diese Runde noch auslösen?
func station_ready() -> bool:
	return station != "" and not station_used_this_round

# --- Die HANDLUNGEN der Stationen (Welle 3/4) ----------------------------------------
# Jede Handlung: reine Vorschau station_preview, Buchung station_book (prüft und bucht atomar,
# ungültig = {} und nichts gebucht). Eine Benutzung je Runde; der Wandler zählt beim Würfeln.

const STATION_CHARGE_ENERGY := 2
const STATION_CHARGE_CAP := 3
const STATION_CONVERT_ENERGY := 1
const STATION_COPY_PRICES := {BossStamp.CLASS_KLEIN: 6, BossStamp.CLASS_MITTEL: 12,
	BossStamp.CLASS_GROSS: 20}
## Deckel der Zellen²-Preise (Umpräger, Formfräse).
const STATION_PRICE_CAP := 64
## Seelenschmiede: Energie je Seltenheit der alten Seele (gewöhnlich .. legendär), drei Optionen.
const STATION_SOUL_ENERGY: Array[int] = [1, 2, 3, 4]
const STATION_SOUL_OPTIONS := 3

## Die gewürfelten Optionen des Wandlers (Zellen) und der Stempel, dem sie gelten.
var station_options: Array[Dictionary] = []
var station_option_uid := 0
## Der Pool-Index, dem die Seelen-Optionen der Seelenschmiede gelten (-1 = keiner).
var station_option_die := -1

## Zellen² Geld, gedeckelt.
static func station_square_price(cells: int) -> int:
	return mini(cells * cells, STATION_PRICE_CAP)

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

## Reine Vorschau: {ok, error, money, energy, gain, consumes, result (Pack-Kopie oder null),
## new_shape, options, soul}. uids in Schlitz-Reihenfolge (-1/0 = leer); arg je Station:
## Formfräse {cell: Vector2i, add: bool}, Wandler {option: int}, Seelenschmiede {die, option}.
## Der Entlader bucht nie selbst: seine Vorschau nennt nur die Kosten der gesteckten Stempel.
func station_preview(uids: Array, arg: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "error": "", "money": 0, "energy": 0, "gain": 0,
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
	if out["error"] == "":
		_station_affordable(out)
	out["ok"] = out["error"] == ""
	return out

## Benutzt, Geld, Energie - in dieser Reihenfolge.
func _station_affordable(out: Dictionary) -> void:
	var repick := bool(out.get("repick", false))
	if station == Station.DISCHARGER:
		if not press_allowed():
			out["error"] = "used"
		elif energy < int(out["energy"]):
			out["error"] = "energy"
		return
	if station_used_this_round and not repick:
		out["error"] = "used"
	elif money < int(out["money"]):
		out["error"] = "money"
	elif energy < int(out["energy"]):
		out["error"] = "energy"

func _first(packs: Array[Pack], out: Dictionary) -> Pack:
	var pack: Pack = packs[0] if not packs.is_empty() else null
	if pack == null:
		out["error"] = "empty"
	return pack

func _preview_charge(packs: Array[Pack], out: Dictionary) -> void:
	var pack := _first(packs, out)
	if pack == null:
		return
	out["energy"] = STATION_CHARGE_ENERGY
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
	out["money"] = int(STATION_COPY_PRICES.get(pack.stamp.klass(), 6))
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
	var rolled := station_option_uid == pack.pack_uid and not station_options.is_empty()
	out["options"] = station_options.duplicate() if rolled else []
	out["repick"] = rolled
	if not rolled:
		out["energy"] = STATION_CONVERT_ENERGY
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
	out["money"] = station_square_price(form.stamp.size())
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
		out["money"] = station_square_price(offs.size())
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

## Entlader: jeder Stempel im Schlitz muß entladbar sein; die Energie zahlt das Prägen.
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
	out["energy"] = count * discharge_energy_per_stamp()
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

## Energie je entladenem Stempel samt Überspannung.
func discharge_energy_per_stamp() -> int:
	return PRESS_DISCHARGE_ENERGY + (Circuit.OVERLOAD_ENERGY if circuit_active(Circuit.OVERLOAD) else 0)

## Seelenschmiede: das Ziel ist ein beseelter Würfel; Energie nach seiner Seltenheit.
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
	var rolled := station_option_die == index and not station_options.is_empty()
	out["options"] = station_options.duplicate() if rolled else []
	out["repick"] = rolled
	if not rolled:
		out["energy"] = soulforge_price(die.essence_id)
		if soulforge_candidates(index).is_empty():
			out["error"] = "no_souls"
		return
	var pick := int(arg.get("option", -1))
	if pick < 0 or pick >= station_options.size():
		out["error"] = "pick"
		return
	out["soul"] = {"die": index, "old": die.essence_id, "new": String(station_options[pick]["essence"])}

## Energie der Seelenschmiede für diese Seele (nach Seltenheit).
static func soulforge_price(essence_id: String) -> int:
	var essence := Essence.by_id(essence_id) if Essence.is_valid_id(essence_id) else null
	if essence == null:
		return 0
	return STATION_SOUL_ENERGY[clampi(int(essence.rarity), 0, STATION_SOUL_ENERGY.size() - 1)]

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

## Bucht die Handlung der stehenden Station. {} = ungültig, nichts gebucht. Sonst
## {result: Pack (verändert oder neu, null beim Schredder), consumed: [uid], gain, money, energy,
## options} - result.pack_uid ist der Platz im Lager.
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
	add_money(-int(preview["money"]))
	spend_energy(int(preview["energy"]))
	station_used_this_round = true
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
	station_changed.emit()
	return {"result": result, "consumed": consumed, "gain": gain,
		"money": int(preview["money"]), "energy": int(preview["energy"]), "options": []}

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

## Wandler: erst WÜRFELN (zahlt, zählt als benutzt), dann WÄHLEN (frei).
func _book_convert(uids: Array, arg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var preview := station_preview(uids, arg)
	var packs := _station_packs(uids)
	var pack: Pack = packs[0] if not packs.is_empty() else null
	if pack == null:
		return {}
	var rolled := station_option_uid == pack.pack_uid and not station_options.is_empty()
	if not rolled:
		if not bool(preview["ok"]):
			return {}
		spend_energy(STATION_CONVERT_ENERGY)
		station_used_this_round = true
		station_options = pack.stamp.effect_options(rng)
		station_option_uid = pack.pack_uid
		station_changed.emit()
		return {"result": null, "consumed": [] as Array[int], "gain": 0, "money": 0,
			"energy": STATION_CONVERT_ENERGY, "options": station_options.duplicate()}
	if not bool(preview["ok"]):
		return {}
	var result: Pack = preview["result"]
	_station_replace(result)
	clear_station_options()
	_sort_packs()
	packs_changed.emit()
	station_changed.emit()
	return {"result": result, "consumed": [] as Array[int], "gain": 0, "money": 0, "energy": 0,
		"options": []}

## Seelenschmiede: erst WÜRFELN (zahlt nach Seltenheit, zählt als benutzt), dann WÄHLEN (frei,
## die neue Seele ersetzt die alte). Ergebnis wie station_book, dazu soul {die, old, new}.
func _book_soulforge(arg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var preview := station_preview([], arg)
	if not bool(preview["ok"]):
		return {}
	var index := int(arg.get("die", -1))
	if station_options.is_empty() or station_option_die != index:
		var price := int(preview["energy"])
		spend_energy(price)
		station_used_this_round = true
		station_options.clear()
		for essence_id in soulforge_candidates(index, STATION_SOUL_OPTIONS, rng):
			station_options.append({"essence": essence_id})
		station_option_die = index
		station_changed.emit()
		return {"result": null, "consumed": [] as Array[int], "gain": 0, "money": 0,
			"energy": price, "options": station_options.duplicate(), "soul": {}}
	var soul: Dictionary = preview["soul"]
	var die := owned_pool[index]
	CardStamping.apply_essence(die, String(soul["new"]))
	clear_essence_state(die)
	clear_station_options()
	note_pool_changed()
	station_changed.emit()
	return {"result": null, "consumed": [] as Array[int], "gain": 0, "money": 0, "energy": 0,
		"options": [], "soul": soul}

## Die drei Angebote: die stehende Station immer dabei, die übrigen ohne Zurücklegen, Bahnen gemischt.
func _roll_station_offers(rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array = Station.IDS.duplicate()
	var offers: Array[String] = []
	if station != "" and pool.has(station):
		offers.append(station)
		pool.erase(station)
	while offers.size() < PATH_LANES and not pool.is_empty():
		var picked: Variant = _rng_pick(pool, rng)
		pool.erase(picked)
		offers.append(String(picked))
	for i in range(offers.size() - 1, 0, -1):
		var j := rng.randi_range(0, i) if rng != null else randi_range(0, i)
		var held := offers[i]
		offers[i] = offers[j]
		offers[j] = held
	return offers
## Chance je Seite, daß ein Knoten schräg zum Nachbarn weiterführt.
const PATH_DIAGONAL_CHANCE := 0.5
const PATH_TAKEN := "taken"
const PATH_REACHABLE := "reachable"
const PATH_LOCKED := "locked"
const PATH_AHEAD := "ahead"

## Schaltet die Leiterbahn mitten im Lauf ein: Karte würfeln, die Auslage der Runde räumen.
func enable_path(rng: RandomNumberGenerator = null) -> void:
	path_enabled = true
	roll_path_map(rng)
	roll_route_offers()

func active_circuits() -> Array[String]:
	var out: Array[String] = []
	for circuit_id in akt_circuits + permanent_circuits:
		if circuit_id != "":
			out.append(circuit_id)
	return out

func circuit_active(circuit_id: String) -> bool:
	return akt_circuits.has(circuit_id) or permanent_circuits.has(circuit_id)

## Der Parameter einer aktiven Familien-Schaltung ("" = keine bzw. keine Familie).
func circuit_param(circuit_id: String) -> String:
	return Circuit.param_of(circuit_id) if circuit_active(circuit_id) else ""

## Überschuss hebt den Blind jeder Runde, in der er wirkt.
func circuit_blind_factor() -> float:
	return 1.0 + Circuit.OVERSHOOT_BLIND if circuit_active(Circuit.OVERSHOOT) else 1.0

## Reihe der laufenden Runde im Akt (0..4; 5 = Boss-Runde).
func path_round_row() -> int:
	return (round_number - 1) % GOAL_BLOCK

func _rng_float(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()

func _rng_pick(pool: Array, rng: RandomNumberGenerator) -> Variant:
	if pool.is_empty():
		return null
	var i := rng.randi_range(0, pool.size() - 1) if rng != null else randi_range(0, pool.size() - 1)
	return pool[i]

## Würfelt die Karte des laufenden Akts: Wege, je Knoten eine Schaltung seiner Bahn und ein
## Malus, dessen Stufe um die der Bahn streut. Auf einer Karte liegt jede Schaltung höchstens einmal, gelötete nie,
## höchstens Circuit.MAX_COMBOS_PER_MAP aus den Kombinations-Familien, je Kombination eine.
func roll_path_map(rng: RandomNumberGenerator = null) -> void:
	var used: Array[String] = []
	for circuit_id in permanent_circuits:
		if circuit_id != "":
			used.append(circuit_id)
	# Erst die Stationen: eine Schaltung, die eine Station braucht, liegt nur mit ihr aus.
	station_offers = _roll_station_offers(rng)
	var combo_rows := _plan_combo_rows(used, rng)
	var used_malus: Array[String] = []
	var nodes: Array = []
	for row in PATH_ROWS:
		var line: Array = []
		for lane in PATH_LANES:
			var circuit_id := ""
			var station_id := ""
			if row == STATION_ROW:
				station_id = station_offers[lane] if lane < station_offers.size() else ""
			else:
				circuit_id = _draw_path_circuit(lane, (combo_rows[lane] as Array).has(row), used, rng)
				used.append(circuit_id)
			var malus := _draw_path_malus(lane, used_malus, rng)
			if malus != "":
				used_malus.append(malus)
			line.append({"circuit": circuit_id, "station": station_id, "malus": malus, "links": [] as Array[int]})
		nodes.append(line)
	for row in PATH_ROWS - 1:
		if row == STATION_ROW:
			# Nach der Stations-Reihe verzweigt nichts mehr.
			for lane in PATH_LANES:
				nodes[row][lane]["links"] = [lane] as Array[int]
			continue
		var right: Array[bool] = []
		var left: Array[bool] = []
		for lane in PATH_LANES:
			right.append(lane < PATH_LANES - 1 and _rng_float(rng) < PATH_DIAGONAL_CHANCE)
			left.append(lane > 0 and _rng_float(rng) < PATH_DIAGONAL_CHANCE)
		# Zwei Schrägen zwischen denselben Bahnen kreuzten sich: eine fällt.
		for lane in PATH_LANES - 1:
			if right[lane] and left[lane + 1]:
				if _rng_float(rng) < 0.5:
					right[lane] = false
				else:
					left[lane + 1] = false
		for lane in PATH_LANES:
			var links: Array[int] = [lane]
			if left[lane]:
				links.append(lane - 1)
			if right[lane]:
				links.append(lane + 1)
			links.sort()
			nodes[row][lane]["links"] = links
	path_map = {"akt": block_of_round(round_number), "nodes": nodes}
	path_at = Vector2i(-1, -1)
	path_lanes = [-1, -1, -1, -1, -1] as Array[int]
	circuits_changed.emit()

## Chance, daß ein freier Platz des Kombinations-Budgets wirklich eine Kombination trägt.
const PATH_COMBO_CHANCE := 0.6

## Je Bahn die Reihen, die eine Kombinations-Schaltung tragen: erst so viele, wie feste der
## Klasse fehlen (höchstens das Budget), dann vom Rest zufällig weitere.
func _plan_combo_rows(used: Array[String], rng: RandomNumberGenerator) -> Array:
	var counts: Array[int] = []
	var caps: Array[int] = []
	var budget := Circuit.MAX_COMBOS_PER_MAP
	for lane in PATH_LANES:
		var fixed := 0
		for circuit_id in Circuit.fixed_ids_for_klass(lane):
			if not used.has(circuit_id) and circuit_station_ready(circuit_id):
				fixed += 1
		var keys := {}
		for circuit_id in Circuit.combo_ids_for_klass(lane):
			keys[Circuit.param_of(circuit_id)] = true
		caps.append(mini(PATH_ROWS - 1, keys.size()))
		var need := mini(maxi(0, PATH_ROWS - 1 - fixed), caps[lane])
		counts.append(need)
		budget -= need
	# Fehlen mehr feste, als das Budget deckt, leiht die Bahn feste aus anderen Klassen.
	while budget < 0:
		var most := 0
		for lane in PATH_LANES:
			if counts[lane] > counts[most]:
				most = lane
		counts[most] -= 1
		budget += 1
	for i in budget:
		if _rng_float(rng) >= PATH_COMBO_CHANCE:
			continue
		var open: Array = []
		for lane in PATH_LANES:
			if counts[lane] < caps[lane]:
				open.append(lane)
		var picked: Variant = _rng_pick(open, rng)
		if picked != null:
			counts[int(picked)] += 1
	var out: Array = []
	for lane in PATH_LANES:
		var rows: Array = range(PATH_ROWS)
		rows.erase(STATION_ROW)
		var chosen: Array = []
		for i in counts[lane]:
			var row: Variant = _rng_pick(rows, rng)
			rows.erase(row)
			chosen.append(row)
		out.append(chosen)
	return out

## Eine Schaltung der Klasse, die weder auf der Karte noch gelötet ist - eine Kombination,
## wenn der Platz eine trägt (nie eine zweite derselben Kombination), sonst eine feste. Läuft
## die Klasse leer, aus jeder Klasse; "" = alles vergeben.
func _draw_path_circuit(klass: int, combo: bool, used: Array[String], rng: RandomNumberGenerator) -> String:
	var used_keys := {}
	for circuit_id in used:
		if Circuit.is_combo(circuit_id):
			used_keys[Circuit.param_of(circuit_id)] = true
	var sources: Array = []
	if combo:
		sources = [Circuit.combo_ids_for_klass(klass), _all_klass_ids(true), _all_klass_ids(false)]
	else:
		sources = [Circuit.fixed_ids_for_klass(klass), _all_klass_ids(false), _all_klass_ids(true)]
	for source: Array in sources:
		var pool: Array = []
		for circuit_id: String in source:
			if used.has(circuit_id) or (Circuit.is_combo(circuit_id) and used_keys.has(Circuit.param_of(circuit_id))):
				continue
			if not circuit_station_ready(circuit_id):
				continue
			pool.append(circuit_id)
		var picked: Variant = _rng_pick(pool, rng)
		if picked != null:
			return String(picked)
	return ""

## Liegt die Station, die diese Schaltung braucht, im Akt (stehend oder angeboten)?
func circuit_station_ready(circuit_id: String) -> bool:
	var need := Circuit.needed_station(circuit_id)
	return need == "" or station == need or station_offers.has(need)

func _all_klass_ids(combo: bool) -> Array[String]:
	var out: Array[String] = []
	for k in Circuit.KLASSES:
		out.append_array(Circuit.combo_ids_for_klass(k) if combo else Circuit.fixed_ids_for_klass(k))
	return out

## Ein Malus der Stufe, möglichst keiner, der schon auf der Karte liegt.
## Stärke eines Malus 1..3 nach seiner Stufe, 0 ohne Malus.
static func malus_level_of(clause_id: String) -> int:
	var clause := DealClause.find(clause_id) if clause_id != "" else null
	return OFFER_TIERS.find(clause.tier) + 1 if clause != null else 0

## Ein Malus für einen Knoten der Bahn: erst die Stufe nach PATH_MALUS_WEIGHTS, dann die
## Klausel. Eine leergezogene Stufe fällt aus der Wahl, statt sich zu wiederholen.
func _draw_path_malus(lane: int, used: Array[String], rng: RandomNumberGenerator) -> String:
	var pools: Array = []
	var weights: Array[float] = []
	var total := 0.0
	for i in OFFER_TIERS.size():
		var pool: Array = []
		if int(PATH_MALUS_WEIGHTS[lane][i]) > 0:
			for clause_id in DealClause.ids_for(OFFER_TIERS[i]):
				if not used.has(clause_id) and not _quota_blocked(clause_id) and _clause_offerable(clause_id):
					pool.append(clause_id)
		pools.append(pool)
		weights.append(0.0 if pool.is_empty() else float(PATH_MALUS_WEIGHTS[lane][i]))
		total += weights[i]
	var pick: Array = DealClause.ids_for(OFFER_TIERS[lane])
	var roll := _rng_float(rng) * total
	for i in weights.size():
		if weights[i] <= 0.0:
			continue
		pick = pools[i]
		roll -= weights[i]
		if roll < 0.0:
			break
	var picked: Variant = _rng_pick(pick, rng)
	return String(picked) if picked != null else ""

## Ein Knoten der laufenden Runde ist offen: der Schalter steht, Runde 1-5, noch nichts genommen.
func path_pending() -> bool:
	if not path_enabled or path_map.is_empty() or is_boss_round():
		return false
	return path_at.x < path_round_row()

## Bahnen der nächsten Reihe, die von path_at aus erreichbar sind.
func path_reachable() -> Array[int]:
	var out: Array[int] = []
	if path_map.is_empty():
		return out
	if path_at.x < 0:
		for lane in PATH_LANES:
			out.append(lane)
		return out
	if path_at.x >= PATH_ROWS - 1:
		return out
	out.assign(path_map["nodes"][path_at.x][path_at.y]["links"])
	return out

func path_node(row: int, lane: int) -> Dictionary:
	if path_map.is_empty() or row < 0 or row >= PATH_ROWS or lane < 0 or lane >= PATH_LANES:
		return {}
	return path_map["nodes"][row][lane]

## Nimmt den Knoten lane der laufenden Runde: Malus unterschreiben, Schaltung in ihren Platz.
## Ungültig = nichts gebucht.
func take_path(lane: int) -> bool:
	if not path_pending():
		return false
	var row := path_round_row()
	if row != path_at.x + 1 or not path_reachable().has(lane):
		return false
	var node := path_node(row, lane)
	path_at = Vector2i(row, lane)
	path_lanes[row] = lane
	akt_circuits[row] = String(node["circuit"])
	if row == STATION_ROW and String(node.get("station", "")) != "":
		set_station(String(node["station"]))
	block_log[round_number] = {"tier": int(OFFER_TIERS[lane])}
	var malus: Array[String] = []
	if String(node["malus"]) != "":
		malus.append(String(node["malus"]))
	sign_clauses(malus)
	circuits_changed.emit()
	return true

## Der Blind der Runde von Knoten (row, lane): Kurve, Malus der Runde, Schaltungen samt
## der des Knotens - dieselbe Rechnung wie die Wirkung, ohne Buchung.
func blind_after_path(row: int, lane: int, with_malus := true) -> int:
	var node := path_node(row, lane)
	if node.is_empty():
		return effective_goal()
	var r := block_of_round(round_number) * GOAL_BLOCK + 1 + row
	var base := floor_to_blind(blind_value) if r == round_number else projected_blind(r)
	var factor := round_blind_factor(String(node["malus"]), deal_bonus_factor()) if with_malus else 1.0
	if circuit_active(Circuit.OVERSHOOT) or String(node["circuit"]) == Circuit.OVERSHOOT:
		factor *= 1.0 + Circuit.OVERSHOOT_BLIND
	return roundi(base * factor * _round_goal_factor_reprieve())

## Vorher und nachher eines offenen Knotens als reine Zahlen, nur wo es ehrliche gibt: combo
## [Basis, Mult, Basis, Mult] wie am Chip; der Malus nur für die laufende Runde - blind, stage
## (Schwelle der zweiten Überladungs-Stufe), money, energy als [vorher, nachher], charm = Name.
func path_calc(row: int, lane: int) -> Dictionary:
	var out := {}
	var node := path_node(row, lane)
	if node.is_empty() or path_lanes[row] >= 0:
		return out
	var circuit_id := String(node["circuit"])
	if Circuit.is_combo(circuit_id):
		var key := Circuit.param_of(circuit_id)
		var now := ComboPartEffects.display_values(scoring_parts(), key) + combo_bonus_of(key)
		var add := Vector2i(0, Circuit.combo_mult_amount(key)) \
			if Circuit.family_of(circuit_id) == Circuit.COMBO_MULT else Vector2i(Circuit.combo_base_amount(key), 0)
		out["combo"] = [now.x, now.y, now.x + add.x, now.y + add.y]
	if row != path_round_row():
		return out
	var clause_id := String(node["malus"])
	if BLIND_RAISE.has(clause_id):
		out["blind"] = [blind_after_path(row, lane, false), blind_after_path(row, lane)]
	match clause_id:
		DealClause.MAINS_HUM, DealClause.FUSE_FAILURE:
			var goal := blind_after_path(row, lane)
			var scale := FUSE_FAILURE_SCALE if clause_id == DealClause.FUSE_FAILURE else MAINS_HUM_SCALE
			out["stage"] = [goal + roundi(goal * 2.0), goal + roundi(goal * scale)]
		DealClause.SEIZURE:
			out["money"] = [money, money - money / 2]
		DealClause.DISCHARGE:
			out["energy"] = [energy, maxi(0, energy - DISCHARGE_ENERGY)]
		DealClause.FORCED_AUCTION:
			if auction_charm_index() >= 0:
				out["charm"] = owned_charms[auction_charm_index()].display_name
	return out

## Alle Knoten, die von path_at aus noch zu erreichen sind: {Vector2i(Reihe, Bahn): true}.
func _path_open_set() -> Dictionary:
	var open := {}
	var frontier: Array[int] = path_reachable()
	var row := path_at.x + 1
	while row < PATH_ROWS and not frontier.is_empty():
		var next: Array[int] = []
		for lane in frontier:
			open[Vector2i(row, lane)] = true
			for link: int in path_node(row, lane)["links"]:
				if not next.has(link):
					next.append(link)
		frontier = next
		row += 1
	return open

## Die Schaltung, die der Knoten der laufenden Runde gebracht hat ({} = keine, auch Boss-Runde).
func round_circuit_view() -> Dictionary:
	var row := path_round_row()
	if row < 0 or row >= akt_circuits.size() or path_lanes[row] < 0:
		return {}
	return circuit_view(akt_circuits[row])

func circuit_view(circuit_id: String) -> Dictionary:
	var c := Circuit.by_id(circuit_id)
	if c == null:
		return {}
	return {"id": c.id, "name": c.display_name, "short": c.short_name(), "text": c.text, "kind": c.kind, "glyph": c.glyph,
		"klass": c.klass, "param": c.param}

## Die Karte fertig für die Ansicht: je Knoten Schaltung, Malus, Wege, Blind danach samt
## Ampel und Zustand (genommen/erreichbar/gesperrt/kommend).
func path_view_state() -> Dictionary:
	var typical := typical_score()
	var open := _path_open_set()
	var pending := path_pending()
	var next_row := path_at.x + 1
	var rows: Array = []
	if not path_map.is_empty():
		for row in PATH_ROWS:
			var line: Array[Dictionary] = []
			for lane in PATH_LANES:
				var node := path_node(row, lane)
				var state := PATH_LOCKED
				if path_lanes[row] == lane:
					state = PATH_TAKEN
				elif open.has(Vector2i(row, lane)):
					state = PATH_REACHABLE if row == next_row and pending else PATH_AHEAD
				var blind := blind_after_path(row, lane)
				var malus: Array = []
				if String(node["malus"]) != "":
					malus.append(String(node["malus"]))
				line.append({"row": row, "lane": lane, "tier": int(OFFER_TIERS[lane]),
					"circuit": circuit_view(String(node["circuit"])),
					"station": Station.view(String(node.get("station", ""))),
					"current_station": String(node.get("station", "")) != "" and String(node.get("station", "")) == station,
					"malus": _clause_views(malus, 1), "malus_level": malus_level_of(String(node["malus"])),
					"calc": path_calc(row, lane),
					"links": (node["links"] as Array).duplicate(),
					"blind_after": blind, "typical": typical, "margin": margin_of(typical, blind),
					"state": state})
			rows.append(line)
	# Gespielte Reihen nennen den Blind, gegen den sie liefen (-1 = noch offen).
	var played: Array[int] = []
	var first := block_of_round(round_number) * GOAL_BLOCK + 1
	for row in PATH_ROWS:
		var n := first + row
		played.append(blind_history[n - 1] if n < round_number and n - 1 < blind_history.size() else -1)
	return {"akt": block_of_round(round_number) + 1, "round": round_number, "row": path_round_row(),
		"pending": pending, "at": path_at, "rows": rows, "boss": is_boss_round(), "played": played,
		"station": station_view()}

## Das Schaltfeld als reine Werte: R-Plätze des Akts und B-Plätze der Gelöteten.
func circuit_board_state() -> Dictionary:
	var akt: Array[Dictionary] = []
	for circuit_id in akt_circuits:
		akt.append(circuit_view(circuit_id))
	var permanent: Array[Dictionary] = []
	for circuit_id in permanent_circuits:
		permanent.append(circuit_view(circuit_id))
	return {"akt": akt, "permanent": permanent, "solder_pending": solder_pending}

## Reihen des Akts, deren Schaltung gelötet werden darf (nicht leer, nicht schon gelötet).
func solder_candidates() -> Array[int]:
	var out: Array[int] = []
	for row in akt_circuits.size():
		var circuit_id := akt_circuits[row]
		if circuit_id != "" and not permanent_circuits.has(circuit_id):
			out.append(row)
	return out

## Lötet die Akt-Schaltung der Reihe row in den nächsten freien B-Platz; die übrigen verfallen.
func solder(row: int) -> bool:
	if not solder_pending or not solder_candidates().has(row):
		return false
	var slot := permanent_circuits.find("")
	if slot < 0:
		return false
	permanent_circuits[slot] = akt_circuits[row]
	solder_pending = false
	_end_akt_circuits()
	circuits_changed.emit()
	return true

## Der Akt ist vorbei: seine Schaltungen verfallen, eine offene Löt-Wahl mit ihnen.
func _end_akt_circuits() -> void:
	var had := solder_pending or akt_circuits.count("") < akt_circuits.size()
	akt_circuits = ["", "", "", "", ""] as Array[String]
	solder_pending = false
	if had:
		circuits_changed.emit()
