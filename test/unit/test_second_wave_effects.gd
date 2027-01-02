extends GutTest
## Tier-1-Tests der Wirkungen, die mit der zweiten Inhalts-Welle dazukamen und
## auf der bestehenden Wertungs-Verdrahtung sitzen: Acetylen/Schneidbrenner,
## Schutzfolie, Leuchtfarbe, Leerer Sockel, Metronom, Stroboskop, Rücklicht,
## Manometer, Lichtsäule/Eisspiegel und das Schwarzlicht-Geld.

const Pyramid := preload("res://test/pyramid_fixture.gd")

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _p(values: Array) -> Array[int]:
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

const NO_CHARMS: Array[String] = []
const NO_MATS: Array[String] = []

## Würfel mit gesetzten Seitenwerten (optional Material auf Seite 0 und Essenz).
func _die(faces: Array, face_material := "", essence_id := "") -> DieDefinition:
	var def := DieDefinition.new()
	def.faces = _d(faces)
	if face_material != "":
		def.set_face_material(0, face_material)
	def.essence_id = essence_id
	return def

# --- Acetylen & Schneidbrenner: beide je Modul der Kombination -----------------

func test_acetylene_pays_per_combo_part():
	assert_eq(EssenceEffects.combo_part_base_of(_ids([Essence.ACETYLENE]), 3),
		3 * EssenceEffects.ACETYLENE_PER_PART)
	assert_eq(EssenceEffects.combo_part_base_of(_ids([Essence.ACETYLENE]), 0), 0,
		"ein leerer Chip gibt nichts")
	assert_eq(EssenceEffects.combo_part_base_of(_ids([Essence.NEON]), 3), 0)

func test_the_cutting_torch_puts_mult_on_the_same_parts():
	var soul := _ids([Essence.ACETYLENE])
	assert_eq(EssenceEffects.combo_part_mult_of(soul, 3), 0, "ohne Brenner kein Mult")
	assert_eq(EssenceEffects.combo_part_mult_of(soul, 3, _ids([Charm.CUTTING_TORCH])),
		3 * EssenceEffects.CUTTING_TORCH_PER_PART)
	assert_eq(EssenceEffects.combo_part_mult_of(_ids([Essence.NEON]), 3, _ids([Charm.CUTTING_TORCH])), 0,
		"der Brenner gehört dem Acetylen allein")

func test_acetylene_and_the_torch_land_in_the_score():
	var parts := Pyramid.layout({DiceScoring.TWO_PAIR: ComboPart.counter_part(), DiceScoring.TWO_KIND: ComboPart.counter_part()})
	var ctx := {}
	var soul := {DiceScoring.CTX_ESSENCES: {0: Essence.ACETYLENE}}
	# Zwei Zählwerke im Licht: drei Zweierpäsche liegen, gewählt ist ein Paar.
	for given: Dictionary in [ctx, soul]:
		given[DiceScoring.CTX_LIGHT] = DiceScoring.THREE_PAIRS
	var own := DiceScoring.light_values({}, DiceScoring.THREE_PAIRS)
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS, false,
		_m(["", ""]), parts, ctx), (own.x + 10) * (own.y + 2))
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS, false,
		_m(["", ""]), parts, soul), (own.x + 10 + 20) * (own.y + 2), "+10 Basis je Modul")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), _ids([Charm.CUTTING_TORCH]),
		false, _m(["", ""]), parts, soul), (own.x + 10 + 20) * (own.y + 2 + 6), "+3 Mult je Modul obendrauf")

func test_acetylene_stays_dark_without_parts():
	var soul := {DiceScoring.CTX_ESSENCES: {0: Essence.ACETYLENE}}
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS, false,
		_m(["", ""]), {}, soul), Pyramid.pays(10))

# --- Schutzfolie: der fabrikneue Würfel ------------------------------------------

