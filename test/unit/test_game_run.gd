extends GutTest
## Tier-1-Tests des GameRun (siehe scripts/game_run.gd): der persistente
## Run-Zustand (Geld, Pool, Charms, Gravuren, Rundenfortschritt) als reine
## Daten-Klasse - komplett ohne Szene testbar. Shop und Gravur-Station mutieren
## den Zustand ausschließlich über diese Methoden; die HUD hört auf die Signale.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	# Die Auslage aus new_run stört die Deal-Tests nicht, aber unterschrieben
	# ist noch nichts - der Lauf startet ohne Wirkungen.
	run.active_deals.clear()

# --- Startzustand -------------------------------------------------------------

func test_new_run_starts_empty_handed():
	assert_eq(run.money, 0)
	assert_eq(run.round_number, 1)
	assert_eq(run.round_goal, GameRun.BASE_GOAL)
	assert_eq(run.owned_charms.size(), 0)
	assert_eq(run.owned_packs.size(), 0)

func test_new_run_fills_pool_with_standard_dice():
	assert_eq(run.owned_pool.size(), GameRun.POOL_SIZE)
	for def in run.owned_pool:
		assert_eq(def.style_id, "normal")

func test_pool_entries_are_independent_instances():
	# Eine Ätzung auf Würfel 0 darf Würfel 1 nie mitverändern (siehe
	# DieDefinition-Klassenkommentar zum Resource-Teilen).
	run.owned_pool[0].faces[0] = 6
	assert_eq(run.owned_pool[1].faces[0], 1, "Nachbar-Würfel bleibt unberührt")

# --- Geld ----------------------------------------------------------------------

func test_add_money_accumulates_and_emits():
	watch_signals(run)
	run.add_money(5)
	run.add_money(3)
	assert_eq(run.money, 8)
	assert_signal_emit_count(run, "money_changed", 2)

# --- Ein Würfel nimmt einen Pool-Platz ein --------------------------------------
## EIN Weg für JEDEN Würfel: er wird hinterlegt (stash_die) und erst der Tausch am
## Vorrat gibt ihm einen Platz. Auch der Automaten-Gewinn geht ihn - still in den
## Pool schreibt seit 2026-08-31 niemand mehr.

## Gewinnt einen Würfel am Automaten.
func _win_die(def: DieDefinition) -> void:
	var prize := SlotPrize.new()
	prize.kind = SlotPrize.Kind.DIE
	prize.die = def
	run.book_slot_prize(prize)

func test_a_won_die_waits_in_the_out_tray():
	_win_die(DieDefinition.fixed(6, "Immer 6"))
	assert_eq(run.pending_dice.size(), 1, "er liegt im Ausgabefach")
	assert_eq(run.pending_dice[0].style_id, "fixed_6")
	assert_eq(_count_style("fixed_6"), 0, "und NICHTS im Vorrat wurde still überschrieben")

func test_a_won_die_stores_an_independent_copy():
	var template := DieDefinition.fixed(6, "Immer 6")
	_win_die(template)
	run.pending_dice[0].faces[0] = 1  # spätere Aufwertung des gewonnenen Würfels
	assert_eq(template.faces[0], 6, "die Vorlage des Gewinns bleibt unverändert")

## --- Ein Weg für alle Würfel-Anzeigen: pool_changed --------------------------
## Die Instanz wird NIE getauscht (become) - wer sie hält (Rundendeck, Trays,
## Raster, Dossier), zeigt den neuen Würfel sofort; das Signal löst nur das
## Neuzeichnen aus.

func test_the_exchange_overwrites_the_instance_in_place():
	var kept := run.owned_pool.duplicate()
	_win_die(DieDefinition.fixed(6, "Immer 6"))
	assert_true(run.exchange_pending_die(0, 4))
	for i in GameRun.POOL_SIZE:
		assert_same(run.owned_pool[i], kept[i], "kein Instanz-Tausch im Pool")
	assert_eq(kept[4].style_id, "fixed_6", "der gehaltene Würfel IST der gewonnene")

func test_a_won_die_emits_pending_dice_changed():
	watch_signals(run)
	_win_die(DieDefinition.fixed(6, "Immer 6"))
	assert_signal_emit_count(run, "pending_dice_changed", 1)
	assert_signal_emit_count(run, "pool_changed", 0)

func test_the_exchange_emits_pool_changed():
	run.stash_die(DieDefinition.fixed(3, "Drei"), 0)
	watch_signals(run)
	assert_true(run.exchange_pending_die(0, 4))
	assert_eq(run.owned_pool[4].style_id, "fixed_3")
	assert_signal_emit_count(run, "pool_changed", 1)

func test_note_pool_changed_reports_outside_mutations():
	# Gravur-Station und Nehmen-Effekte mutieren die Instanz direkt und melden
	# es hierüber - sonst zeigten Trays und Grube alte Augen.
	watch_signals(run)
	run.owned_pool[0].faces[0] = 9
	run.note_pool_changed()
	assert_signal_emit_count(run, "pool_changed", 1)

func test_midas_glove_reports_the_pool_change():
	run.owned_charms.append(Charm.midas_glove())
	var defs: Array[DieDefinition] = []
	var faces: Array[int] = []
	var participating: Array[int] = []
	for i in 6:
		defs.append(run.owned_pool[i])
		faces.append(0)
		participating.append(i)
	watch_signals(run)
	assert_eq(run.apply_midas_glove(defs, faces, participating).size(), 6)
	assert_signal_emit_count(run, "pool_changed", 1)

# --- Charms ---------------------------------------------------------------------

func test_purchase_charm_grants_deducts_and_emits():
	watch_signals(run)
	run.money = 30
	run.purchase_charm(Charm.rabbits_foot(), 25)
	assert_eq(run.money, 5)
	assert_eq(run.owned_charms.size(), 1)
	assert_signal_emitted(run, "charms_changed")

## --- Harte Obergrenze der Charm-Plätze (keine Warteschlange) --------------------

func _fill_charm_dock() -> void:
	for i in GameRun.START_PROJECTORS:
		run.owned_charms.append(Charm.rabbits_foot())

func test_charms_full_reports_the_capacity():
	assert_false(run.charms_full())
	_fill_charm_dock()
	assert_true(run.charms_full())
	assert_eq(run.owned_charms.size(), CharmRowView.SPOT_COUNT, "Plätze am Tisch = Obergrenze")

func test_purchase_charm_at_capacity_costs_nothing_and_grants_nothing():
	_fill_charm_dock()
	watch_signals(run)
	run.money = 30
	assert_false(run.purchase_charm(Charm.horseshoe(), 25))
	assert_eq(run.money, 30, "kein Abzug für einen Charm, der nicht einzieht")
	assert_eq(run.owned_charms.size(), GameRun.START_PROJECTORS, "keine unsichtbare Warteschlange")
	assert_signal_not_emitted(run, "charms_changed")

func test_selling_frees_a_slot_again():
	_fill_charm_dock()
	run.sell_charm(0)
	assert_false(run.charms_full())
	run.money = 30
	assert_true(run.purchase_charm(Charm.horseshoe(), 25))
	assert_eq(run.owned_charms.size(), GameRun.START_PROJECTORS)

func test_secret_market_charm_slot_is_barred_at_capacity():
	# Der Schwarzmarkt geht denselben Weg: voller Dock, keine Energie abgebucht.
	run.energy = GameRun.SECRET_CHARM_PRICE
	run.secret_stock.clear()
	run.secret_stock.append({
		GameRun.OFFER_KIND: GameRun.KIND_CHARM,
		GameRun.OFFER_ITEM: Charm.horseshoe(),
		GameRun.OFFER_PRICE: GameRun.SECRET_CHARM_PRICE,
		GameRun.OFFER_SOLD: false,
	})
	_fill_charm_dock()
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.energy, GameRun.SECRET_CHARM_PRICE, "kein Abzug")
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]), "der Platz bleibt liegen")

func test_charm_ids_lists_owned_ids_in_order():
	run.owned_charms.append(Charm.rabbits_foot())
	run.owned_charms.append(Charm.horseshoe())
	assert_eq(run.charm_ids(), [Charm.RABBITS_FOOT, Charm.HORSESHOE] as Array[String])

# --- Charms umsortieren (Drag-and-Drop auf dem Tisch, siehe scene_root) ----------

func _own_three_charms() -> void:
	run.owned_charms.append(Charm.rabbits_foot())
	run.owned_charms.append(Charm.horseshoe())
	run.owned_charms.append(Charm.magic_card())

func test_move_charm_reorders_and_emits():
	_own_three_charms()
	watch_signals(run)
	run.move_charm(0, 2)
	assert_eq(run.owned_charm_ids(), [Charm.HORSESHOE, Charm.MAGIC_CARD, Charm.RABBITS_FOOT] as Array[String])
	assert_signal_emitted(run, "charms_changed")

func test_move_charm_backwards_shifts_neighbors_up():
	_own_three_charms()
	run.move_charm(2, 0)
	assert_eq(run.owned_charm_ids(), [Charm.MAGIC_CARD, Charm.RABBITS_FOOT, Charm.HORSESHOE] as Array[String])

func test_move_charm_ignores_invalid_or_same_indices():
	_own_three_charms()
	watch_signals(run)
	run.move_charm(1, 1)
	run.move_charm(-1, 2)
	run.move_charm(0, 3)
	assert_eq(run.owned_charm_ids(), [Charm.RABBITS_FOOT, Charm.HORSESHOE, Charm.MAGIC_CARD] as Array[String])
	assert_signal_not_emitted(run, "charms_changed")

func test_move_charm_changes_totem_neighbor_resolution():
	# Die Reihenfolge ist spielrelevant: das Papagei-Totem kopiert seinen LINKEN
	# Nachbarn (siehe charm_ids) - nach dem Umsortieren also einen anderen Charm.
	run.owned_charms.append(Charm.rabbits_foot())
	run.owned_charms.append(Charm.horseshoe())
	run.owned_charms.append(Charm.parrot_totem())
	assert_eq(run.charm_ids(), [Charm.RABBITS_FOOT, Charm.HORSESHOE, Charm.HORSESHOE] as Array[String])
	run.move_charm(2, 1)
	assert_eq(run.charm_ids(), [Charm.RABBITS_FOOT, Charm.RABBITS_FOOT, Charm.HORSESHOE] as Array[String])

func test_sell_charm_removes_credits_and_emits():
	_own_three_charms()
	watch_signals(run)
	run.money = 10
	var value: int = run.owned_charms[1].price / 2
	run.sell_charm(1)
	assert_eq(run.owned_charm_ids(), [Charm.RABBITS_FOOT, Charm.MAGIC_CARD] as Array[String])
	assert_eq(run.money, 10 + value, "der halbe Ladenpreis gutgeschrieben")
	assert_signal_emitted(run, "charms_changed")

func test_sell_charm_ignores_invalid_index():
	_own_three_charms()
	watch_signals(run)
	run.sell_charm(-1)
	run.sell_charm(3)
	assert_eq(run.owned_charms.size(), 3)
	assert_signal_not_emitted(run, "charms_changed")

func test_charm_sell_value_reads_the_charm_base():
	run.owned_charms.append(Charm.rabbits_foot())
	run.owned_charms[0].sell_value = 8
	assert_eq(run.charm_sell_value(0), 8)
	assert_eq(run.charm_sell_value(1), 0, "leerer Platz ist wertlos")

# --- Eine Aufwertung existiert nur versiegelt oder angewendet ---------------------

func test_a_material_find_lands_as_a_sealed_pack():
	run.grant_material_pack(DieMaterial.by_id(DieMaterial.GOLD))
	assert_eq(run.owned_packs.size(), 1)
	assert_eq(run.owned_packs[0].type, Pack.TYPE_MATERIAL)
	assert_eq(run.owned_packs[0].fixed_engraving.id, DieMaterial.GOLD)
	assert_eq(run.owned_packs[0].price, 0)

func test_granting_an_engraving_pack_ignores_nothing():
	run.grant_engraving_pack(null)
	assert_eq(run.owned_packs.size(), 0)

func test_new_run_starts_with_empty_sockets():
	var fresh := GameRun.new_run()
	assert_eq(ComboPartEffects.part_count(fresh.parts_of(DiceScoring.FULL_HOUSE)), 0)
	assert_eq(fresh.free_socket_count(), DiceScoring.HAND_PRIORITY.size() * GameRun.SOCKETS_PER_COMBO)

## Steckt n Widerstände direkt in einen Chip (Testhilfe).
func _fill(key: String, n: int) -> void:
	var sockets: Array = []
	for i in n:
		sockets.append(ComboPart.resistor())
	run.combo_parts[key] = sockets

# --- Stresstest-Belohnung: EIN beseelter Würfel ins Ausgabefach -------------------

