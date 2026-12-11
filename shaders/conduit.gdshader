shader_type spatial;
render_mode unshaded, cull_disabled;
// Glowing adjacency conduit: per-instance colour with a travelling pulse.

void fragment() {
	float pulse = 0.75 + 0.45 * sin(TIME * 5.0 + UV.y * 8.0 + COLOR.r * 10.0);
	ALBEDO = COLOR.rgb * (1.5 * pulse);
}
