extends "res://tools/sim/sim_bot.gd"
## ZUFALL: jede Frage gleichverteilt unter den legalen Antworten, "nichts" eingeschlossen.
## Maßstab und Absturz-Finder.

func _init() -> void:
	bot_name = "zufall"

## Meist annehmen: endloses Aufschieben ließe den Blind davonlaufen.
func decide_boss(_sim) -> bool:
	return randf() < 0.7

func pick_calls(_sim, need: int) -> Array:
	var keys: Array = ExpansionRig.CALL_FACTORS.keys()
	keys.shuffle()
	return keys.slice(0, need)

func pick_mono(_sim) -> String:
	return String(ExpansionRig.CALL_FACTORS.keys().pick_random())

func pick_expansion(_sim, offers: Array[String]) -> String:
	return offers[randi() % offers.size()]

func pick_firmware(_sim, offers: Array[Patch]) -> int:
	return randi() % (offers.size() + 1) - 1

func want_cash_out(_sim, _where: String) -> bool:
	return randi() % 3 == 0

func want_undo(_sim, _before: int) -> bool:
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
	if engine.can_bank():
		options.append("bank")
	if options.is_empty():
		return take_or_reroll_all(sim)
	match options[randi() % options.size()]:
		"take":
			return {"action": "take", "slots": best}
		"reroll":
			return {"action": "reroll", "slots": keep}
	return {"action": "bank", "slots": [] as Array[int]}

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
	var keys := DiceScoring.HAND_PRIORITY
	var places := keys.size() * GameRun.SOCKETS_PER_COMBO
	var pick := randi() % (places + 1)
	if pick >= places:
		return {}
	return {"key": String(keys[pick / GameRun.SOCKETS_PER_COMBO]),
		"slot": pick % GameRun.SOCKETS_PER_COMBO}

## Bis zu vier zufällige Karten genau auf einen zufälligen Block, dazu manchmal eine Seele.
func workshop_press(sim) -> Dictionary:
	var run: GameRun = sim.run
	var cards := press_cards(run)
	var souls := soul_cards(run)
	if (cards.is_empty() and souls.is_empty()) or randi() % 2 == 0:
		return {}
	var row := randi() % run.block_count()
	if not souls.is_empty() and (cards.is_empty() or randi() % 2 == 0):
		var soul: Pack = souls[randi() % souls.size()]
		return {"plan": [{"slice": 0, "uid": soul.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"die": row * GameRun.BLOCK_SIZE + randi() % run.block_dice(row).size()}], "row": row}
	cards.shuffle()
	var plan: Array = []
	var count := 1 + randi() % mini(cards.size(), GameRun.PRESS_SLICES)
	for k in count:
		var pack: Pack = cards[k]
		var lages: Array[Dictionary] = []
		for lage: Dictionary in pack.stamp.board_placements():
			if run.press_fits(plan, row, pack.pack_uid, lage["col"], lage["row"], lage["cell"], lage["turns"]):
				lages.append(lage)
		if lages.is_empty():
			continue
		var lage: Dictionary = lages[randi() % lages.size()]
		plan.append({"slice": k, "uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"col": lage["col"], "row": lage["row"], "cell": lage["cell"], "turns": lage["turns"]})
	return {"plan": plan, "row": row}

func secret_buys(sim) -> Dictionary:
	var legal := legal_secret_actions(sim.run)
	var pick := randi() % (legal.size() + 1)
	return legal[pick] if pick < legal.size() else {}

func want_coin(sim) -> bool:
	return sim.run.station_coins > 0 and randi() % 4 != 0

func pick_station(_sim, offers: Array[String]) -> String:
	return offers[randi() % offers.size()]
