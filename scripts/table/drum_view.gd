class_name DrumView
extends RefCounted
## Der KLAVIERLACK von Lager, Prägebank, Schaltfeld, Ladestreifen und Theke.

const LACQUER_SHADER := preload("res://assets/shaders/drum_lacquer.gdshader")

static var _lacquer: ShaderMaterial

## Der EINE geteilte Lack.
static func lacquer() -> ShaderMaterial:
	if _lacquer == null:
		_lacquer = ShaderMaterial.new()
		_lacquer.shader = LACQUER_SHADER
	return _lacquer
