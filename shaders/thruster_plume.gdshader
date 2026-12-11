shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
// Blue-white thruster exhaust cone.

uniform vec4 core_color : source_color = vec4(0.75, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.2, 0.5, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 6.0) = 2.2;

void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float along = clamp(UV.y, 0.0, 1.0);           // 0 at nozzle, 1 at tip (cone uv)
	float flicker = 0.85 + 0.15 * sin(TIME * 23.0 + along * 9.0);
	float a = pow(ndv, 1.4) * (1.0 - along * 0.85) * flicker;
	ALBEDO = mix(edge_color.rgb, core_color.rgb, ndv) * a * intensity;
	ALPHA = a;
}
