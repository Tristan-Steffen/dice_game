extends GutTest
## Die CHARM-DISKETTE (2026-11-18): Wirkung so groß wie das Feld erlaubt, LEDs je Rarität,
## Raritätsfarbe am Rahmen, EINE Größe.

const WIDTH := CharmDiskView.TEXT_WIDTH * CharmDiskView.BLENDER_SCALE / CharmDiskView.PIXEL
const HEIGHT := (CharmDiskView.DESC_TOP - CharmDiskView.DESC_BOTTOM) \
	* CharmDiskView.BLENDER_SCALE / CharmDiskView.PIXEL
const BIGGEST := int(CharmDiskView.DESC_BIGGEST * CharmDiskView.BLENDER_SCALE / CharmDiskView.PIXEL)

func _disk(charm: Charm) -> CharmDiskView:
	var disk := CharmDiskView.new(charm)
	add_child_autofree(disk)
	return disk

func test_the_longest_text_fits_its_field() -> void:
	var font := CharmDiskView.disk_font()
	for charm in Charm.all():
		var size := CharmDiskView.fit_size(charm.description, WIDTH, HEIGHT, BIGGEST)
		var block := font.get_multiline_string_size(charm.description, HORIZONTAL_ALIGNMENT_LEFT,
			WIDTH, size)
		assert_lte(block.y, HEIGHT + 0.5, "%s paßt ins Feld" % charm.id)

func test_a_live_line_refits_the_text() -> void:
	var texts: Array[String] = [Charm.bootstrap_description("1.23e45")]
	for key: String in CharmEffects.CALL_WEIGHTS:
		texts.append(Charm.crystal_ball_description(DiceScoring.label_for(key)))
	var charm := Charm.crystal_ball()
	var disk := _disk(charm)
	for text in texts:
		charm.description = text
		disk.refresh_text()
		assert_lte(CharmDiskView.disk_font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH,
			disk.desc_label.font_size).y, HEIGHT + 0.5, text)

func test_short_texts_grow_and_the_cap_holds() -> void:
	var short := CharmDiskView.fit_size("Jede 3 zählt als 4.", WIDTH, HEIGHT, BIGGEST)
	var long := CharmDiskView.fit_size(Charm.spotlight().description, WIDTH, HEIGHT, BIGGEST)
	assert_gt(short, long, "ein kurzer Text wird größer")
	assert_eq(CharmDiskView.fit_size("x", WIDTH, HEIGHT, BIGGEST), BIGGEST, "der Deckel hält")

func test_fit_size_never_falls_below_its_floor() -> void:
	var text := "lang ".repeat(400)
	assert_eq(CharmDiskView.fit_size(text, WIDTH, HEIGHT, BIGGEST, 12), 12)

func test_leds_count_the_rarity() -> void:
	var cases := {
		Charm.RARITY_COMMON: 1, Charm.RARITY_UNCOMMON: 2,
		Charm.RARITY_RARE: 3, Charm.RARITY_EPIC: 4, Charm.RARITY_LEGENDARY: 5,
	}
	for rarity: String in cases:
		assert_eq(CharmDiskView.rarity_tier(rarity), cases[rarity], rarity)
	var disk := _disk(Charm.spotlight())
	assert_eq(disk.leds.size(), 5, "immer eine je Stufe")
	assert_eq(disk.led_lit_count(), CharmDiskView.rarity_tier(Charm.spotlight().rarity))

func test_frame_wears_the_rarity_color() -> void:
	var common := _disk(Charm.rabbits_foot())
	var legendary := _disk(Charm.broken_mirror())
	assert_eq(common.frame_color(), CharmDiskView.energized(
		Charm.RARITY_COLORS[Charm.RARITY_COMMON], CharmDiskView.FRAME_REST))
	assert_ne(common.frame_color(), legendary.frame_color(), "jede Rarität ihre Farbe")

func test_the_text_lives_outside_the_slot() -> void:
	# Lokal +X steckt zuerst: die Wirkung liegt im Teil, der draußen bleibt.
	var disk := _disk(Charm.pendulum())
	var mouth := CharmDiskView.SIZE.x * 0.5 - CharmDiskView.INSERT_DEPTH
	assert_lt(disk.desc_label.position.x, mouth, "die Wirkung beginnt vor dem Schlitz")
	assert_eq(disk.find_children("*", "Label3D", true, false).filter(
		func(label: Label3D) -> bool: return label.text.contains(Charm.pendulum().display_name.to_upper())
	).size(), 0, "den Namen trägt der Projektor, nicht die Diskette")

func test_one_size_everywhere() -> void:
	assert_almost_eq(CharmDiskView.SIZE.x, 0.94 * CharmDiskView.BLENDER_SCALE, 0.001)
	assert_almost_eq(CharmDiskView.SIZE.z, 0.9 * CharmDiskView.BLENDER_SCALE, 0.001)
	assert_lt(CharmDiskView.SIZE.z, CharmRowView.LINE_SPACING, "paßt zwischen zwei Plätze")

