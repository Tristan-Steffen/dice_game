extends "res://tools/sim/sim_bot.gd"
## ZUFALL: jede Frage gleichverteilt unter den legalen Antworten, "nichts" eingeschlossen.
## Maßstab und Absturz-Finder.

func _init() -> void:
	bot_name = "zufall"

func pick_block(sim) -> int:
	return open_blocks(sim.run).pick_random()

func pick_bar(_sim, _slots: Array[int]) -> int:
	return randi() % Stage.BAR_COUNT

func pick_rule(sim, bar: int) -> int:
	return randi() % ((sim.run as GameRun).stage.bars[bar]["next"] as Array).size()

func wants_finish(_sim) -> bool:
	return randf() < 0.3

func pick_calls(_sim, need: int) -> Array:
	var keys: Array = ExpansionRig.CALLABLE.duplicate()
	keys.shuffle()
	return keys.slice(0, need)

func pick_mono(_sim) -> String:
	return String(ExpansionRig.CALLABLE.pick_random())

func pick_expansion(_sim, offers: Array[String]) -> String:
	return offers[randi() % offers.size()]

func pick_firmware(_sim, offers: Array[Patch]) -> int:
	return randi() % (offers.size() + 1) - 1

func want_undo(_sim, _before: float) -> bool:
	return randi() % 2 == 0

## Nehmen (beste Auswahl), Halten + Neuwurf (zufällige Teilmenge der Auswahl) oder Kassieren.
func after_throw(sim) -> Dictionary:
	var engine: RoundEngine = sim.engine
	var best := engine.best_selection()
	var options: Array[String] = []
	if not best.is_empty():
		options.append("take")
	var keep: Array[int] = []
	for i in best:
		if randi() % 2 == 0:
			keep.append(i)
	if can_reroll(engine, keep):
		options.append("reroll")
	if options.is_empty():
		return take_or_reroll_all(sim)
	match options[randi() % options.size()]:
		"take":
			return {"action": "take", "slots": best}
		"reroll":
			return {"action": "reroll", "slots": keep}
	return take_or_reroll_all(sim)

func shop_buys(sim, spread) -> Dictionary:
	var legal := legal_shop_buys(sim.run, spread)
	var pick := randi() % (legal.size() + 1)
	return legal[pick] if pick < legal.size() else {}

func pick_cards(_sim, choice: PackChoice) -> Array:
	var indices: Array = range(choice.options.size())
	indices.shuffle()
	return indices.slice(0, randi() % (choice.picks + 1))

## Gleichverteilt über alle Steckplätze plus "verwerfen".
func install_module(_sim, _part_index: int) -> Dictionary:
	var places: Array[Vector2i] = []
	for row in ComboRows.ROWS:
		for slot in ComboRows.slots_of(row):
			places.append(Vector2i(row, slot))
	var pick := randi() % (places.size() + 1)
	if pick >= places.size():
		return {}
	return {"row": places[pick].x, "slot": places[pick].y}

## Bis zu vier zufällige Karten genau auf die Bank, oder eine Seele auf einen ihrer Würfel.
func workshop_press(sim) -> Dictionary:
	var run: GameRun = sim.run
	var cards := press_cards(run)
	var souls := soul_cards(run)
	if (cards.is_empty() and souls.is_empty()) or randi() % 2 == 0:
		return {}
	var bench := run.bench_blocks()
	if bench.is_empty():
		return {}
	var row: int = bench[randi() % bench.size()]
	if not souls.is_empty() and (cards.is_empty() or randi() % 2 == 0):
		var soul: Pack = souls[randi() % souls.size()]
		return {"plan": [{"slice": 0, "uid": soul.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"die": row * GameRun.BLOCK_SIZE + randi() % run.block_dice(row).size()}]}
	cards.shuffle()
	var plan: Array = []
	var count := 1 + randi() % mini(cards.size(), GameRun.PRESS_SLICES)
	for k in count:
		var pack: Pack = cards[k]
		var lages: Array[Dictionary] = []
		for lage: Dictionary in pack.stamp.board_placements():
			if run.press_fits(plan, pack.pack_uid, lage["col"], lage["row"], lage["cell"], lage["turns"]):
				lages.append(lage)
		if lages.is_empty():
			continue
		var lage: Dictionary = lages[randi() % lages.size()]
		plan.append({"slice": k, "uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"col": lage["col"], "row": lage["row"], "cell": lage["cell"], "turns": lage["turns"]})
	return {"plan": plan}

func secret_buys(sim) -> Dictionary:
	var legal := legal_secret_actions(sim.run)
	var pick := randi() % (legal.size() + 1)
	return legal[pick] if pick < legal.size() else {}

