extends GutTest
## Der VORRANG der Seite ÖFFNUNG im Hub (docs/plan_oeffnung_im_hub.md): sie verdrängt die
## Seite BOSS-WÜRFEL, die nach der Öffnung von selbst zurückkehrt; eine vergessene Seite kehrt
## nie als totes Standbild zurück. Geprüft an der Seitenregel des Hubs, so wie scene_root sie
## benutzt (fade_page_in/fade_page_out/forget_page).

var hub: HubView
var deal_desk: Control
var opening: Control
var lexikon: Control

func before_each() -> void:
	hub = HubView.new()
	hub.size = Vector2(1000, 1100)
	add_child_autofree(hub)
	hub.layout()
	deal_desk = Control.new()
	opening = Control.new()
	lexikon = Control.new()
	for page: Control in [deal_desk, opening, lexikon]:
		page.visible = false
		hub.attach_panel(page)

func test_the_opening_beats_the_deal_desk_and_hands_it_back() -> void:
	hub.fade_page_in(deal_desk)
	await wait_seconds(HubView.PAGE_FADE * 1.5)
	hub.fade_page_in(opening)
	assert_true(opening.visible)
	assert_false(deal_desk.visible, "die Öffnung schlägt die Seite BOSS-WÜRFEL")
	assert_false(hub.content_root.visible)
	hub.fade_page_out(opening)
	hub.forget_page(opening)
	await wait_seconds(HubView.PAGE_FADE * 1.5)
	assert_false(opening.visible)
	assert_true(deal_desk.visible, "die gewählte Deal-Karte kehrt zurück")
	assert_false(hub.content_root.visible)

func test_the_opening_beats_the_start_page() -> void:
	hub.fade_page_in(opening)
	assert_false(hub.content_root.visible, "Startseite, Hand-Band und Fuß sind fort")
	hub.fade_page_out(opening)
	await wait_seconds(HubView.PAGE_FADE * 2.5)
	assert_true(hub.content_root.visible, "danach steht wieder die Startseite")

func test_a_displaced_opening_never_returns_as_a_still() -> void:
	hub.fade_page_in(opening)
	lexikon.visible = true
	assert_false(opening.visible, "das Lexikon verdrängt die Öffnung")
	# scene_root räumt die Öffnung hart ab und vergißt die Seite.
	hub.forget_page(opening)
	lexikon.visible = false
	assert_false(opening.visible, "sie kehrt nicht als totes Standbild zurück")
	assert_true(hub.content_root.visible)
