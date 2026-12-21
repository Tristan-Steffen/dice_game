class_name PotReadoutView
extends RefCounted
## Die EINE Quelle für die Farben der Gems und die Zahlentexte des Topfs (Zählleiste, Karte,
## Gewinntafel). Den Stand selbst zeigt die Zählleiste in der Grube (PotCounterBody, table/).

## Weiß ist die Farbe des Topfs (Faktor und weiße Gems), nicht Gold: Gold ist Mult.
const FACTOR_TEXT := Color(0.96, 0.97, 1.0)
## Saphir: tiefes Blau, deutlich dunkler als die Ansage (RigTable.CALL_COLOR) und weit weg vom Basis-Cyan.
const SAPPHIRE := Color(0.13, 0.26, 0.86)
## Der 5000er: ein heller Grund, den der Shader voll regenbogen färbt.
const PRISM := Color(0.97, 0.93, 1.0)

## Die EINE Farbe je Farbstufe (Pot.COLOR_…): weiß, saphir, gold (Mult), pink (Krit), prismatisch.
static func color_tint(color: int) -> Color:
	match color:
		Pot.COLOR_SAPPHIRE:
			return SAPPHIRE
		Pot.COLOR_GOLD:
			var c := TableScreen.TRAIL_MULT_COLOR
			return Color(c.r, c.g, c.b, 1.0)
		Pot.COLOR_PINK:
			var c := TableScreen.CRIT_COLOR
			return Color(c.r, c.g, c.b, 1.0)
		Pot.COLOR_PRISM:
			return PRISM
	return FACTOR_TEXT

## Farbe eines Gems seiner Stückelung.
static func tint(denom: int) -> Color:
	return color_tint(int(Pot.COLOR_OF.get(denom, Pot.COLOR_WHITE)))

## Gems je Stückelung aus pot_state() (oder den Zahlen direkt); unbekannte Schlüssel fallen weg.
static func counts_of(state: Dictionary) -> Dictionary:
	var source: Dictionary = state.get("gems", state)
	var out := Pot.empty_gems()
	for key: Variant in source:
		var d := int(key) if (key is int or (key is String and String(key).is_valid_int())) else -1
		var v: Variant = source[key]
		if out.has(d) and (v is int or v is float):
			out[d] = int(out[d]) + maxi(int(v), 0)
	return out

static func total_of(counts: Dictionary) -> int:
	return Pot.count_of(counts)

static func value_of(counts: Dictionary) -> int:
	return Pot.value_of(counts)

static func factor_text(factor: float) -> String:
	var text := "%.1f" % factor
	if text.ends_with(".0"):
		text = text.left(-2)
	return "×" + text.replace(".", ",")

static func group_digits(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(-3)
	return ("-" if n < 0 else "") + digits + out
