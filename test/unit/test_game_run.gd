extends GutTest
## Tier-1-Tests des GameRun (siehe scripts/game_run.gd): der persistente
## Run-Zustand (Geld, Pool, Charms, Gravuren, Rundenfortschritt) als reine
## Daten-Klasse - komplett ohne Szene testbar. Shop und Gravur-Station mutieren
## den Zustand ausschließlich über diese Methoden; die HUD hört auf die Signale.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.active_clauses.clear()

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

## --- Ein Weg für alle Würfel-Anzeigen: pool_changed --------------------------
## Die Instanz wird NIE getauscht (become) - wer sie hält (Rundendeck, Trays,
## Raster, Dossier), zeigt den neuen Würfel sofort; das Signal löst nur das
## Neuzeichnen aus.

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
	run.energy = GameRun.SECRET_CHARM_PRICES[Charm.RARITY_LEGENDARY]
	run.secret_stock.clear()
	run.secret_stock.append({
		GameRun.OFFER_KIND: GameRun.KIND_CHARM,
		GameRun.OFFER_ITEM: Charm.horseshoe(),
		GameRun.OFFER_PRICE: GameRun.SECRET_CHARM_PRICES[Charm.RARITY_LEGENDARY],
		GameRun.OFFER_SOLD: false,
	})
	_fill_charm_dock()
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.energy, GameRun.SECRET_CHARM_PRICES[Charm.RARITY_LEGENDARY], "kein Abzug")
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

# --- Boss-Belohnung: die Einzahlung und die Gewinne, keine Essenz ------------------

## Bis in die angenommene Boss-Runde.
func _into_boss() -> void:
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	assert_true(run.accept_boss())

func test_boss_reward_gives_no_soul_card():
	_into_boss()
	var reward := run.grant_boss_reward()
	assert_false(reward.has("soul_card"), "der Boss gibt keine Essenz mehr")
	assert_true(run.owned_packs.is_empty())
	assert_true(run.pot_payout_pending, "das Recht, den Topf zu nehmen")

func test_boss_reward_pays_once():
	_into_boss()
	assert_false(run.grant_boss_reward().is_empty())
	assert_true(run.grant_boss_reward().is_empty(), "nur einmal")

func test_boss_reward_costs_nothing_and_leaves_the_pool_alone():
	_into_boss()
	run.money = 40
	var before: Array[String] = []
	for pool_die in run.owned_pool:
		before.append(pool_die.essence_id)
	run.grant_boss_reward()
	assert_eq(run.money, 40, "gewonnen, nicht gekauft; der Topf zahlt erst beim Kassieren")
	assert_eq(run.owned_pool.size(), GameRun.POOL_SIZE)
	for i in run.owned_pool.size():
		assert_eq(run.owned_pool[i].essence_id, before[i], "und unangetastet")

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
	# Blind entlädt alle Ladungen - danach ist die Karte fort.
	run.purchase_pack(Pack.number_pack(), 0)
	assert_eq(run.owned_packs.size(), 1)
	run.energy = 1
	run.rig.add(Expansion.ENTLADER)
	run.press_cards([{"uid": run.owned_packs[0].pack_uid}], _seeded(4), true)
	assert_eq(run.owned_packs.size(), 0, "die Prägung verbraucht sie")

# --- Das Magazin: uid, Ordnung, Deckel -------------------------------------------

func test_stashed_packs_carry_unique_uids():
	run.grant_pack(Pack.number_pack())
	run.grant_pack(Pack.material_pack())
	run.grant_packs([Pack.material_pack(), Pack.number_pack()] as Array[Pack])
	var seen := {}
	for pack in run.owned_packs:
		assert_gt(pack.pack_uid, 0, "jedes eingelagerte Paket trägt eine uid")
		assert_false(seen.has(pack.pack_uid), "keine uid doppelt")
		seen[pack.pack_uid] = true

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
	run.grant_packs([Pack.material_pack(), Pack.number_pack(),
		Pack.catalyst(Pack.CATALYST_GROUND), Pack.number_pack()] as Array[Pack])
	run.tidy_packs()
	var shelves: Array[String] = []
	for pack in run.owned_packs:
		shelves.append(Pack.shelf_of(pack))
	assert_eq(shelves, [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_NUMBER,
		Engraving.CATEGORY_MATERIAL, Pack.SHELF_SPECIAL] as Array[String],
		"Sortenfolge = SHELF_ORDER")
	assert_lt(run.owned_packs[0].pack_uid, run.owned_packs[1].pack_uid,
		"gleicher Inhalt: die uid bricht den Gleichstand")

