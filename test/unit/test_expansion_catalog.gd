extends GutTest
## Katalog der Expansions und Patches: Anzahlen, jede Zahl der Tabellen, Texte, Preise,
## Seltenheiten und Zeichen.

const COUNTS := {
	Expansion.ROLLBACK: 6, Expansion.BACKUP: 6, Expansion.BOOTLOADER: 4, Expansion.OVERFLOW: 5,
	Expansion.PROGNOSE: 6, Expansion.SHADER: 5, Expansion.HOT_SWAP: 6, Expansion.RUNTIME: 4,
	Expansion.RECURSION: 6, Expansion.ENTLADER: 6,
}
const FIRMWARE_COUNTS := {
	Expansion.ROLLBACK: 2, Expansion.BACKUP: 2, Expansion.BOOTLOADER: 1, Expansion.OVERFLOW: 2,
	Expansion.PROGNOSE: 2, Expansion.SHADER: 2, Expansion.HOT_SWAP: 2, Expansion.RUNTIME: 2,
	Expansion.RECURSION: 2, Expansion.ENTLADER: 2,
}
## Jede Zahl aus docs/plan_apparate_und_topf.md, Abschnitt 2 (Backup: docs/plan_topf_kristalle.md).
const TABLE := {
	Patch.CRASHDUMP: [4, 7, 11, 16, 25], Patch.DIFF: [50, 75, 100, 150, 250], Patch.FALLBACK: [2, 4, 6, 8, 10],
	Patch.VERSIONING: [10, 15, 20, 30, 40], Patch.ERROR_BOUNTY: [2, 4, 6, 9, 12], Patch.CLEAN_RUN: [3, 6, 9, 13, 18],
	Patch.INCREMENT: [5, 10, 15, 20, 30], Patch.REDUNDANCY: [2, 4, 6, 8, 10], Patch.ARCHIVE: [2, 4, 6, 8, 10],
	Patch.RELEASE: [0.5, 1, 1.5, 2.5, 3.5], Patch.MAINTENANCE: [2, 4, 6, 9, 12], Patch.SNAPSHOT: [5, 10, 15, 20, 30],
	Patch.QUICKSTART: [8, 15, 25, 35, 50], Patch.CLOCK_RATE: [4, 8, 12, 18, 25], Patch.DRIVER: [10, 20, 30, 45, 60],
	Patch.SIGNATURE: [25, 50, 75, 100, 150],
	Patch.ADDRESS_SPACE: [10, 20, 30, 45, 60], Patch.UNDERFLOW: [5, 10, 15, 22, 30], Patch.UPTIME: [1, 2, 3, 4, 6],
	Patch.DISCOUNT_CODE: [3, 5, 8, 11, 15], Patch.REBOOKING: [0.5, 1, 1.5, 2, 3],
	Patch.MODEL_SIZE: [0.25, 0.5, 0.75, 1, 1.5], Patch.FAULT_TOLERANCE: [4, 7, 10, 15, 20],
	Patch.OVERSHOOT: [5, 10, 15, 20, 30], Patch.LEARNING_RATE: [2, 3, 5, 8, 12], Patch.TRAINING_DATA: [0.5, 1, 1.5, 2, 3],
	Patch.REWARD: [1, 2, 3, 4, 5],
	Patch.SATURATION: [0.2, 0.4, 0.6, 0.8, 1], Patch.PRIMER: [1, 2, 3, 4, 6], Patch.COLOR_DEPTH: [10, 20, 30, 45, 60],
	Patch.CONTRAST: [0.5, 0.75, 1, 1.5, 2], Patch.RELIEF: [20, 40, 60, 80, 100],
	Patch.THROUGHPUT: [5, 8, 12, 18, 30], Patch.QUEUE: [0.5, 1, 1.5, 2.5, 4], Patch.BURST: [5, 10, 15, 23, 35],
	Patch.BUFFER: [2, 4, 6, 8, 10], Patch.BURN_IN: [1, 2, 3, 4, 6], Patch.SWAP_BONUS: [1, 2, 3, 4, 5],
	Patch.LOGBOOK: [1.5, 2, 2.5, 3, 4], Patch.THREADING: [10, 20, 30, 40, 60], Patch.HEAP: [10, 15, 20, 30, 40],
	Patch.FIREWALL: [6, 10, 15, 22, 35],
	Patch.BRANCHING: [3, 6, 10, 15, 20], Patch.STACK_DEPTH: [1, 2, 3, 4, 6], Patch.TAIL_CALL: [5, 10, 15, 22, 30],
	Patch.BASE_CASE: [1, 2, 3, 4, 6], Patch.RETURN_VALUE: [1, 2, 3, 4, 6], Patch.MEMOIZATION: [1, 2, 3, 4, 6],
	Patch.CAPACITOR: [1, 2, 3, 4, 6], Patch.RESIDUAL: [10, 15, 20, 30, 40], Patch.RECOVERY: [1, 2, 3, 4, 6],
	Patch.FLASHOVER: [10, 20, 30, 45, 60], Patch.AFTERGLOW: [1, 2, 3, 4, 6], Patch.REIGNITION: [10, 15, 20, 30, 40],
}

