extends SceneTree
## MOCK-UP der neuen KARTEN-FLÄCHE (Plan docs/plan_karten_stempel.md): Form statt Sechs-Seiten-Netz,
## dazu die Ladungen. Oben Fassung A (Ladungen in der freien Eck-Zelle), unten Fassung B (Leiste
## an der Unterkante). Flach, kein Spielcode. Aufruf:
##   Godot --path . --resolution 1300x720 --position 4000,2400 --quit-after 300 \
##     --script tools/godot_karten_stempel_mock_probe.gd
## Bild: E:/Generated Images/Fumble/karten_stempel_mock_2026-12-09/karten.png

const OUT := "E:/Generated Images/Fumble/karten_stempel_mock_2026-12-09/"
const CARD := Vector2(388, 259)
const MUTED := Color(0.55, 0.58, 0.7)
const NUMBER := Color(0.45, 0.95, 0.55)
const MATERIAL := Color(1.0, 0.5, 0.75)
const RUNE := Color(1.0, 0.85, 0.3)
const SPECIAL := Color(0.7, 0.6, 1.0)

## [Name, Farbe, Form, Zell-Texte, Ladungen gesamt, Ladungen übrig]
const CARDS := [
	["Zahl · Linie", NUMBER, BossStamp.LINIE3, ["+3", "+3", "+3"], 3, 3],
	["Material · Winkel", MATERIAL, BossStamp.WINKEL3, ["Rubin", "Rubin", "Rubin"], 2, 1],
	["Sonder · Verdoppler", SPECIAL, BossStamp.PUNKT, ["×2"], 1, 1],
	["Runen · Kreuz", RUNE, BossStamp.KREUZ, ["Echo", "Los", "Echo", "Los", "Echo"], 3, 2],
	["Zahl · Haken", NUMBER, BossStamp.L5, ["+2", "+2", "+2", "+2", "+6"], 1, 1],
	["Sonder · Raster 4", SPECIAL, BossStamp.LINIE4, ["≈4", "≈4", "≈4", "≈4"], 2, 2],
]

var frames := 0
var back: ColorRect

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	back = ColorRect.new()
	back.color = Color(0.03, 0.09, 0.07)
	back.size = Vector2(1300, 720)
	root.add_child(back)
	_label("Form zentriert · Ladungen unten rechts", Rect2(30, 14, 900, 30), 22, MUTED)
	for i in CARDS.size():
		_card(Vector2(30 + (i % 3) * (CARD.x + 30), 50 + (i / 3) * 350), CARDS[i], i >= 3)

func _panel(rect: Rect2, fill: Color, border: Color, width := 2, radius := 6) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", box)
	panel.position = rect.position
	panel.size = rect.size
	back.add_child(panel)

func _label(text: String, rect: Rect2, px: int, color: Color, centered := false) -> void:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(label)

func _card(at: Vector2, spec: Array, _bar: bool) -> void:
	var tint: Color = spec[1]
	_panel(Rect2(at, CARD), Color(0.03, 0.03, 0.04), tint, 3, 12)
	var room := CARD - Vector2(28, 28)
	var cell := minf(room.x / 4.3, room.y / 3.2)
	var gap := cell * 0.1
	var offsets: Array = BossStamp.SHAPES[spec[2]]
	var low := Vector2i(9, 9)
	var high := Vector2i.ZERO
	for offset: Vector2i in offsets:
		low = Vector2i(mini(low.x, offset.x), mini(low.y, offset.y))
		high = Vector2i(maxi(high.x, offset.x), maxi(high.y, offset.y))
	var span := Vector2(high - low) * (cell + gap) + Vector2(cell, cell)
	var origin := at + (CARD - span) * 0.5 - Vector2(low) * (cell + gap)
	for i in offsets.size():
		var spot := Rect2(origin + Vector2(offsets[i]) * (cell + gap), Vector2(cell, cell))
		var text := String(spec[3][i])
		_panel(spot, Color(tint, 0.22), tint, 3, 8)
		_label(text, spot, int(cell * (0.4 if text.length() < 4 else 0.26)), tint.lerp(Color.WHITE, 0.4), true)
	_pips(Rect2(at + CARD - Vector2(cell + 12, cell * 0.5 + 10), Vector2(cell, cell * 0.5)), tint,
		int(spec[4]), int(spec[5]))
	_label(String(spec[0]), Rect2(at.x, at.y + CARD.y + 4, CARD.x, 28), 20, tint, true)

func _pips(spot: Rect2, tint: Color, total: int, left: int) -> void:
	var dia := spot.size.x * 0.26
	var step := spot.size.x / 3.0
	for i in total:
		var lit := i < left
		var center := Vector2(spot.position.x + step * (i + 0.5), spot.get_center().y)
		_panel(Rect2(center - Vector2(dia, dia) * 0.5, Vector2(dia, dia)),
			tint if lit else Color(tint, 0.08), tint if lit else Color(tint, 0.5), 2, int(dia * 0.5))

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30:
		root.get_texture().get_image().save_png(OUT + "karten.png")
		return true
	return false
