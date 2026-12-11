shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
// Planetary Annihilation-style construction hologram drawn on PRIMITIVE_LINES edge meshes: wireframe edges rise from the base
// (rise_height) and disappear where the solid fill has already replaced them (fill_height).
uniform vec3 build_origin = vec3(0.0);
uniform vec3 build_up = vec3(0.0, 1.0, 0.0);
uniform float rise_height = 0.0;
uniform float fill_height = -1.0;
uniform vec4 wire_color : source_color = vec4(0.3, 0.9, 1.0, 1.0);
uniform float energy = 1.6;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float h = dot(world_pos - build_origin, normalize(build_up));
	if (h > rise_height || h < fill_height) {
		discard;
	}
	float edge = smoothstep(0.6, 0.0, rise_height - h);
	float flicker = 0.85 + 0.15 * sin(TIME * 23.0 + h * 4.0);
	ALBEDO = wire_color.rgb * energy * flicker * (1.0 + edge * 1.5);
	ALPHA = wire_color.a;
}
