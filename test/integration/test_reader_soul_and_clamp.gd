extends GutTest
## Seele und Erdungsklemme in einem LESER (Plan docs/plan_stempel_riegel.md, Entscheid j):
## stecken, Würfel-Spalte wählen bzw. ohne Lage stecken, PRÄGEN bucht, der Riegel brennt aus.

const POOL := Rect2(2916.4, 1994.8, 664.2, 551.2)
const U := 5.042
const EDGE := 72.0
const ROW := 1

var run: GameRun
var view: PressBenchView

func before_each() -> void:
	run = GameRun.new_run()
	run.energy = 3
	var pool: Array[DieDefinition] = []
	for i in 30:
		pool.append(DieDefinition.fixed(3, "fest %d" % i))
	run.owned_pool = pool
	run.round_number = ROW + 1  # Brett A trägt Block ROW
	view = PressBenchView.new()
	add_child_autofree(view)
	view.place(POOL, U, 0.0, EDGE)
	view.set_run(run)

func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng

func _reader_of(uid: int) -> int:
	for k in PressBenchView.READERS:
		if int(view.reader_state(k)["uid"]) == uid:
			return k
	return -1

func test_a_soul_in_a_reader_picks_its_column_and_presses() -> void:
	var soul := run.grant_pack(Pack.essence_card(Essence.ARGON))
	assert_true(view.pick_up(soul.pack_uid), "die Seele steckt")
	assert_ne(_reader_of(soul.pack_uid), -1, "in einem Leser")
	assert_eq(view.active_uid(), soul.pack_uid, "und ist aktiv")
	var over := view.soul_rect(2).get_center()
	view.hover_at(over)
	assert_eq(String(view.held()["over"]), "soul", "über der Fassung")
	assert_true(bool(view.held()["valid"]))
	assert_false(view.soul_ghost().is_empty(), "der Geist der Seele")
	assert_false((view.bay_state(0, 2)["soul_ghost"] as Dictionary).is_empty(), "die Fassung zeigt ihn")
	assert_true((view.bay_state(1, 2)["soul_ghost"] as Dictionary).is_empty(), "nur auf ihrem Brett")
	assert_true(view.click(over), "Klick heftet die Seele an die Spalte")
	var plan := view.plan()
	assert_eq(plan.size(), 1)
	assert_eq(String(plan[0]["seat"]), GameRun.PRESS_SEAT_SOUL)
	assert_eq(int(plan[0]["die"]), ROW * PressBenchView.BLOCK + 2)
	assert_ne(_reader_of(soul.pack_uid), -1, "geheftet steckt sie weiter im Leser")
	var result := run.press_cards(plan, _rng())
	assert_false(result.is_empty(), "PRÄGEN bucht")
	assert_eq(run.owned_pool[ROW * PressBenchView.BLOCK + 2].essence_id, Essence.ARGON)
	assert_true((result["burned"] as Array).has(soul.pack_uid), "der Riegel brennt aus")
	assert_null(run.pack_by_uid(soul.pack_uid))

func test_a_click_anywhere_in_the_column_seats_the_soul_above_it() -> void:
	var soul := run.grant_pack(Pack.essence_card(Essence.ARGON))
	view.pick_up(soul.pack_uid)
	var cell := view.board_cell_rect(Vector2i(4, 3)).get_center()
	view.hover_at(cell)
	assert_eq(String(view.held()["over"]), "soul", "auch über dem Brett gilt die Spalte")
	assert_true(view.click(cell))
	assert_eq(String(view.plan()[0]["seat"]), GameRun.PRESS_SEAT_SOUL, "nie aufs Brett")
	assert_eq(int(view.plan()[0]["die"]), ROW * PressBenchView.BLOCK + 4)

func test_the_clamp_takes_a_reader_without_placement_and_presses_free() -> void:
	var clamp := run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	assert_true(view.pick_up(clamp.pack_uid), "die Klemme steckt")
	assert_ne(_reader_of(clamp.pack_uid), -1, "in einem Leser")
	var number := Pack.number_pack()
	number.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)])
	number.charges = 1
	number.charges_max = 1
	run.grant_pack(number)
	view.pick_up(number.pack_uid)
	var at := view.board_cell_rect(Vector2i(0, 0)).get_center()
	view.hover_at(at)
	assert_true(view.click(at))
	assert_eq(view.reserved_uids().size(), 2, "zwei von drei Lesern")
	var plan := view.plan()
	assert_eq(plan.size(), 2, "Brett und Klemme stehen im Plan")
	var before := run.presses_this_round
	var result := run.press_cards(plan, _rng())
	assert_false(result.is_empty())
	assert_true(bool(result["free"]), "geerdet: die Prägung zählt nicht")
	assert_eq(run.presses_this_round, before)
	assert_true(run.press_allowed(), "es darf noch einmal geprägt werden")

func test_soul_and_clamp_count_against_the_readers() -> void:
	run.grant_pack(Pack.essence_card(Essence.ARGON))
	var uids: Array[int] = []
	uids.append(run.owned_packs.back().pack_uid)
	uids.append(run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND)).pack_uid)
	var number := Pack.number_pack()
	number.charges = 1
	uids.append(run.grant_pack(number).pack_uid)
	var second := Pack.number_pack()
	second.charges = 1
	uids.append(run.grant_pack(second).pack_uid)
	for uid in uids:
		assert_true(view.pick_up(uid))
	assert_true(view.readers_full(), "4/4")
	var fourth := Pack.number_pack()
	fourth.charges = 1
	assert_false(view.pick_up(run.grant_pack(fourth).pack_uid))
	assert_eq(view.deny_reason(), "readers")