func test_the_factory_finish_pays_only_bare_dice():
	var ids := _ids([Charm.FACTORY_FINISH])
	var values := _d([5, 5, 5])
	var order := _p([0, 1, 2])
	var mats := _m(["", DieMaterial.GOLD, ""])
	var ctx := {DiceScoring.CTX_ESSENCES: {2: Essence.NEON}}
	assert_eq(CharmEffects.die_charm_base_at(0, 0, DiceScoring.THREE_KIND, values, ids, ctx, order, 0, mats),
		CharmEffects.FACTORY_FINISH_BASE)
	assert_eq(CharmEffects.die_charm_base_at(0, 1, DiceScoring.THREE_KIND, values, ids, ctx, order, 0, mats), 0,
		"eine Material-Seite ist nicht mehr nackt")
	assert_eq(CharmEffects.die_charm_base_at(0, 2, DiceScoring.THREE_KIND, values, ids, ctx, order, 0, mats), 0,
		"eine Essenz ist nicht mehr nackt")

## Die Schutzfolie fragt nur Material und Essenz; ihr Text sagt es genau so.
func test_the_factory_finish_asks_only_material_and_soul():
	var ids := _ids([Charm.FACTORY_FINISH])
	assert_eq(Charm.factory_finish().description,
		"Würfel ohne Material und Essenz: +15 Basispunkte.")
	assert_eq(CharmEffects.FACTORY_FINISH_BASE, 15)
	var quartz := _m([DieMaterial.QUARTZ, ""])
	assert_eq(CharmEffects.die_charm_base_at(0, 0, DiceScoring.TWO_KIND, _d([5, 5]), ids, {}, _p([0, 1]),
		0, quartz), 0, "auch Quarz ist ein Material")
	assert_eq(CharmEffects.die_charm_base_at(0, 1, DiceScoring.TWO_KIND, _d([5, 5]), ids, {}, _p([0, 1]),
		0, quartz), CharmEffects.FACTORY_FINISH_BASE)

func test_the_factory_finish_lands_in_the_score():
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), _ids([Charm.FACTORY_FINISH]),
		false, _m(["", ""]), {}, {}), Pyramid.pays(10 + 2 * CharmEffects.FACTORY_FINISH_BASE))

# --- Leerer Sockel: statischer Mult-Charm --------------------------

func test_the_empty_plinth_pays_for_the_free_spots():
	assert_eq(CharmEffects.charm_mult_bonus_at(0, DiceScoring.TWO_KIND, _d([5, 5]), NO_MATS,
		_ids([Charm.EMPTY_PLINTH])), 2 * CharmEffects.EMPTY_PLINTH_MULT)
	var full := _ids([Charm.EMPTY_PLINTH, Charm.HOUSE_JOKER, Charm.LADYBUG])
	assert_eq(CharmEffects.charm_mult_bonus_at(0, DiceScoring.TWO_KIND, _d([5, 5]), NO_MATS, full), 0,
		"volles Dock, kein freier Sockel")

func test_the_plinth_mirrors_the_dock_capacity():
	assert_eq(CharmEffects.CHARM_SLOTS, GameRun.START_PROJECTORS,
		"core spiegelt die Kapazität, statt in den Laufzustand zu greifen")

# --- Metronom: die Einzelzünder takten sich gegenseitig ---------------------------

func test_the_metronome_counts_up_along_the_row():
	# Der Takt baut sich auf: der erste Einzelzünder zahlt nichts, jeder weitere
	# +6 je Einzelzünder VOR ihm.
	var ids := _ids([Charm.METRONOME])
	var singles := _p([0, 1, 2])
	assert_eq(CharmEffects.metronome_base(0, singles, ids), 0, "der erste gibt den Takt nur vor")
	assert_eq(CharmEffects.metronome_base(1, singles, ids), CharmEffects.METRONOME_BASE)
	assert_eq(CharmEffects.metronome_base(2, singles, ids), 2 * CharmEffects.METRONOME_BASE)
	assert_eq(CharmEffects.metronome_base(3, singles, ids), 0, "wer mehrfach zündet, taktet nicht mit")
	assert_eq(CharmEffects.metronome_base(0, _p([0]), ids), 0, "allein schlägt kein Takt")
	assert_eq(CharmEffects.metronome_base(2, singles, _ids([Charm.METRONOME, Charm.METRONOME])),
		4 * CharmEffects.METRONOME_BASE, "je Exemplar erneut")

