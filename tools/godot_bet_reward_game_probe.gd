extends SceneTree
## Sichtprobe der GEWINN-TABLETTS im echten Spiel (2026-12-01): die drei Angebote werden auf
## Geld-Einsatz und die Gewinne Geld, Energie, Glück gestellt und gesetzt; die Tabletts warten
## dann unter dem Schirm ihrer Grube. Zum Ansehen hebt die Probe sie danach aus der Grube. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3500 \
##     --script tools/godot_bet_reward_game_probe.gd
## Bilder: E:/Generated Images/Fumble/wetten_gewinn_2026-12-01/spiel/

const OUT := "E:/Generated Images/Fumble/wetten_gewinn_2026-12-01/spiel/"
## "-- stuecke" stellt Karte, Modul und Operator-Karte statt Geld, Energie und Glück.
var KINDS := [SideBet.Payout.MONEY, SideBet.Payout.ENERGY, SideBet.Payout.LUCK]
var tag := ""

var game: Node
var cam: Camera3D
var started := false
var step := 0
var wait := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	if OS.get_cmdline_user_args().has("stuecke"):
		KINDS = [SideBet.Payout.PACKS, SideBet.Payout.PART, SideBet.Payout.OPERATOR]
		tag = "stueck_"
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	cam = Camera3D.new()
	cam.near = 0.5
	cam.far = 2000.0
	cam.fov = 40.0
	root.add_child(cam)

func _mid() -> Vector3:
	var screen: TableScreen = game.get("table_screen")
	var window: SideBetPanel = screen.side_bet_window
	var at := screen.pixel_to_world(window.position + window.size * 0.5)
	at.y = 0.0
	return at

func _aim(near: bool) -> void:
	var at := _mid() + Vector3(0.0, 0.0, -1.2)
	if near:
		var low := Vector3(0.5, -0.866, 0.0)
		cam.look_at_from_position(at - low * 21.0, at, Vector3(1, 0, 0))
	else:
		var forward := Vector3(0.2588, -0.9659, 0.0)
		cam.look_at_from_position(at - forward * 23.0, at, Vector3(1, 0, 0))
	cam.current = true

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 12000:
		return false
	wait += 1
	if wait < 150:
		return false
	wait = 0
	var window: SideBetPanel = (game.get("table_screen") as TableScreen).side_bet_window
	var run := game.get("run") as GameRun
	match step:
		0:
			run.add_money(200)
			for i in window.offers.size():
				var bet := window.offers[i]
				bet.stake_kind = SideBet.Stake.MONEY
				bet.stake = [9, 16, 24][i]
				bet.payout_kind = KINDS[i]
				if bet.payout_kind == SideBet.Payout.PART:
					bet.reward_part_id = ComboPart.all()[3].id
				if bet.payout_kind == SideBet.Payout.PACKS:
					bet.reward_pack_type = Pack.TYPE_MATERIAL
			window.refresh_betting()
			_aim(false)
		1:
			root.get_texture().get_image().save_png(OUT + tag + "1_angebot.png")
			for i in window.offers.size():
				window._on_bet_pressed(i)
		2:
			root.get_texture().get_image().save_png(OUT + tag + "2_gesetzt_station.png")
			_aim(true)
		3:
			root.get_texture().get_image().save_png(OUT + tag + "3_gesetzt_nah.png")
			# zum Ansehen: die wartenden Tabletts aus ihren Gruben heben (nur in der Probe)
			var bodies: Dictionary = game.get("bet_bodies")
			for key: String in bodies:
				var body: Node3D = bodies[key]
				if body is BetRewardBody:
					print("  Tablett %s wartet auf Welt-Y %.2f, %.2f hoch" % [body.name, body.global_position.y, body.top])
					body.global_position.y = 0.05
			for shaft in game.get("bet_shafts"):
				if shaft != null:
					shaft.visible = false
		4:
			root.get_texture().get_image().save_png(OUT + tag + "4_gehoben_nah.png")
			# das Digitalisieren am Rundenende: alle drei zugleich, zwei Bilder unterwegs
			var bodies: Dictionary = game.get("bet_bodies")
			for key: String in bodies:
				if bodies[key] is BetRewardBody:
					print("  %s digitalisiert in %.2f s" % [bodies[key].name, (bodies[key] as BetRewardBody).discharge()])
			wait = 150 - 22
		5:
			root.get_texture().get_image().save_png(OUT + tag + "5_digitalisiert_mitte.png")
			wait = 150 - 70
		6:
			root.get_texture().get_image().save_png(OUT + tag + "6_digitalisiert_ende.png")
			return true
	step += 1
	return false