func test_stress_reward_books_a_souled_die_into_the_tray():
	watch_signals(run)
	var die := run.grant_stress_reward()[0]
	assert_not_null(die, "der Stresstest zahlt einen Würfel")
	assert_eq(run.pending_dice.size(), 1, "er liegt im Ausgabefach")
	assert_eq(run.pending_dice[0], die, "gemeldet wird genau das hinterlegte Exemplar")
	assert_ne(die.essence_id, "", "garantiert beseelt")
	assert_eq(run.owned_packs.size(), 0, "nichts wird versiegelt")
	assert_signal_emitted(run, "pending_dice_changed")

func test_stress_reward_costs_nothing_and_leaves_the_pool_alone():
	run.money = 40
	var before: Array[String] = []
	for pool_die in run.owned_pool:
		before.append(pool_die.style_id)
	run.grant_stress_reward()
	assert_eq(run.money, 40, "gewonnen, nicht gekauft")
	assert_eq(run.owned_pool.size(), GameRun.POOL_SIZE, "der Pool bleibt gleich groß")
	for i in run.owned_pool.size():
		assert_eq(run.owned_pool[i].style_id, before[i], "und unangetastet")

func test_the_stress_die_never_carries_a_secret_soul():
	for _i in 20:
		var fresh := GameRun.new_run()
		var die := fresh.grant_stress_reward()[0]
		var essence := Essence.by_id(die.essence_id)
		assert_ne(die.essence_id, "", "garantiert beseelt")
		assert_false(essence != null and essence.secret,
			"Schwarzmarkt-Seelen liegen nie im normalen Preis")

# --- Pakete (Kauf, Lager, Öffnen) ------------------------------------------------

func test_purchase_pack_deducts_and_stores_sealed():
	run.money = 20
	watch_signals(run)
	run.purchase_pack(Pack.number_pack(), Pack.NUMBER_PRICE)
	assert_eq(run.money, 20 - Pack.NUMBER_PRICE, "Preis abgezogen")
	assert_eq(run.owned_packs.size(), 1, "Paket liegt im Lager")
	assert_eq(run.owned_packs[0].count, Pack.ENGRAVING_PACK_COUNT, "ein Paket, ein Phantomwürfel")
	assert_signal_emitted(run, "packs_changed")

func test_a_pack_leaves_the_stock_only_through_the_press():
	# Es gibt keinen zweiten Weg mehr, ein Paket zu öffnen - die Serie ist es.
	run.purchase_pack(Pack.number_pack(), 0)
	assert_eq(run.owned_packs.size(), 1)
	var uids: Array[int] = [run.owned_packs[0].pack_uid]
	run.apply_series(uids, run.owned_pool[0], _seeded(4))
	assert_eq(run.owned_packs.size(), 0, "die Pressung verbraucht es")

# --- Das Magazin: uid, Ordnung, Deckel -------------------------------------------

func test_stashed_packs_carry_unique_uids():
	run.grant_pack(Pack.number_pack())
	run.grant_pack(Pack.material_pack())
	run.grant_packs([Pack.dice_mod_pack(), Pack.number_pack()] as Array[Pack])
	var seen := {}
	for pack in run.owned_packs:
		assert_gt(pack.pack_uid, 0, "jedes eingelagerte Paket trägt eine uid")
		assert_false(seen.has(pack.pack_uid), "keine uid doppelt")
		seen[pack.pack_uid] = true

# --- Der KREISLAUF: die ganze Pool-Ordnung auf einmal -------------------------

func test_reorder_pool_full_setzt_die_ganze_ordnung():
	# Am Rundenende IST der Pit-Inhalt der neue Pool: [Warteschlange][Rest][Ablage].
	var order: Array[DieDefinition] = []
	order.assign(run.owned_pool.duplicate())
	var tail: DieDefinition = order[order.size() - 1]
	order.remove_at(order.size() - 1)
	order.push_front(tail)
	watch_signals(run)
	assert_true(run.reorder_pool_full(order), "eine Permutation wird genommen")
	assert_eq(run.owned_pool[0], tail, "der letzte steht jetzt vorn")
	assert_eq(run.owned_pool.size(), order.size())
	assert_signal_emitted(run, "pool_changed")

func test_reorder_pool_full_verlangt_dieselben_instanzen():
	var order: Array[DieDefinition] = []
	order.assign(run.owned_pool.duplicate())
	var before := run.owned_pool.duplicate()
	order[0] = DieDefinition.standard()  # ein FREMDER Würfel
	assert_false(run.reorder_pool_full(order), "keine Ersetzung durch die Hintertür")
	assert_eq(run.owned_pool, before, "der Pool bleibt unberührt")

func test_reorder_pool_full_weist_luecken_und_doppel_zurueck():
	var before := run.owned_pool.duplicate()
	var short: Array[DieDefinition] = []
	short.assign(run.owned_pool.slice(0, run.owned_pool.size() - 1))
	assert_false(run.reorder_pool_full(short), "ein fehlender Würfel ist keine Ordnung")
	var doubled: Array[DieDefinition] = []
	doubled.assign(run.owned_pool.duplicate())
	doubled[1] = doubled[0]
	assert_false(run.reorder_pool_full(doubled), "und keiner steht zweimal")
	assert_eq(run.owned_pool, before)

func test_pack_by_uid_finds_its_pack_and_survives_tidy():
	var material := run.grant_pack(Pack.material_pack())
	var uid := material.pack_uid
	assert_eq(run.pack_index_of(uid), 0)
	run.grant_pack(Pack.number_pack())
	run.tidy_packs()
	assert_eq(run.pack_index_of(uid), 1, "die uid folgt dem Paket, nicht dem Platz")
	assert_eq(run.pack_by_uid(uid).type, Pack.TYPE_MATERIAL)
	assert_null(run.pack_by_uid(999), "unbekannte uid = kein Paket")

func test_tidy_packs_sorts_by_shelf_then_content_then_uid():
	run.grant_packs([Pack.dice_mod_pack(), Pack.number_pack(),
		Pack.catalyst(Pack.CATALYST_GROUND), Pack.number_pack()] as Array[Pack])
	run.tidy_packs()
	var shelves: Array[String] = []
	for pack in run.owned_packs:
		shelves.append(Pack.shelf_of(pack))
	assert_eq(shelves, [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_NUMBER,
		Engraving.CATEGORY_DICE, Pack.SHELF_SPECIAL] as Array[String],
		"Sortenfolge = SHELF_ORDER")
	assert_lt(run.owned_packs[0].pack_uid, run.owned_packs[1].pack_uid,
		"gleicher Inhalt: die uid bricht den Gleichstand")

## Das Magazin ist IMMER nach Typ sortiert (Spieler-Wunsch 2026-10-28): eine
## Lieferung landet unter ihresgleichen, ohne Aufräum-Doppelklick - Material- und
## Runen-Karten nach dem häufigsten Material bzw. der häufigsten Rune ihres Netzes.
func test_a_delivery_lands_among_its_own_type():
	var glass_a := _material_card(DieMaterial.GLASS)
	var bone := _material_card(DieMaterial.BONE)
	var glass_b := _material_card(DieMaterial.GLASS)
	run.grant_pack(glass_a)
	run.grant_pack(bone)
	var spot := run.next_pack_spot(glass_b)
	run.grant_pack(glass_b)
	var order: Array[int] = []
	for pack in run.owned_packs:
		order.append(pack.pack_uid)
	assert_eq(order, [bone.pack_uid, glass_a.pack_uid, glass_b.pack_uid] as Array[int],
		"Knochen vor Glas, und die zweite Glas-Karte hinter die erste")
	assert_eq(spot, Vector2i(Pack.shelf_rank(glass_b), run.pack_cell_of(glass_b.pack_uid)),
		"die Vorhersage trifft den Platz, auf dem sie landet")

func test_the_number_tray_keeps_multipliers_apart():
	run.grant_packs([Pack.multiplier_pack(), Pack.number_pack(), Pack.multiplier_pack(),
		Pack.number_pack()] as Array[Pack])
	var kinds: Array[bool] = []
	for pack in run.owned_packs:
		kinds.append(pack.is_multiplier())
	assert_eq(kinds, [true, true, false, false] as Array[bool], "je Typ ein Block")

func _material_card(material_id: String) -> Pack:
	var pack := Pack.material_pack()
	var net := StampNet.empty_net()
	net[0] = StampNet.material_cell(material_id)
	net[3] = StampNet.material_cell(material_id)
	pack.stamp_net = net
	return pack

# --- Das SORTEN-MODELL des Magazins (Welle 29) -------------------------------------

## Die Sorte IST das Tablett: je Pack.SHELF_ORDER-Eintrag eines.
func test_the_sort_decides_the_tray():
	var number := run.grant_pack(Pack.number_pack())
	var material := run.grant_pack(Pack.material_pack())
	var runes := run.grant_pack(Pack.dice_mod_pack())
	var special := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_eq(run.pack_tray_of(number.pack_uid), 0, "Zahlen liegen im ersten Tablett")
	assert_eq(run.pack_tray_of(material.pack_uid), 1)
	assert_eq(run.pack_tray_of(runes.pack_uid), 2)
	assert_eq(run.pack_tray_of(special.pack_uid), 3, "der Sonderbestand im letzten")
	assert_eq(run.pack_tray_of(999), -1, "ein unbekanntes Paket liegt nirgends")

## Der PLATZ ist der Rang unter den Paketen DERSELBEN Sorte, in Listenordnung.
func test_the_cell_counts_only_the_same_sort():
	run.grant_packs([Pack.number_pack(), Pack.material_pack(), Pack.number_pack(),
		Pack.material_pack(), Pack.number_pack()] as Array[Pack])
	var cells: Array[int] = []
	for pack: Pack in run.owned_packs:
		cells.append(run.pack_cell_of(pack.pack_uid))
	# Die Liste ist sortiert (2026-10-28): erst die drei Zahlen, dann die zwei
	# Materialien - und jede Sorte zählt ihre Plätze für sich.
	assert_eq(cells, [0, 1, 2, 0, 1] as Array[int])
	assert_eq(run.pack_tray_count(0), 3)
	assert_eq(run.pack_tray_count(1), 2)

## Ein Verbrauch schließt nur das Tablett seiner Sorte.
func test_a_consumed_pack_closes_only_its_own_tray():
	run.grant_packs([Pack.number_pack(), Pack.material_pack(), Pack.number_pack(),
		Pack.material_pack()] as Array[Pack])
	var last_material := run.owned_packs[3].pack_uid
	run._consume_packs([run.owned_packs[0]] as Array[Pack])
	assert_eq(run.pack_cell_of(run.owned_packs[1].pack_uid), 0,
		"die zweite Zahl rückt auf den freien Platz")
	assert_eq(run.pack_cell_of(last_material), 1, "das Material-Tablett rührt sich nicht")

## Die NÄCHSTE Lieferung fällt ans Ende ihres Tabletts; extra staffelt eine Salve.
## Die nächste Lieferung landet hinter ihresgleichen - am Ende ihres TYPS, nicht
## zwingend am Ende der Sorte (das Magazin ist sortiert, 2026-10-28).
func test_the_next_spot_is_the_end_of_its_type():
	run.grant_packs([Pack.number_pack(), Pack.number_pack(),
		_material_card(DieMaterial.GLASS)] as Array[Pack])
	assert_eq(run.next_pack_spot(Pack.number_pack()), Vector2i(0, 2))
	assert_eq(run.next_pack_spot(_material_card(DieMaterial.GLASS), 2), Vector2i(1, 3))
	assert_eq(run.next_pack_spot(_material_card(DieMaterial.BONE)), Vector2i(1, 0),
		"Knochen sortiert vor Glas")
	assert_eq(run.next_pack_spot(Pack.operator_pack(StampNet.OP_DOUBLER)), Vector2i(3, 0),
		"ein Operator ist Sonderbestand")

## UNBEGRENZT: nichts zerfällt mehr, keine Kasse blockiert am Magazin.
func test_the_magazine_is_unbounded():
	for i in 120:
		assert_not_null(run.grant_pack(Pack.number_pack()), "Platz %d" % i)
	assert_false(run.packs_full(), "voll wird es nie")
	assert_gt(run.pack_room(), 1000, "ein Bündel findet immer Platz")
	run.money = 500
	var before := run.money
	run.purchase_pack(Pack.number_pack(), 5)
	assert_eq(run.money, before - 5, "der Kauf geht durch")
	assert_eq(run.owned_packs.size(), 121)

func test_a_multi_grant_lands_everything():
	var landed := run.grant_packs([Pack.number_pack(), Pack.material_pack(),
		Pack.dice_mod_pack(), Pack.number_pack()] as Array[Pack])
	assert_eq(landed.size(), 4)
	for pack in landed:
		assert_not_null(pack, "nichts zerfällt")
	assert_eq(run.owned_packs.size(), 4)

