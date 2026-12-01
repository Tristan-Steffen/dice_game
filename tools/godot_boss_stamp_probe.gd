extends SceneTree
## Sichtprobe der BOSS-STEMPEL, Runde 2 (2026-12-01): der Rahmen der Deal-Wahl (Karten in der
## Grube und die Hub-Seite BOSS-WÜRFEL), eine gewählte Karte mit angeheftetem Geist, eine
## Lage über die Kante, nach der Unterschrift und die Boss-Runde. Seit der Rückkehr der
## Bonus-Klauseln auch die Boni auf den Karten und die schwerste Karte (zwei lange Boni,
## ein langer Malus, der größte Stempel). Mißt Netz-Zelle und Karten-Stempel-Zelle in
## Bildschirm-px. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 1500 \
##     --script tools/godot_boss_stamp_probe.gd
## Bilder: E:/Generated Images/Fumble/bonus_rueckkehr_2026-12-01/

const OUT := "E:/Generated Images/Fumble/bonus_rueckkehr_2026-12-01/"

var game: Node
var started := false
var step := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("Bild: ", name)

func _rig() -> CameraRig:
	return game.get("camera_rig") as CameraRig

func _desk() -> DealDeskView:
	return game.get("deal_desk") as DealDeskView

func _screen() -> TableScreen:
	return game.get("table_screen") as TableScreen

## Ein Display-Rechteck auf dem Bildschirm: Kantenlänge in Bildschirm-px (Mittel aus Breite und Höhe).
func _screen_side(rect: Rect2) -> float:
	var cam := root.get_camera_3d()
	var a := cam.unproject_position(_screen().pixel_to_world(rect.position))
	var b := cam.unproject_position(_screen().pixel_to_world(rect.end))
	return (absf(b.x - a.x) + absf(b.y - a.y)) * 0.5

func _measure(label: String) -> void:
	var desk := _desk()
	var cell := desk.get_global_transform() * desk.cell_rect(0)
	print(label, " Netz-Zelle: ", _screen_side(cell), " Bildschirm-px (Display ", cell.size.x, ")")
	var route := game.get("route_choice") as RouteChoiceView
	for card in route.cards():
		var tile := card.find_child("Cell_0", true, false) as Control
		if tile != null:
			print(label, " Karten-Stempel-Zelle ", card.name, ": ", _screen_side(tile.get_global_rect()),
				" Bildschirm-px (Display ", tile.size.x, ")")
	var stamp := desk.find_child("Stamp", true, false) as Control
	if stamp != null:
		var own := stamp.find_child("Cell_0", false, false) as Control
		print(label, " Stempel der Seite: ", _screen_side(own.get_global_rect()), " Bildschirm-px")
	var center := (desk.get_global_transform() * desk.cell_rect(4)).get_center()
	print(label, " Klick auf Netz-Zelle aus der Grube weitergereicht: ",
		game.call("_screen_forwards_pixel", center, true), " Modus ", _rig().mode,
		" Rahmen ", game.get("_deal_framed"))

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2000:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 6000:
		return false
	wait += 1
	if wait < 70:
		return false
	wait = 0
	var run := game.get("run") as GameRun
	var desk := _desk()
	var route := game.get("route_choice") as RouteChoiceView
	match step:
		0:
			# Eine Auslage mit Sonder-Zellen, zwei Boni auf dem Standard- und einem auf dem
			# Risiko-Deal; der Risiko-Deal trägt eine Linie 4.
			for i in 400:
				run.roll_route_offers()
				var gag: BossStamp = run.route_offers[2][GameRun.CARD_STAMP]
				var bonus_ok: bool = run.route_offers[0][GameRun.CARD_BONUS].size() == 2 \
					and run.route_offers[1][GameRun.CARD_BONUS].size() == 1
				if gag.special_count() >= 1 and bonus_ok:
					break
			run.route_offers[1][GameRun.CARD_STAMP] = BossStamp.make(BossStamp.LINIE4, [StampNet.value_cell(2),
				StampNet.material_cell(DieMaterial.all()[2].id), StampNet.value_cell(4), StampNet.value_cell(3)],
				DealClause.Tier.TWO)
			game.set("route_pending", true)
			_rig().zoom_out()
		1:
			_rig().zoom_to(CameraRig.Mode.PIT)
		2:
			_shot("0_rahmen_ohne_wahl")
			_measure("Rahmen")
			for i in run.route_offers.size():
				print("Karte ", i, " Boni ", run.route_offers[i][GameRun.CARD_BONUS],
					" Malus ", run.route_offers[i][GameRun.CARD_MALUS])
			# Die schwerste Karte: zwei lange Boni und ein langer Malus auf jeder Stufe.
			var heavy: Array[String] = [DealClause.GOLDEN_HANDSHAKE, DealClause.REINSURANCE]
			var long_malus: Array[String] = [DealClause.BETTING_TAX]
			for card in run.route_offers:
				card[GameRun.CARD_BONUS] = heavy.duplicate()
				card[GameRun.CARD_MALUS] = long_malus.duplicate()
			game.call("_open_route_choice")
		3:
			_shot("0b_schwerste_karte")
			(route.cards()[2] as Button).pressed.emit()
			desk.click_at(desk.cell_rect(3).get_center())
			desk.hover_at(Vector2(-1000, -1000))
		4:
			_shot("1_gewaehlt_geist_angeheftet")
			_measure("Gewählt")
			print("Geist: ", desk.ghost().get("faces"), " verpufft: ", desk.ghost().get("fizzled"))
			(route.cards()[1] as Button).pressed.emit()
			desk.hover_at(desk.cell_rect(5).get_center())
		5:
			_shot("2_ueber_die_kante")
			print("Über die Kante: ", desk.ghost().get("faces"), " Hinweis: ", desk.hint_text())
			desk.click_at(desk.cell_rect(5).get_center())
			desk.hover_at(Vector2(-1000, -1000))
			(route.cards()[2] as Button).pressed.emit()
		6:
			_shot("3_zurueck_zur_ersten_karte")
			print("Karte 2 behält ihre Lage: ", desk.pin_of(2))
			(route.cards()[1] as Button).pressed.emit()
			desk.sign_button.pressed.emit()
		7:
			_shot("4_unterschrieben")
			print("Würfel: ", run.boss_die.faces, " offen: ", game.get("route_pending"))
		8:
			_shot("5_nach_unterschrift_grube")
			run.round_number = GameRun.GOAL_BLOCK
			run.roll_route_offers()
			game.set("route_pending", true)
			_rig().zoom_out()
		9:
			_rig().zoom_to(CameraRig.Mode.PIT)
		10:
			(route.cards()[0] as Button).pressed.emit()
			desk.hover_at(desk.cell_rect(0).get_center())
		11:
			_shot("6_boss_runde")
			print("Boss: kann unterschreiben ", desk.can_sign(), " Hinweis: ", desk.hint_text())
			return true
	step += 1
	return false
