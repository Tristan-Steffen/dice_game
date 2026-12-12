extends SceneTree
## Sichtprobe SEELEN-KARTEN (docs/plan_seelen_karten.md): Seelen-Karte in Magazin und Walze,
## Geist über einer Bucht samt Vergleich, nach dem Prägen, Seelen-Paket im Hub, Deal-Wahl,
## Hub-Startseite mit „Diese Runde“, Werkstatt in Ruhe. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1800 \
##     --script tools/godot_soul_card_probe.gd

const OUT := "E:/Generated Images/Fumble/seelen_karten_2026-12-10/"
const SETTLE := 60
const CAP := 600

var game: Node
var started := false
var step := 0
var wait := 0
var ready_at := -1
var uids: Array[int] = []
## Bucht, über der der Zeiger stehen soll (-1 = keine).
var aim_bay := -1
var pit_asked := false

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _run() -> GameRun:
	return game.get("run")

func _bench() -> PressBenchView:
	return (game.get("table_screen") as TableScreen).press_bench

func _cam() -> CameraRig:
	return game.get("camera_rig")

func _pcv() -> PackChoiceView:
	return game.get("pack_choice_view")

func _still() -> bool:
	return not _cam().is_animating

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")

## Der INFO-SCHIRM wie unter einem Zeiger über der Mitte einer Bucht. Off-screen klemmt das
## System den echten Zeiger, darum fragt die Probe den Schreiber selbst - nach scene_root.
func _aim() -> void:
	if aim_bay < 0:
		return
	var px := _bench().bay_rect(aim_bay).get_center()
	game.call_deferred("_write_press_bench_hint", px, Vector2.ZERO, 0, -1)

func _steps() -> Array:
	var bench := _bench()
	var run := _run()
	return [
		["1_magazin_und_walze", func() -> void:
			# Würfel 2 trägt schon eine Seele: der Vergleich nennt, was weicht.
			run.owned_pool[1].essence_id = Essence.NEON
			run.note_pool_changed()
			for soul: String in [Essence.ARGON, Essence.XENON]:
				uids.append(run.grant_pack(Pack.essence_card(soul)).pack_uid)
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true)
			game.call("_bench_show_block", 0)
			(game.get("table_screen") as TableScreen).workshop_window.slot_pack(uids[0]),
			func() -> bool: return _cam().mode == CameraRig.Mode.WORKSHOP and _still()],
		["2_geist_und_vergleich", func() -> void:
			bench.hover_cell(1, 0)
			aim_bay = 1,
			func() -> bool: return not bench.soul_ghost().is_empty()],
		["3_nach_dem_praegen", func() -> void:
			bench.pin()
			aim_bay = -1
			bench.request_press(),
			func() -> bool: return not bench.ceremony_running()],
		["4_seelen_paket_hub", func() -> void:
			bench.clear()
			run.money += 200
			run.purchase_card_pack(CardPack.make(CardPack.SORT_SOUL, CardPack.QUALITY_FINE), 0),
			func() -> bool:
				return _pcv().mode() == PackChoiceView.MODE_CARDS and _pcv().choosing() and _still()],
		["5_deal_wahl", func() -> void:
			pit_asked = false
			_pcv().confirmed.emit([]),
			func() -> bool:
				# Erst wenn die Öffnung samt ihrem Rahmen fort ist, zur Grube.
				if _pcv().mode() != PackChoiceView.MODE_NONE or not _still():
					return false
				if not pit_asked:
					pit_asked = true
					game.call("_zoom_to_mode", CameraRig.Mode.PIT, true)
					return false
				if _cam().mode != CameraRig.Mode.PIT or not _still():
					return false
				game.call("_on_route_selected", 1)
				return true],
		["6_hub_diese_runde", func() -> void:
			game.call("_on_deal_signed", 1)
			game.call("_zoom_to_mode", CameraRig.Mode.HUB, true),
			func() -> bool: return _cam().mode == CameraRig.Mode.HUB and _still()],
		["7_werkstatt_ruhe", func() -> void:
			game.call("_zoom_to_mode", CameraRig.Mode.WORKSHOP, true),
			func() -> bool: return _cam().mode == CameraRig.Mode.WORKSHOP and _still()],
	]

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12500:
		return false
	_aim()
	var steps := _steps()
	if step >= steps.size():
		var hub: HubView = (game.get("table_screen") as TableScreen).hub
		print("PROBE fertig, Hub-Schaltung '%s', Seele Wuerfel 2: %s" % [hub.round_circuit_title(),
			_run().owned_pool[1].essence_id])
		return true
	var entry: Array = steps[step]
	var name := String(entry[0])
	if wait == 0:
		(entry[1] as Callable).call()
		ready_at = -1
	wait += 1
	if ready_at < 0 and ((entry[2] as Callable).call() or wait > CAP):
		ready_at = wait
		if wait > CAP:
			print("ZEITUEBERSCHREITUNG %s" % name)
	if ready_at >= 0 and wait - ready_at >= SETTLE:
		var info := _bench().info_view()
		var body: PressBenchBody = game.get("press_bench_body")
		print("PROBE %s: fassung %s" % [name, body.soul_preview(1) if body != null else {}])
		print("PROBE %s: geist %s vergleich %s notiz '%s' plan %d fehler '%s'" % [name,
			_bench().soul_ghost(), _bench().soul_compare(1), info.compare_note() if info != null else "",
			_bench().plan().size(), _bench().error_text()])
		_shot(name)
		step += 1
		wait = 0
	return false