func test_a_retriggered_die_leaves_the_metronome():
	var ids := _ids([Charm.METRONOME, Charm.RABBITS_FOOT])
	assert_eq(DiceScoring.single_trigger_slots(_p([0, 1]), _d([6, 5]), ids, {}, -1, -1), _p([1]),
		"die Hasenpfoten-6 zündet zweimal und fällt aus dem Takt")

func test_the_metronome_lands_in_the_score():
	# Drei Einzelzünder in der Reihe: 0 + 6 + 12 = 18 Basispunkte.
	assert_eq(DiceScoring.score_category(DiceScoring.THREE_KIND, _d([5, 5, 5]), _ids([Charm.METRONOME]),
		false, _m(["", "", ""]), {}, {}), Pyramid.pays(15 + 18, 0, 1, 0, DiceScoring.THREE_KIND))

# --- Stroboskop: jede weitere Zündung desselben Würfels ---------------------------

func test_the_strobe_grows_with_every_further_firing():
	var ids := _ids([Charm.STROBE])
	assert_eq(CharmEffects.strobe_mult(0, ids), 0, "die erste Zündung bleibt dunkel")
	assert_eq(CharmEffects.strobe_mult(1, ids), CharmEffects.STROBE_MULT)
	assert_eq(CharmEffects.strobe_mult(3, ids), 3 * CharmEffects.STROBE_MULT)
	assert_eq(CharmEffects.strobe_mult(3, _ids([Charm.STROBE, Charm.STROBE])),
		6 * CharmEffects.STROBE_MULT, "je Exemplar erneut")

func test_the_strobe_lands_in_the_score():
	var ctx := {DiceScoring.CTX_ESSENCES: {0: Essence.ARGON}}
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS, false,
		_m(["", ""]), {}, ctx), Pyramid.pays(15))
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), _ids([Charm.STROBE]), false,
		_m(["", ""]), {}, ctx), Pyramid.pays(15, 2), "die zweite Argon-Zündung legt +2 Mult drauf")

# --- Rücklicht: das Schlusslicht der Zählreihenfolge ------------------------------

func test_hand_shape_names_the_tail_of_the_row():
	var shape := DiceScoring.hand_shape(DiceScoring.TWO_KIND, _d([5, 5, 2]), NO_CHARMS, {})
	assert_eq(shape["echo_slot"], 0)
	assert_eq(shape["tail_slot"], 1, "Schluss der Reihe, nicht größter Slot")

func test_the_tail_light_fires_the_last_die_again():
	var ids := _ids([Charm.TAIL_LIGHT])
	assert_eq(MaterialEffects.die_trigger_count(1, ids, -1, _ids([]), false, 0, 0, 1), 2)
	assert_eq(MaterialEffects.die_trigger_count(0, ids, -1, _ids([]), false, 0, 0, 1), 1,
		"nur das Schlusslicht")

func test_a_single_die_is_head_and_tail_at_once():
	var ids := _ids([Charm.TAIL_LIGHT, Charm.ECHO_CHAMBER])
	assert_eq(MaterialEffects.die_trigger_count(0, ids, 0, _ids([]), false, 0, 0, 0), 3,
		"eine Hand aus einem Würfel bekommt beide Zugaben")

func test_the_tail_light_lands_in_the_score():
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS, false,
		_m(["", ""]), {}, {}), Pyramid.pays(10))
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), _ids([Charm.TAIL_LIGHT]), false,
		_m(["", ""]), {}, {}), Pyramid.pays(15))

# --- Manometer: die ESSENZ des einzigen beseelten Würfels wirkt doppelt -------------

