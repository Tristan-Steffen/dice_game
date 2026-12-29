class_name PitScoreView
extends Control
## Wertungs-Zahl ohne Kreis: die ZIFFERN selbst tragen den Zustand. Mit dem Wert
## wird die Farbe heißer (asymptotisch, damit riesige Werte nicht ausbrennen), ein
## Zufluss blitzt weiß-heiß auf und ploppt die Zahl (Squash-Stretch), ein weicher
## Schein folgt der Ziffernform. Basis (Cyan) und Mult (Gold) sind zwei Instanzen.

const BASE_COLOR := Color("#00ffff")
const MULT_COLOR := Color("#ffd319")
const TOTAL_COLOR := Color(2.1, 1.7, 0.15)  # überhelles Gold des Punkte-Lichts

## Helligkeit der Ziffer: kalt bei 0, über der Bloom-Schwelle, wenn gesättigt.
const COLD_GAIN := 0.8
const HOT_GAIN := 1.9
const FLASH_COLOR := Color(2.4, 2.4, 2.2)
const FLASH_SHARE := 0.75  # so weit zieht ein Zufluss Richtung Weiß-heiß
const FLASH_TIME := 0.5
const POP_SCALE := 1.28
## Schein und Kontur als Anteil der Schriftgröße.
const GLOW_OUTLINE := 0.55
const GLOW_ALPHA := 0.32
const GLOW_LAYERS := 5
const GLOW_CAP := 0.9
const SHADOW_OUTLINE := 0.12
const SHADOW_COLOR := Color(0.02, 0.02, 0.05, 0.9)
## Rückfall-Schriftgröße als Anteil der Höhe (ohne gesetztes number_px).
const NUMBER_FRAC := 0.34

## Wachstumskonstante: 1 - exp(-value/K). Basis-Werte laufen groß, Mult klein -
## darum je Instanz gesetzt (siehe TableScreen).
var growth_k := 220.0
## Schriftgröße in Pixeln (TableScreen setzt die fest); 0 = aus der Höhe.
var number_px := 0

## Float, seit Krits ×1,5 sein dürfen - gedruckt wird über die eine Formatregel
## (ScoreBreakdown.format_number), die Nachkommastellen nur zeigt, wenn es welche gibt.
var value := 0.0
var color := BASE_COLOR  # je Instanz gesetzt
var overbright := false   # Ziel geknackt / Krit-Anspannung: weiß-heiß
## Wohin die Zahl im Feld rückt: -1 links, 0 mittig, 1 rechts.
var align := 0
## Kleine Unterzeile ("BASIS"/"MULT") und Vorsatz der Zahl ("×").
var caption := ""
var prefix := ""
const CAPTION_SHARE := 0.42
const CAPTION_ALPHA := 0.75

## Geglättete Hitze (0..1), Zufluss-Blitz (0..1) und Squash-Stretch.
var _heat := 0.0
var _flash := 0.0
var _pop := 1.0
var _breath := 0.0
var _heat_tween: Tween
var _pop_tween: Tween

func _ready() -> void:
	resized.connect(_refit)
	_refit()
	_heat = _target_heat()
	set_process(true)

## Sanftes Atmen im Leerlauf, damit die Zahl lebt.
func _process(delta: float) -> void:
	_breath += delta
	queue_redraw()

func set_value(p_value: float) -> void:
	var changed := not is_equal_approx(p_value, value)
	value = p_value
	_refit()
	_animate_heat()
	if changed:
		_do_pop()
	queue_redraw()

## Setzt Wert OHNE Pop/Tween (stille Daueranzeige, z.B. Reset auf 0).
func set_value_silent(p_value: float) -> void:
	value = p_value
	_refit()
	_heat = _target_heat()
	queue_redraw()

## Ploppt ohne Wertänderung (Ankunft ohne Zuwachs, z.B. Kombi-Puls).
func pop() -> void:
	_do_pop()

func set_overbright(on: bool) -> void:
	if overbright == on:
		return
	overbright = on
	queue_redraw()

