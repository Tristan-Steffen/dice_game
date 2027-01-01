shader_type spatial;
render_mode unshaded, cull_disabled;
// Die SCHEIBE über den Level-Wagen: zeigt das Stück Anzeige, das sonst im Loch läge (Abbildung wie display_skin).

uniform sampler2D screen_texture : source_color, filter_linear_mipmap;
uniform vec4 display_map = vec4(0.0, 1.0, 0.0, 1.0);
uniform float emission_energy = 1.2;
uniform vec2 half_size = vec2(1.0);
uniform float corner = 0.33;
uniform vec3 middle = vec3(0.0);  // Mitte und halbe Größe ihres Bilds auf der Anzeige, in der Welt
uniform vec2 span = vec2(1.0);

varying vec3 local;
varying vec3 world_position;

void vertex() {
	local = VERTEX;
	world_position = middle + vec3(VERTEX.x * span.x, 0.0, VERTEX.z * span.y);
}

void fragment() {
	vec2 off = max(abs(local.xz) * half_size - half_size + corner, vec2(0.0));
	if (length(off) > corner) {
		discard;
	}
	vec2 uv = vec2((world_position.z - display_map.x) / display_map.y, (display_map.z - world_position.x) / display_map.w);
	ALBEDO = texture(screen_texture, clamp(uv, vec2(0.0), vec2(1.0))).rgb * emission_energy;
}
