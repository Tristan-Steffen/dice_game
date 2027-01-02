class_name ComboCellView
extends Control
## Der Datenhalter einer Kombination im Tisch-Display: ihre Zahlen und die Stelle ihrer Platte, von der die Kometen
## der Wertung starten. Gezeichnet wird nichts, die Platte darüber (ComboRowView) zeigt alles.

var combo_name := ""
var values: Array = []
var points := 0.0
var mult := 0.0

## Befüllt die Zelle; Position und Größe setzt der TableScreen.
func setup(p_name: String, p_values: Array, p_points: float, p_mult: float) -> void:
	combo_name = p_name
	values = p_values
	set_score(p_points, p_mult)

func set_score(p_points: float, p_mult: float) -> void:
	points = p_points
	mult = p_mult

func points_text() -> String:
	return "+" + ScoreBreakdown.format_points(points)

func mult_text() -> String:
	return "+" + ScoreBreakdown.format_add(mult)