func test_the_stress_reward_never_fizzles():
	run.grant_pack(Pack.number_pack())
	var before := run.money
	assert_eq(run.grant_stress_reward().size(), 1, "der Preis kommt immer an")
	assert_eq(run.pending_dice.size(), 1)
	assert_eq(run.money, before, "und zerfällt nie zu Geld")

## Der Einsatz verzehrt GENAU die benannte Sorte und Größe - und von hinten, wo die
## Neuzugänge liegen: was der Spieler nach vorn sortiert hat, bleibt ihm.
func test_a_pack_stake_consumes_exactly_the_named_packs():
	var packs: Array[Pack] = [Pack.material_pack(), Pack.number_pack(),
		Pack.material_pack(), Pack.material_pack()]
	run.grant_packs(packs)
	var keep := run.owned_packs[0]
	var spared := run.owned_packs[1]
	var bet := SideBet.new()
	bet.stake_kind = SideBet.Stake.PACKS
	bet.stake_packs = 2
	bet.stake_pack_type = Pack.TYPE_MATERIAL
	bet.stake_pack_tier = Pack.TIER_NORMAL
	assert_true(run.can_place_side_bet(bet), "drei Material-Karten liegen da")
	var doomed := run.stake_packs_for(bet)
	assert_eq(doomed.size(), 2, "genau zwei werden geopfert")
	run.place_side_bet(bet)
	assert_eq(run.owned_packs.size(), 2)
	assert_eq(run.owned_packs[0], keep, "vorn bleibt liegen")
	assert_eq(run.owned_packs[1], spared, "und die falsche Sorte auch")
	for pack in doomed:
		assert_false(run.owned_packs.has(pack), "die gemerkten Kassetten sind fort")

## Und ohne die BENANNTE Ware ist er unbezahlbar, egal wie voll das Magazin ist.
func test_a_pack_stake_checks_the_named_type_not_the_shelf_size():
	run.grant_packs([Pack.number_pack(), Pack.number_pack(),
		Pack.number_pack()] as Array[Pack])
	var bet := SideBet.new()
	bet.stake_kind = SideBet.Stake.PACKS
	bet.stake_packs = 1
	bet.stake_pack_type = Pack.TYPE_MATERIAL
	bet.stake_pack_tier = Pack.TIER_NORMAL
	assert_false(run.can_place_side_bet(bet), "drei Zahlen-Karten zahlen kein Material")
	run.grant_packs([Pack.material_pack()] as Array[Pack])
	assert_true(run.can_place_side_bet(bet), "eines genügt")
	bet.stake_pack_tier = Pack.TIER_GROSS
	assert_false(run.can_place_side_bet(bet), "und die GRÖSSE zählt mit")

## Die Inventar-Sicht der Auslage: Sorte+Größe -> Anzahl, reine Daten. Fixinhalt und
## Katalysator zählen nicht mit - ein Einsatz nimmt normale Regal-Ware.
func test_the_pack_stock_counts_by_type_and_tier():
	run.grant_packs([Pack.number_pack(),
		Pack.roll_engraving_pack(Pack.TIER_GROSS)] as Array[Pack])
	run.grant_packs([Pack.catalyst(Pack.CATALYST_GROUND)] as Array[Pack])
	var stock := run.pack_stock()
	var plain := 0
	for key: String in stock:
		plain += int(stock[key])
	assert_eq(plain, 2, "der Katalysator zählt nicht als Einsatz-Ware")
	assert_eq(int(stock.get(SideBet.pack_stock_key(Pack.TYPE_NUMBER,
		Pack.TIER_NORMAL), 0)), 1)

func test_the_exchange_replaces_the_chosen_slot_only():
	run.stash_die(DieDefinition.fixed(6, "Immer 6"), 0)
	assert_true(run.exchange_pending_die(0, 7))
	assert_eq(run.owned_pool[7].style_id, "fixed_6", "gewählter Platz getauscht")
	assert_eq(_count_style("fixed_6"), 1, "nur dieser eine Platz")
	assert_eq(run.owned_pool.size(), GameRun.POOL_SIZE)
	assert_eq(run.pending_dice.size(), 0, "und das Fach ist wieder leer")

func test_the_stashed_die_is_an_independent_copy():
	var die := DieDefinition.fixed(6, "Immer 6")
	run.stash_die(die, 0)
	run.exchange_pending_die(0, 3)
	run.owned_pool[3].faces[0] = 1
	assert_eq(die.faces[0], 6, "die Auslage-Vorlage bleibt unverändert")

func test_die_serie_reicht_immer_den_OBERSTEN_neuzugang_nach():
	# Die SERIEN-Platzierung setzt einen nach dem anderen: nach jedem Tausch
	# rutschen die pending-Indizes, offen liegt darum IMMER Index 0.
	run.stash_die(DieDefinition.fixed(6, "Immer 6"), 0)
	run.stash_die(DieDefinition.fixed(5, "Immer 5"), 0)
	run.stash_die(DieDefinition.fixed(4, "Immer 4"), 0)
	assert_eq(run.pending_dice.size(), 3, "drei Neuzugänge warten")
	assert_true(run.exchange_pending_die(0, 2))
	assert_eq(run.owned_pool[2].style_id, "fixed_6", "der erste sitzt")
	assert_eq(run.pending_dice.size(), 2, "zwei stehen noch aus")
	assert_eq(run.pending_dice[0].style_id, "fixed_5", "und der nächste ist Index 0")
	assert_true(run.exchange_pending_die(0, 9))
	assert_eq(run.owned_pool[9].style_id, "fixed_5")
	assert_eq(run.pending_dice[0].style_id, "fixed_4", "der letzte rückt nach")
	assert_true(run.exchange_pending_die(0, 11))
	assert_true(run.pending_dice.is_empty(), "erst jetzt ist die Serie zu Ende")

func test_the_exchange_ignores_slots_outside_the_pool():
	run.stash_die(DieDefinition.fixed(6, "Immer 6"), 0)
	assert_false(run.exchange_pending_die(0, GameRun.POOL_SIZE))
	assert_eq(_count_style("fixed_6"), 0)
	assert_eq(run.owned_pool.size(), GameRun.POOL_SIZE, "Pool unverändert")
	assert_eq(run.pending_dice.size(), 1, "und der Würfel bleibt liegen")

# --- Automaten-Gewinne (auswürfeln und buchen sind getrennt) ---------------------

## Wand mit einer 3er-Reihe des Symbols in der obersten Zeile; der Rest bildet in
## keiner Richtung eine Reihe.
func _winning_wall(symbol: int) -> void:
	var filler := [SlotPrize.Kind.ENERGY, SlotPrize.Kind.FUMBLE]
	for c in SlotMachine.TOTAL_COLS:
		var col: Array = []
		for r in SlotMachine.ROWS:
			if r == 0 and c < 3:
				col.append(symbol)
			else:
				col.append(filler[(c + r) % 2])
		run.slot_bank.cells[c] = col
	run.slot_bank.spun = [true, true, true]

func test_redeeming_rolls_the_prizes_without_booking_them():
	# Gebucht wird erst, wenn der Gewinn als Licht den Automaten verlässt - sonst
	# füllte sich das Lager, bevor überhaupt etwas geflogen ist.
	_winning_wall(SlotPrize.Kind.MATERIAL)
	var packs_before := run.owned_packs.size()
	var result := run.redeem_slots()
	assert_gt(result["prizes"].size(), 0, "die Reihe löst sich in Preise auf")
	assert_eq(run.owned_packs.size(), packs_before, "aber noch nichts im Lager")
	assert_eq(run.slot_bank.hit_count(), 0, "die Sitzung ist zurückgesetzt")

func test_booking_a_prize_grants_its_packs():
	_winning_wall(SlotPrize.Kind.MATERIAL)
	var packs_before := run.owned_packs.size()
	var prizes: Array = run.redeem_slots()["prizes"]
	var expected := 0
	for prize: SlotPrize in prizes:
		expected += prize.packs.size()
		run.book_slot_prize(prize)
	assert_gt(expected, 0, "die Reihe zahlt Pakete")
	assert_eq(run.owned_packs.size(), packs_before + expected, "jetzt liegt die Ware im Lager")
	for i in range(packs_before, run.owned_packs.size()):
		assert_eq(run.owned_packs[i].type, Pack.TYPE_MATERIAL, "in der eigenen Sorte")

func test_booking_a_prize_multiple_times_gives_separate_packs():
	var prize := SlotPrize.new()
	prize.kind = SlotPrize.Kind.ENGRAVING
	prize.packs = [Pack.number_pack(), Pack.number_pack()] as Array[Pack]
	run._book_slot_prize(prize, 2)
	assert_eq(run.owned_packs.size(), 4, "Multiplikator vervielfacht die Pakete")
	assert_false(run.owned_packs[0] == run.owned_packs[2], "keine geteilte Resource")

func test_booking_carries_the_pack_size_into_the_magazine():
	# Der Automat ist die zweite Größenquelle - die Kopie des Multiplikators darf
	# die Größe nicht unterwegs verlieren.
	var prize := SlotPrize.from_spec({"kind": "pack", "symbol": SlotPrize.Kind.MATERIAL,
		"count": 2, "tier": Pack.TIER_KOLOSSAL})
	run._book_slot_prize(prize, 2)
	assert_eq(run.owned_packs.size(), 4)
	for pack: Pack in run.owned_packs:
		assert_eq(pack.tier, Pack.TIER_KOLOSSAL, "die Größe überlebt die Buchung")
		assert_eq(pack.display_name, "Kolossale Material-Karte")

func test_a_slot_pack_is_a_plain_sealed_pack():
	# Der Raritäts-Boden ist gestorben: alle sechs Seiten sind gleich wahrscheinlich,
	# die Stärke kommt aus der Hand.
	var prize := SlotPrize.from_spec({"kind": "pack", "symbol": SlotPrize.Kind.DICE_ENGRAVING,
		"count": 1})
	assert_eq(prize.packs.size(), 1)
	assert_eq(prize.packs[0].type, Pack.TYPE_DICE_MOD)
	assert_eq(prize.packs[0].count, Pack.ENGRAVING_PACK_COUNT)
	run.book_slot_prize(prize)
	assert_eq(run.owned_packs.size(), 1, "versiegelt ins Lager")

func test_booking_a_won_die_lands_in_the_out_tray():
	var prize := SlotPrize.new()
	prize.kind = SlotPrize.Kind.DIE
	prize.die = DieDefinition.fixed(6, "Immer 6")
	run.book_slot_prize(prize)
	assert_eq(run.pending_dice.size(), 1, "der gewonnene Würfel wartet im Ausgabefach")
	assert_eq(_count_style("fixed_6"), 0, "der Vorrat bleibt unberührt")
	assert_eq(run.owned_pool.size(), GameRun.POOL_SIZE, "und gleich groß")

## Das ⚡-Symbol ersetzt den Charm: eine Reihe zahlt Energie in denselben Speicher
## wie jede andere Quelle - und was nicht mehr hineinpaßt, zahlt bar.
func test_booking_a_won_energy_fills_the_capacitor():
	var prize := SlotPrize.from_spec({"kind": "energy", "amount": 3})
	assert_eq(prize.kind, SlotPrize.Kind.ENERGY)
	assert_eq(prize.energy, 3)
	assert_eq(prize.label, "3⚡", "der Zwischenspeicher nennt die Menge")
	run.energy = 0
	run.book_slot_prize(prize)
	assert_eq(run.energy, 3, "die Energie liegt in der Bank")

func test_a_full_capacitor_lets_the_slot_energy_lapse():
	var prize := SlotPrize.from_spec({"kind": "energy", "amount": 4})
	run.energy = run.energy_cap()
	var money_before := run.money
	run.book_slot_prize(prize)
	assert_eq(run.energy, run.energy_cap(), "der Speicher bleibt voll")
	assert_eq(run.money, money_before, "der Überlauf verfällt")

func test_the_multiplier_scales_the_won_energy():
	var prize := SlotPrize.from_spec({"kind": "energy", "amount": 2})
	run.energy = 0
	run._book_slot_prize(prize, 2)
	assert_eq(run.energy, 4)


# --- Rundenfortschritt -----------------------------------------------------------

func test_advance_round_increments_number_and_goal():
	run.advance_round()
	run.advance_round()
	assert_eq(run.round_number, 3)
	# 150 × 1,1 × 1,1 = 181,5 -> abgerundet auf 180.
	assert_eq(run.round_goal, 180)
	assert_almost_eq(run.blind_value, 181.5, 0.001, "der Akkumulator bleibt exakt")

func test_blind_growth_climbs_five_points_per_block():
	assert_almost_eq(GameRun.blind_growth(2), 0.10, 0.0001)
	assert_almost_eq(GameRun.blind_growth(6), 0.10, 0.0001, "die Boss-Runde gehört zum Block")
	assert_almost_eq(GameRun.blind_growth(7), 0.15, 0.0001)
	assert_almost_eq(GameRun.blind_growth(13), 0.20, 0.0001)
	assert_almost_eq(GameRun.blind_growth(19), 0.25, 0.0001)

