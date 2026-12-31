extends RefCounted
## Testhilfe: stellt Etappen ohne Würfel in einen gewünschten Stand. Kein Test, kein class_name.

## Beginnt eine Etappe ohne Regel und Arten (bare = false läßt sie stehen); goal > 0 stellt die sichtbaren Kosten aller Balken.
static func begin(run: GameRun, goal := 0, bare := true) -> void:
	run.begin_stage()
	if bare:
		strip(run)
	if goal > 0:
		set_goal(run, goal)

## Nimmt Regel und Arten heraus: übrig bleiben Punkte, die Mitte zahlt nichts.
static func strip(run: GameRun) -> void:
	for bar in run.stage.bars:
		bar["rules"] = [] as Array[BarRule]
	run.stage.set_kinds([] as Array[Dictionary])

## Die sichtbaren Kosten jedes Balkens; die nächsten Durchgänge kosten wie immer.
static func set_goal(run: GameRun, goal: float) -> void:
	for bar in run.stage.bars:
		bar["goal"] = goal

## Springt an die Etappe dieser Nummer: die davor gelten als gewonnen, ihre Viertel ohne Level.
## Beginnt sie nicht.
static func skip_to(run: GameRun, number: int) -> void:
	while run.quarter_levels.size() < Stage.goal_index(number) - 1:
		run.quarter_levels.append(0)
	run.stage_number = number
	run.stages_won = number - 1

## Füllt den sichtbaren Durchgang von Balken i genau, ohne eine Hand zu verbrauchen; eine nackte Etappe bleibt nackt.
static func fill(run: GameRun, i: int, rng: RandomNumberGenerator = null) -> Dictionary:
	return assign(run, i, float(run.stage.bars[i]["goal"]) - float(run.stage.bars[i]["points"]), rng)

## Punkte auf Balken i wie von einer Hand, aber ohne sie.
static func assign(run: GameRun, i: int, points: float, rng: RandomNumberGenerator = null) -> Dictionary:
	run.hand_open = false
	var lay := Callable() if is_bare(run) else run._layer(rng)
	var receipt := run._settle_receipt(run.stage.assign(i, points, {}, lay), rng)
	run._conclude(rng)
	return receipt

static func is_bare(run: GameRun) -> bool:
	return (run.stage.bars[Stage.CENTER]["kinds"] as Array).is_empty()

## Füllt die Mitte so viele Level weit; beginnt die Etappe, wenn keine läuft.
static func fill_center(run: GameRun, levels := 1, rng: RandomNumberGenerator = null) -> void:
	if not run.stage_running():
		begin(run)
	if run.hands_left() <= 0:
		run.block_uses[0] += 1
	for n in levels:
		fill(run, Stage.CENTER, rng)

## Gewinnt mindestens so viele Level, in der Ziel-Etappe bis zum Ziel, und beendet die Etappe; der Beleg des Siegs.
static func win(run: GameRun, levels := 1, rng: RandomNumberGenerator = null) -> Dictionary:
	if not run.stage_running():
		begin(run)
	var missing := run.stage.target - run.stage.level() if run.stage.goal_stage else 0
	fill_center(run, maxi(missing, levels - run.stage.levels_won()), rng)
	return run.finish_stage(rng)

## Legt Balken i diese Regeln auf.
static func rule(run: GameRun, i: int, ids: Array, step := 0) -> void:
	var rules: Array[BarRule] = []
	for id: String in ids:
		rules.append(BarRule.make(id, step))
	run.stage.bars[i]["rules"] = rules
