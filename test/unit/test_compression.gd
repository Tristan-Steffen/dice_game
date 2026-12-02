extends GutTest
## DIE VERDICHTUNG an GameRun: die KARTEN-PRESSE des Labors presst 2 bis 6 Karten zu
## EINER. Die Rechnung selbst steht in test_series_resolver; hier steht die BUCHUNG -
## was sie annimmt, was sie verweigert und was danach im Magazin liegt.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.stress_tests_passed = 1
	run.open_labor(_rng(1))
	run.labor_station = Labor.KARTEN
	run.luck_die.faces = [6, 6, 6, 6, 6, 6] as Array[int]
	run.energy = 5

func _rng(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng

## Eine Kassette mit GENAU diesem Netz - ein gewürfeltes taugt für keinen Test.
func _card(cells: Dictionary) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp_net = StampNet.empty_net()
	for face: int in cells:
		pack.stamp_net[face] = cells[face]
	return run.grant_pack(pack)

func _uids(packs: Array) -> Array:
	var uids: Array = []
	for pack: Pack in packs:
		uids.append(pack.pack_uid)
	return uids

func _press(packs: Array) -> Pack:
	assert_true(run.start_labor_job({"packs": _uids(packs)}, _rng(1)), "die Presse startet")
	var out := run.collect_labor(_rng(1))
	var cards: Array = out.get("cards", [])
	return cards[0] if cards.size() == 1 else null

# --- Die VERDICHTETE Karte ----------------------------------------------------------

func test_eine_verdichtete_karte_ist_groessenlos_und_sonderbestand() -> void:
	var net := StampNet.empty_net()
	net[0] = StampNet.compound_cell(4, 9)
	var card := Pack.compressed_card(net)
	assert_eq(card.display_name, Pack.COMPRESSED_NAME)
	assert_true(card.is_compressed())
	assert_false(Pack.tierable(card), "sie traegt keine Groesse")
	assert_false(card.is_catalyst())
	assert_false(card.is_multiplier(), "auch mit Faktor ist sie kein Multiplikator-Netz")
	assert_eq(Pack.shelf_of(card), Pack.SHELF_SPECIAL, "ihr Inhalt stammt aus mehreren Sorten")

func test_eine_gewoehnliche_karte_ist_nicht_verdichtet() -> void:
	assert_false(Pack.number_pack(_rng(1)).is_compressed())

# --- Die BUCHUNG ------------------------------------------------------------------

## Der Fall des Spielers: x4, +5 und +4 werden EINE Karte mit 4x+9.
func test_die_presse_macht_aus_drei_karten_eine() -> void:
	var fuel := [_card({0: StampNet.factor_cell(4)}), _card({0: StampNet.value_cell(5)}),
		_card({0: StampNet.value_cell(4)})]
	var merged := _press(fuel)
	assert_not_null(merged, "EINE Karte kommt heraus")
	assert_eq(StampNet.compound_glyph(StampNet.cell_at(merged.stamp_net, 0)), "4x+9")
	assert_true(merged.is_compressed())
	assert_eq(run.owned_packs.size(), 1, "aus drei Karten wurde eine")
	assert_true(run.owned_packs.has(merged))
	assert_gt(merged.pack_uid, 0, "mit Magazin-Identitaet")
	for pack: Pack in fuel:
		assert_null(run.pack_by_uid(pack.pack_uid), "das Futter ist fort")

func test_die_karten_sind_waehrend_des_auftrags_fort() -> void:
	run.luck_die.faces = [3, 3, 3, 3, 3, 3] as Array[int]
	var fuel := [_card({0: StampNet.value_cell(3)}), _card({1: StampNet.value_cell(2)})]
	assert_true(run.start_labor_job({"packs": _uids(fuel)}, _rng(1)))
	assert_eq(run.owned_packs.size(), 0)
	assert_eq(run.labor_packs().size(), 2)
	var shown: Array = run.labor_state()["merged_net"]
	assert_eq(int(StampNet.cell_at(shown, 0)["value"]), 3, "das Ergebnis steht schon fest")
	assert_eq(run.collect_labor(_rng(1)), {}, "vor der Zeit gibt es nichts")

func test_die_reihenfolge_ist_gleichgueltig() -> void:
	var a := [_card({0: StampNet.factor_cell(2)}), _card({0: StampNet.value_cell(5)})]
	var first: Array = run.labor_merge_preview(_uids(a))["net"]
	a.reverse()
	assert_eq(run.labor_merge_preview(_uids(a))["net"], first)

# --- Was die Presse verweigert -------------------------------------------------------

func test_eine_karte_allein_wird_nicht_gepresst() -> void:
	var one := [_card({0: StampNet.value_cell(3)})]
	assert_false(run.labor_inputs_valid({"packs": _uids(one)}))
	assert_eq(run.labor_merge_preview(_uids(one)), {})

func test_eine_karte_ohne_netz_ist_kein_futter() -> void:
	var empty := _card({})
	assert_eq(GameRun.labor_card_blocker(empty), "empty")
	assert_false(run.labor_inputs_valid({"packs": _uids([empty, _card({0: StampNet.value_cell(1)})])}))

## Operatoren und Pointer schreiben auf FREMDE Seiten - auf EINER Karte wuerde die
## Seitennummer zur versteckten Rechenreihenfolge.
func test_ein_operator_sperrt() -> void:
	var op := run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	assert_eq(GameRun.labor_card_blocker(op), "operator")
	var fuel := [_card({0: StampNet.value_cell(3)}), op]
	assert_false(run.start_labor_job({"packs": _uids(fuel)}, _rng(1)))
	assert_eq(run.owned_packs.size(), 2, "nichts verbraucht")

func test_ein_pointer_sperrt() -> void:
	var pointer := _card({0: StampNet.pointer_cell(1)})
	assert_eq(GameRun.labor_card_blocker(pointer), "pointer")
	assert_false(run.labor_inputs_valid({"packs": _uids([_card({0: StampNet.value_cell(3)}), pointer])}))

func test_ein_katalysator_sperrt() -> void:
	var catalyst := run.grant_pack(Pack.catalyst(Pack.CATALYST_PROPELLANT))
	assert_eq(GameRun.labor_card_blocker(catalyst), "catalyst")
	assert_false(run.labor_inputs_valid({"packs": _uids([_card({0: StampNet.value_cell(3)}), catalyst])}))

## KEINE unendliche Karte: eine verdichtete Karte taugt nicht als Futter einer zweiten
## Pressung. Prägen auf einen WUERFEL darf sie weiterhin.
func test_eine_verdichtete_karte_ist_kein_futter() -> void:
	var merged := _press([_card({0: StampNet.value_cell(3)}), _card({1: StampNet.value_cell(2)})])
	run.labor_station = Labor.KARTEN
	assert_eq(GameRun.labor_card_blocker(merged), "compressed")
	assert_false(run.labor_inputs_valid({"packs": _uids([merged, _card({1: StampNet.value_cell(4)})])}))

# --- Die VORSCHAU ist dieselbe Rechnung ------------------------------------------

func test_die_vorschau_mutiert_nichts() -> void:
	var fuel := [_card({0: StampNet.value_cell(3)}), _card({0: StampNet.value_cell(4)})]
	var preview := run.labor_merge_preview(_uids(fuel))
	assert_eq(int(StampNet.cell_at(preview["net"], 0)["value"]), 7, "sie rechnet")
	assert_eq(int(preview["cards"]), 2)
	assert_eq(run.owned_packs.size(), 2, "und verbraucht nichts")

func test_die_vorschau_nennt_was_verpufft() -> void:
	var fuel := [_card({0: StampNet.material_cell(DieMaterial.RUBY)}),
		_card({0: StampNet.material_cell(DieMaterial.GOLD)})]
	var preview := run.labor_merge_preview(_uids(fuel))
	assert_eq(preview["fizzled"].size(), 1, "eine Seite traegt EIN Material")
	assert_eq(String(preview["fizzled"][0]["reason"]), SeriesResolver.FIZZLE_CROWDED)

# --- Der ROHLING ist fort ----------------------------------------------------------

func test_der_schwarzmarkt_fuehrt_keine_verdichtete_karte() -> void:
	for i in 60:
		var fresh := GameRun.new_run()
		for offer in fresh.secret_stock:
			var item: Variant = offer[GameRun.OFFER_ITEM]
			if item is Pack:
				assert_false((item as Pack).is_compressed())
