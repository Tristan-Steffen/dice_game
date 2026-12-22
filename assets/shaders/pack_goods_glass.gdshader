shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never;
// Glas der Paket-Waren: Ton nach Dicke, am Rand und im Studio-Licht dichter.
#include "pack_goods.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.8, 0.9, 1.0, 0.1);
uniform float shine = 0.6;
uniform float gain = 1.0;

varying vec3 world;
varying vec3 normal_w;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_w = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(normal_w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - world);
	float rim = pow(1.0 - max(dot(n, v), 0.0), 2.5);
	// Nur die Glanzlichter liegen auf dem Glas, der Himmels-Ton machte es milchig.
	vec3 light = max(studio(reflect(-v, n)) - vec3(0.34), vec3(0.0)) * shine;
	float a = clamp(tint.a + rim * 0.55 + dot(light, vec3(0.3)), 0.0, 0.92);
	ALBEDO = min((tint.rgb * (tint.a + rim * 0.5) + light * 0.8) / max(a, 0.05), vec3(0.95)) * gain;
	ALPHA = a;
}
