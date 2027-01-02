extends RefCounted
## Testhilfe: stellt Etappen ohne Würfel in einen gewünschten Stand. Kein Test, kein class_name.

## Beginnt die nächste Etappe; bare nimmt den Reihen ihre Beute.
static func begin(run: GameRun, bare := true) -> void:
	run.begin_stage()
	if bare:
		strip(run)

## Nimmt den Reihen ihre Beute; am Boss gibt es keine.
static func strip(run: GameRun) -> void:
	if run.stage.tower == null:
		return
	run.stage.tower._lay = Callable()
	for row in run.stage.tower.rows:
		row["prizes"] = []

## Springt an die Etappe dieser Nummer: die davor gelten als gewonnen. Beginnt sie nicht.
static func skip_to(run: GameRun, number: int) -> void:
	run.stages_won = number - 1
	run.bosses_beaten = (number - 1) / Stage.PER_QUARTER
	run.stage_number = number

## Eine genommene Hand ohne Würfel aus dem ersten Block, der noch kann; {} = keiner.
static func hand(run: GameRun, points: float, combo := DiceScoring.TWO_KIND, rng: RandomNumberGenerator = null) -> Dictionary:
	for k in run.block_count():
		if run.choose_block(k):
			run.hand_open = true
			return run.book_hand(points, combo, {}, rng)
	return {}

## Punkte, die der untersten Reihe zum Abriß genau fehlen.
static func missing(run: GameRun) -> float:
	return pow(2.0, run.stage.tower.width - 1) - run.stage.tower.value

## Reißt so viele Reihen ab, ohne eine Hand zu verbrauchen; beginnt die Etappe, wenn keine läuft.
static func tear(run: GameRun, rows := 1, rng: RandomNumberGenerator = null) -> void:
	if not run.stage_running():
		begin(run)
	for n in rows:
		run._pour_hand(run.stage, missing(run), true, rng)

## Gewinnt die laufende oder nächste Etappe: den Boss mit genug Punkten, sonst mit BEENDEN. Der Beleg des Siegs.
static func win(run: GameRun, rows := 0, rng: RandomNumberGenerator = null) -> Dictionary:
	if not run.stage_running():
		begin(run)
	if run.stage.boss:
		hand(run, pow(2.0, maxi(0, run.stage.chain.length - run.stage.chain.gold)), DiceScoring.TWO_KIND, rng)
		return run.last_win
	tear(run, rows, rng)
	return run.finish_stage(rng)