## Das Magazin ist IMMER nach Typ sortiert (Spieler-Wunsch 2026-10-28): eine
## Lieferung landet unter ihresgleichen, ohne Aufräum-Doppelklick - Material-Stempel
## nach dem häufigsten Material ihres Netzes.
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

func _material_card(material_id: String) -> Pack:
	var pack := Pack.material_pack()
	var cells: Array[Dictionary] = [StampNet.material_cell(material_id),
		StampNet.material_cell(material_id)]
	pack.stamp = BossStamp.make(BossStamp.PAAR, cells)
	return pack

# --- Das SORTEN-MODELL des Magazins (Welle 29) -------------------------------------

## Die Sorte IST das Tablett: je Pack.SHELF_ORDER-Eintrag eines.
func test_the_sort_decides_the_tray():
	var number := run.grant_pack(Pack.number_pack())
	var material := run.grant_pack(Pack.material_pack())
	var special := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_eq(run.pack_tray_of(number.pack_uid), 0, "Zahlen liegen im ersten Tablett")
	assert_eq(run.pack_tray_of(material.pack_uid), 1)
	assert_eq(run.pack_tray_of(special.pack_uid), 2, "der Sonderbestand im letzten")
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
	run.owned_packs.remove_at(0)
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
	assert_eq(run.next_pack_spot(Pack.operator_pack(StampNet.OP_DOUBLER)), Vector2i(2, 0),
		"ein Operator ist Sonderbestand")

## Freie Quellen zerfallen nie; nur der KAUF hält am vollen Lager (STORE_CAPACITY).
func test_free_grants_never_fizzle_but_a_full_store_stops_the_purchase():
	for i in 120:
		assert_not_null(run.grant_pack(Pack.number_pack()), "Platz %d" % i)
	run.money = 500
	var before := run.money
	assert_false(run.purchase_pack(Pack.number_pack(), 5))
	assert_eq(run.money, before, "am vollen Lager wird nichts gebucht")
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY, "das Lager ist voll")
	assert_eq(run.store_waiting_count(), 120 - GameRun.STORE_CAPACITY, "der Rest wartet")

func test_a_multi_grant_lands_everything():
	var landed := run.grant_packs([Pack.number_pack(), Pack.material_pack(),
		Pack.material_pack(), Pack.number_pack()] as Array[Pack])
	assert_eq(landed.size(), 4)
	for pack in landed:
		assert_not_null(pack, "nichts zerfällt")
	assert_eq(run.owned_packs.size(), 4)

func test_the_boss_reward_never_fizzles():
	_into_boss()
	for i in GameRun.STORE_CAPACITY:
		run.grant_pack(Pack.number_pack())
	run.pot.gems[100] = 8
	run.grant_boss_reward()
	var prizes := run.pot_prizes.duplicate()
	assert_false(prizes.is_empty())
	assert_false(run.take_pot().is_empty(), "ein volles Lager sperrt nichts")
	var ware := 0
	for item: Dictionary in prizes:
		ware += 1 if String(item["kind"]) == PotPrize.ITEM_STAMP or String(item["kind"]) == PotPrize.ITEM_SOUL else 0
	assert_eq(run.store_waiting_count(), ware, "die Ware wartet")

# --- Rundenfortschritt: Etappen und Boss auf Ansage ------------------------------

func test_advance_round_grows_by_the_leg_round():
	var want := float(GameRun.BASE_GOAL)
	for leg in range(2, GameRun.LEG_ROUNDS + 1):
		run.advance_round()
		want *= 1.0 + GameRun.blind_growth(leg)
	assert_eq(run.round_number, GameRun.LEG_ROUNDS)
	assert_eq(run.leg_round, GameRun.LEG_ROUNDS)
	assert_almost_eq(run.blind_value, want, 0.001, "der Akkumulator bleibt exakt")
	assert_eq(run.round_goal, GameRun.floor_to_blind(want), "abwärts gerundet")

func test_blind_growth_climbs_five_points_per_leg_round():
	var base := GameRun.BLIND_GROWTH_BASE
	var step := GameRun.BLIND_GROWTH_STEP
	assert_almost_eq(GameRun.blind_growth(1), base, 0.0001)
	assert_almost_eq(GameRun.blind_growth(2), base + step, 0.0001)
	assert_almost_eq(GameRun.blind_growth(4), base + 3 * step, 0.0001)
	assert_almost_eq(GameRun.blind_growth(5), base + 4 * step, 0.0001, "ein Aufschub wächst weiter")