func test_the_pressure_gauge_doubles_the_only_soul_in_the_hand():
	var order := _p([0, 1, 2])
	var ids := _ids([Charm.PRESSURE_GAUGE])
	var one := {1: Essence.NEON}
	assert_eq(EssenceEffects.essence_repeat_count(1, order, one, ids), 2)
	assert_eq(EssenceEffects.essence_repeat_count(0, order, one, ids), 1, "der essenzlose bleibt einfach")
	assert_eq(EssenceEffects.essence_repeat_count(1, order, one, NO_CHARMS), 1, "ohne Charm kein Druck")
	assert_eq(EssenceEffects.essence_repeat_count(1, order, one,
		_ids([Charm.PRESSURE_GAUGE, Charm.PRESSURE_GAUGE])), 3, "je Exemplar einmal mehr")
	# Der WÜRFEL tritt weiter einfach an - es ist die Essenz, die doppelt wirkt.
	assert_eq(EssenceEffects.extra_activations(1, order, one, ids), 0)

func test_a_second_soul_lets_the_pressure_out():
	var order := _p([0, 1, 2])
	var ids := _ids([Charm.PRESSURE_GAUGE])
	var two := {1: Essence.NEON, 2: Essence.XENON}
	assert_eq(EssenceEffects.essence_repeat_count(1, order, two, ids), 1)
	assert_eq(EssenceEffects.essence_repeat_count(2, order, two, ids), 1)

func test_the_pressure_gauge_slams_the_essence_crit_twice():
	# Xenon ×1,5 zweimal geschlagen = ×2,25 - nie einmal quadriert und nie ×3.
	var ctx := {DiceScoring.CTX_ESSENCES: {0: Essence.XENON}}
	var ids := _ids([Charm.PRESSURE_GAUGE])
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), ids, false,
		_m(["", ""]), {}, ctx), Pyramid.pays(10, 0, 1.5 * 1.5))
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS, false,
		_m(["", ""]), {}, ctx), Pyramid.pays(10, 0, 1.5), "ohne Manometer ein Schlag")

func test_the_pressure_gauge_doubles_the_essence_money():
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6], "", Essence.NEON)]
	var sets := {0: _ids([Essence.NEON])}
	var lone := MaterialEffects.apply_take_effects(defs, _p([0]), _m([""]), _p([0]),
		_ids([Charm.PRESSURE_GAUGE]), -1, sets, _p([0]))
	assert_eq(lone.total_money(), 2 * EssenceEffects.NEON_MONEY_PER_DIE, "die Essenz zahlt zweimal")
	var plain_defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6], "", Essence.NEON)]
	var plain := MaterialEffects.apply_take_effects(plain_defs, _p([0]), _m([""]), _p([0]),
		NO_CHARMS, -1, sets, _p([0]))
	assert_eq(plain.total_money(), EssenceEffects.NEON_MONEY_PER_DIE)

func test_the_pressure_gauge_doubles_the_face_growth_in_sim_and_def():
	# Helium hebt die obere Seite je Auslösung - unter Druck zweimal, und die Def
	# landet auf genau der Zahl, die die Simulation gezählt hat.
	var sets := {0: _ids([Essence.HELIUM])}
	var ids := _ids([Charm.PRESSURE_GAUGE])
	var defs: Array[DieDefinition] = [_die([5, 2, 3, 4, 5, 6], "", Essence.HELIUM)]
	MaterialEffects.apply_take_effects(defs, _p([0]), _m([""]), _p([0]), ids, -1, sets, _p([0]))
	assert_eq(defs[0].faces[0], 5 + 2 * 3)
	assert_eq(MaterialEffects.mutate_value_once(5, "", ids, 1, _ids([Essence.HELIUM]), 2),
		5 + 2 * 3, "dieselbe Rechnung wie die Simulation")

# --- Lichtsäule & Eisspiegel: die Gleichzahlen ------------------------------------