func test_the_goal_floors_to_multiples_of_5():
	assert_eq(GameRun.floor_to_blind(663.0), 660)
	assert_eq(GameRun.floor_to_blind(165.0), 165, "das erste Wachstum bleibt sichtbar")
	assert_eq(GameRun.floor_to_blind(664.99), 660)
	assert_eq(GameRun.floor_to_blind(3.0), GameRun.BLIND_ROUNDING, "nie unter 5")

func test_advance_round_follows_the_curve_across_a_block_edge():
	for i in 6:
		run.advance_round()
	assert_eq(run.round_number, 7)
	var expected := 150.0 * pow(1.1, 5) * 1.15
	assert_almost_eq(run.blind_value, expected, 0.001)
	assert_eq(run.round_goal, GameRun.floor_to_blind(expected))

func test_projected_blind_reads_the_curve_ahead():
	assert_eq(run.projected_blind(1), 150)
	assert_eq(run.projected_blind(3), 180)
	assert_eq(run.projected_blind(7), GameRun.floor_to_blind(150.0 * pow(1.1, 5) * 1.15))

func test_advance_round_remembers_the_played_blind_and_adds_luck():
	_sign([DealClause.HIGH_EXPECTATIONS])
	var played := run.effective_goal()
	run.advance_round()
	assert_eq(run.blind_history, [played] as Array[int], "die Historie merkt den wirklich gespielten")
	assert_eq(run.luck, 1, "eine geschaffte Runde = +1 Glück")
	assert_eq(run.roadmap_goal(1), played)
	assert_eq(run.roadmap_goal(2), run.effective_goal())
	assert_eq(run.roadmap_goal(3), run.projected_blind(3))

# --- Testhilfen: Zufallsmaterialien (Testmodus) ----------------------------------

func test_randomize_gives_each_die_an_independent_array():
	# Kein geteiltes materials-Array: eine In-place-Änderung an einem Würfel darf
	# keinen anderen mitverändern (Sentinel-Wert, deterministisch).
	run.randomize_all_materials()
	run.owned_pool[0].materials[0] = "SENTINEL"
	for i in range(1, run.owned_pool.size()):
		assert_ne(run.owned_pool[i].materials[0], "SENTINEL", "Würfel %d teilt kein Array mit Würfel 0" % i)

func test_randomize_also_raises_some_faces():
	# Testmodus zeigt die Stufen-Wirkungen ohne Gravur-Grind: ein Teil der
	# Material-Seiten kommt gehoben (30 Würfel × 6 Seiten - nie alles auf I).
	run.randomize_all_materials()
	var raised := 0
	for die in run.owned_pool:
		assert_eq(die.levels.size(), 6, "weiterhin 6 Stufen")
		for level: int in die.levels:
			assert_true(level >= 1 and level <= DieMaterial.MAX_LEVEL, "Stufe im Rahmen: %d" % level)
			if level >= 2:
				raised += 1
	assert_gt(raised, 0, "irgendeine Seite steht über Stufe I")

func test_randomize_gives_each_die_an_independent_level_array():
	run.randomize_all_materials()
	run.owned_pool[0].levels[0] = 0  # ein Wert, den der Würfelwurf nie erzeugt
	var differs := false
	for i in range(1, run.owned_pool.size()):
		if run.owned_pool[i].levels[0] != 0:
			differs = true
	assert_true(differs, "kein geteiltes levels-Array")

func test_clear_all_materials_also_clears_the_levels():
	run.randomize_all_materials()
	run.clear_all_materials()
	for die in run.owned_pool:
		for level: int in die.levels:
			assert_eq(level, 0, "ohne Material keine Stufe")

# --- Testhilfen: Zufalls-Seelen (Testmodus) -------------------------------------

func test_randomize_all_essences_gives_every_die_a_real_soul():
	run.randomize_all_essences()
	for die in run.owned_pool:
		assert_not_null(Essence.by_id(die.essence_id), "echte Seele: %s" % die.essence_id)

func test_randomize_all_essences_deals_instead_of_drawing():
	# Ausgeteilt, nicht gewürfelt: 30 Würfel aus 33 Seelen heißt 30 verschiedene -
	# nur so liegen alle Raritätsstufen zum Vergleich nebeneinander.
	run.randomize_all_essences()
	var seen := {}
	for die in run.owned_pool:
		seen[die.essence_id] = true
	assert_eq(seen.size(), run.owned_pool.size(), "keine Seele doppelt")

func test_randomize_all_essences_covers_every_rarity():
	# Gesät: ausgeteilt werden 30 von 33 Seelen - fielen die drei Übrigen zufällig
	# alle auf eine Stufe, wäre der Test flatterhaft statt aussagekräftig.
	seed(20260808)
	run.randomize_all_essences()
	var rarities := {}
	for die in run.owned_pool:
		rarities[Essence.by_id(die.essence_id).rarity] = true
	for rarity in [Essence.Rarity.COMMON, Essence.Rarity.RARE, Essence.Rarity.EPIC,
			Essence.Rarity.LEGENDARY]:
		assert_true(rarities.has(rarity), "%s liegt im Pool" % Essence.rarity_name(rarity))

func test_randomize_all_essences_keeps_uniques_unique():
	run.randomize_all_essences()
	var counts := {}
	for die in run.owned_pool:
		counts[die.essence_id] = int(counts.get(die.essence_id, 0)) + 1
	for id: String in counts:
		if Essence.by_id(id).unique:
			assert_eq(counts[id], 1, "%s bleibt Unikat" % id)

func test_clear_all_essences_also_takes_the_second_break():
	# Ohne Vakuum trägt die Schale keinen zweite Rune mehr.
	run.randomize_all_essences()
	run.owned_pool[0].essence_id = Essence.VACUUM
	run.owned_pool[0].set_rune(0, Rune.ECHO, 1)
	run.clear_all_essences()
	for die in run.owned_pool:
		assert_eq(die.essence_id, "", "Seele entfernt")
		for rune_id: String in die.second_runes:
			assert_eq(rune_id, "", "zweiter Bruch entfernt")

# --- Nebenwetten --------------------------------------------------------------

func test_place_side_bet_deducts_stake_and_stores():
	watch_signals(run)
	run.money = 20
	var bet := SideBet._from_template(_template("two_pair"))  # Geld-Einsatz
	run.place_side_bet(bet)
	assert_eq(run.money, 20 - bet.stake, "Einsatz sofort fällig")
	assert_eq(run.active_side_bets.size(), 1)
	assert_signal_emitted(run, "side_bets_changed")

func test_place_pack_stake_consumes_packs():
	run.grant_pack(Pack.number_pack())
	run.grant_pack(Pack.material_pack())
	var before := run.owned_packs.size()
	var bet := SideBet._from_template(_template("pawn"))  # 1 Paket Einsatz
	assert_true(run.can_place_side_bet(bet), "mit Paketen bezahlbar")
	run.place_side_bet(bet)
	assert_eq(run.owned_packs.size(), before - 1, "ein Paket geopfert")

func test_cannot_place_pack_stake_without_packs():
	var bet := SideBet._from_template(_template("collateral"))  # 2 Pakete Einsatz
	assert_false(run.can_place_side_bet(bet), "ohne genug Pakete nicht setzbar")

func test_resolve_pack_payout_grants_packs_and_clears():
	run.money = 50
	var win := _ware("full_house", SideBet.Payout.PACKS)
	var lose := SideBet._from_template(_template("big_hand"))
	run.place_side_bet(win)
	run.place_side_bet(lose)
	var before := run.owned_packs.size()
	var result := {"cleared": true, "best_combo_rank": SideBet.combo_rank(DiceScoring.FULL_HOUSE),
		"best_hand_score": 0, "dice_taken": 0, "farkled": false}
	var won := run.resolve_side_bets(result)
	assert_eq(won.size(), 1, "nur das volle Haus gewinnt")
	assert_eq(won[0].id, "full_house")
	assert_eq(run.owned_packs.size(), before + win.reward_count(), "Pakete ausgeschüttet")
	assert_eq(run.active_side_bets.size(), 0, "Auslage geleert")
	# JEDES gewährte Paket ist GEMERKT: die Auszahlungs-Seite hält genau diese
	# Kassetten bis zum Kassieren zurück und zielt dann auf ihre uids.
	assert_eq(win.awarded_packs.size(), win.reward_count(),
		"alle Gravur-Paket-Gewinne stehen in awarded_packs")
	for pack: Pack in win.awarded_packs:
		assert_gt(pack.pack_uid, 0, "und jeder trägt seine Magazin-uid")
	assert_eq(win.awarded_fizzled, 0, "nichts zerfallen")

func test_resolve_money_payout_adds_cash():
	run.money = 50
	var bet := _ware("jackpot", SideBet.Payout.MONEY)
	run.place_side_bet(bet)
	var after_stake := run.money  # Einsatz bereits abgezogen
	var result := {"cleared": true, "best_combo_rank": SideBet.combo_rank(DiceScoring.FULL_HOUSE),
		"best_hand_score": 0, "dice_taken": 0, "farkled": false}
	run.resolve_side_bets(result)
	assert_eq(run.money, after_stake + bet.reward_money(), "Barauszahlung gutgeschrieben")

## Eine Wette mit fest gesetzter Ware - die Tests prüfen die Buchung, nicht den Wurf.
func _ware(id: String, kind: int) -> SideBet:
	var bet := SideBet._from_template(_template(id))
	bet.payout_kind = kind
	bet.reward_pack_type = Pack.TYPE_NUMBER
	if kind == SideBet.Payout.PART:
		bet.reward_part_id = ComboPart.RELAY
	return bet

func _template(id: String) -> Dictionary:
	for t in SideBet.TEMPLATES:
		if t["id"] == id:
			return t
	return {}

# --- Rampenlicht & Midashandschuh -------------------------------------------------

func test_spotlight_picks_a_combination_each_round():
	run.apply_round_start_charms()
	assert_eq(run.spotlight_combo, "", "ohne Charm steht nichts im Licht")
	run.owned_charms.append(Charm.spotlight())
	run.apply_round_start_charms()
	assert_true(DiceScoring.HAND_PRIORITY.has(run.spotlight_combo), "eine echte Kombination")
	assert_false(run.spotlight_claimed_this_round)

func test_spotlight_grows_the_combo_once_per_round():
	run.owned_charms.append(Charm.spotlight())
	run.apply_round_start_charms()
	var key: String = run.spotlight_combo
	assert_false(run.claim_spotlight("nonsense"), "eine andere Kombination zählt nicht")
	assert_true(run.claim_spotlight(key))
	assert_eq(run.growth_of(key), Vector2i(5, 1), "die Kombination wächst dauerhaft")
	assert_true(run.pending_parts.is_empty(), "kein Widerstand mehr")
	assert_false(run.claim_spotlight(key), "zweimal in derselben Runde nicht")
	run.apply_round_start_charms()
	assert_false(run.spotlight_claimed_this_round, "neue Runde, neue Chance")

func test_midas_glove_gilds_every_shown_face_of_a_full_hand():
	run.owned_charms.append(Charm.midas_glove())
	var defs: Array[DieDefinition] = []
	for i in 6:
		defs.append(DieDefinition.standard())
	var faces := _p([0, 1, 2, 3, 4, 5])
	var gilded := run.apply_midas_glove(defs, faces, _p([0, 1, 2, 3, 4, 5]))
	assert_eq(gilded.size(), 6, "alle sechs oben liegenden Seiten")
	for i in 6:
		assert_eq(defs[i].materials[faces[i]], DieMaterial.GOLD)
		assert_eq(defs[i].materials[(faces[i] + 1) % 6], "", "andere Seiten bleiben unberührt")

func test_midas_glove_stays_cold_below_six_dice():
	run.owned_charms.append(Charm.midas_glove())
	var defs: Array[DieDefinition] = []
	for i in 5:
		defs.append(DieDefinition.standard())
	assert_eq(run.apply_midas_glove(defs, _p([0, 0, 0, 0, 0]), _p([0, 1, 2, 3, 4])).size(), 0)
	assert_eq(defs[0].materials[0], "", "nichts vergoldet")

func test_midas_glove_resets_the_level_of_the_face_it_gilds():
	# Neues Material auf der Seite - die alte Stufe gehoert dem alten Exemplar.
	run.owned_charms.append(Charm.midas_glove())
	var defs: Array[DieDefinition] = []
	for i in 6:
		var die := DieDefinition.standard()
		die.set_face_material(i, DieMaterial.RUBY)
		die.levels[i] = DieMaterial.MAX_LEVEL
		defs.append(die)
	var faces := _p([0, 1, 2, 3, 4, 5])
	run.apply_midas_glove(defs, faces, _p([0, 1, 2, 3, 4, 5]))
	for i in 6:
		assert_eq(defs[i].materials[faces[i]], DieMaterial.GOLD)
		assert_eq(defs[i].material_level(faces[i]), 1, "die Rubin-Stufe ist mit dem Rubin weg")

