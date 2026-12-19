extends SceneTree
## Sichtprobe der BÜNDEL-Zeremonie an der Grube (docs/plan_topf_haufen.md): gefüllte Schale mit allen
## drei Stufen, das Verschmelzen, das Licht, das Teilen, die drei Haufen samt Spalten im Hub, der Fall
## der übrigen, die Topf-Module in der Grube; danach ein kleiner Topf ohne Wahl. Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 900 \
##     --script tools/godot_pot_bundle_probe.gd
## Bilder: E:/Generated Images/Fumble/topf_buendel/

const OUT := "E:/Generated Images/Fumble/topf_haufen/"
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

func _fill(plain: int, rare: int, jackpot: int, keeps := 0) -> void:
	run.pot.crystals = {Pot.TIER_PLAIN: plain, Pot.TIER_RARE: rare, Pot.TIER_JACKPOT: jackpot}
	run.pot.keeps = keeps
	game.call("_pot_hard")

## Stellt den Stand nach einem Boss-Sieg her und startet die Zeremonie.
func _boss_won() -> void:
	run.bosses_beaten = 1
	game.set("phase", PAYOUT)
	run.pot_payout_pending = true
	run.pot_offers = PotBundle.roll(run, run.pot.value_with(run.rig.take_bonus()))
	print("PROBE bündel ", run.pot_offers.size(), " wert ", run.pot.value())
	game.call("_pot_payout_hold")

func _play() -> void:
	await _wait(2.5)
	game.call("_on_title_new_game")
	await _until(func() -> bool: return not (game.get("title_view") as Control).visible)
	await _wait(1.5)
	run = game.get("run")
	(game.get("camera_rig") as CameraRig).set_tilt_locked(true)
	await _zoom(CameraRig.Mode.PIT)
	_fill(160, 24, 6, 2)
	await _frames(20)
	_shot("schale_drei_stufen")
	_boss_won()
	var z := CameraRig.ZOOM_DURATION
	await _wait(z + 0.6)
	_shot("kristalle_steigen")
	await _wait(0.7)
	_shot("verschmelzen")
	await _wait(0.7)
	_shot("licht")
	var blob := game.get("pot_blob") as PotBlobBody
	print("PROBE funken=%d kern=%.2f modus=%s" % [blob.spark_count(), blob.core_scale(), blob.mode()])
	await _wait(0.55)
	_shot("licht_teilt_sich")
	await _wait(0.9)
	_shot("buendel_stehen")
	var view := game.get("pot_bundle_view") as PotBundleView
	var heaps := game.get("pot_heaps") as PotHeapsBody
	print("PROBE spalten sichtbar=%s size=%s px=%d stücke=%d/%d/%d" % [view.visible, view.size, view.text_px(0),
		heaps.pieces_of(0).size(), heaps.pieces_of(1).size(), heaps.pieces_of(2).size()])
	view.pick_field(1)
	await _wait(0.5)
	_shot("wahl_rest_faellt")
	await _wait(0.6)
	_shot("rest_im_abfluss")
	await _wait(1.5)
	_shot("nach_der_wahl")
	game.set("phase", 0)
	await _wait(1.0)
	print("PROBE wartende module=%d" % run.pending_parts.size())
	await _wait(CameraRig.ZOOM_DURATION + 0.5)
	_shot("topf_module_in_grube")
	run.pending_parts.clear()
	run.pending_parts_changed.emit()
	await _wait(0.5)
	_fill(4, 0, 0)
	await _frames(10)
	_boss_won()
	await _wait(z + 2.1)
	_shot("klein_ohne_wahl_licht")
	await _wait(0.9)
	_shot("klein_zerfallen")
	game.set("phase", 0)
	quit()
