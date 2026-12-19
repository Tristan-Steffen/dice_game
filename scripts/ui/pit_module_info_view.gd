class_name PitModuleInfoView
extends Control
## Die Auskunft zum Modul in der Grube (Paket- und Topf-Module): Name als Frage, Wirkung und wie es
## gesteckt wird, auf dem Grubenschirm statt über dem Kombi-Raster. Reine Anzeige; Rechteck und Text
## setzt scene_root.

const BG := Color(0.035, 0.04, 0.075, 0.9)
const TITLE_UNITS := 10.0
const BODY_UNITS := 8.0
const PAD_UNITS := 3.0
## Kleinste Stufe der Schriftleiter (Anteil der Grundgröße).
const FIT_FLOOR := 0.4

var title_label: Label
var body_label: Label
var accent := CasinoStyle.CREAM
var _key: Array = []

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label = CasinoStyle.label("", 14.0, CasinoStyle.CREAM)
	title_label.name = "Title"
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(title_label)
	body_label = CasinoStyle.label("", 12.0, CasinoStyle.CARD_TEXT)
	body_label.name = "Body"
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(body_label)
	for label: Label in [title_label, body_label]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_lay_out)

## u = Breite / 100.
func unit() -> float:
	return maxf(size.x / 100.0, 1.0)

## Schreibt nur den Wechsel.
func show_info(title: String, body: String, p_accent: Color) -> void:
	var key := [title, body, p_accent]
	visible = true
	if key == _key:
		return
	_key = key
	accent = p_accent
	title_label.text = title
	title_label.modulate = Color(minf(accent.r, 1.0), minf(accent.g, 1.0), minf(accent.b, 1.0))
	body_label.text = body
	_lay_out()

func hide_info() -> void:
	visible = false
	_key = []

func text() -> String:
	return title_label.text if visible else ""

func _lay_out() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var u := unit()
	var pad := u * PAD_UNITS
	var w := size.x - pad * 2.0
	var room := size.y - pad * 2.0
	var scale := 1.0
	while scale > FIT_FLOOR:
		var t := ShopController.wrapped_height(title_label.get_theme_font("font"), title_label.text, w,
			int(u * TITLE_UNITS * scale), 0)
		var b := ShopController.wrapped_height(body_label.get_theme_font("font"), body_label.text, w,
			int(u * BODY_UNITS * scale), 0)
		if t + b + u * scale <= room:
			break
		scale -= 0.05
	title_label.add_theme_font_size_override("font_size", maxi(8, int(u * TITLE_UNITS * scale)))
	body_label.add_theme_font_size_override("font_size", maxi(8, int(u * BODY_UNITS * scale)))
	var title_h := ShopController.wrapped_height(title_label.get_theme_font("font"), title_label.text, w,
		int(u * TITLE_UNITS * scale), 0)
	title_label.position = Vector2(pad, pad)
	title_label.size = Vector2(w, title_h)
	body_label.position = Vector2(pad, pad + title_h + u * scale)
	body_label.size = Vector2(w, maxf(room - title_h - u * scale, 1.0))
	queue_redraw()

func _draw() -> void:
	if size.x < 10.0:
		return
	var box := StyleBoxFlat.new()
	box.bg_color = BG
	box.border_color = Color(accent, 0.7)
	box.set_border_width_all(maxi(2, int(unit() * 0.5)))
	box.set_corner_radius_all(int(unit() * 2.0))
	draw_style_box(box, Rect2(Vector2.ZERO, size))
