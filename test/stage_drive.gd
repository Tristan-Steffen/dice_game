extends RefCounted
## Testhilfe: stellt Etappen ohne Würfel in einen gewünschten Stand. Kein Test, kein class_name.

## Beginnt eine Etappe ohne Konditionen und Löhne (bare = false läßt sie stehen).
static func begin(run: GameRun, goal := 0, bare := true) -> void:
	run.begin_stage()
	if bare:
		strip(run)
	if goal > 0:
		set_goal(run, goal)

## Nimmt Konditionen und Löhne heraus: übrig bleiben Punkte und Boss-Geld.
static func strip(run: GameRun) -> void:
	for bar in run.stage.bars:
		bar["rewards"] = [{}, {}, {}]
		bar["boss"]["clause"] = ""
		bar["boss"]["goal"] = bar["goal"]
		bar["boss"]["reward"] = {}

static func set_goal(run: GameRun, goal: int) -> void:
	run.stage.goal = goal
	for bar in run.stage.bars:
		bar["goal"] = goal
		bar["boss"]["goal"] = goal

## Füllt den Balken i, ohne eine Hand zu verbrauchen.
static func fill(run: GameRun, i: int, rng: RandomNumberGenerator = null) -> Dictionary:
	run.hand_open = false
	run.pending_points = float(run.stage.bars[i]["goal"])
	return run.assign_points(i, rng)

## Bis in den Kampf gegen `bosses` Bosse; beginnt die Etappe, wenn keine läuft.
static func fight(run: GameRun, bosses := 1, rng: RandomNumberGenerator = null) -> void:
	if not run.stage_running():
		begin(run)
	if run.hands_left() < bosses:
		run.block_uses[0] += bosses
	for i in bosses:
		if run.stage.can_take(i):
			fill(run, i, rng)
	run.call_bosses()

## Gewinnt die Etappe; der Beleg des Siegs.
static func win(run: GameRun, bosses := 1, rng: RandomNumberGenerator = null) -> Dictionary:
	if not run.in_fight():
		fight(run, bosses, rng)
	for i in run.stage.bosses_in(Stage.BOSS_STANDING):
		run._settle_receipt(run.stage.assign(i, float(run.stage.bars[i]["boss"]["goal"])), rng)
	return run.last_win
