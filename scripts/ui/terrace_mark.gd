class_name TerraceMark
extends Control
## Die Stufe einer Material-Fläche in 2D: Achteck (2) und Kreis (3) in der Farbe ihrer Stufe
## mit dunklem Schlagschatten und hellem Grat - dieselben Formen wie am Würfel
## (DieMaterial.terrace_outline). Die Fläche selbst (Stufe 1) malt der Aufrufer.

const SHADE := Color(0.02, 0.03, 0.06, 0.8)
const RIDGE := Color(1.0, 1.0, 1.0, 0.4)

## Farbe je Stufe (Index = Stufe − 1).
var colors: Array[Color] = []
var level := 1
var under := Color(0.36, 0.36, 0.36)

## Die Marke einer Material-Fläche (null unter Stufe 2 oder ohne Material).
static func for_face(material_id: String, face_level: int) -> TerraceMark:
	var material := DieMaterial.by_id(material_id)
	if material == null or face_level < 2:
		return null
	var mark := TerraceMark.new()
	mark.name = "Terrassen"
	mark.colors = material.tints
	mark.under = material.under
	mark.level = mini(face_level, DieMaterial.MAX_LEVEL)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark

## Die Farbe der innersten Terrasse (für den Saum der Ziffer darüber).
static func center_color(material_id: String, face_level: int) -> Color:
	return DieMaterial.tint_for(material_id, face_level)

func _draw() -> void:
	draw_terraces(self, Rect2(Vector2.ZERO, size), colors, level, under)

## Malt die Terrassen der Stufen 2 bis level in die Einlage inlay; ein eigener Zeichner
## (Druck der Paket-Öffnung) ruft das direkt.
static func draw_terraces(canvas: CanvasItem, inlay: Rect2, tier_colors: Array, face_level: int,
		ring_shade := Color(0.36, 0.36, 0.36)) -> void:
	var shade := maxf(1.0, inlay.size.x * 0.035)
	for tier in range(2, mini(face_level, DieMaterial.MAX_LEVEL) + 1):
		var fill: Color = tier_colors[mini(tier, tier_colors.size()) - 1]
		canvas.draw_colored_polygon(DieMaterial.terrace_outline(inlay, tier, shade), SHADE)
		canvas.draw_colored_polygon(DieMaterial.terrace_outline(inlay, tier),
			DieMaterial.tier_color(fill, tier, face_level, ring_shade))
		var ridge := DieMaterial.terrace_outline(inlay, tier, -shade * 0.5)
		ridge.append(ridge[0])
		canvas.draw_polyline(ridge, RIDGE, maxf(1.0, shade * 0.5), true)