func test_the_jewelry_box_never_touches_a_die():
	# Sie füllt den Vorrat, nicht den Würfel - Seiten und Zustände bleiben, wie
	# sie waren, egal wie oft sie zuschlägt.
	run.owned_charms.append(Charm.jewelry_box())
	var many: Array[DieDefinition] = []
	for i in 200:
		var die := DieDefinition.standard()
		die.set_face_material(0, DieMaterial.RUBY)
		die.levels[0] = DieMaterial.MAX_LEVEL
		many.append(die)
	var grants := run.apply_jewelry_box(many)
	assert_gt(grants.size(), 0, "bei 200 Würfeln findet sie praktisch sicher")
	assert_eq(run.owned_packs.size(), grants.size(), "je Fund ein versiegeltes Mini-Paket")
	for die in many:
		assert_eq(die.materials[0], DieMaterial.RUBY)
		assert_eq(die.material_level(0), DieMaterial.MAX_LEVEL, "die Veredelung bleibt stehen")
		for face in range(1, 6):
			assert_eq(die.materials[face], "", "keine neue Seite wurde belegt")

# --- Stresstest (Thermal Throttling) ----------------------------------------------

func test_stress_round_is_every_last_block_station():
	assert_false(GameRun.is_stress_round(1))
	assert_false(GameRun.is_stress_round(5))
	assert_true(GameRun.is_stress_round(6))
	assert_false(GameRun.is_stress_round(7))
	assert_true(GameRun.is_stress_round(12))

func test_hottest_combo_takes_the_most_parts():
	_fill(DiceScoring.TWO_KIND, 2)
	_fill(DiceScoring.FOUR_KIND, 3)
	assert_eq(run.hottest_combos(1)[0], DiceScoring.FOUR_KIND)

func test_hottest_combo_breaks_ties_by_rank():
	_fill(DiceScoring.TWO_KIND, 3)
	_fill(DiceScoring.FOUR_KIND, 3)
	assert_eq(run.hottest_combos(1)[0], DiceScoring.FOUR_KIND, "Gleichstand -> der ranghöhere Chip")

func test_hottest_combos_rank_by_parts_then_priority():
	_fill(DiceScoring.TWO_KIND, 3)
	_fill(DiceScoring.FOUR_KIND, 3)
	_fill(DiceScoring.FULL_HOUSE, 2)
	var hottest := run.hottest_combos(3)
	assert_eq(hottest[0], DiceScoring.FOUR_KIND, "Gleichstand -> der ranghöhere zuerst")
	assert_eq(hottest[1], DiceScoring.TWO_KIND)
	assert_eq(hottest[2], DiceScoring.FULL_HOUSE, "dann der nächstvollere Chip")

func test_round_start_throttles_only_under_a_clause():
	_fill(DiceScoring.FULL_HOUSE, 2)
	run.apply_round_start_charms()
	assert_eq(run.throttled_combos, [], "ohne Klausel drosselt nichts")
	run.sign_clauses([DealClause.HEAT_WARNING] as Array[String])
	run.apply_round_start_charms()
	assert_eq(run.throttled_combos, [DiceScoring.FULL_HOUSE])

func test_spotlight_avoids_the_throttled_combo():
	# Der gedrosselte Chip wertet nicht - ein Rampenlicht darauf wäre verschenkt.
	run.owned_charms.append(Charm.spotlight())
	run.sign_clauses([DealClause.HEAT_WARNING] as Array[String])
	_fill(DiceScoring.SIX_KIND, 3)
	for i in 40:
		run.apply_round_start_charms()
		assert_ne(run.spotlight_combo, DiceScoring.SIX_KIND)

# --- Verträge: Laufzeiten ----------------------------------------------------------

## Unterschreibt Klauseln direkt (ohne Auslage) - Basis fast aller Vertrags-Tests.
func _sign(clause_ids: Array, in_round: int = 1) -> void:
	run.round_number = in_round
	var typed: Array[String] = []
	typed.assign(clause_ids)
	run.sign_clauses(typed)

func test_no_clause_outlives_its_round():
	# Kein Deal überlebt seine Runde mehr - auch der Bonus verfällt mit ihr.
	_sign([DealClause.SAVINGS_BONUS])
	assert_eq(run.deal_unused_die_bonus(), GameRun.SAVINGS_DIE_BONUS)
	run.advance_round()
	assert_eq(run.deal_unused_die_bonus(), 0, "die Runde ist vorbei, die Klausel auch")

## Allein der Stammkunde lebt bis zur Abrechnung (BLOCK), alle anderen höchstens ihre Runde.
func test_only_the_regular_customer_carries_block():
	for clause in DealClause.all():
		if clause.id == DealClause.REGULAR_CUSTOMER:
			assert_eq(clause.scope, DealClause.Scope.BLOCK)
		else:
			assert_ne(clause.scope, DealClause.Scope.BLOCK,
				"%s müsste sofort oder rundenweise wirken" % clause.id)

func test_round_clause_dies_with_its_round():
	_sign([DealClause.HAPPY_HOUR])
	assert_eq(run.money_gain_factor(), 2.0)
	run.advance_round()
	assert_eq(run.money_gain_factor(), 1.0, "nur die Runde der Unterschrift")

func test_the_scope_arbiter_knows_all_three_durations():
	var entry := {"id": DealClause.SAVINGS_BONUS, "round": 2}
	assert_false(run._scope_reaches(entry, DealClause.Scope.INSTANT, 2))
	assert_true(run._scope_reaches(entry, DealClause.Scope.ROUND, 2))
	assert_false(run._scope_reaches(entry, DealClause.Scope.ROUND, 3))
	assert_true(run._scope_reaches(entry, DealClause.Scope.BLOCK, 3), "noch im Block")
	assert_false(run._scope_reaches(entry, DealClause.Scope.BLOCK, GameRun.GOAL_BLOCK + 1))

func test_the_signature_locks_the_clause_for_the_whole_block():
	# Die Wirkung endet mit der Runde, der Eintrag bleibt: er sperrt seine Klausel
	# bis zur Abrechnung gegen ein zweites Angebot.
	_sign([DealClause.EMPTIES])
	run.advance_round()
	assert_true(run._taken_this_block(DealClause.EMPTIES))
	run.settle_block_deals()
	assert_false(run._taken_this_block(DealClause.EMPTIES))

func test_instant_clause_hits_once_on_signing():
	run.money = 20
	_sign([DealClause.SEIZURE])
	assert_eq(run.money, 10, "sofort halbiert")
	run.advance_round()
	assert_eq(run.money, 10, "aber nur einmal")

func test_instant_clause_pays_once_on_signing():
	var before := run.money
	_sign([DealClause.ADVANCE_PAYMENT])
	assert_eq(run.money, before + GameRun.ADVANCE_PAYMENT_MONEY, "sofort auf die Hand")
	run.advance_round()
	assert_eq(run.money, before + GameRun.ADVANCE_PAYMENT_MONEY, "aber nur einmal")

func test_instant_energy_clauses_book_immediately():
	_sign([DealClause.SEED_CAPITAL])
	assert_eq(run.energy, GameRun.SEED_CAPITAL_ENERGY)
	_sign([DealClause.DISCHARGE])
	assert_eq(run.energy, 0, "unter null geht die Börse nie")

func test_signing_a_card_clears_the_offers_and_signals():
	run.roll_route_offers()
	watch_signals(run)
	# Der mittlere Deal kann als Werbegeschenk ohne Kleingedrucktes liegen.
	var slot := 1
	for i in run.route_offers.size():
		if not run.route_offers[i][GameRun.CARD_MALUS].is_empty():
			slot = i
			break
	var signed := GameRun.card_clauses(run.route_offers[slot])
	assert_true(run.take_route(slot, 0, 0, 0))
	assert_true(run.route_offers.is_empty(), "die Auslage ist verbraucht")
	assert_eq(run.active_deals.size(), signed.size(), "Boni UND Kleingedrucktes ziehen ein")
	assert_signal_emitted(run, "deals_changed")

# --- Deals: Auslage ----------------------------------------------------------------

func test_the_first_round_already_offers_deals():
	var fresh := GameRun.new_run()
	assert_eq(fresh.route_offers.size(), GameRun.ROUTE_OFFER_COUNT, "auch Runde 1 wählt einen Deal")
	fresh.take_route(1, 0, 0, 0)
	fresh.advance_round()
	assert_eq(fresh.route_offers.size(), GameRun.ROUTE_OFFER_COUNT, "und jede weitere")

func test_every_offered_clause_is_valid():
	for i in 40:
		run.roll_route_offers()
		assert_eq(run.route_offers.size(), GameRun.ROUTE_OFFER_COUNT)
		for card in run.route_offers:
			for clause_id in GameRun.card_clauses(card):
				assert_true(DealClause.is_valid_id(clause_id))

func test_a_werbegeschenk_strikes_the_left_or_middle_deal():
	run.owned_charms.append(Charm.ad_drum())  # 90 %: fast jede Auslage trägt eins
	var seen := {0: 0, 1: 0}
	for i in 80:
		run.roll_route_offers()
		var treats := 0
		for slot in 3:
			if bool(run.route_offers[slot][GameRun.CARD_TREAT]):
				assert_ne(slot, 2, "der Knebel verliert sein Kleingedrucktes nie")
				assert_true(run.route_offers[slot][GameRun.CARD_MALUS].is_empty())
				seen[slot] += 1
				treats += 1
		assert_lte(treats, 1, "höchstens ein Werbegeschenk je Auslage")
	assert_gt(seen[0], 15, "auch der linke Deal")
	assert_gt(seen[1], 15, "und der mittlere")

# --- Werbetrommel: der erste Charm am Vertragswesen -------------------------------

func test_the_ad_drum_triples_the_treat_chance():
	assert_almost_eq(run.treat_chance(), GameRun.TREAT_CHANCE, 0.0001, "ohne Charm die Grundchance")
	run.owned_charms.append(Charm.ad_drum())
	assert_almost_eq(run.treat_chance(), GameRun.TREAT_CHANCE * 3.0, 0.0001)
	assert_lte(run.treat_chance(), 1.0, "die Chance bleibt eine Chance")

# --- Winkeladvokat: Bonus-Klauseln doppelt ----------------------------------------

## Lauf mit dem Winkeladvokaten im Dock.
func _shyster() -> void:
	run.owned_charms.append(Charm.shyster())

func test_the_shyster_doubles_the_instant_money():
	_shyster()
	_sign([DealClause.ADVANCE_PAYMENT])
	assert_eq(run.money, GameRun.ADVANCE_PAYMENT_MONEY * 2)
	assert_eq(run.deal_bonus_factor(), 2)

func test_the_shyster_doubles_the_instant_energy():
	_shyster()
	_sign([DealClause.SEED_CAPITAL])
	assert_eq(run.energy, GameRun.SEED_CAPITAL_ENERGY * 2)
	assert_eq(GameRun.instant_clause_energy(DealClause.SEED_CAPITAL, 2),
		GameRun.SEED_CAPITAL_ENERGY * 2, "die Zeremonie liest dieselbe Quelle")

func test_the_shyster_doubles_the_linear_bonuses():
	_shyster()
	_sign([DealClause.SAVINGS_BONUS, DealClause.INSURANCE_FRAUD, DealClause.GOLD_VEIN,
		DealClause.DOUBLE_LOADER, DealClause.ODDS_BONUS, DealClause.HIGH_VOLTAGE])
	assert_eq(run.deal_unused_die_bonus(), GameRun.SAVINGS_DIE_BONUS * 2)
	assert_eq(run.farkle_consolation(), GameRun.INSURANCE_FRAUD_MONEY * 2)
	assert_eq(run.gold_vein_income(), GameRun.GOLD_VEIN_MONEY * 2)
	assert_eq(run.energy_per_stage(), 4)
	assert_eq(run.side_bet_payout_factor(), 4.0)
	assert_eq(run.max_overcharge_stages(),
		run.overcharge_frame() + GameRun.HIGH_VOLTAGE_STAGES * 2)

func test_the_shyster_doubles_the_interest():
	_shyster()
	run.money = 40
	_sign([DealClause.INTEREST])
	assert_eq(run.interest_income(), 8, "4 volle Zehner, doppelt")

func test_the_shyster_multiplies_the_money_factors():
	_shyster()
	_sign([DealClause.HAPPY_HOUR])
	assert_almost_eq(run.money_gain_factor(), 4.0, 0.0001)
	run.active_deals.clear()
	_sign([DealClause.ALL_ON_RED])
	assert_almost_eq(run.money_gain_factor(), 6.0, 0.0001)

