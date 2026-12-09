extends SceneTree
## Sichtprobe der PRÄGEBANK als Fenster (PressBenchView, Welle 2b). Aufruf:
##   Godot --path . --resolution 1300x860 --position 4000,2400 --quit-after 600 \
##     --script tools/godot_press_bench_probe.gd
## Bilder: E:/Generated Images/Fumble/praegebank_fenster_2026-12-09/

const OUT := "E:/Generated Images/Fumble/praegebank_fenster_2026-12-09/"
const SCALE := 0.75
const POOL := Rect2(0, 0, 585, 487.5)
const U := 5.042

var frames := 0
var run: GameRun
var bench: PressBenchView
var cards: Array[Pack] = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.09, 0.07)
	back.size = Vector2(1300, 860)
	root.add_child(back)
	var stage := Control.new()
	stage.position = Vector2(16, 24)
	stage.scale = Vector2(SCALE, SCALE)
	back.add_child(stage)
	run = GameRun.new_run()
	run.route_offers.clear()
	run.owned_pool = _pool()
	var pool := Panel.new()
	pool.position = POOL.position
	pool.size = POOL.size
	stage.add_child(pool)
	var note := Label.new()
	note.text = "VORRAT (Platzhalter)"
	note.position = Vector2(20, 20)
	pool.add_child(note)
	bench = PressBenchView.new()
	stage.add_child(bench)
	bench.place(POOL, U, 1026.0)
	bench.set_run(run)
	bench.show_block(1)
	cards.append(_card(Pack.number_pack(), BossStamp.LINIE3, StampNet.value_cell(3), 2))
	cards.append(_card(Pack.material_pack(), BossStamp.WINKEL3, StampNet.material_cell(DieMaterial.RUBY), 1))
	cards.append(_card(Pack.dice_mod_pack(), BossStamp.PUNKT, StampNet.rune_cell(Rune.ECHO), 2))
	var bay: Rect2 = bench.part_rect("bench")
	print("Bank ", bay, " Zelle ", bench.cell_size(), " Streifen ", bench.part_rect("strip"),
		" Walze ", bench.part_rect("drum"), " Matrix ", bench.matrix_rect(), " Tasten ", bench.part_rect("keys"))

func _pool() -> Array[DieDefinition]:
	var out: Array[DieDefinition] = []
	var specs := [
		[[1, 2, 3, 4, 5, 6], {}],
		[[4, 4, 3, 4, 5, 6], {0: DieMaterial.RUBY}],
		[[1, 2, 4, 4, 14, 6], {4: DieMaterial.GOLD}],
		[[2, 2, 3, 4, 4, 6], {}],
		[[1, 4, 3, 4, 5, 24], {2: DieMaterial.AMBER}],
		[[4, 2, 3, 8, 5, 6], {3: DieMaterial.COPPER}],
	]
	for i in 30:
		var spec: Array = specs[i % specs.size()]
		var def := DieDefinition.standard()
		for face in 6:
			def.faces[face] = int(spec[0][face])
		for face: int in spec[1]:
			def.set_face_material(face, spec[1][face])
		out.append(def)
	return out

func _card(pack: Pack, shape: String, cell: Dictionary, charges: int) -> Pack:
	var cells: Array = []
	for i in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(cell)
	pack.stamp = BossStamp.make(shape, cells)
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name)

func _process(_delta: float) -> bool:
	frames += 1
	match frames:
		20:
			_shot("1_leer.png")
			bench.lay_card(cards[0].pack_uid)
			bench.hover_cell(1, 0)
		35:
			_shot("2_geist.png")
			bench.pin()
			bench.lay_card(cards[1].pack_uid)
			bench.rotate(1)
			bench.hover_cell(4, 3)
			bench.pin()
			bench.lay_card(cards[2].pack_uid)
			bench.set_mode(2, GameRun.PRESS_BLIND)
			bench.hover_cell(-1, -1)
		50:
			_shot("3_zwei_geheftet_eine_blind.png")
			bench.set_toggle(true)
		65:
			_shot("4_ergebnis.png")
			bench.set_toggle(false)
			bench.request_press()
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			var result := run.press_cards(bench.plan(), 1, rng)
			print("Schritte ", (result["steps"] as Array).size(), " Dauer ",
				PressBenchView.ceremony_time(result["steps"]))
			bench.play_steps(result["steps"], func() -> void: print("Zeremonie fertig"))
		95:
			_shot("5_zeremonie.png")
			bench.skip()
		110:
			_shot("6_nach_der_praegung.png")
			return true
	return false
