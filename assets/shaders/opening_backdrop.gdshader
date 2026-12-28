shader_type canvas_item;

// Der Grund der Seite ÖFFNUNG: fast schwarz, hinter den Karten ein ruhiger Schein in der Farbe des Pakets.
uniform vec4 tint : source_color = vec4(0.65, 0.42, 1.0, 1.0);
uniform vec4 ground : source_color = vec4(0.02, 0.024, 0.05, 1.0);
uniform float aspect = 0.85;

void fragment() {
	vec2 at = (UV - vec2(0.5, 0.4)) * vec2(aspect, 1.0);
	float breath = 0.9 + 0.1 * sin(TIME * 0.7);
	float glow = exp(-dot(at, at) * 6.0) * breath;
	// Ein Hauch Rauschen gegen Farbstufen.
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	COLOR.rgb = ground.rgb + tint.rgb * glow * 0.2 + grain * 0.006;
}