func test_the_price_tag_shows_and_hides() -> void:
	var disk := _disk(Charm.pendulum())
	disk.set_tag("$12")
	assert_eq(disk.tag_text(), "$12")
	disk.set_tag("")
	assert_eq(disk.tag_text(), "", "im Laufwerk trägt sie kein Schild")

func test_lift_and_carry_end_in_their_end_state() -> void:
	var disk := _disk(Charm.pendulum())
	disk.set_lifted(true)
	await wait_seconds(CharmDiskView.LIFT_TIME + 0.05)
	assert_true(disk.lifted())
	var goal := Transform3D(Basis(), Vector3(4.0, 0.0, 2.0))
	disk.carry_to(goal, 0.5, 1.0)
	assert_true(disk.carrying())
	disk.settle_carry()
	assert_false(disk.carrying())
	assert_almost_eq(disk.global_position.distance_to(goal.origin), 0.0, 0.001, "hart am Ziel")

# --- AUSBAU (CharmWay) --------------------------------------------------------

func test_an_upgraded_disk_wears_a_second_frame_in_the_rarity_of_its_way() -> void:
	for way: String in CharmWay.CATALOG:
		var charm := Charm.with_way(way)
		var disk := _disk(charm)
		assert_eq(disk.frame_color(), CharmDiskView.energized(Charm.RARITY_COLORS[charm.rarity], CharmDiskView.FRAME_REST), way)
		assert_eq(disk.way_frame_color(), CharmDiskView.energized(Charm.RARITY_COLORS[CharmWay.rarity_of(way)], CharmDiskView.FRAME_REST), way)
		assert_eq(disk.way_label.text, "AUSBAU")
		assert_eq(disk.led_lit_count(), CharmDiskView.rarity_tier(charm.rarity), "die Lampen bleiben die des Charms")
		assert_string_contains(disk.desc_label.text, CharmWay.text(way))
		assert_string_contains(disk.desc_label.text, PathText.MASTER)

func test_a_plain_disk_has_neither_word_nor_second_frame() -> void:
	var disk := _disk(Charm.house_joker())
	assert_null(disk.way_label)
	assert_eq(disk.way_frame_color(), Color.BLACK)
	assert_eq(CharmDiskView.SIZE, disk.SIZE, "eine Größe überall")

## Alles steht IM zweiten Rahmen, und nichts übereinander.
func test_word_text_and_foot_share_the_inner_frame() -> void:
	var inner := CharmDiskView.GLASS.grow(-CharmDiskView.WAY_INSET - CharmDiskView.WAY_THICK)
	var field := CharmDiskView.desc_field(true)
	assert_true(inner.encloses(field))
	assert_gte(CharmDiskView.WAY_INSET, CharmDiskView.FRAME_INSET + CharmDiskView.FRAME_THICK, "die Rahmen berühren sich nicht")
	var half := CharmDiskView.WAY_WORD_SIZE * 0.5
	assert_lte(CharmDiskView.WAY_WORD_Y + half, inner.end.y)
	assert_gte(CharmDiskView.WAY_WORD_Y - half, field.end.y)
	assert_gte(CharmDiskView.WAY_FOOT_Y - 0.015, inner.position.y)
	assert_lte(CharmDiskView.WAY_FOOT_Y + 0.015, field.position.y)

func test_every_way_fits_its_smaller_field() -> void:
	var field := CharmDiskView.desc_field(true).size * CharmDiskView.BLENDER_SCALE / CharmDiskView.PIXEL
	for way: String in CharmWay.CATALOG:
		var disk := _disk(Charm.with_way(way))
		for explained: bool in [false, true]:
			disk.set_explained(explained)
			var block := CharmDiskView.disk_font().get_multiline_string_size(disk.desc_label.text, HORIZONTAL_ALIGNMENT_LEFT,
				field.x, disk.desc_label.font_size)
			assert_lte(block.y, field.y + 0.5, disk.desc_label.text)

func test_under_the_pointer_the_glass_names_both_ways() -> void:
	var disk := _disk(Charm.house_joker())
	var calm := disk.desc_label.text
	disk.set_explained(true)
	for way in CharmWay.of(Charm.HOUSE_JOKER):
		assert_string_contains(disk.desc_label.text, PathText.way_words(way))
	disk.set_explained(false)
	assert_eq(disk.desc_label.text, calm)

func test_the_second_frame_flashes_along_and_comes_to_rest() -> void:
	var disk := _disk(Charm.with_way(CharmWay.JOKER_CRIT))
	var rest := disk.way_frame_color()
	disk.flash()
	await wait_seconds(0.1)
	assert_gt(disk.way_frame_color().b, rest.b)
	await wait_seconds(0.6)
	assert_almost_eq(disk.way_frame_color().b, rest.b, 0.02)
