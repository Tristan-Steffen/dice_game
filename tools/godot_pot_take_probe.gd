extends SceneTree
## Sichtprobe des NEHMENS (docs/plan_topf_beute.md): Gruben-Station mit Gewinntafel und Wett-Fassungen, Beute im
## Schacht samt Gem-Haufen, eine Prägung am Einlauf, dann die Zeremonie: Beute steigt aufs Glas, Licht
## wirft die Gewinne aus, Namen stehen, alle gehen ihre Wege. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_pot_take_probe.gd
## Bilder: E:/Generated Images/Fumble/topf_beute/

const OUT := "E:/Generated Images/Fumble/topf_beute/"
const PAYOUT := 4

var game: Node
var run: GameRun
var shots := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	_play.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _shot(name: String) -> void:
	shots += 1
	root.get_texture().get_image().save_png("%s%02d_%s.png" % [OUT, shots, name])
	print("PROBE bild %02d_%s" % [shots, name])

func _until(cond: Callable, limit := 600) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	print("PROBE zeitueberschreitung")
	return false

func _zoom(mode: int) -> void:
	game.call("_zoom_to_mode", mode)
	await _wait(CameraRig.ZOOM_DURATION + 0.4)

func _piece(kind: String, tier: int) -> Dictionary:
	match kind:
		PotPrize.ITEM_PART:
			return {"kind": kind, "tier": tier, "part": ComboPart.pool(false)[0].instantiate()}
		PotPrize.ITEM_SOUL:
			return {"kind": kind, "tier": tier, "pack": Pack.essence_card(Essence.tradeable()[0].id)}
	return {"kind": PotPrize.ITEM_STAMP, "tier": tier, "pack": Pack.material_pack(null, tier)}

func _play() -> void:
	await _wait(2.5)
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(1.5)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	await _zoom(CameraRig.Mode.PIT)
	run.pot.gems = Pot.split(1900)
	run.pot.add_loot(_piece(PotPrize.ITEM_PART, 1))
	run.pot.add_loot(_piece(PotPrize.ITEM_STAMP, 0))
	game.call("_pot_hard")
	await _frames(30)
	_shot("grube_tafel_beute")
	await _zoom(CameraRig.Mode.PIT)
	_shot("tresen_station")
	await _zoom(CameraRig.Mode.PIT)
	# Eine Prägung: die Hand zahlt über einem Hand-Preis, MINT_CHANCE fest auf 1.
	PotPrize.MINT_CHANCE = 1.0
	var receipt := run.pay_hand_gems(float(run.effective_goal()) * 1.0e6)
	PotPrize.MINT_CHANCE = 0.3
	print("PROBE praegung ", receipt.get("minted", 0), " beute ", run.pot.loot.size())
	game.call("_play_pot_deposits", [receipt] as Array[Dictionary])
	await _wait(0.2)
	_shot("praegung_licht")
	await _wait(0.5)
	_shot("praegung_fall")
	await _wait(2.0)
	_shot("beute_drei")
	# Ein Fumble nimmt ein Stück: es rutscht zum Abfluß.
	run.pot.loot.pop_back()
	game.call("_play_pot_fumble", {})
	await _wait(0.4)
	_shot("fumble_abfluss")
	await _wait(1.0)
	# Nach dem Boss-Sieg: der Topf wird genommen.
	run.bosses_beaten = 1
	game.set("phase", PAYOUT)
	run.pot_payout_pending = true
	run.pot_prizes = PotPrize.roll(run, run.pot.value_with(run.rig.take_bonus()))
	print("PROBE gewinne ", run.pot_prizes.size(), " wert ", run.pot.value())
	game.call("_pot_payout_hold")
	var loot := game.get("pot_loot") as PotLootBody
	var screen := game.get("table_screen") as TableScreen
	await _until(func() -> bool: return loot.pieces_in("shelf").size() > 0, 900)
	await _wait(0.5)
	_shot("beute_steigt")
	await _until(func() -> bool: return (game.get("pot_blob") as PotBlobBody).mode() == PotBlobBody.MODE_GLOW, 900)
	await _wait(0.3)
	_shot("licht")
	await _until(func() -> bool: return (game.get("pot_blob") as PotBlobBody).mode() == PotBlobBody.MODE_EJECT, 900)
	await _wait(0.6)
	_shot("licht_wirft_aus")
	await _until(func() -> bool: return not screen.pit_prize_texts().is_empty(), 900)
	await _wait(0.4)
	_shot("namen_stehen")
	print("PROBE namen ", screen.pit_prize_texts())
	await _until(func() -> bool: return screen.pit_prize_texts().is_empty(), 900)
	await _wait(0.25)
	_shot("wege")
	await _until(func() -> bool: return not game.get("_pot_holding"), 900)
	await _wait(0.3)
	_shot("nach_dem_nehmen")
	print("PROBE wartende module=%d beute=%d" % [run.pending_parts.size(), run.pot.loot.size()])
	game.set("phase", 0)
	await _wait(CameraRig.ZOOM_DURATION + 0.8)
	_shot("topf_module_in_grube")
	quit()
