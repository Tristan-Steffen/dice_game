extends "res://tools/sim/sim_bot.gd"
## ZUFALL: jede Frage gleichverteilt unter den legalen Antworten, "nichts" eingeschlossen.
## Maßstab und Absturz-Finder.

func _init() -> void:
	bot_name = "zufall"

func pick_deal(_sim, state: Dictionary) -> int:
	return randi() % maxi(1, (state["cards"] as Array).size())

func place_stamp(_sim, _index: int, placements: Array) -> Dictionary:
	return placements[randi() % placements.size()]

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

func assign_dice(sim, choice: PackChoice) -> Dictionary:
	var options: Array = range(choice.options.size())
	options.shuffle()
	var seats: Array = free_seats(sim.run)
	seats.shuffle()
	var count := mini(randi() % (choice.picks + 1), mini(options.size(), seats.size()))
	var out := {}
	for k in count:
		out[options[k]] = seats[k]
	return out

## Gleichverteilt über alle Steckplätze plus "verwerfen".
func install_module(_sim, _part_index: int) -> Dictionary:
	var keys := DiceScoring.HAND_PRIORITY
	var places := keys.size() * GameRun.SOCKETS_PER_COMBO
	var pick := randi() % (places + 1)
	if pick >= places:
		return {}
	return {"key": String(keys[pick / GameRun.SOCKETS_PER_COMBO]),
		"slot": pick % GameRun.SOCKETS_PER_COMBO}

## Bis zu drei zufällige Karten als GRUPPE auf einen zufälligen Block: blind, wenn alle es
## dürfen und die Energie reicht (Sonderkarten nur genau,
## dann auf eine zufällige Lage).
func workshop_press(sim) -> Dictionary:
	var run: GameRun = sim.run
	var cards := press_cards(run)
	if cards.is_empty() or randi() % 2 == 0:
		return {}
	cards.shuffle()
	var row := randi() % run.block_count()
	var dice := run.block_dice(row)
	var plan: Array = []
	var count := 1 + randi() % mini(cards.size(), GameRun.PRESS_SLICES)
	# GRUPPE: entladen nur, wenn jede Karte es darf und die Energie reicht.
	var blind := run.energy >= count * GameRun.PRESS_DISCHARGE_ENERGY
	for k in count:
		blind = blind and (cards[k] as Pack).blind_allowed()
	for k in count:
		var pack: Pack = cards[k]
		if blind:
			plan.append({"slice": k, "uid": pack.pack_uid, "mode": GameRun.PRESS_BLIND})
			continue
		var lages := pack.stamp.placements()
		var lage: Dictionary = lages[randi() % lages.size()]
		plan.append({"slice": k, "uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE,
			"die": row * GameRun.BLOCK_SIZE + randi() % dice.size(), "face": lage["face"],
			"cell": lage["cell"], "turns": lage["turns"]})
	return {"plan": plan, "row": row}

func secret_buys(sim) -> Dictionary:
	var legal := legal_secret_actions(sim.run)
	var pick := randi() % (legal.size() + 1)
	return legal[pick] if pick < legal.size() else {}

func resolve_forced_die(sim, _pending_index: int) -> int:
	var seats := free_seats(sim.run)
	return seats[randi() % seats.size()]
