extends SceneTree
## Balance-Simulator: spielt kopflos ganze Läufe und hängt je Lauf eine JSON-Zeile an.
## Aufruf: ... --script res://tools/sim/sim_main.gd -- --runs N --seed S --bot zufall|gierig
##         [--max-rounds R] [--out pfad] [--ban art:id,art:id] [--resume]
## Lauf i spielt seed(S + i). --ban sperrt Dinge (sim_ban.gd); --resume überspringt Seeds,
## die mit demselben Bot und denselben Sperren schon in der Ausgabe stehen.

const SimRun := preload("res://tools/sim/sim_run.gd")
const SimBan := preload("res://tools/sim/sim_ban.gd")
const BOTS := {
	"zufall": preload("res://tools/sim/sim_bot_zufall.gd"),
	"gierig": preload("res://tools/sim/sim_bot_gierig.gd"),
}

func _initialize() -> void:
	var args := _parse(OS.get_cmdline_user_args())
	if args.has("catalog"):
		quit(_write_catalog(String(args["catalog"])))
		return
	var bot_name := String(args.get("bot", "zufall"))
	if not BOTS.has(bot_name):
		push_error("Unbekannter Bot: %s" % bot_name)
		quit(2)
		return
	var runs := int(args.get("runs", 1))
	var first_seed := int(args.get("seed", 1))
	var max_rounds := int(args.get("max-rounds", 30))
	var out_path := String(args.get("out", "user://runs.jsonl"))
	var banned: Array = []
	for id in String(args.get("ban", "")).split(",", false):
		banned.append(id.strip_edges())
	var invalid := SimBan.invalid_entries(banned)
	if not invalid.is_empty():
		push_error("Ungültige Sperre %s - Form art:id, Arten %s" % [invalid, SimBan.KINDS])
		quit(2)
		return
	var done := _done_seeds(out_path, bot_name, banned) if args.has("resume") else {}
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var file := FileAccess.open(out_path, FileAccess.READ_WRITE if FileAccess.file_exists(out_path) \
		else FileAccess.WRITE)
	if file == null:
		push_error("Kann %s nicht öffnen" % out_path)
		quit(3)
		return
	file.seek_end()
	var started := Time.get_ticks_msec()
	var errors := 0
	var played := 0
	for i in runs:
		if done.has(first_seed + i):
			continue
		played += 1
		var sim = SimRun.new()
		var line: Variant = sim.play(first_seed + i, BOTS[bot_name].new(), max_rounds, banned)
		if not sim.completed or not (line is Dictionary):
			# Ein Skriptfehler bricht play() ab: die Zeile trägt die letzte Stelle.
			line = {"seed": first_seed + i, "bot": bot_name, "banned": banned,
				"reached_round": 0, "ended": "error", "reason": "Skriptfehler", "step": sim.step,
				"rounds": [], "offered": [], "taken": [], "score_share": {}}
		if String(line["ended"]) == "error":
			errors += 1
			print("FEHLER seed %d: %s" % [first_seed + i, line.get("reason", "")])
		file.store_line(JSON.stringify(line))
		file.flush()
	file.close()
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("sim: %d Läufe (%s, %d übersprungen) in %.1f s, %.2f s je Lauf, %d Fehler -> %s" % [
		played, bot_name, runs - played, seconds, seconds / maxf(1.0, played), errors, out_path])
	quit(0)

## Alle Ids je Art samt Namen - der Bericht braucht sie für "liegt nie aus".
func _write_catalog(path: String) -> int:
	var out := {"charm": {}, "soul": {}, "module": {}, "clause": {}}
	for item in Charm.all():
		out["charm"][item.id] = item.display_name
	for item in Essence.all():
		out["soul"][item.id] = item.display_name
	for item in ComboPart.all():
		out["module"][item.id] = item.display_name
	for item in DealClause.all():
		out["clause"][item.id] = item.display_name
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Kann %s nicht öffnen" % path)
		return 3
	file.store_string(JSON.stringify(out, "\t", true))
	file.close()
	print("sim: Katalog -> %s" % path)
	return 0

## Seeds, die schon mit diesem Bot und genau diesen Sperren in der Datei stehen.
func _done_seeds(path: String, bot_name: String, banned: Array) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(path):
		return out
	var want := JSON.stringify(banned)
	var file := FileAccess.open(path, FileAccess.READ)
	while not file.eof_reached():
		var text := file.get_line().strip_edges()
		if text == "":
			continue
		var line: Variant = JSON.parse_string(text)
		var same: bool = line is Dictionary and String(line.get("bot", "")) == bot_name
		if same and JSON.stringify(line.get("banned", [])) == want:
			out[int(line.get("seed", 0))] = true
	file.close()
	return out

func _parse(raw: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 0
	while i < raw.size():
		var arg := raw[i]
		if arg.begins_with("--"):
			var key := arg.substr(2)
			if i + 1 < raw.size() and not raw[i + 1].begins_with("--"):
				out[key] = raw[i + 1]
				i += 1
			else:
				out[key] = "true"
		i += 1
	return out