## Zufluss: die Zahl springt groß und weiß-heiß an und kühlt elastisch zurück.
func _do_pop() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop = POP_SCALE
	_flash = 1.0
	_pop_tween = create_tween().set_parallel()
	_pop_tween.tween_property(self, "_pop", 1.0, 0.45) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(self, "_flash", 0.0, FLASH_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _animate_heat() -> void:
	if _heat_tween != null and _heat_tween.is_valid():
		_heat_tween.kill()
	_heat_tween = create_tween()
	_heat_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_heat_tween.tween_property(self, "_heat", _target_heat(), 0.35)

## Ziel-Hitze (0..1) für den aktuellen Wert - asymptotisch gedeckelt.
func _target_heat() -> float:
	return 1.0 - exp(-maxf(0.0, value) / maxf(1.0, growth_k))

## Farbe der Ziffer aus Hitze, Blitz und Überhitzung.
func number_color() -> Color:
	var breath := 1.0 + 0.04 * sin(_breath * 1.7)
	var gain := lerpf(COLD_GAIN, HOT_GAIN, _heat) * breath
	var c := Color(color.r * gain, color.g * gain, color.b * gain)
	if overbright:
		c = c.lerp(FLASH_COLOR, 0.6)
	return c.lerp(FLASH_COLOR, _flash * FLASH_SHARE)

## Gewachsen wird um die Zahl, nicht um die Mitte des Felds.
func _refit() -> void:
	pivot_offset = value_anchor()

func number_text() -> String:
	return (prefix if value != 0.0 else "") + ScoreBreakdown.format_number(value)

## Schriftgrad der Zahl; eine zu lange wird kleiner.
func fitted_px() -> int:
	var px := font_px()
	var wide := _wide(number_text(), px)
	return px if wide <= size.x or size.x <= 0.0 else maxi(8, int(float(px) * size.x / wide))

func _wide(text: String, px: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

func font_px() -> int:
	return number_px if number_px > 0 else maxi(1, int(size.y * NUMBER_FRAC))

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var px := fitted_px()
	var text := number_text()
	var width := _wide(text, px)
	var c := value_anchor()
	var at := Vector2(-width * 0.5, (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	draw_set_transform(c, 0.0, Vector2.ONE * _pop)
	var fill := number_color()
	# Schein: gestaffelte, durchsichtige Konturen in der Ziffernfarbe (außen schwach,
	# innen kräftiger) - er wächst mit der Hitze und dem Blitz.
	# Der Schein bleibt unter der Bloom-Schwelle: nur die Ziffer selbst blüht auf.
	var glow_a := GLOW_ALPHA * (0.35 + 0.65 * maxf(_heat, _flash))
	var glow := Color(minf(fill.r, GLOW_CAP), minf(fill.g, GLOW_CAP), minf(fill.b, GLOW_CAP))
	for i in GLOW_LAYERS:
		var f := float(i + 1) / float(GLOW_LAYERS)  # außen .. innen
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			int(px * GLOW_OUTLINE * (1.0 - f * 0.75)), Color(glow.r, glow.g, glow.b, glow_a * f * 0.45))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		int(px * SHADOW_OUTLINE), SHADOW_COLOR)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, fill)
	draw_set_transform(Vector2.ZERO)
	if caption != "":
		var cap_px := _caption_px()
		draw_string(font, Vector2(_aligned(_wide(caption, cap_px)), c.y + float(font_px()) * 0.4 + float(cap_px)), caption,
			HORIZONTAL_ALIGNMENT_LEFT, -1, cap_px, Color(color.r, color.g, color.b, CAPTION_ALPHA))

func _caption_px() -> int:
	return int(float(font_px()) * CAPTION_SHARE)

## Linke Kante eines Texts dieser Breite.
func _aligned(wide: float) -> float:
	return (size.x - wide) * 0.5 * float(align + 1)

## Lokaler Zielpunkt der Licht-Trails: die Mitte der Zahl.
func value_anchor() -> Vector2:
	var wide := _wide(number_text(), fitted_px())
	return Vector2(_aligned(wide) + wide * 0.5, size.y * 0.5 - (float(_caption_px()) * 0.6 if caption != "" else 0.0))
