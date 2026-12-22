shader_type spatial;
render_mode unshaded, cull_disabled;

// Haut der Theke: festes Schlüssellicht, Glanz durchgehend über die ganze Theke. Die
// Schubfächer schneiden sich an der Thekenleiste ab (clip_plane, Welt).
// finish: 0 Metall, 1 Lack, 2 Samt mit Lichthof, 3 Schachtwand mit Licht von oben, 4 Eigenlicht.
uniform int finish = 0;
uniform vec3 base : source_color = vec3(0.2, 0.2, 0.23);
uniform vec3 light : source_color = vec3(1.0, 0.86, 0.66);
uniform float power = 0.0;
// Lack und Metall: Mitte der Theke in Welt (x, z). Samt: Mitte der Fläche im Netz.
uniform vec2 center = vec2(0.0);
uniform vec2 half_size = vec2(17.0, 15.0);
// Schachtwand: Boden und Oberkante in Welt.
uniform vec2 rise = vec2(0.0, 1.0);
uniform bool clip_on = false;
uniform vec4 clip_plane = vec4(1.0, 0.0, 0.0, 1000.0);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	if (clip_on && dot(world_pos, clip_plane.xyz) > clip_plane.w) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float top = smoothstep(0.7, 0.98, n.y);
	float key = clamp(dot(n, normalize(vec3(-0.45, 0.75, -0.4))), 0.0, 1.0);
	vec2 q = (world_pos.xz - center) / half_size;
	float s = q.y + 0.38 * q.x;
	float band = exp(-pow((s + 0.42) / 0.30, 2.0)) + 0.45 * exp(-pow((s - 0.62) / 0.16, 2.0));
	vec3 color = base;
	if (finish == 0) {
		float grain = hash(vec2(floor(world_pos.x * 55.0), floor(world_pos.z * 0.35))) * 0.6
			+ hash(vec2(floor(world_pos.x * 23.0), 3.0)) * 0.4;
		color = base * mix(0.45 + 0.75 * key, 0.80 + 0.30 * band, top);
		color *= 1.0 + (grain - 0.5) * 0.10;
	} else if (finish == 1) {
		color = mix(base * (0.7 + 1.6 * key), base + light * power * band, top);
	} else if (finish == 2) {
		vec2 p = local_pos.xz - center;
		vec2 e = half_size - abs(p);
		float back = exp(-max(half_size.x - p.x, 0.0) * 0.55);
		color = base * (0.86 + 0.22 * hash(floor(local_pos.xz * 38.0))) * mix(0.6, 1.0, top);
		color += light * power * (0.25 + 0.75 * back) * mix(0.35, 1.0, top);
		color *= mix(0.62, 1.0, smoothstep(0.0, 0.35, min(e.x, e.y)));
	} else if (finish == 3) {
		float t = clamp((world_pos.y - rise.x) / (rise.y - rise.x), 0.0, 1.0);
		color = base * (0.6 + 0.6 * t) + light * power * t * t;
	}
	// Unter der Bloom-Schwelle.
	ALBEDO = min(color, vec3(0.92));
}
