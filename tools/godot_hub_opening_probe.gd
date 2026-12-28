extends SceneTree
## Sichtprobe der Seite ÖFFNUNG im Hub: Essenz-, Zahlen- und Material-Paket in ihren Zuständen.
## Jeder Schritt wartet auf seinen Zustand und macht ein Bild (etwa 40 s). Aufruf:
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3600 \
##     --script tools/godot_hub_opening_probe.gd

const OUT := "E:/Generated Images/Fumble/oeffnung_karten_2026-12-28/"
const SETTLE := 45
const CAP := 420

var game: Node
var started := false
var step := 0
var wait := 0
var ready_at := -1

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _pcv() -> PackChoiceView:
	return game.get("pack_choice_view")

func _open() -> bool:
	return _pcv().choosing() and bool(game.get("_opening_page_up")) \
		and not (game.get("camera_rig") as CameraRig).is_animating

func _buy(sort: String, rarity: int) -> void:
	if _pcv().choice != null:
		_pcv().confirmed.emit([])
	var run: GameRun = game.get("run")
	run.money = 999
	run.energy = 4
	run.purchase_card_pack(CardPack.make(sort, rarity), 0)

func _steps() -> Array:
	var pcv := _pcv()
	var now := func() -> bool: return true
	return [
		["1_essenz_ruhe", _buy.bind(CardPack.SORT_SOUL, Pack.RARITY_COMMON), _open],
		["2_essenz_hover", func() -> void: pcv._on_slot_hover(1, true), now],
		["3_essenz_gewaehlt", func() -> void:
			pcv._on_slot_hover(1, false)
			pcv.toggle(0), now],
		["4_nichts_nachfrage", func() -> void:
			pcv.toggle(0)
			pcv._on_key_pressed(2), now],
		["5_neu_gemischt", func() -> void: pcv._on_key_pressed(1), _open],
		["6_zahlen", _buy.bind(CardPack.SORT_NUMBER, Pack.RARITY_RARE), _open],
		["7_spannung", _buy.bind(CardPack.SORT_SOUL, Pack.RARITY_LEGENDARY),
			func() -> bool: return pcv._tense >= 0 and pcv._tense_glow > 0.6],
		["8_legendaer", func() -> void: pass, _open],
		["9_material", _buy.bind(CardPack.SORT_MATERIAL, Pack.RARITY_LEGENDARY), _open],
		["10_material_gewaehlt", func() -> void:
			pcv.toggle(1)
			pcv._on_slot_hover(2, true), now],
		["11_danach", func() -> void: pcv._on_key_pressed(0),
			func() -> bool: return pcv.choice == null and not (game.get("camera_rig") as CameraRig).is_animating],
	]

func _process(_delta: float) -> bool:
	var ms := Time.get_ticks_msec()
	if not game.has_method("_hub_page_blocked"):
		push_error("scene_root lädt nicht")
		return true
	if not started:
		if ms > 2500:
			started = true
			game.call("_on_title_new_game")
		return false
	if ms < 9000 or bool(game.call("_hub_page_blocked")):
		return false
	var steps := _steps()
	if step >= steps.size():
		return true
	var entry: Array = steps[step]
	if wait == 0:
		(entry[1] as Callable).call()
		ready_at = -1
	wait += 1
	if ready_at < 0 and ((entry[2] as Callable).call() or wait > CAP):
		ready_at = wait
		if wait > CAP:
			print("ZEITÜBERSCHREITUNG %s" % entry[0])
	# Die Spannung ist ein Augenblick: sofort.
	if ready_at >= 0 and wait - ready_at >= (0 if String(entry[0]) == "7_spannung" else SETTLE):
		root.get_texture().get_image().save_png(OUT + String(entry[0]) + ".png")
		step += 1
		wait = 0
	return false