func test_the_goal_floors_to_multiples_of_5():
	assert_eq(GameRun.floor_to_blind(663.0), 660)
	assert_eq(GameRun.floor_to_blind(165.0), 165)
	assert_eq(GameRun.floor_to_blind(664.99), 660)
	assert_eq(GameRun.floor_to_blind(3.0), GameRun.BLIND_ROUNDING, "nie unter 5")

func test_after_four_rounds_the_boss_is_offered():
	for i in GameRun.LEG_ROUNDS - 1:
		run.advance_round()
		assert_false(run.boss_pending())
	run.advance_round()
	assert_true(run.boss_pending(), "nach der letzten Runde der Etappe liegt das Angebot")
	assert_eq(run.round_number, GameRun.LEG_ROUNDS + 1)
	var offer: Dictionary = run.leg_state()["offer"]
	assert_true(DealClause.boss_ids().has(String(offer["clause"]["id"])))
	assert_false(offer.has("soul"), "keine Essenz im Angebot")
	assert_eq(int(offer["pot_value"]), run.pot.value())
	assert_eq(int(offer["boss_gems"]), run.boss_pot_value(), "die Karte nennt den genauen Wert")

func test_the_boss_goal_is_two_and_a_half_blinds():
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	var value := run.blind_value
	assert_eq(run.boss_goal(DealClause.ALL_IN), GameRun.floor_to_blind(value * 2.5))
	assert_eq(run.boss_goal(DealClause.HIGH_EXPECTATIONS), GameRun.floor_to_blind(value * 5.0))
	run.accept_boss()
	assert_true(run.is_boss_round())
	assert_eq(run.round_goal, run.boss_goal())
	assert_almost_eq(run.blind_value, value, 0.0001, "der Blind wächst in der Boss-Runde nicht")
	assert_true(run.active_clause_sides().size() == 1, "die Kondition ist unterschrieben")

## Spielt den Lauf bis vor den Boss k (1-basiert) mit `delays` Aufschüben je Etappe.
func _blind_before_boss(k: int, delays: int) -> float:
	run = GameRun.new_run()
	for leg in k:
		for i in GameRun.LEG_ROUNDS:
			run.advance_round()
		for d in delays:
			run.postpone_boss()
			run.advance_round()
		if leg < k - 1:
			run.accept_boss()
			run.grant_boss_reward()
			run.advance_round()
	assert_true(run.boss_pending())
	return run.blind_value

## Der Blind vor Boss k nach der Regel des Bauplans: die erste Runde wächst nicht, jede weitere
## normale Runde um blind_growth(leg_round), die Boss-Runde nicht; delays Aufschübe je Etappe.
static func _plan_blind(k: int, delays: int) -> float:
	var value := float(GameRun.BASE_GOAL)
	for leg in k:
		for leg_round in range(1, GameRun.LEG_ROUNDS + delays + 1):
			if leg == 0 and leg_round == 1:
				continue
			value *= 1.0 + GameRun.blind_growth(leg_round)
	return value

func test_the_blind_before_each_boss_follows_the_build_plan():
	for k in GameRun.BOSS_COUNT:
		assert_almost_eq(_blind_before_boss(k + 1, 0), _plan_blind(k + 1, 0), 1.0, "vor Boss %d" % (k + 1))
	assert_gt(_plan_blind(2, 0), 1.3 * _plan_blind(1, 0), "der Blind wächst je Etappe deutlich")

func test_one_postponement_per_leg_follows_the_build_plan():
	for k in 3:
		assert_almost_eq(_blind_before_boss(k + 1, 1), _plan_blind(k + 1, 1), 1.0, "vor Boss %d" % (k + 1))

func test_postponing_plays_another_growing_round_and_raises_the_number():
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	var value := run.blind_value
	assert_true(run.postpone_boss())
	assert_false(run.boss_pending())
	assert_false(run.is_boss_round())
	assert_almost_eq(run.blind_value, value * (1.0 + GameRun.blind_growth(GameRun.LEG_ROUNDS + 1)), 0.001)
	run.advance_round()
	assert_true(run.boss_pending(), "nach der Aufschub-Runde ein neues Angebot")
	assert_eq(int(run.leg_state()["offer"]["boss_gems"]), GameRun.BOSS_POT_GEMS, "der Aufschub hebt die Boss-Einzahlung nicht")
	assert_eq(run.boss_deals().size(), GameRun.DEAL_OFFER_COUNT, "das neue Angebot trägt neue Deals")