func test_the_shyster_applies_the_reductions_twice():
	# Nachlässe werden ein zweites Mal angewandt, nicht in der Zahl verdoppelt -
	# sonst höbe die Eichung das Rundenziel ganz auf.
	_shyster()
	_sign([DealClause.CASH_DISCOUNT, DealClause.CALIBRATION])
	assert_almost_eq(run.shop_price_factor(),
		GameRun.SHOP_DISCOUNT_FACTOR * GameRun.SHOP_DISCOUNT_FACTOR, 0.0001)
	assert_almost_eq(run.blind_value, float(GameRun.BASE_GOAL), 0.001, "der Akkumulator bleibt")
	assert_eq(run.effective_goal(), roundi(GameRun.BASE_GOAL
		* GameRun.CALIBRATION_FACTOR * GameRun.CALIBRATION_FACTOR))
	assert_gt(run.effective_goal(), 0, "das Ziel bleibt erreichbar")

func test_work_hardening_grows_every_fired_face():
	assert_eq(run.clause_face_growth(), 0, "ohne Unterschrift wächst nichts")
	_sign([DealClause.WORK_HARDENING])
	assert_eq(run.clause_face_growth(), GameRun.WORK_HARDENING_GROWTH)

func test_the_shyster_doubles_the_work_hardening():
	_shyster()
	_sign([DealClause.WORK_HARDENING])
	assert_eq(run.clause_face_growth(), 2 * GameRun.WORK_HARDENING_GROWTH)

func test_the_shyster_never_touches_a_malus():
	_shyster()
	run.add_energy(5)
	var before := run.energy
	_sign([DealClause.DISCHARGE, DealClause.HALF_PAYOUT])
	assert_eq(run.energy, before - GameRun.DISCHARGE_ENERGY, "die Entladung bleibt einfach")
	assert_almost_eq(run.round_payout_factor(), 0.5, 0.0001)

func test_the_shyster_does_not_stack():
	_shyster()
	_shyster()
	assert_eq(run.deal_bonus_factor(), 2, "zwei Exemplare wirken wie eines")

func test_active_deal_sides_carry_the_doubled_text():
	_shyster()
	_sign([DealClause.SAVINGS_BONUS, DealClause.BETTING_TAX])
	for side in run.active_deal_sides():
		var expected := DealClause.text_for(String(side["id"]), 2 if side["bonus"] else 1)
		assert_eq(String(side["text"]), expected, "Marke und Buchung lesen dieselbe Quelle")

func test_a_card_carries_at_most_one_malus():
	for i in 60:
		run.roll_route_offers()
		for card in run.route_offers:
			assert_lte((card[GameRun.CARD_MALUS] as Array).size(), 1)

func test_a_card_never_pairs_two_clauses_of_the_same_tag():
	for i in 60:
		run.roll_route_offers()
		for card in run.route_offers:
			var malus_tags: Array[String] = []
			for malus_id in card[GameRun.CARD_MALUS]:
				malus_tags.append_array(DealClause.tags_of(String(malus_id)))
			for bonus_id in card[GameRun.CARD_BONUS]:
				for tag in DealClause.tags_of(String(bonus_id)):
					assert_false(malus_tags.has(tag), "%s teilt das Tag %s mit einem Malus" % [bonus_id, tag])

func test_no_clause_appears_twice_in_one_offer():
	for i in 40:
		run.roll_route_offers()
		var seen: Array[String] = []
		for card in run.route_offers:
			for clause_id in GameRun.card_clauses(card):
				assert_false(seen.has(clause_id), "%s liegt doppelt aus" % clause_id)
				seen.append(clause_id)

func test_offers_never_repeat_a_clause_taken_this_block():
	# Den Stufe-1-Malustopf leerspielen (der Standard-Deal links trägt einen ONE-Malus).
	var seen: Array[String] = []
	for i in DealClause.ids_for(DealClause.Tier.ONE).size() / 3:
		run.roll_route_offers()
		var card: Dictionary = run.route_offers[0]
		var offer := String(card[GameRun.CARD_MALUS][0])
		assert_false(seen.has(offer), "%s wurde zweimal angeboten" % offer)
		seen.append(offer)
		run.take_route(0, 0, 0, 0)

func test_a_signed_raise_does_not_block_later_raises():
	# Der Wächter gilt nur der Boss-Klausel.
	_sign([DealClause.QUOTA_SURCHARGE])
	var found := false
	for i in 40:
		run.roll_route_offers()
		for card in run.route_offers:
			for clause_id in GameRun.card_clauses(card):
				found = found or GameRun.BLIND_RAISE.has(clause_id)
	assert_true(found, "ein weiterer Aufschlag darf ausliegen")

func test_the_boss_pool_gates_a_second_round_raise():
	_sign([DealClause.HIGH_EXPECTATIONS], GameRun.GOAL_BLOCK)
	for i in 20:
		run.roll_route_offers()
		for card in run.route_offers:
			assert_false(card[GameRun.CARD_MALUS].has(DealClause.HIGH_EXPECTATIONS))

func test_stress_round_offers_the_boss_conditions():
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()
	assert_eq(run.route_offers.size(), GameRun.ROUTE_OFFER_COUNT)
	for card in run.route_offers:
		assert_true(bool(card[GameRun.CARD_BOSS]))
		assert_true(card[GameRun.CARD_BONUS].is_empty(), "Boss-Karten haben keinen Bonus")
		assert_eq(DealClause.find(String(card[GameRun.CARD_MALUS][0])).tier, DealClause.Tier.BOSS)

func test_exhausted_pool_falls_back_to_repeats():
	# Lieber eine bekannte Klausel als ein leerer Platz.
	var ids: Array[String] = []
	ids.assign(DealClause.ids_for(DealClause.Tier.TWO))
	_sign(ids)
	run.round_number = 2
	var repeated := false
	for i in 40:
		run.roll_route_offers()
		if not run.route_offers[1][GameRun.CARD_MALUS].is_empty():
			repeated = true
			break
	assert_true(repeated, "der gleiche Deal hat trotzdem ein Kleingedrucktes")

# --- Boni auf den Deal-Karten: Zahl je Stufe, EIN gewichteter Topf -------------------

func test_bonus_counts_follow_the_tier():
	seed(11)
	var seen := {DealClause.Tier.ONE: {}, DealClause.Tier.TWO: {}, DealClause.Tier.THREE: {}}
	for i in 300:
		run.roll_route_offers()
		for card in run.route_offers:
			var tier := int(card[GameRun.CARD_TIER])
			seen[tier][(card[GameRun.CARD_BONUS] as Array).size()] = true
	assert_eq(seen[DealClause.Tier.ONE].keys(), [2], "Standard: immer zwei")
	assert_eq(seen[DealClause.Tier.TWO].keys(), [1], "Risiko: immer einer")
	assert_eq(seen[DealClause.Tier.THREE].keys(), [0], "Knebel: nie einer")

func test_no_bonus_lies_out_twice():
	seed(5)
	for i in 300:
		run.roll_route_offers()
		var listed := {}
		for card in run.route_offers:
			for bonus_id in card[GameRun.CARD_BONUS]:
				assert_false(listed.has(bonus_id), "%s liegt zweimal aus" % bonus_id)
				listed[bonus_id] = true

func test_boss_cards_never_carry_a_bonus():
	run.round_number = GameRun.GOAL_BLOCK
	for i in 30:
		run.roll_route_offers()
		for card in run.route_offers:
			assert_true((card[GameRun.CARD_BONUS] as Array).is_empty())

func test_every_bonus_carries_a_weight_class():
	var weights: Array = DealClause.BONUS_WEIGHTS
	assert_eq(DealClause.bonus_ids().size(), 43, "alle 43 Boni sind zurück")
	for clause_id in DealClause.bonus_ids():
		assert_true(DealClause.BONUS_CLASS.has(clause_id), "%s hat eine Klasse" % clause_id)
		assert_true(weights.has(DealClause.find(clause_id).weight), clause_id)
	for clause in DealClause.all():
		if clause.kind == DealClause.Kind.MALUS:
			assert_eq(clause.weight, 0, "%s wird nie als Bonus gezogen" % clause.id)

func test_the_draw_follows_the_weight():
	seed(5)
	var counts := {}
	var pool := DealClause.bonus_ids()
	for i in 20000:
		var picked := GameRun.pick_weighted_clause(pool)
		counts[picked] = int(counts.get(picked, 0)) + 1
	var common := int(counts.get(DealClause.SAVINGS_BONUS, 0))  # Gewicht 12
	var rare := int(counts.get(DealClause.SUPERCONDUCTOR, 0))  # Gewicht 1
	assert_eq(DealClause.find(DealClause.SAVINGS_BONUS).weight, 12)
	assert_eq(DealClause.find(DealClause.SUPERCONDUCTOR).weight, 1)
	assert_gt(common, rare * 5, "die schwache Klausel fällt viel öfter (%d gegen %d)" % [common, rare])

func test_every_bonus_can_appear_on_a_card():
	seed(7)
	var seen := {}
	for i in 2500:
		run.active_deals.clear()
		run.roll_route_offers()
		for card in run.route_offers:
			for bonus_id in card[GameRun.CARD_BONUS]:
				seen[String(bonus_id)] = true
	for clause_id in DealClause.bonus_ids():
		assert_true(seen.has(clause_id), "%s lag nie aus" % clause_id)

func test_taking_a_route_signs_bonus_and_malus_together():
	seed(3)
	for i in 40:
		run.roll_route_offers()
		var card: Dictionary = run.route_offers[0]
		if (card[GameRun.CARD_BONUS] as Array).is_empty() or (card[GameRun.CARD_MALUS] as Array).is_empty():
			continue
		var ids := GameRun.card_clauses(card)
		run.active_deals.clear()
		assert_true(run.take_route(0, 0, 0, 0))
		var signed: Array[String] = []
		for entry in run.active_deals:
			signed.append(String(entry["id"]))
		assert_eq(signed, ids, "Boni und Malus in EINEM Zug")
		return
	fail_test("kein Standardvertrag mit Bonus und Malus gefallen")

func test_the_view_state_names_the_bonuses_with_the_shyster_text():
	run.owned_charms.append(Charm.shyster())
	run.roll_route_offers()
	var card: Dictionary = run.route_view_state()["cards"][0]
	assert_false((card["bonus"] as Array).is_empty(), "der Standardvertrag trägt immer einen")
	for view: Dictionary in card["bonus"]:
		assert_eq(String(view["text"]), DealClause.text_for(String(view["id"]), 2))

func test_calibration_lowers_the_offer_preview():
	run.route_offers = [{GameRun.CARD_TIER: DealClause.Tier.TWO, GameRun.CARD_BOSS: false,
		GameRun.CARD_TREAT: false, GameRun.CARD_BONUS: [DealClause.CALIBRATION] as Array[String],
		GameRun.CARD_MALUS: [] as Array[String]}]
	assert_eq(run.blind_after_offer(0), 135, "die Eichung rechnet als Runden-Faktor mit")

# --- Klausel-Wirkungen -------------------------------------------------------------

func test_blind_raises_lift_only_their_round():
	_sign([DealClause.USURY_CLAUSE])
	assert_almost_eq(run.blind_value, 150.0, 0.001, "der Akkumulator bleibt")
	assert_eq(run.effective_goal(), 225, "+50 % in dieser Runde")
	assert_eq(run.stage_size(1), run.effective_goal(), "der Balken zieht mit")
	run.advance_round()
	assert_almost_eq(run.blind_value, 150.0 * 1.1, 0.001, "die nächste Runde kennt ihn nicht")
	assert_eq(run.effective_goal(), run.round_goal)

func test_each_raise_lifts_by_its_own_percentage():
	for clause_id: String in GameRun.BLIND_RAISE:
		var fresh := GameRun.new_run()
		fresh.sign_clauses([clause_id] as Array[String])
		assert_eq(fresh.effective_goal(), roundi(150.0 * (1.0 + float(GameRun.BLIND_RAISE[clause_id]))), clause_id)
	assert_almost_eq(float(GameRun.BLIND_RAISE[DealClause.QUOTA_SURCHARGE]), 0.10, 0.0001)
	assert_almost_eq(float(GameRun.BLIND_RAISE[DealClause.QUOTA_SURCHARGE_II]), 0.20, 0.0001)
	assert_almost_eq(float(GameRun.BLIND_RAISE[DealClause.QUOTA_SHOCK]), 0.35, 0.0001)
	assert_almost_eq(float(GameRun.BLIND_RAISE[DealClause.USURY_CLAUSE]), 0.50, 0.0001)

func test_calibration_lowers_only_its_rounds_blind():
	_sign([DealClause.CALIBRATION])
	assert_almost_eq(run.blind_value, 150.0, 0.001, "der Akkumulator bleibt")
	assert_eq(run.effective_goal(), 135, "−10 % in dieser Runde")
	run.advance_round()
	assert_eq(run.effective_goal(), run.round_goal, "die nächste Runde kennt sie nicht")

