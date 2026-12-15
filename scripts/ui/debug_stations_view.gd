class_name DebugStationsView
extends Control
## Debug-Werkzeug im Hub: die Liste aller Stationen, geöffnet aus dem Einstellungs-Menü;
## ein Klick meldet die Wahl ("" = keine). Steht nur in Debug-Builds (scene_root).

signal station_chosen(station_id: String)

const COLUMNS := 2
const ITEM_SIZE := Vector2(300.0, 64.0)
const GAP := 4.0
const PAD := 8.0
const FONT_SIZE := 28
const DARK := Color(0.05, 0.05, 0.09)
const NONE_TEXT := "Keine"

var panel: Panel
var buttons: Dictionary = {}

func _init() -> void:
	name = "DebugStations"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ids: Array[String] = Station.IDS.duplicate()
	ids.append("")
	var rows := ceili(float(ids.size()) / COLUMNS)
	size = Vector2(PAD * 2.0 + COLUMNS * ITEM_SIZE.x + (COLUMNS - 1) * GAP,
		PAD * 2.0 + rows * ITEM_SIZE.y + (rows - 1) * GAP)
	panel = Panel.new()
	panel.size = size
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", TableScreen.window_style())
	add_child(panel)
	for index in ids.size():
		var id := ids[index]
		var station := Station.by_id(id)
		var button := Button.new()
		button.text = station.display_name if station != null else NONE_TEXT
		button.clip_text = true
		button.size = ITEM_SIZE
		button.position = Vector2(PAD + (index % COLUMNS) * (ITEM_SIZE.x + GAP),
			PAD + (index / COLUMNS) * (ITEM_SIZE.y + GAP))
		CasinoStyle.style_button(button, station.tint if station != null else Color(0.6, 0.6, 0.68),
			DARK, FONT_SIZE)
		button.pressed.connect(func() -> void: station_chosen.emit(id))
		panel.add_child(button)
		buttons[id] = button

## Stellt die Liste mittig in die Fläche der Größe area.
func center_in(area: Vector2) -> void:
	position = ((area - size) * 0.5).round()

func is_open() -> bool:
	return panel.visible

func toggle_list() -> void:
	panel.visible = not panel.visible
