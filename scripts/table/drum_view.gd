class_name DrumView
extends RefCounted
## Was von der WALZE blieb (gestorben am 2026-12-13): ihr KLAVIERLACK, den Stempellager,
## Schaltfeld, Ladestreifen und Theke tragen, und die Sortenfarbe einer Seite.

const LACQUER_SHADER := preload("res://assets/shaders/drum_lacquer.gdshader")

static var _lacquer: ShaderMaterial

## Der EINE geteilte Lack.
static func lacquer() -> ShaderMaterial:
	if _lacquer == null:
		_lacquer = ShaderMaterial.new()
		_lacquer.shader = LACQUER_SHADER
	return _lacquer

## Die Farbe einer Seite: ihre Sortenfarbe.
static func rank_tint(rank: int) -> Color:
	return StampStoreView.COLORS.get(Pack.SHELF_ORDER[posmod(rank, 4)], Color.WHITE)
