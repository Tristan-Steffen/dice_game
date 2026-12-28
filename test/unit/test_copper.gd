extends GutTest
## Tests des Kupfers: das ⚡-Material. Es speist je Zündung 1/2/3 nach Stufe, und
## was über den Speicher hinausläuft, zahlt bar - dieselbe Überlauf-Grammatik wie
## die Stufen-Auszahlung.

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _m(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _ids(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _defs(values: Array) -> Array[DieDefinition]:
	var typed: Array[DieDefinition] = []
	typed.assign(values)
	return typed

const NO_CHARMS: Array[String] = []

## Ein Würfel mit Kupfer auf Seite 0 in dieser Stufe.
func _copper_die(level := 1) -> DieDefinition:
	var def := DieDefinition.new()
	def.set_face_material(0, DieMaterial.COPPER, level)
	return def

func _take(def: DieDefinition, charm_ids: Array[String] = NO_CHARMS,
		essences: Dictionary = {}) -> MaterialEffects.TakeReport:
	return MaterialEffects.apply_take_effects(_defs([def]), _d([0]),
		_m([DieMaterial.COPPER]), _d([0]), charm_ids, -1, essences)

# --- Datensatz ----------------------------------------------------------------

func test_copper_is_a_material():
	assert_true(DieMaterial.is_valid_id(DieMaterial.COPPER))

func test_copper_levels_read_as_energy():
	var copper := DieMaterial.by_id(DieMaterial.COPPER)
	assert_eq(copper.short_for(1), "+1 ⚡")
	assert_eq(copper.short_for(2), "+2 ⚡")
	assert_eq(copper.short_for(3), "+3 ⚡")

# --- Zündung ------------------------------------------------------------------

func test_a_copper_face_feeds_one_energy_per_firing():
	var report := _take(_copper_die())
	assert_eq(report.copper_energy, 1)
	assert_eq(report.copper, [0] as Array[int], "der Slot meldet seine Zündung")

func test_higher_copper_feeds_by_its_level():
	assert_eq(_take(_copper_die(2)).copper_energy, 2)
	assert_eq(_take(_copper_die(3)).copper_energy, 3)

func test_copper_fires_once_per_activation_on_both_axes():
	# Argon zündet den Würfel zweimal, die Hasenpfote die 6 ein weiteres Mal.
	var def := _copper_die()
	def.faces = _d([6, 2, 3, 4, 5, 1])
	var report := _take(def, _ids([Charm.RABBITS_FOOT]), {0: Essence.ARGON})
	assert_eq(report.copper_energy, 4, "2 Würfel-Trigger × 2 Seiten-Zündungen")
	assert_eq(report.copper.size(), 4, "je Zündung ein Eintrag")

func test_the_kiln_doubles_level_three():
	assert_eq(_take(_copper_die(3), _ids([Charm.KILN])).copper_energy, 6)

func test_the_kiln_leaves_lower_levels_alone():
	assert_eq(_take(_copper_die(), _ids([Charm.KILN])).copper_energy, 1)
	assert_eq(_take(_copper_die(2), _ids([Charm.KILN])).copper_energy, 2)

func test_another_material_feeds_nothing():
	var def := DieDefinition.new()
	def.set_face_material(0, DieMaterial.GOLD)
	var report := MaterialEffects.apply_take_effects(_defs([def]), _d([0]),
		_m([DieMaterial.GOLD]), _d([0]))
	assert_eq(report.copper_energy, 0)
	assert_true(report.copper.is_empty())

func test_the_energy_of_one_firing_is_one_source():
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.COPPER, 1, NO_CHARMS), 1)
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.COPPER, DieMaterial.MAX_LEVEL, NO_CHARMS), 3)
	assert_eq(MaterialEffects.copper_energy_once_for(DieMaterial.GOLD, 1, NO_CHARMS), 0)

# --- Buchung: Überlauf verfällt ------------------------------------------------

func test_the_energy_lands_in_the_wallet():
	var run := GameRun.new_run()
	assert_eq(run.book_copper_energy(3), 3, "alles paßt hinein")
	assert_eq(run.energy, 3)
	assert_eq(run.money, GameRun.START_MONEY)

func test_a_full_wallet_lets_the_overflow_lapse():
	var run := GameRun.new_run()
	run.energy = run.energy_cap() - 1
	assert_eq(run.book_copper_energy(4), 1, "nur eine paßt noch")
	assert_eq(run.energy, run.energy_cap(), "die Börse füllt sich bis zum Deckel")
	assert_eq(run.money, GameRun.START_MONEY, "der Rest zahlt nichts")

func test_a_completely_full_wallet_takes_nothing():
	var run := GameRun.new_run()
	run.energy = run.energy_cap()
	assert_eq(run.book_copper_energy(2), 0)
	assert_eq(run.energy, run.energy_cap(), "der Deckel bleibt der Deckel")

func test_booking_nothing_does_nothing():
	var run := GameRun.new_run()
	assert_eq(run.book_copper_energy(0), 0)
	assert_eq(run.energy, 0)
	assert_eq(run.money, GameRun.START_MONEY)
