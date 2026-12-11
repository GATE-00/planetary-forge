shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
// Sleek, translucent cyan energy dome (soft inner glow so structures beneath stay visible) with a crisp Fresnel rim and slow scanning bands.

uniform vec4 shield_color : source_color = vec4(0.22, 0.85, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 3.6;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.55;
uniform float fill : hint_range(0.0, 1.0) = 0.012;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rim = pow(1.0 - ndv, rim_power);
	float band = 0.5 + 0.5 * sin(obj_pos.y * 0.35 - TIME * 1.6);
	float a = (fill + rim * rim_strength + band * 0.03) * strength;
	ALBEDO = shield_color.rgb * a * 1.1;
	ALPHA = clamp(a, 0.0, 1.0);
}
