extends GutTest
## Abstand der sieben Materialien: in Stufe 1 liegen keine zwei dicht beieinander, weder am
## Würfel noch in der UI; jede Stufe trägt ihre eigene Farbe.

const MIN_APART := 0.2

func _apart(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

func test_no_two_materials_look_alike_on_level_one() -> void:
	var all := DieMaterial.all()
	assert_eq(all.size(), 7, "sieben Materialien")
	for i in all.size():
		for j in range(i + 1, all.size()):
			assert_gt(_apart(all[i].surface_at(1), all[j].surface_at(1)), MIN_APART,
				"%s und %s liegen am Würfel zu dicht" % [all[i].id, all[j].id])
			assert_gt(_apart(all[i].tint_at(1), all[j].tint_at(1)), MIN_APART,
				"%s und %s liegen in der UI zu dicht" % [all[i].id, all[j].id])

func test_every_material_has_three_tiers() -> void:
	for material in DieMaterial.all():
		assert_eq(material.tints.size(), DieMaterial.MAX_LEVEL, "%s: UI-Farbe je Stufe" % material.id)
		assert_eq(material.surfaces.size(), DieMaterial.MAX_LEVEL, "%s: Oberfläche je Stufe" % material.id)
		assert_eq(DieMaterial.tint_for(material.id), material.tint, "%s ohne Angabe = Stufe 1" % material.id)

func test_a_higher_level_never_reads_darker() -> void:
	for material in DieMaterial.all():
		for level in range(2, DieMaterial.MAX_LEVEL + 1):
			assert_gte(material.tint_at(level).v, material.tint_at(level - 1).v,
				"%s: Stufe %d nicht dunkler" % [material.id, level])
			assert_gte(material.glows[level - 1], material.glows[level - 2],
				"%s: Stufe %d leuchtet nicht schwächer" % [material.id, level])

func test_an_unknown_material_stays_white_at_every_level() -> void:
	for level in [1, DieMaterial.MAX_LEVEL]:
		assert_eq(DieMaterial.tint_for("", level), Color.WHITE)
		assert_eq(DieMaterial.tint_for("kein_material", level), Color.WHITE)

func test_quartz_stays_apart_from_glass() -> void:
	var quartz := DieMaterial.quartz().surface_at(1)
	assert_lt(quartz.s, DieMaterial.glass().surface_at(1).s * 0.5, "Quarz ohne Blau-Sättigung")
	assert_gt(quartz.v, DieMaterial.glass().surface_at(1).v, "und heller")

func test_bone_is_the_most_matte_material() -> void:
	var bone := DieMaterial.bone()
	for material in DieMaterial.all():
		if material.id != DieMaterial.BONE:
			assert_gt(bone.roughs.x, material.roughs.x, "rauer als %s" % material.id)
