shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never;
// Fresnel limb glow for the planetary atmosphere halo.

uniform vec4 rim_color : source_color = vec4(0.45, 0.72, 1.0, 1.0);
uniform vec4 sun_tint : source_color = vec4(1.0, 0.72, 0.4, 1.0);
uniform vec3 sun_dir_world = vec3(0.45, 0.6, 0.65);
uniform float power : hint_range(0.5, 8.0) = 3.2;
uniform float intensity : hint_range(0.0, 4.0) = 1.15;

varying vec3 world_normal;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), power);
	float sun = clamp(dot(world_normal, normalize(sun_dir_world)) * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(rim_color.rgb, sun_tint.rgb, pow(sun, 3.0) * 0.55);
	ALBEDO = col * intensity * fres;
	ALPHA = clamp(fres, 0.0, 1.0);
}