func test_counts_per_expansion() -> void:
	assert_eq(Expansion.IDS.size(), 10)
	var total_fw := 0
	for key in Expansion.IDS:
		assert_eq(Patch.ids_for(key).size(), COUNTS[key], key)
		assert_eq(Patch.firmware_for(key).size(), FIRMWARE_COUNTS[key], key)
		total_fw += Patch.firmware_for(key).size()
	assert_eq(total_fw, 19)
	assert_eq(Patch.CATALOG.size(), 54 + 19)

func test_every_patch_belongs_to_a_known_expansion() -> void:
	for patch_id: String in Patch.CATALOG:
		assert_true(Expansion.IDS.has(Patch.CATALOG[patch_id]["exp"]), patch_id)

func test_every_value_of_the_tables() -> void:
	assert_eq(TABLE.size(), 54)
	for patch_id: String in TABLE:
		var want: Array = TABLE[patch_id]
		var got := Patch.values(patch_id)
		assert_eq(got.size(), 5, patch_id)
		for i in 5:
			assert_almost_eq(got[i], float(want[i]), 0.0001, "%s %d" % [patch_id, i])
			if i > 0:
				assert_gt(got[i], got[i - 1], patch_id)

func test_names_and_glyphs_unique() -> void:
	var names: Array[String] = []
	var glyphs: Array[String] = []
	var shapes: Array[String] = []
	for patch_id: String in Patch.CATALOG:
		var p := Patch.make(patch_id, Patch.Rarity.RARE)
		assert_false(names.has(p.display_name), p.display_name)
		names.append(p.display_name)
		glyphs.append(p.glyph())
		shapes.append(_shape(Patch.glyph_lines(p.glyph()), patch_id))
	for e in Expansion.all():
		assert_false(names.has(e.display_name), e.display_name)
		names.append(e.display_name)
		glyphs.append(e.glyph())
		shapes.append(_shape(Expansion.glyph_lines(e.id), e.id))
	for i in glyphs.size():
		assert_eq(glyphs.count(glyphs[i]), 1, glyphs[i])
		assert_eq(shapes.count(shapes[i]), 1, "Zeichen doppelt: " + glyphs[i])
	assert_eq(glyphs.size(), 83)

func _shape(lines: Array[PackedVector2Array], label: String) -> String:
	assert_false(lines.is_empty(), "Zeichen fehlt: " + label)
	var parts: Array[String] = []
	for line in lines:
		assert_gt(line.size(), 1, label)
		for p in line:
			assert_between(p.x, -0.001, 1.001, label)
			assert_between(p.y, -0.001, 1.001, label)
			parts.append("%.2f,%.2f" % [p.x, p.y])
		parts.append("|")
	return "".join(parts)

