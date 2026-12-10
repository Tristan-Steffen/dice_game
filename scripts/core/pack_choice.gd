class_name PackChoice
extends RefCounted
## Ein GEÖFFNETES Karten-Paket: seine Optionen und die Zahl der Wahlen stehen ab dem Öffnen
## fest (gebucht in GameRun.pending_pack_choices); die Öffnungs-Fläche zeigt nur. Auch das
## Seelen-Paket öffnet so (Modul-Pakete haben keine Wahl).

## Jedes Paket zeigt OPTIONS Optionen, der Spieler nimmt PICKS davon.
const OPTIONS := CardPack.OPTIONS
const PICKS := 1

const KIND_CARDS := "cards"

var kind: String = KIND_CARDS
## Das Paket selbst (CardPack) - Name, Sorte, Güte.
var pack: Resource = null
## Je Option eine Karte (Pack).
var options: Array = []
var picks: int = PICKS
## Neu mischen ist je Paket einmal erlaubt.
var rerolled: bool = false
## Woher es kam (Laden-Kauf oder Wett-Gewinn) - nur Anzeige.
var from_bet: bool = false

## Ein Seelen-Paket? Seine Optionen sind Seelen-Karten.
func is_souls() -> bool:
	return pack is CardPack and (pack as CardPack).is_soul()

func option_count() -> int:
	return options.size()

var display_name: String:
	get:
		if pack is CardPack:
			return (pack as CardPack).display_name
		return "Paket"

## Die Güte des Pakets.
var quality: int:
	get:
		if pack is CardPack:
			return (pack as CardPack).quality
		return CardPack.QUALITY_STANDARD

## Ob diese Auswahl gültig ist: verschiedene, vorhandene Optionen, höchstens picks.
func valid_selection(indices: Array) -> bool:
	if indices.size() > picks:
		return false
	var seen := {}
	for index in indices:
		var i := int(index)
		if i < 0 or i >= options.size() or seen.has(i):
			return false
		seen[i] = true
	return true