func test_a_new_offer_never_repeats_the_last_condition():
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	for i in 30:
		var last := String(run.boss_offer["clause"])
		run.postpone_boss()
		run.advance_round()
		assert_ne(String(run.boss_offer["clause"]), last)

func test_after_the_boss_a_new_leg_begins():
	_into_boss()
	run.grant_boss_reward()
	assert_true(run.pot_payout_pending, "nach dem Boss-Sieg wird der Topf genommen")
	run.take_pot()
	run.advance_round()
	assert_false(run.is_boss_round())
	assert_eq(run.leg_round, 1)
	assert_eq(run.postponed, 0)
	assert_eq(run.bosses_beaten, 1)
	assert_true(run.active_clause_sides().is_empty(), "die Kondition ist abgerechnet")

func test_the_fifth_boss_wins_the_run():
	for k in GameRun.BOSS_COUNT:
		_into_boss()
		var reward := run.grant_boss_reward()
		assert_eq(bool(reward["won"]), k == GameRun.BOSS_COUNT - 1)
		if k < GameRun.BOSS_COUNT - 1:
			run.advance_round()
	assert_true(run.run_won())

func _win_the_run() -> void:
	for k in GameRun.BOSS_COUNT:
		_into_boss()
		run.grant_boss_reward()
		if k < GameRun.BOSS_COUNT - 1:
			run.advance_round()

func test_the_final_boss_asks_about_ten_thousand():
	for k in GameRun.BOSS_COUNT - 1:
		_into_boss()
		run.grant_boss_reward()
		run.advance_round()
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	# Die Kondition ist gewürfelt; Hohe Erwartungen verdoppelt das Ziel und zählt hier nicht.
	var clause := ""
	for id: String in DealClause.boss_ids():
		if id != DealClause.HIGH_EXPECTATIONS:
			clause = id
			break
	var goal := run.boss_goal(clause)
	assert_between(goal, 9000, 11000, "der fünfte Boss fordert etwa 10 000")

func test_the_won_run_offers_the_pot_and_waits_for_endless():
	_win_the_run()
	assert_true(run.pot_payout_pending, "auch der letzte Boss zahlt den Topf")
	assert_true(run.victory_pending())
	assert_false(bool(run.leg_state()["endless"]))
	assert_true(run.enter_endless())
	assert_false(run.victory_pending())
	assert_false(run.enter_endless(), "nur einmal")
	assert_true(run.run_won())

func test_endless_stages_grow_ever_faster():
	_win_the_run()
	run.enter_endless()
	run.take_pot()
	var blind := run.blind_value
	run.advance_round()
	assert_eq(run.endless_stage(), 1)
	assert_almost_eq(run.blind_value, blind * (1.0 + GameRun.blind_growth(1) + GameRun.ENDLESS_GROWTH_STEP), 0.01)
	var stage_gain: Array[float] = []
	for k in 3:
		var start := run.blind_value
		for i in GameRun.LEG_ROUNDS:
			run.advance_round()
		assert_true(run.accept_boss(), "Endlos-Boss %d" % (k + 1))
		run.grant_boss_reward()
		run.take_pot()
		run.advance_round()
		stage_gain.append(run.blind_value / start)
	assert_eq(run.endless_stage(), 4)
	assert_gt(stage_gain[1], stage_gain[0])
	assert_gt(stage_gain[2], stage_gain[1])
	var reward := run.leg_state()
	assert_false(bool(reward["won"]), "endlos gibt es keinen Sieg mehr")

func test_endless_projection_matches_the_played_blind():
	_win_the_run()
	run.enter_endless()
	run.take_pot()
	var ahead := run.projected_blind(run.round_number + 2)
	run.advance_round()
	run.advance_round()
	assert_eq(run.effective_goal(), ahead)

func test_projected_blind_reads_the_curve_ahead():
	var g := func(leg: int) -> float: return 1.0 + GameRun.blind_growth(leg)
	var b := float(GameRun.BASE_GOAL)
	assert_eq(run.projected_blind(1), GameRun.BASE_GOAL)
	for leg in range(2, GameRun.LEG_ROUNDS + 1):
		b *= g.call(leg)
	var last := GameRun.LEG_ROUNDS
	assert_eq(run.projected_blind(last), GameRun.floor_to_blind(b))
	assert_eq(run.projected_blind(last + 1), GameRun.floor_to_blind(b), "die Boss-Runde nennt den Blind")
	assert_eq(run.projected_blind(last + 2), GameRun.floor_to_blind(b * g.call(1)))

