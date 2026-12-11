shader_type spatial;
render_mode cull_disabled;
// Solid fill pass: the real armor fills in bottom-to-top along the building's up axis, with a
// bright glowing laser seam at the active fill plane. Restored to the original materials at 100%.
uniform vec3 build_origin = vec3(0.0);
uniform vec3 build_up = vec3(0.0, 1.0, 0.0);
uniform float fill_height = 0.0;
uniform vec4 base_color : source_color = vec4(0.35, 0.37, 0.4, 1.0);
uniform vec4 seam_color : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform float seam_width = 0.35;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float h = dot(world_pos - build_origin, normalize(build_up));
	if (h > fill_height) {
		discard;
	}
	float seam = smoothstep(seam_width, 0.0, fill_height - h);
	ALBEDO = base_color.rgb;
	METALLIC = 0.6;
	ROUGHNESS = 0.4;
	EMISSION = seam_color.rgb * seam * 4.0;
}
