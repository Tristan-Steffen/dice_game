shader_type spatial;
render_mode unshaded, cull_back;
// Licht auf dem Deckel eines Moduls: Röhre (core = weißer Kern) oder Schein (halo = zur Mitte hell); motion > 0 (höchste Stufe, scharfer Nachbrenner) läßt ein Licht kreisen.
uniform vec3 tint : source_color = vec3(1.0);
uniform float energy = 0.8;
uniform float motion = 0.0;
uniform float core = 0.0;
uniform float halo = 0.0;
varying vec3 at;
varying vec3 up;

void vertex() {
	at = VERTEX;
	up = NORMAL;
}

void fragment() {
	float turn = atan(at.z, at.x) - TIME * 2.2;
	float sweep = pow(0.5 + 0.5 * cos(turn), 4.0);
	float breath = 0.5 + 0.5 * sin(TIME * 2.6);
	float gain = 1.0 + motion * (sweep * 0.9 + breath * 0.2 - 0.12);
	float side = mix(0.42, 1.0, smoothstep(0.2, 0.8, up.y));
	float pool = mix(1.0, pow(clamp(1.0 - length(at.xz) / 0.78, 0.0, 1.0), 1.4), halo);
	ALBEDO = mix(tint, vec3(1.0), core) * energy * gain * side * pool;
}