func test_signing_lifts_the_current_station_only():
	_sign([DealClause.QUOTA_SURCHARGE_II], 1)
	assert_eq(run.roadmap_goal(1), 180)
	assert_eq(run.roadmap_goal(3), GameRun.floor_to_blind(150.0 * 1.1 * 1.1))

func test_high_expectations_stays_round_scoped():
	_sign([DealClause.HIGH_EXPECTATIONS], 2)
	var goal := run.round_goal
	assert_eq(run.effective_goal(), roundi(goal * 6.0))
	assert_almost_eq(run.blind_value, 150.0, 0.001, "der Akkumulator bleibt")
	run.advance_round()
	assert_eq(run.effective_goal(), run.round_goal, "nächste Runde ist der Aufschlag fort")

func test_payout_factors_multiply():
	_sign([DealClause.DEDUCTION, DealClause.HALF_PAYOUT])
	assert_almost_eq(run.round_payout_factor(), 0.375, 0.001)

func test_money_gain_factor_only_touches_income():
	_sign([DealClause.HAPPY_HOUR])
	run.money = 0
	run.add_money(10)
	assert_eq(run.money, 20, "Einnahmen verdoppeln sich")
	run.add_money(-10)
	assert_eq(run.money, 10, "Ausgaben bleiben unangetastet")

func test_all_on_red_triples_income():
	_sign([DealClause.ALL_ON_RED])
	run.money = 0
	run.add_money(7)
	assert_eq(run.money, 21)

func test_leftover_clauses_silence_the_die_row():
	_sign([DealClause.EMPTIES])
	assert_false(run.unused_dice_pay())
	run.settle_block_deals()
	_sign([DealClause.BLACKOUT])
	assert_false(run.unused_dice_pay(), "Blackout schweigt die Reihe auch")

func test_blackout_earns_no_money_at_all():
	_sign([DealClause.BLACKOUT])
	run.money = 10
	run.add_money(25)
	assert_eq(run.money, 10, "kein Geld in dieser Runde")
	assert_eq(run.round_payout_factor(), 0.0)
	run.add_money(-4)
	assert_eq(run.money, 6, "Ausgaben laufen weiter")
	run.refund_money(3)
	assert_eq(run.money, 9, "eine Erstattung ist kein Verdienst")
	run.advance_round()
	run.add_money(5)
	assert_eq(run.money, 14, "die nächste Runde verdient wieder")

func test_high_voltage_and_stage_cap_resolve_in_order():
	assert_eq(run.max_overcharge_stages(), 5, "ohne Vertrag: voller Rahmen")
	_sign([DealClause.HIGH_VOLTAGE])
	assert_eq(run.max_overcharge_stages(), 5 + GameRun.HIGH_VOLTAGE_STAGES, "kein Deckel bei 5")
	_sign([DealClause.STAGE_CAP])
	assert_eq(run.max_overcharge_stages(), GameRun.STAGE_CAP_LIMIT + GameRun.HIGH_VOLTAGE_STAGES,
		"erst der Deckel (2), dann der Bonus (+3)")

func test_superconductor_lifts_the_cap_entirely():
	_sign([DealClause.SUPERCONDUCTOR])
	assert_eq(run.max_overcharge_stages(), GameRun.UNLIMITED_OVERCHARGE_STAGES)

func test_fuse_failure_scales_the_stages_by_four():
	_sign([DealClause.FUSE_FAILURE])
	assert_eq(run.stage_size(1), run.effective_goal())
	assert_eq(run.stage_size(2), run.effective_goal() * 4)
	assert_eq(run.cumulative_threshold(2), run.effective_goal() * 5)

func test_mains_hum_scales_the_stages_by_three():
	assert_eq(run.stage_size(2), run.effective_goal() * 2, "ohne Klausel wächst es ×2")
	_sign([DealClause.MAINS_HUM])
	assert_eq(run.stage_size(1), run.effective_goal(), "die erste Stufe bleibt das Ziel")
	assert_eq(run.stage_size(2), run.effective_goal() * 3)
	assert_eq(run.cumulative_threshold(2), run.effective_goal() * 4)

## Beide drehen an derselben Skalierung - der Sicherungsfall ist der schärfere.
func test_fuse_failure_beats_the_mains_hum():
	_sign([DealClause.MAINS_HUM, DealClause.FUSE_FAILURE])
	assert_eq(run.stage_scale(), GameRun.FUSE_FAILURE_SCALE)

func test_double_loader_mints_two_energys_per_stage():
	_sign([DealClause.DOUBLE_LOADER])
	assert_eq(run.energy_per_stage(), 2)
	var split := run.energy_split(2)
	assert_eq(int(split["stored"]), 4, "zwei Stufen prägen vier ⚡")

## Die Zeremonie fliegt EINEN Kometen je STUFE und bucht dessen Prägung bei der
## Ankunft. energy_split rechnet weiterhin in LADUNGEN - beide Zahlen müssen
## zusammenpassen, sonst plant die Vorschau anders, als gebucht wird.
func test_the_stage_arithmetic_behind_one_comet_per_stage():
	_sign([DealClause.DOUBLE_LOADER])
	assert_eq(run.energy_cap(), 5)
	var stages := 4
	var split := run.energy_split(stages)
	assert_eq(int(split["stored"]), 5, "die Börse nimmt fünf")
	assert_eq(int(split["overflow"]), 3, "die übrigen drei zahlen bar")
	# Je Stufe: erst was noch hineinpaßt, der Rest bar - genau die Aufteilung, die
	# _play_bank_discharge je Einschlag bucht. Eine Stufe kann GETEILT ankommen.
	var per_stage := run.energy_per_stage()
	var minted := 0
	var energys: Array[int] = []
	var cash: Array[int] = []
	for i in stages:
		var take := clampi(int(split["stored"]) - minted, 0, per_stage)
		energys.append(take)
		cash.append(per_stage - take)
		minted += per_stage
	assert_eq(energys, [2, 2, 1, 0] as Array[int], "die dritte Stufe kommt geteilt an")
	assert_eq(cash, [0, 0, 1, 2] as Array[int])
	var booked := 0
	for c in energys:
		booked += c
	assert_eq(booked, int(split["stored"]), "gebucht wird exakt die Vorschau")
	assert_eq(energys.size(), stages, "ein Komet je Stufe, nie zwei")

func test_shop_price_clauses_multiply():
	_sign([DealClause.INFLATION])
	assert_eq(run.shop_price(100), 125)
	_sign([DealClause.CASH_DISCOUNT])
	assert_eq(run.shop_price(100), 100, "Inflation und Skonto heben sich fast auf")
	run.settle_block_deals()
	_sign([DealClause.CASH_DISCOUNT])
	assert_eq(run.shop_price(100), 80)

func test_the_first_charm_of_the_block_is_free():
	_sign([DealClause.FREE_CHARM])
	assert_true(run.charm_is_free())
	run.consume_free_charm()
	assert_false(run.charm_is_free(), "der Gutschein verbraucht sich")

func test_fees_and_consolations_are_plain_queries():
	_sign([DealClause.SERVICE_FEE, DealClause.RIP_OFF])
	assert_eq(run.hand_fee(), GameRun.SERVICE_FEE_MONEY)
	assert_eq(run.scored_die_fee(), GameRun.RIP_OFF_PER_DIE)
	run.settle_block_deals()
	_sign([DealClause.INSURANCE_FRAUD])
	assert_eq(run.farkle_consolation(), GameRun.INSURANCE_FRAUD_MONEY)

func test_interest_pays_per_full_ten():
	_sign([DealClause.INTEREST])
	run.money = 37
	assert_eq(run.interest_income(), 3)

func test_gold_vein_pays_per_stage():
	assert_eq(run.gold_vein_income(), 0)
	_sign([DealClause.GOLD_VEIN])
	assert_eq(run.gold_vein_income(), GameRun.GOLD_VEIN_MONEY)

func test_odds_bonus_does_not_raise_the_stake():
	var bet := SideBet._from_template(_template("jackpot"))
	_sign([DealClause.ODDS_BONUS])
	assert_eq(run.side_bet_payout_factor(), 2.0)
	assert_eq(run.side_bet_stake(bet), bet.stake, "der Bonus verteuert nichts")

func test_odds_bonus_doubles_the_prize_value():
	_sign([DealClause.ODDS_BONUS])
	var bet := _ware("full_house", SideBet.Payout.PACKS)
	run.money = 50
	run.place_side_bet(bet)
	var before := run.owned_packs.size()
	var result := {"cleared": true, "best_combo_rank": SideBet.combo_rank(DiceScoring.FULL_HOUSE),
		"best_hand_score": 0, "dice_taken": 0, "farkled": false}
	run.resolve_side_bets(result)
	assert_eq(run.owned_packs.size(), before + bet.reward_count(2.0))
	# Ein Gewinn ist EIN Stück (SideBet.MAX_REWARD_CARDS) - der doppelte Wert kauft eine größere Karte.
	assert_almost_eq(float(bet.payout_value(2.0)), float(bet.payout_value()) * 2.0, 1.0,
		"der Quotenbonus verdoppelt den Wert")
	assert_gte(bet.reward_tier(2.0), bet.reward_tier())

func test_the_spotlight_clause_lights_a_combo_without_the_charm():
	_sign([DealClause.SPOTLIGHT])
	run.apply_round_start_charms()
	assert_true(DiceScoring.HAND_PRIORITY.has(run.spotlight_combo), "Rampenlicht ohne Charm")

## --- Goldener Handschlag ------------------------------------------------------

func test_golden_handshake_needs_a_hand_that_clears_the_quota():
	_sign([DealClause.GOLDEN_HANDSHAKE])
	run.round_goal = 300
	var die := DieDefinition.standard()
	assert_false(run.apply_golden_handshake(die, 299), "knapp darunter zählt nicht")
	assert_eq(die.materials.count(DieMaterial.GOLD), 0)

func test_golden_handshake_gilds_the_whole_die_once_per_round():
	_sign([DealClause.GOLDEN_HANDSHAKE])
	run.round_goal = 300
	var die := DieDefinition.standard()
	assert_true(run.apply_golden_handshake(die, 300))
	assert_eq(die.materials.count(DieMaterial.GOLD), die.materials.size(), "alle Seiten Gold")
	assert_false(run.apply_golden_handshake(DieDefinition.standard(), 900),
		"je Runde nur ein Handschlag")
	run.apply_round_start_charms()
	assert_true(run.apply_golden_handshake(DieDefinition.standard(), 900), "neue Runde, neuer Griff")

func test_golden_handshake_gilds_a_burned_in_face_too():
	_sign([DealClause.GOLDEN_HANDSHAKE])
	run.round_goal = 100
	var die := DieDefinition.standard()
	die.set_face_material(2, DieMaterial.RUBY)
	die.runes[2] = Rune.SHIELD
	assert_true(run.apply_golden_handshake(die, 100))
	assert_eq(die.materials[2], DieMaterial.GOLD, "Rune und Material sind unabhängig")
	assert_eq(die.runes[2], Rune.SHIELD, "der Einbrand bleibt")

# --- Drossel & Stresstest-Konditionen ----------------------------------------------

func test_the_stress_round_no_longer_throttles_on_its_own():
	_fill(DiceScoring.SIX_KIND, 3)
	run.round_number = GameRun.GOAL_BLOCK
	run.apply_round_start_charms()
	assert_eq(run.throttled_combos, [], "gedrosselt wird nur noch per Klausel")

func test_heat_warning_throttles_the_hottest_chip():
	_fill(DiceScoring.SIX_KIND, 3)
	_fill(DiceScoring.FULL_HOUSE, 2)
	_sign([DealClause.HEAT_WARNING])
	run.apply_round_start_charms()
	assert_eq(run.throttled_combos, [DiceScoring.SIX_KIND], "nur der heißeste")

func test_all_rounder_locks_each_played_combination():
	_sign([DealClause.ALL_ROUNDER], GameRun.GOAL_BLOCK)
	assert_true(run.note_hand_taken(DiceScoring.TWO_KIND))
	assert_eq(run.throttled_combos, [DiceScoring.TWO_KIND])
	assert_false(run.note_hand_taken(DiceScoring.TWO_KIND), "zweimal sperren ändert nichts")
	run.note_hand_taken(DiceScoring.THREE_KIND)
	assert_eq(run.throttled_combos.size(), 2)

func test_standard_protocol_locks_every_other_combination():
	_sign([DealClause.STANDARD_PROTOCOL], GameRun.GOAL_BLOCK)
	run.note_hand_taken(DiceScoring.TWO_KIND)
	assert_eq(run.throttled_combos.size(), DiceScoring.HAND_PRIORITY.size() - 1)
	assert_false(run.throttled_combos.has(DiceScoring.TWO_KIND))

