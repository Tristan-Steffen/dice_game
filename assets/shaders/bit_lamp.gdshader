shader_type spatial;
render_mode unshaded, depth_draw_opaque;
// Eine LAMPE, die 1 oder 0 zeigt. INSTANCE_CUSTOM: x Licht (0 aus, 1 an, darüber Blitz), y Ziffer. COLOR: ihre Farbe.

varying vec4 st;
varying vec3 tint;

void vertex() {
	st = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
}

float rb(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float aa = fwidth(p.x) * 1.2;
	if (rb(p, vec2(0.95), 0.3) > 0.0) {
		discard;
	}
	float glass = rb(p, vec2(0.80), 0.22);
	float lit = clamp(st.x, 0.0, 1.0);
	vec3 rim = mix(vec3(0.10, 0.12, 0.17), vec3(0.30, 0.34, 0.42), smoothstep(-0.9, 0.9, p.y));
	rim = mix(rim, tint * 0.75, lit * 0.7);
	vec3 off = mix(vec3(0.016, 0.024, 0.055), vec3(0.075, 0.10, 0.17), smoothstep(-0.8, 0.9, p.y));
	vec3 on = tint * (0.50 + 0.38 * (1.0 - dot(p, p) * 0.5));
	float one = min(rb(p - vec2(0.05, 0.0), vec2(0.12, 0.52), 0.05), rb(p - vec2(-0.14, 0.38), vec2(0.17, 0.10), 0.05));
	float zero = abs(rb(p, vec2(0.25, 0.43), 0.24)) - 0.085;
	float ink = 1.0 - smoothstep(-aa, aa, st.y > 0.5 ? one : zero);
	vec3 c = mix(mix(off, on, lit), mix(vec3(0.24, 0.29, 0.40), vec3(1.0), lit), ink * 0.95);
	c += (tint * 0.7 + 0.3) * max(st.x - 1.0, 0.0);
	ALBEDO = mix(rim, c, 1.0 - smoothstep(-aa, aa, glass));
}
