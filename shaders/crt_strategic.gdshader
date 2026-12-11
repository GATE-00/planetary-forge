shader_type canvas_item;
// Strategic CRT mode post effect: phosphor scanlines, green/cyan tactical tint, soft vignette.
// Full-screen ColorRect only; visible exclusively while Strategic CRT mode is active.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec3 tint : source_color = vec3(0.35, 1.0, 0.8);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.45;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.22;
uniform float scanline_density = 1.0;     // 1.0 = one dark line every 3 px
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.75;
uniform float flicker : hint_range(0.0, 0.2) = 0.02;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 tinted = mix(c, tint * (luma * 1.35 + 0.04), tint_amount);
	float line = 0.5 + 0.5 * sin(FRAGCOORD.y * 2.0943951 * scanline_density);   // period 3px
	tinted *= 1.0 - scanline_strength * line;
	tinted *= 1.0 + flicker * sin(TIME * 60.0);
	vec2 uv = SCREEN_UV * 2.0 - 1.0;
	float vig = 1.0 - vignette_strength * smoothstep(0.55, 1.45, dot(uv, uv));
	COLOR = vec4(tinted * vig, 1.0);
}
