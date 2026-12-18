extends SceneTree
## Sichtprobe der GRUBEN-ENTSCHEIDUNG an der Grubenkamera: „Nehmen · Wert der Kombination“ (je Kombination), „Neuwurf (n)“ in der
## Farbe der Risiko-Stufe (mit vollem Topf „· Topf!“), die Neuwurf-Regel ohne Zahl und die Risiko-Leiste im Hub.
## Mißt, ob die Knöpfe in die Grube passen, und die Zeit bis zur Stufe. Aufruf:
##   Godot --path . --fixed-fps 60 --resolution 1280x720 --position 4000,2400 --quit-after 2400 \
##     --script tools/godot_pit_decision_probe.gd
## Bilder: E:/Generated Images/Fumble/anpassung_2026-12-18/regeln/grube/

const OUT := "E:/Generated Images/Fumble/anpassung_2026-12-18/regeln/grube/"
const LONG_TAKE := "Nehmen · Vierling und Paar 9.999"

var game: Node
var frame := 0
var start := -1
var rolled_at := -1

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("SHOT ", name)

func _screen() -> TableScreen:
	return game.get("table_screen")

## Paßt der Knopf ungeschnitten? Text-Breite gegen Knopf-Breite, dazu der Schriftgrad.
func _report_buttons(tag: String) -> void:
	var screen := _screen()
	for button: Button in [screen.take_action_button, screen.roll_action_button]:
		var font := button.get_theme_font("font")
		var px := button.get_theme_font_size("font_size")
		var text_w := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var box := button.get_theme_stylebox("normal")
		var inner := button.size.x - (box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box != null else 0.0)
		var rect := button.get_global_rect()
		var pit: Rect2 = Rect2(screen.pit_window.position, screen.pit_window.size)
		print("%s '%s' Schrift %d Text %.0f / innen %.0f %s, im Gruben-Fenster %s" % [tag, button.text, px, text_w, inner,
			"PASST" if text_w <= inner + 0.5 else "GESCHNITTEN", pit.encloses(rect)])

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		game.call("_on_title_new_game")
	if start < 0:
		if frame > 120 and not (game.get("camera_rig") as CameraRig).is_animating:
			start = frame
			(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.PIT)
		return frame > 2300
	var t := frame - start
	match t:
		90:
			game.call("_on_throw_button_pressed")
	if rolled_at < 0 and t > 90 and bool(game.get("has_rolled_current_hand")) and int(game.get("phase")) == 0:
		rolled_at = t
		var odds: RerollOdds = game.get("_reroll_odds")
		print("WURF liegt nach %d Bildern; Stufe %s nach %d Ausgängen, fertig %s" % [t - 90,
			odds.level() if odds != null else -1, odds.total if odds != null else 0, odds.done() if odds != null else false])
	if rolled_at > 0:
		match t - rolled_at:
			2:
				var odds: RerollOdds = game.get("_reroll_odds")
				if odds != null:
					print("ZWEI BILDER SPÄTER: Stufe %d nach %d Ausgängen, fertig %s" % [odds.level(), odds.total, odds.done()])
			30:
				_report_buttons("ECHT")
				print("REGEL ", game.get("_pit_rule_text"))
				_shot("1_wurf")
			40:
				# Schlimmster Fall: lange Kombination, sechs Würfel, voller Topf.
				var screen := _screen()
				screen.set_pit_decision(LONG_TAKE, Color.WHITE, Color.GRAY, "Neuwurf (6) · Topf!",
					RerollPanelView.STEP_COLORS[4], RerollPanelView.STEP_COLORS[4].darkened(0.35))
				_report_buttons("LANG")
				screen.set_pit_decision("Nehmen · 9.999", Color.WHITE, Color.GRAY, "Neuwurf (6) · Topf in Gefahr",
					RerollPanelView.STEP_COLORS[3], RerollPanelView.STEP_COLORS[3].darkened(0.35))
				_report_buttons("ALT")
			50:
				# Jede Kombination einmal: paßt „Nehmen · Wert“ immer?
				for key in DiceScoring.HAND_PRIORITY:
					game.set("_take_preview_key", key)
					game.call("_sync_pit_decision", true)
					game.call("_sync_pit_decision", true)
					_report_buttons("KOMBI")
			60:
				(game.get("camera_rig") as CameraRig).zoom_to(CameraRig.Mode.HUB)
			200:
				_shot("3_hub_risiko")
			210:
				return true
	return false
