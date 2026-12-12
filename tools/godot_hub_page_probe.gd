extends SceneTree
## Sichtprobe der Hub-Startseite (HubView) in drei Ständen: frischer Lauf, Runde 3 mit Deal
## und Punkten, Boss-Runde. Aufruf:
##   Godot --path . --resolution 1068x1125 --position 4000,2400 --quit-after 400 \
##     --script tools/godot_hub_page_probe.gd
## Bilder: E:/Generated Images/Fumble/hub_eine_seite_2026-12-03/

const OUT := "E:/Generated Images/Fumble/hub_eine_seite_2026-12-03/"
const SIZE := Vector2(1068, 1125)

var frames := 0
var hub: HubView
var run: GameRun

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.06, 0.07)
	back.size = SIZE
	root.add_child(back)
	hub = HubView.new()
	hub.size = SIZE
	root.add_child(hub)
	hub.layout()
	run = GameRun.new_run()

func _feed(points: int) -> void:
	hub.set_run_info(run.round_number, run.money, GameRun.STRESS_NAME if run.is_boss_round() else "")
	hub.set_energy_display(run.energy, run.energy_cap())
	hub.set_block_state(run.block_strip_state())
	hub.set_round_circuit(run.round_circuit_view())
	hub.set_deal_tokens(run.active_deal_sides())
	hub.set_round_progress(points)
	var entries := []
	if not run.round_scores.is_empty():
		entries = [
			{"key": HubView.STAT_AVERAGE, "title": HubView.AVERAGE_TITLE, "text": BigNumber.short(run.typical_score()),
				"sub": "39 % über dem Blind", "color": CasinoStyle.MARGIN_COLORS[GameRun.MARGIN_GOOD], "hint": ""},
			{"key": HubView.STAT_TREND, "title": HubView.TREND_TITLE, "text": "×1,37",
				"sub": "Haus ×1,10 · du führst", "color": HubView.STAT_COLORS[HubView.STAT_TREND], "hint": ""},
			{"key": HubView.STAT_BEST, "title": "Beste Hand", "text": "212", "sub": "in diesem Lauf",
				"color": HubView.STAT_COLORS[HubView.STAT_BEST], "hint": ""},
			{"key": HubView.STAT_FUMBLES, "title": "Fumbles", "text": "2", "sub": "1 in diesem Block",
				"color": HubView.STAT_COLORS[HubView.STAT_FUMBLES], "hint": ""}]
	hub.set_run_values(entries)

## Runde 1-5 nimmt einen Knoten der Leiterbahn: die Bahn, sonst die erste erreichbare.
func _take(lane: int) -> void:
	var lanes := run.path_reachable()
	run.take_path(lane if lanes.has(lane) else lanes[0])

func _play_round(lane: int, factor: float) -> void:
	_take(lane)
	run.round_points = int(run.effective_goal() * factor)
	run.advance_round()

func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name)

func _process(_delta: float) -> bool:
	frames += 1
	match frames:
		2:
			_feed(0)
		12:
			_shot("1_frisch.png")
			run.money = 34
			_play_round(0, 1.39)
			_play_round(2, 1.12)
			_take(0)
			_feed(60)
		24:
			_shot("2_runde3.png")
			run.round_points = int(run.effective_goal() * 1.6)
			run.advance_round()
			_play_round(1, 1.05)
			_play_round(0, 2.3)
			_feed(0)
		36:
			_shot("3_boss.png")
			quit()
	return false
