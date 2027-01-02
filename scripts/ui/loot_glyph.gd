class_name LootGlyph
## Das LICHTZEICHEN einer Beute, EINE Quelle für Fenster und Tisch: eine gefaste Kachel, das Zeichen sagt die Art, Rand und
## Ton sagen die Seltenheit. draw() malt es in 2D, skin() liefert dasselbe Bild für liegende Quads (PlaneMesh, MultiMesh).

const CELL := 64
const COLUMNS := 4
## Zellen des Atlas: Rand, Fläche, dann je Art ihr Zeichen.
const CELL_RIM := 0
const CELL_FACE := 1
const KINDS: Array[String] = [PotPrize.ITEM_STAMP, PotPrize.ITEM_PART, PotPrize.ITEM_SOUL, PotPrize.ITEM_CHARM, PotPrize.ITEM_ENERGY,
	PotPrize.ITEM_MONEY, PotPrize.ITEM_POWERBANK, PotPrize.ITEM_PROJECTOR]
## Ein leerer Platz: Kachel ohne Zeichen.
const EMPTY := ""
const EMPTY_TINT := Color(0.5, 0.56, 0.68)
const COMMON_TINT := Color(0.72, 0.77, 0.86)

const SKIN := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(4.0, 3.0);
varying vec4 st;
varying vec3 tint;
void vertex() { st = INSTANCE_CUSTOM; tint = COLOR.rgb; }
float mask(float cell, vec2 uv) {
	cell = round(cell);
	vec2 at = vec2(mod(cell, grid.x), floor((cell + 0.5) / grid.x));
	return textureGrad(atlas, (at + clamp(uv, 0.01, 0.99)) / grid, dFdx(uv) * 0.6 / grid, dFdy(uv) * 0.6 / grid).a;
}
void fragment() {
	float rim = mask(0.0, UV);
	if (rim < 0.5) discard;
	float face = mask(1.0, UV);
	float sign_here = st.y > 1.5 ? mask(st.y, UV) : 0.0;
	vec3 c = mix(tint * 0.95, tint * 0.2 + vec3(0.012) + tint * 0.16 * (1.0 - UV.y), face);
	c = mix(c, mix(tint, vec3(1.0), 0.55), sign_here);
	c += tint * max(st.x - 1.0, 0.0) * 0.8;
	ALBEDO = c * mix(0.55, 1.0, clamp(st.x, 0.0, 1.0));
}
"""

static var _atlas: ImageTexture
static var _skin: ShaderMaterial

## Malt das Zeichen in rect; lit 0 = matt, 1 = brennt, darüber blitzt es. kind EMPTY = leerer Platz.
static func draw(on: CanvasItem, rect: Rect2, kind: String, tier: int, lit := 1.0) -> void:
	var tint := tint_of(tier) if kind != EMPTY else EMPTY_TINT
	var dim := lerpf(0.55, 1.0, clampf(lit, 0.0, 1.0))
	var flash := maxf(lit - 1.0, 0.0)
	_stamp(on, rect, CELL_RIM, tint.darkened(0.05) * dim, flash)
	_stamp(on, rect, CELL_FACE, (tint * 0.26 + Color(0.012, 0.012, 0.012)) * dim, flash * 0.5)
	if KINDS.has(kind):
		_stamp(on, rect, cell_of(kind), tint.lerp(Color.WHITE, 0.55) * dim, flash)

static func _stamp(on: CanvasItem, rect: Rect2, cell: int, color: Color, flash: float) -> void:
	color = color.lerp(Color.WHITE, clampf(flash, 0.0, 1.0) * 0.6)
	color.a = 1.0
	@warning_ignore("integer_division")
	on.draw_texture_rect_region(atlas(), rect, Rect2(Vector2(cell % COLUMNS, cell / COLUMNS) * CELL, Vector2.ONE * CELL), color)

static func tint_of(tier: int) -> Color:
	return COMMON_TINT if tier <= Pack.RARITY_COMMON else Pack.rarity_color(tier)

## Zelle des Zeichens; eine leere Kachel zeigt nur Rand und Fläche.
static func cell_of(kind: String) -> int:
	return CELL_FACE + 1 + KINDS.find(kind) if KINDS.has(kind) else CELL_FACE

## Was skin() je Instanz liest: Farbe = tint_of, Custom = glow (0 matt, 1 brennt, darüber blitzt es) und Zelle.
static func custom_of(kind: String, glow := 1.0) -> Color:
	return Color(glow, float(cell_of(kind)), 0.0, 0.0)

static func skin() -> ShaderMaterial:
	if _skin == null:
		var shader := Shader.new()
		shader.code = SKIN
		_skin = ShaderMaterial.new()
		_skin.shader = shader
		_skin.set_shader_parameter("atlas", atlas())
		_skin.set_shader_parameter("grid", Vector2(COLUMNS, _rows()))
	return _skin

static func _rows() -> int:
	return ceili(float(KINDS.size() + 2) / float(COLUMNS))

## Der gemeinsame Atlas: weiße Masken, einmal gerechnet.
static func atlas() -> ImageTexture:
	if _atlas != null:
		return _atlas
	var wide := COLUMNS * CELL
	var data := PackedByteArray()
	data.resize(wide * _rows() * CELL * 2)
	data.fill(255)
	var soft := CELL * 0.5
	for y in _rows() * CELL:
		for x in wide:
			@warning_ignore("integer_division")
			var cell := y / CELL * COLUMNS + x / CELL
			var p := Vector2(float(x % CELL) + 0.5, float(y % CELL) + 0.5) / soft - Vector2.ONE
			data[(y * wide + x) * 2 + 1] = int(clampf(0.5 - _far(cell, Vector2(p.x, -p.y)) * soft, 0.0, 1.0) * 255.0)
	var image := Image.create_from_data(wide, _rows() * CELL, false, Image.FORMAT_LA8, data)
	image.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(image)
	return _atlas

# --- Formen: Abstand zum Rand, -1..1 je Zelle, y nach oben ---------------------------------------

static func _box(p: Vector2, half: Vector2, r := 0.0) -> float:
	var d := p.abs() - half + Vector2(r, r)
	return d.max(Vector2.ZERO).length() + minf(maxf(d.x, d.y), 0.0) - r

static func _far(cell: int, p: Vector2) -> float:
	var q := p.abs()
	match cell:
		CELL_RIM:
			return maxf(_box(p, Vector2(0.95, 0.95), 0.12), q.x + q.y - 1.62)
		CELL_FACE:
			return maxf(_box(p, Vector2(0.79, 0.79), 0.08), q.x + q.y - 1.36)
	match KINDS[cell - 2] if cell - 2 < KINDS.size() else EMPTY:
		PotPrize.ITEM_STAMP:
			var half := Vector2(0.14, 0.14)
			return minf(minf(_box(p, half, 0.02), _box(p - Vector2(0.0, 0.36), half, 0.02)), _box(Vector2(q.x - 0.36, p.y), half, 0.02))
		PotPrize.ITEM_PART:
			return minf(absf(_box(p, Vector2(0.32, 0.32), 0.05)) - 0.06,
				_box(Vector2(q.x - 0.52, absf(q.y - 0.12) - 0.12 if q.y > 0.12 else q.y), Vector2(0.12, 0.05)))
		PotPrize.ITEM_SOUL:
			var tube := _box(p, Vector2(0.24, 0.5), 0.23)
			return minf(absf(tube) - 0.065, maxf(tube, p.y + 0.04))
		PotPrize.ITEM_CHARM:
			return minf(absf(p.length() - 0.44) - 0.08, p.length() - 0.18)
		PotPrize.ITEM_ENERGY:
			return minf(maxf(absf(p.x - 0.1 - p.y * 0.45) - 0.13, absf(p.y - 0.27) - 0.3),
				maxf(absf(p.x + 0.1 - p.y * 0.45) - 0.13, absf(p.y + 0.27) - 0.3))
		PotPrize.ITEM_MONEY:
			return minf(absf(p.length() - 0.46) - 0.07, _box(p, Vector2(0.09, 0.24), 0.04))
		PotPrize.ITEM_POWERBANK:
			return minf(absf(_box(p + Vector2(0.0, 0.06), Vector2(0.28, 0.42), 0.06)) - 0.06, _box(p - Vector2(0.0, 0.52), Vector2(0.13, 0.07), 0.02))
		PotPrize.ITEM_PROJECTOR:
			return minf(absf(_box(p, Vector2(0.48, 0.32), 0.06)) - 0.06, absf(p.length() - 0.14) - 0.05)
	return 1.0