func test_the_light_pillar_fans_every_other_die_with_its_value():
	var order := _p([0, 1, 2])
	var values := _d([5, 5, 3])
	var sets := {0: Essence.LIGHT_PILLAR}
	assert_eq(EssenceEffects.extra_activations(1, order, sets, NO_CHARMS, values),
		EssenceEffects.LIGHT_PILLAR_ACTIVATIONS)
	assert_eq(EssenceEffects.extra_activations(2, order, sets, NO_CHARMS, values), 0,
		"eine andere Augenzahl geht leer aus")
	assert_eq(EssenceEffects.extra_activations(0, order, sets, NO_CHARMS, values), 0,
		"nie die Säule selbst")
	assert_eq(EssenceEffects.extra_activations(1, order, sets, NO_CHARMS), 0,
		"ohne Werte kein Vergleich")

func test_the_light_pillar_compares_the_digit():
	assert_eq(EssenceEffects.extra_activations(1, _p([0, 1]), {0: Essence.LIGHT_PILLAR}, NO_CHARMS, _d([16, 26])),
		EssenceEffects.LIGHT_PILLAR_ACTIVATIONS, "16 und 26 bilden ein Paar")

func test_the_ice_mirror_doubles_the_pillar():
	var order := _p([0, 1])
	var values := _d([5, 5])
	var sets := {0: Essence.LIGHT_PILLAR}
	assert_eq(EssenceEffects.extra_activations(1, order, sets, _ids([Charm.ICE_MIRROR]), values),
		EssenceEffects.LIGHT_PILLAR_ACTIVATIONS_MIRRORED)

func test_the_light_pillar_lands_in_the_score():
	var ctx := {DiceScoring.CTX_ESSENCES: {0: Essence.LIGHT_PILLAR}}
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), NO_CHARMS, false,
		_m(["", ""]), {}, ctx), Pyramid.pays(20), "der Mitwürfel tritt dreimal an")
	assert_eq(DiceScoring.score_category(DiceScoring.TWO_KIND, _d([5, 5]), _ids([Charm.ICE_MIRROR]), false,
		_m(["", ""]), {}, ctx), Pyramid.pays(30), "mit Spiegel fünfmal")

# --- Schwarzlicht: Geld beim Nehmen -----------------------------------------------

func test_black_light_pays_for_every_bare_die():
	var die := DieDefinition.standard()
	die.essence_id = Essence.BLACK_LIGHT
	var mate := DieDefinition.standard()
	var golden := DieDefinition.standard()
	golden.set_face_material(0, DieMaterial.GOLD)
	var defs: Array[DieDefinition] = [die, mate, golden]
	var report := MaterialEffects.apply_take_effects(defs, _p([0, 0, 0]),
		_m(["", "", DieMaterial.GOLD]), _p([0, 1, 2]), NO_CHARMS, -1,
		{0: Essence.BLACK_LIGHT}, _p([0, 1, 2]))
	assert_eq(report.total_money(), 2 * EssenceEffects.BLACK_LIGHT_PER_DIE + MaterialEffects.last_digit(golden.faces[0]),
		"zwei materiallose Würfel, dazu die Gold-Seite selbst")

func test_black_light_pays_once_per_take_not_per_activation():
	var die := DieDefinition.standard()
	die.essence_id = Essence.BLACK_LIGHT
	var defs: Array[DieDefinition] = [die]
	var report := MaterialEffects.apply_take_effects(defs, _p([0]), _m([""]), _p([0]),
		_ids([Charm.ECHO_CHAMBER]), 0, {0: Essence.BLACK_LIGHT}, _p([0]))
	assert_eq(report.money, EssenceEffects.BLACK_LIGHT_PER_DIE,
		"die Echo-Kammer verdoppelt die Auslösung, nicht das Geld")

func test_a_soulless_die_never_sees_the_black_light():
	assert_eq(EssenceEffects.bare_die_money_of(_ids([Essence.NEON]), 3), 0)
	assert_eq(EssenceEffects.bare_die_money_of(_ids([Essence.BLACK_LIGHT]), 0), 0)
