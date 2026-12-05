shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

// Quarz des Material-Kristalls: der Tisch beleuchtet nichts und es gibt keine Brechung -
// dunkles, halb durchsichtiges Glas, ein festes Schlüssellicht und ein Fresnel-Saum. Die
// Zuschläge sind linear und klein: die sRGB-Ausgabe hebt jedes Prozent sichtbar an.
uniform vec3 deep : source_color = vec3(0.05, 0.035, 0.07);
uniform vec3 sheen : source_color = vec3(0.86, 0.8, 0.95);
uniform float body_alpha = 0.42;
uniform float rim_alpha = 0.85;
uniform float gloss = 0.3;
uniform float rim = 0.3;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.5, 0.8, -0.35)), 0.0)).xyz);
	vec3 h = normalize(key + VIEW);
	float spec = pow(clamp(dot(n, h), 0.0, 1.0), 400.0);
	float soft = pow(clamp(dot(n, h), 0.0, 1.0), 10.0);
	float fres = pow(1.0 - abs(dot(n, VIEW)), 3.0);
	// Ein schräger Lichtstreif im Glas, fest am Körper.
	float band = smoothstep(0.05, 0.0, abs(fract((local_pos.x + local_pos.z) * 1.3) - 0.5) - 0.06);
	vec3 color = deep + sheen * (spec * gloss + soft * 0.006 + fres * rim + band * 0.004);
	ALBEDO = min(color, vec3(0.92));
	ALPHA = clamp(mix(body_alpha, rim_alpha, fres) + spec * 0.4, 0.0, 1.0);
}