func test_texts_carry_the_number_of_their_rarity() -> void:
	for patch_id: String in Patch.CATALOG:
		for r in 5:
			var p := Patch.make(patch_id, r)
			var t := p.text()
			assert_false(t.contains("{v}"), patch_id)
			assert_true(t.ends_with("."), t)
			if not p.is_firmware:
				assert_true(t.contains(Patch.number(p.value)), "%s: %s" % [patch_id, t])
	assert_eq(Patch.make(Patch.RELEASE, Patch.Rarity.COMMON).text(), "+0,5 Mult je halbem Schritt des Faktors über ×1.")
	assert_eq(Patch.make(Patch.ERROR_BOUNTY, Patch.Rarity.LEGENDARY).text(), "Rollback: +$12.")
	assert_eq(Patch.text_for(Patch.CRASHDUMP, 125), "Zurückgerollte Hand: +125 Mult.")

func test_number_format() -> void:
	assert_eq(Patch.number(2.0), "2")
	assert_eq(Patch.number(0.25), "0,25")
	assert_eq(Patch.number(1.5), "1,5")
	assert_eq(Patch.number(7.5), "7,5")

func test_firmware_is_legendary_and_valueless() -> void:
	for key in Expansion.IDS:
		for fw_id in Patch.firmware_for(key):
			var p := Patch.make(fw_id, Patch.Rarity.COMMON)
			assert_true(p.is_firmware)
			assert_eq(p.rarity, Patch.Rarity.LEGENDARY)
			assert_eq(p.price(), Patch.FIRMWARE_PRICE)
			assert_eq(p.value, 0.0)
			assert_eq(p.expansion, key)
			assert_eq(p.rarity_label(), "Firmware")

func test_prices_and_rarities() -> void:
	for r in 5:
		var p := Patch.make(Patch.CRASHDUMP, r)
		assert_eq(p.price(), Patch.PRICES[r])
		if r > 0:
			assert_gt(Patch.PRICES[r], Patch.PRICES[r - 1], "seltener ist teurer")
		assert_eq(p.dots(), r + 1)
	assert_eq(Patch.rarity_name(Patch.Rarity.COMMON), "Normal")
	assert_eq(Patch.rarity_name(Patch.Rarity.UNCOMMON), "Ungewöhnlich")
	assert_eq(Patch.rarity_name(Patch.Rarity.LEGENDARY), "Legendär")
	var chances := 0
	for c in Patch.OFFER_CHANCES:
		chances += c
	assert_eq(chances, 100)

func test_rarity_colors_distinct() -> void:
	for i in 5:
		var c := Patch.rarity_color(i)
		for j in i:
			var d := Patch.rarity_color(j)
			assert_gt(Vector3(c.r - d.r, c.g - d.g, c.b - d.b).length(), 0.3, "%d ~ %d" % [i, j])

func test_abolished_patches_exist() -> void:
	for fw_id: String in Patch.ABOLISHED_BY:
		assert_true(Patch.is_firmware_id(fw_id))
		for patch_id in Patch.abolished_by(fw_id):
			assert_eq(Patch.CATALOG[patch_id]["exp"], Patch.CATALOG[fw_id]["exp"])
			assert_false(Patch.is_firmware_id(patch_id))

func test_expansion_slots() -> void:
	var e := Expansion.make(Expansion.ROLLBACK)
	assert_eq(e.slots.size(), Expansion.SLOTS)
	assert_eq(e.free_slot(), 0)
	assert_null(e.firmware())
	e.slots[0] = Patch.make(Patch.CRASHDUMP)
	e.slots[2] = Patch.make(Patch.CRASHDUMP, Patch.Rarity.EPIC)
	e.slots[1] = Patch.make(Patch.UNDO)
	assert_eq(e.free_slot(), 3)
	assert_eq(e.count(Patch.CRASHDUMP), 2)
	assert_eq(e.firmware().id, Patch.UNDO)
	assert_eq(e.installed().size(), 3)
	assert_null(Expansion.make("nichts"))
	assert_eq(Expansion.all().size(), 10)
	for x in Expansion.all():
		assert_ne(x.rule, "")
