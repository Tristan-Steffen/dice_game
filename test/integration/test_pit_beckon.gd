extends GutTest
## Der LOCKRUF der Grube: im Boden steht WÜRFELN.

func test_floor_sign_shows_only_while_beckoning() -> void:
	var screen := TableScreen.new()
	add_child_autofree(screen)
	await wait_frames(1)
	screen.place_pit_window(Rect2(0, 0, 400, 200), 10.0)
	screen.set_pit_beckon(0.0, 1.0, "Klick auf die Grube")
	assert_false(screen.pit_beckon.visible)
	screen.set_pit_beckon(1.0, 1.0, "Klick auf die Grube")
	assert_true(screen.pit_beckon.visible)
	assert_eq((screen.pit_beckon.get_child(0) as Label).text, "WÜRFELN")
	assert_eq((screen.pit_beckon.get_child(1) as Label).text, "Klick auf die Grube")

## Liegt eine Wahl offen, ruft die Grube golden - aus der Ferne mit „Klick auf die Grube“.
func test_a_due_choice_calls_for_the_pit() -> void:
	var screen := TableScreen.new()
	add_child_autofree(screen)
	await wait_frames(1)
	screen.place_pit_window(Rect2(0, 0, 400, 200), 10.0)
	screen.set_pit_beckon(1.0, 1.0, "Klick auf die Grube", "DEAL WÄHLEN", CasinoStyle.GOLD)
	assert_eq((screen.pit_beckon.get_child(0) as Label).text, "DEAL WÄHLEN")
	assert_eq((screen.pit_beckon.get_child(1) as Label).text, "Klick auf die Grube")
	assert_eq((screen.pit_beckon.get_child(0) as Label).get_theme_color("font_color"), CasinoStyle.GOLD)
