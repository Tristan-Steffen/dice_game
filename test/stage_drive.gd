extends RefCounted
## Testhilfe: stellt Etappen ohne Würfel in einen gewünschten Stand. Kein Test, kein class_name.

## Beginnt eine Etappe ohne Regeln und Arten (bare = false läßt sie stehen).
static func begin(run: GameRun, goal := 0, bare := true) -> void:
	run.begin_stage()
	if bare:
		strip(run)
	if goal > 0:
		set_goal(run, goal)

## Nimmt Regeln und Arten heraus: übrig bleiben Punkte, die Mitte zahlt nichts.
static func strip(run: GameRun) -> void:
	for bar in run.stage.bars:
		bar["rules"] = [] as Array[BarRule]
	_clear(run)

static func _clear(run: GameRun) -> void:
	for bar in run.stage.bars:
		bar["next"] = [] as Array[BarRule]
		bar["choosing"] = false
	run.stage.set_kinds([] as Array[Dictionary])

## goal zählt drei Abschnitte, also den ersten Durchgang der Mitte.
static func set_goal(run: GameRun, goal: int) -> void:
	run.stage.goal = goal
	for bar in run.stage.bars:
		bar["goal"] = run.stage.goal_of(int(bar["sections"]))

## Füllt den Durchgang von Balken i, ohne eine Hand zu verbrauchen; eine nackte Etappe bleibt nackt.
static func fill(run: GameRun, i: int, rng: RandomNumberGenerator = null) -> Dictionary:
	return assign(run, i, float(run.stage.bars[i]["goal"]), rng)

## Punkte auf Balken i wie von einer Hand, aber ohne sie.
static func assign(run: GameRun, i: int, points: float, rng: RandomNumberGenerator = null) -> Dictionary:
	run.hand_open = false
	var bare := is_bare(run)
	var receipt := run._settle_receipt(run.stage.assign(i, points), rng)
	if bare:
		_clear(run)
	run._conclude(rng)
	return receipt

static func is_bare(run: GameRun) -> bool:
	return (run.stage.bars[Stage.CENTER]["kinds"] as Array).is_empty()

## Bringt die Mitte auf mindestens runs volle Durchgänge; beginnt die Etappe, wenn keine läuft. Eine fällige Regel
## der Mitte wird gewählt.
static func fill_center(run: GameRun, runs := 1, rng: RandomNumberGenerator = null) -> void:
	if not run.stage_running():
		begin(run)
	if run.hands_left() <= 0:
		run.block_uses[0] += 1
	while run.stage_running() and int(run.stage.bars[Stage.CENTER]["runs"]) < runs:
		fill(run, Stage.CENTER, rng)
		if run.stage.bars[Stage.CENTER]["choosing"]:
			run.choose_rule(Stage.CENTER, 0, rng)

## Erreicht das Ziel (mindestens runs Durchgänge) und beendet die Etappe; der Beleg des Siegs.
static func win(run: GameRun, runs := 1, rng: RandomNumberGenerator = null) -> Dictionary:
	fill_center(run, 1, rng)
	fill_center(run, maxi(runs, run.stage.quota), rng)
	return run.finish_stage(rng)

## Legt Balken i diese Regeln auf (ids in erster Stufe).
static func rule(run: GameRun, i: int, ids: Array, step := 0) -> void:
	var rules: Array[BarRule] = []
	for id: String in ids:
		rules.append(BarRule.make(id, step))
	run.stage.bars[i]["rules"] = rules