func test_all_in_caps_the_round_at_one_hand():
	assert_gt(run.max_hands_this_round(), 1)
	_sign([DealClause.ALL_IN], GameRun.GOAL_BLOCK)
	assert_eq(run.max_hands_this_round(), 1)

func test_parity_conditions_set_the_filter():
	assert_eq(run.parity_filter(), DiceScoring.PARITY_ANY)
	_sign([DealClause.TILTED_FLOOR], GameRun.GOAL_BLOCK)
	assert_eq(run.parity_filter(), DiceScoring.PARITY_ODD)
	run.settle_block_deals()
	_sign([DealClause.BALANCED_SCALES], GameRun.GOAL_BLOCK)
	assert_eq(run.parity_filter(), DiceScoring.PARITY_EVEN)

func test_heat_buildup_runs_out_of_parts():
	_sign([DealClause.HEAT_BUILDUP], GameRun.GOAL_BLOCK)
	_fill(DiceScoring.TWO_KIND, 1)
	watch_signals(run)
	assert_not_null(run.destroy_fumble_part())
	assert_signal_emitted(run, "combo_parts_changed")
	assert_null(run.destroy_fumble_part(), "nichts mehr zu zerstören")

func test_active_deal_sides_feed_the_hub_tokens():
	_sign([DealClause.SAVINGS_BONUS, DealClause.EMPTIES, DealClause.HAPPY_HOUR])
	var sides := run.active_deal_sides()
	assert_eq(sides.size(), 3)
	assert_true(bool(sides[0]["bonus"]), "die Sparprämie ist ein Bonus")
	assert_false(bool(sides[1]["bonus"]), "das Leergut ist Kleingedrucktes")
	run.advance_round()
	assert_eq(run.active_deal_sides().size(), 0, "mit der Runde sind alle Seiten fort")

# --- Nebenwetten: Steuer-Einsätze und neue Ausschüttungen -------------------------

func _place(id: String) -> SideBet:
	var bet := SideBet._from_template(_template(id))
	run.place_side_bet(bet)
	return bet

func test_tax_bets_are_placeable_without_money():
	run.money = 0
	var bet := SideBet._from_template(_template("table_fee"))
	assert_true(run.can_place_side_bet(bet), "die Gebühr kommt erst beim Nehmen")
	run.place_side_bet(bet)
	assert_eq(run.money, 0, "beim Platzieren wird nichts abgebucht")

func test_per_hand_tax_is_energyd_at_every_take():
	run.money = 20
	var bet := _place("table_fee")  # $3 je Hand
	assert_eq(run.tax_side_bets(4), bet.stake)
	assert_eq(run.money, 20 - bet.stake)
	run.tax_side_bets(2)
	assert_eq(run.money, 20 - bet.stake * 2)

func test_per_die_tax_scales_with_the_hand():
	run.money = 20
	var bet := _place("dice_toll")  # $1 je Würfel
	assert_eq(run.tax_side_bets(5), bet.stake * 5)
	assert_eq(run.money, 20 - bet.stake * 5)

func test_insolvency_voids_the_tax_bet():
	run.money = 2
	var bet := _place("table_fee")  # $3 je Hand
	run.tax_side_bets(1)
	assert_true(bet.voided, "zu wenig Geld reißt die Wette ab")
	assert_eq(run.money, 2, "eine verfallene Wette bucht nichts ab")
	run.money = 50
	run.tax_side_bets(1)
	assert_eq(run.money, 50, "sie wird auch später nicht mehr besteuert")
	var won := run.resolve_side_bets({"cleared": true})
	assert_eq(won.size(), 0, "verfallen = verloren")

func test_energy_stake_is_paid_from_the_capacitor():
	var bet := SideBet._from_template(_template("feedback_loop"))
	run.energy = bet.stake_energy - 1
	assert_false(run.can_place_side_bet(bet))
	run.energy = bet.stake_energy + 1
	assert_true(run.can_place_side_bet(bet))
	run.place_side_bet(bet)
	assert_eq(run.energy, 1)

func test_energy_payout_overflow_lapses():
	var bet := _ware("feedback_loop", SideBet.Payout.ENERGY)
	run.energy = bet.stake_energy
	run.place_side_bet(bet)
	run.energy = run.energy_cap() - 1  # nur noch EINE passt hinein
	run.money = 0
	run.resolve_side_bets({"cleared": true, "stages_cleared": bet.target})
	assert_eq(run.energy, run.energy_cap(), "die Börse läuft voll")
	assert_eq(run.money, 0, "der Rest verfällt")

func test_pack_payout_lands_sealed_in_the_stash():
	var bet := _ware("shipment", SideBet.Payout.PACKS)
	run.money = 100
	run.place_side_bet(bet)
	run.resolve_side_bets({"cleared": true, "dice_taken": bet.target})
	assert_eq(run.owned_packs.size(), bet.reward_count(), "versiegelte Pakete im Lager")
	assert_not_null(bet.awarded_pack, "die Zeremonie erfährt die Sorte")

func test_grant_pack_costs_nothing():
	run.money = 10
	run.grant_pack(Pack.number_pack())
	assert_eq(run.owned_packs.size(), 1)
	assert_eq(run.money, 10)

func test_part_payout_stashes_the_named_part():
	var bet := _ware("patent", SideBet.Payout.PART)
	run.money = 100
	run.place_side_bet(bet)
	run.resolve_side_bets({"cleared": true,
		"best_combo_rank": SideBet.combo_rank(DiceScoring.FULL_HOUSE)})
	assert_eq(run.pending_parts.size(), 1)
	assert_eq(run.pending_parts[0].id, bet.reward_part_id)

func test_special_payout_grants_the_sonderposten():
	var bet := SideBet._from_template(_template("circuit_contract"))
	run.money = 100
	run.place_side_bet(bet)
	run.resolve_side_bets({"cleared": true, "stages_cleared": bet.target})
	assert_eq(run.owned_packs.size(), 1, "auch der Sonderposten kommt versiegelt")
	assert_eq(run.owned_packs[0].fixed_engraving.id, Engraving.POINTER)

func test_the_odds_bonus_spares_unique_goods():
	_sign([DealClause.ODDS_BONUS])
	var bet := SideBet._from_template(_template("circuit_contract"))
	run.money = 100
	run.place_side_bet(bet)
	run.resolve_side_bets({"cleared": true, "stages_cleared": bet.target})
	assert_eq(run.owned_packs.size(), 1, "ein Sonderposten bleibt einer")

# --- Die SERIENLÄNGE: fester Sockel, Klauseln, Wett-Schub -------------------------

## Die Serienlänge hängt an keiner Stufe: ZWEI Scheiben ab Runde 1, mehr nur gekauft
## (Spieler-Entscheid 2026-11-23).
func test_the_series_length_does_not_follow_the_tier():
	for tier: int in range(1, GameRun.TIER_MAX + 1):
		run.luck = (tier - 1) * GameRun.LUCK_PER_TIER
		assert_eq(run.series_slots(), GameRun.START_DRUM_SLOTS, "Stufe %d" % tier)

## Der DECKEL sind die sechs Scheiben der Walze (Layout E, 2026-11-25).
func test_more_than_six_slots_never_exist():
	run.owned_charms.append(Charm.shyster())
	run.drum_slots = 9
	assert_eq(GameRun.SERIES_SLOT_CAP, 6, "sechs Scheiben hat die Walze")
	assert_eq(run.series_slots(), 6)
	assert_eq(run.drum_slot_price(), -1)

## Die Presse steht im LADEN der Runde - eine ROUND-Klausel muss dort noch leben,
## sonst wären die Serien-Klauseln tote Buchstaben.
func test_a_round_clause_still_reaches_the_shop_of_its_round():
	_sign([DealClause.HAPPY_HOUR], 3)
	assert_eq(run.round_number, 3)
	# Der Laden öffnet nach der Auszahlung, die Runde rückt erst beim Schließen vor.
	assert_true(run.active_deal_sides().any(func(entry: Dictionary) -> bool:
		return String(entry["id"]) == DealClause.HAPPY_HOUR),
		"im Laden derselben Runde wirkt sie noch")
	run.advance_round()
	assert_false(run.active_deal_sides().any(func(entry: Dictionary) -> bool:
		return String(entry["id"]) == DealClause.HAPPY_HOUR),
		"in der nächsten Runde ist sie tot")

func test_the_chain_reaction_bet_pays_one_module():
	var bet := _ware("chain_reaction", SideBet.Payout.PART)
	assert_eq(bet.unlock_level, SideBet.UNLOCK_BASE)
	_sign([DealClause.ODDS_BONUS])
	run.money = 100
	run.place_side_bet(bet)
	run.resolve_side_bets({"cleared": true,
		"best_combo_rank": SideBet.combo_rank(DiceScoring.LARGE_STRAIGHT)})
	assert_eq(run.pending_parts.size(), 1, "EIN Modul wartet auf den Einbau, nicht zwei")
	assert_eq(run.pending_parts[0].id, bet.reward_part_id)

## Jede Ware kann schon im Grundstock ausliegen - der Gewinnwert entscheidet.
func test_every_ware_can_lie_out_from_round_one():
	var kinds := {}
	for i in 600:
		kinds[SideBet._from_template(_template("whale")).payout_kind] = true
	assert_false(kinds.has(SideBet.Payout.DIE), "Würfel zahlt keine Nebenwette mehr")
	for kind in [SideBet.Payout.MONEY, SideBet.Payout.PACKS, SideBet.Payout.PART,
			SideBet.Payout.ENERGY, SideBet.Payout.MULTIPLIER,
			SideBet.Payout.CATALYST, SideBet.Payout.OPERATOR, SideBet.Payout.PACK]:
		assert_true(kinds.has(kind), "Ware %d kommt vor" % kind)

## Der Würfel-Gewinn geht den Weg des Ladenkaufs: ins Ausgabefach, nie direkt in den Vorrat.
func test_die_payout_waits_in_the_tray():
	var bet := _ware("shipment", SideBet.Payout.DIE)
	run.money = 100
	run.place_side_bet(bet)
	var pool_before := run.owned_pool.duplicate()
	run.resolve_side_bets({"cleared": true, "dice_taken": bet.target})
	assert_eq(run.pending_dice.size(), 1, "der Würfel wartet im Ausgabefach")
	assert_same(bet.awarded_die, run.pending_dice[0])
	assert_eq(run.owned_pool, pool_before, "der Vorrat bleibt unberührt")

func test_a_plain_catalyst_alone_still_does_nothing():
	var uid := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND)).pack_uid
	var uids: Array[int] = [uid]
	assert_true(run.apply_series(uids, run.owned_pool[0], _seeded(4)).is_empty())

func _seeded(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng

func _p(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _count_style(style_id: String) -> int:
	var count := 0
	for def in run.owned_pool:
		if def.style_id == style_id:
			count += 1
	return count

# --- Das MULTIPLIKATOR-NETZ im Regal ---------------------------------------------

func test_the_multiplier_chance_grows_with_the_progress_tier() -> void:
	run.round_number = 1
	var first := run.shop_multiplier_chance()
	run.luck = GameRun.LUCK_PER_TIER * (GameRun.TIER_MAX - 1)
	var last := run.shop_multiplier_chance()
	assert_gt(first, 0.0, "selten, aber ab Runde 1 möglich")
	assert_gt(last, first, "und mit jeder Stufe häufiger")
	assert_lte(last, GameRun.MULTIPLIER_CHANCE_CAP)

func test_a_bet_never_takes_a_multiplier_as_its_number_stake() -> void:
	run.grant_pack(Pack.multiplier_pack())
	assert_false(run.pack_stock().has(SideBet.pack_stock_key(Pack.TYPE_NUMBER,
		Pack.TIER_NORMAL)), "das lila Netz ist kein Zahlen-Paket zum Verwetten")

## --- Projektoren: jeder ist ein Charm-Platz, zehn Ports sind die Grenze -----------

func _lay_out_projector() -> void:
	run.secret_stock.clear()
	run.secret_stock.append({
		GameRun.OFFER_KIND: GameRun.KIND_PROJECTOR, GameRun.OFFER_ITEM: null,
		GameRun.OFFER_PRICE: run.projector_price(), GameRun.OFFER_SOLD: false,
	})

func test_a_bought_projector_frees_a_charm_place():
	_fill_charm_dock()
	_lay_out_projector()
	run.energy = 99
	assert_true(run.buy_secret_offer(0))
	assert_false(run.charms_full())

func test_ten_ports_are_the_limit():
	for i in GameRun.MAX_PROJECTORS - GameRun.START_PROJECTORS:
		_lay_out_projector()
		run.energy = 99
		assert_true(run.buy_secret_offer(0))
	assert_eq(run.projector_price(), -1, "alle Ports belegt")
	_lay_out_projector()
	run.energy = 99
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.energy, 99, "kein Abzug")
	assert_eq(run.projectors, GameRun.MAX_PROJECTORS)
