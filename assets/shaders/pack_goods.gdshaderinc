// Das gemalte STUDIO der Paket-Waren: auf dem Tisch gibt es nichts zu spiegeln, also bringt die
// Haut ihr Licht mit. +X ist Bild-oben, +Z Bild-rechts.
vec3 studio(vec3 r) {
	vec3 c = mix(vec3(0.03, 0.035, 0.05), vec3(0.3, 0.32, 0.38), smoothstep(-0.3, 1.0, r.y));
	c += vec3(1.0, 0.96, 0.9) * 1.1 * smoothstep(0.24, 0.06, abs(r.x - 0.5)) * smoothstep(0.1, 0.4, r.y);
	c += vec3(0.85, 0.92, 1.0) * 0.5 * smoothstep(0.2, 0.05, abs(r.x + 0.62)) * step(0.0, r.y);
	c += vec3(0.12, 0.2, 0.24) * smoothstep(0.45, 0.85, -r.z);
	c += vec3(0.24, 0.16, 0.2) * smoothstep(0.45, 0.85, r.z);
	return c;
}
