shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Der HOF der Seltenheit auf dem Grund unter der Ware: ein weiches Rechteck.
uniform vec3 color : source_color = vec3(1.0);
uniform float strength = 0.5;
// Grundriß der Ware und Auslauf, in Welt; das Quad mißt foot + 2 × reach.
uniform vec2 foot = vec2(3.4, 4.9);
uniform float reach = 0.8;

void fragment() {
	vec2 p = abs(UV - 0.5) * (foot + 2.0 * reach);
	float d = length(max(p - foot * 0.5, vec2(0.0)));
	ALBEDO = color;
	ALPHA = strength * pow(1.0 - smoothstep(0.0, reach, d), 2.0);
}
