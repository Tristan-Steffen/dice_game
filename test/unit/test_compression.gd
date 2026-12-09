extends GutTest
## DIE VERDICHTETE KARTE als Datensatz. Die Rechnung steht in test_series_resolver; seit dem
## Ausbau des Labors (2026-12-08) erzeugt nichts im Spiel mehr eine solche Karte.

func _rng(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng

func test_eine_verdichtete_karte_ist_groessenlos_und_sonderbestand() -> void:
	var net := StampNet.empty_net()
	net[0] = StampNet.compound_cell(4, 9)
	var card := Pack.compressed_card(net)
	assert_eq(card.display_name, Pack.COMPRESSED_NAME)
	assert_true(card.is_compressed())
	assert_false(Pack.tierable(card), "sie traegt keine Groesse")
	assert_false(card.is_catalyst())
	assert_eq(Pack.shelf_of(card), Pack.SHELF_SPECIAL, "ihr Inhalt stammt aus mehreren Sorten")

func test_eine_gewoehnliche_karte_ist_nicht_verdichtet() -> void:
	assert_false(Pack.number_pack(_rng(1)).is_compressed())

func test_der_schwarzmarkt_fuehrt_keine_verdichtete_karte() -> void:
	for i in 60:
		var fresh := GameRun.new_run()
		for offer in fresh.secret_stock:
			var item: Variant = offer[GameRun.OFFER_ITEM]
			if item is Pack:
				assert_false((item as Pack).is_compressed())