func test_advance_round_remembers_the_played_blind():
	var played := run.effective_goal()
	run.advance_round()
	assert_eq(run.blind_history, [played] as Array[int], "die Historie merkt den wirklich gespielten")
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

# --- Testhilfen: Zufalls-Essenzen (Testmodus) -------------------------------------

func test_randomize_all_essences_gives_every_die_a_real_soul():
	run.randomize_all_essences()
	for die in run.owned_pool:
		assert_not_null(Essence.by_id(die.essence_id), "echte Essenz: %s" % die.essence_id)

func test_randomize_all_essences_deals_instead_of_drawing():
	# Ausgeteilt, nicht gewürfelt: 30 Würfel aus 33 Essenzen heißt 30 verschiedene -
	# nur so liegen alle Raritätsstufen zum Vergleich nebeneinander.
	run.randomize_all_essences()
	var seen := {}
	for die in run.owned_pool:
		seen[die.essence_id] = true
	assert_eq(seen.size(), run.owned_pool.size(), "keine Essenz doppelt")

func test_randomize_all_essences_covers_every_rarity():
	# Gesät: ausgeteilt werden 30 von 33 Essenzen - fielen die drei Übrigen zufällig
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

func test_clear_all_essences_takes_every_soul():
	run.randomize_all_essences()
	run.clear_all_essences()
	for die in run.owned_pool:
		assert_eq(die.essence_id, "", "Essenz entfernt")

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

# --- Boss-Konditionen -------------------------------------------------------------

## Unterschreibt Klauseln direkt (ohne Angebot).
func _sign(clause_ids: Array, in_round: int = 1) -> void:
	run.round_number = in_round
	var typed: Array[String] = []
	typed.assign(clause_ids)
	run.sign_clauses(typed)

func test_only_boss_conditions_exist():
	for clause in DealClause.all():
		assert_eq(clause.tier, DealClause.Tier.BOSS, clause.id)
	assert_eq(DealClause.boss_ids().size(), DealClause.all().size())

func test_a_condition_lives_only_in_its_round():
	_sign([DealClause.ALL_IN], 3)
	assert_eq(run.max_hands_this_round(), 1)
	run.round_number = 4
	assert_gt(run.max_hands_this_round(), 1, "in der nächsten Runde ist sie tot")

func test_all_rounder_locks_each_played_combination():
	_sign([DealClause.ALL_ROUNDER])
	assert_true(run.note_hand_taken(DiceScoring.TWO_KIND))
	assert_eq(run.throttled_combos, [DiceScoring.TWO_KIND])
	assert_false(run.note_hand_taken(DiceScoring.TWO_KIND), "zweimal sperren ändert nichts")
	run.note_hand_taken(DiceScoring.THREE_KIND)
	assert_eq(run.throttled_combos.size(), 2)

func test_standard_protocol_locks_every_other_combination():
	_sign([DealClause.STANDARD_PROTOCOL])
	run.note_hand_taken(DiceScoring.TWO_KIND)
	assert_eq(run.throttled_combos.size(), DiceScoring.HAND_PRIORITY.size() - 1)
	assert_false(run.throttled_combos.has(DiceScoring.TWO_KIND))

func test_all_in_caps_the_round_at_one_hand():
	assert_gt(run.max_hands_this_round(), 1)
	_sign([DealClause.ALL_IN])
	assert_eq(run.max_hands_this_round(), 1)

func test_parity_conditions_set_the_filter():
	assert_eq(run.parity_filter(), DiceScoring.PARITY_ANY)
	_sign([DealClause.TILTED_FLOOR])
	assert_eq(run.parity_filter(), DiceScoring.PARITY_ODD)
	run.settle_clauses()
	_sign([DealClause.BALANCED_SCALES])
	assert_eq(run.parity_filter(), DiceScoring.PARITY_EVEN)

func test_round_start_throttles_nothing_on_its_own():
	_fill(DiceScoring.SIX_KIND, 3)
	run.apply_round_start_charms()
	assert_eq(run.throttled_combos, [] as Array[String])

func test_active_deal_sides_feed_the_hub_tokens():
	_sign([DealClause.PENALTY_FEE])
	var sides := run.active_clause_sides()
	assert_eq(sides.size(), 1)
	assert_false(bool(sides[0]["bonus"]))
	run.advance_round()
	assert_eq(run.active_clause_sides().size(), 0, "mit der Runde ist die Seite fort")

func test_grant_pack_costs_nothing():
	run.money = 10
	run.grant_pack(Pack.number_pack())
	assert_eq(run.owned_packs.size(), 1)
	assert_eq(run.money, 10)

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
