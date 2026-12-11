shader_type spatial;
// Weathered asphalt / compacted gravel road surface (GL Compatibility safe, no emission).
// Vertex data: COLOR.rgb = zone tint (asphalt / worn-concrete edge / gravel shoulder),
// COLOR.a = opacity (shoulders feather to 0 so the road melts into the ground), UV.x = lateral offset (m),
// UV.y = distance along the road (m), UV2.x = lane-marking weight (0 on junction caps / shoulders).
render_mode cull_disabled, depth_draw_never, blend_mix;

uniform vec4 worn_mark_color = vec4(0.40, 0.40, 0.38, 1.0);
uniform float camera_nudge = 0.12;     // pulls the strip slightly toward the camera so it never z-fights the terrain

varying vec3 wpos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0.0, 0.0, 0.0)), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
				   mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			   mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
				   mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

void vertex() {
	wpos = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w += normalize(CAMERA_POSITION_WORLD - w) * camera_nudge;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float lat = abs(UV.x);
	float n1 = vnoise(wpos * 0.9);
	float n2 = vnoise(wpos * 3.7);
	float mott = 0.86 + 0.28 * (n1 * 0.6 + n2 * 0.4);
	vec3 col = COLOR.rgb * mott;
	float asph = 1.0 - smoothstep(1.85, 2.0, lat);
	float mark = UV2.x;
	// darker polished tyre tracks
	float track = smoothstep(0.45, 0.7, lat) * (1.0 - smoothstep(1.0, 1.3, lat));
	col *= 1.0 - 0.16 * track * asph * mark * (0.6 + 0.4 * n1);
	// very faint, patchy, desaturated centre dashes
	float dash = step(fract(UV.y / 6.0), 0.4) * (1.0 - smoothstep(0.05, 0.1, lat)) * mark * asph;
	col = mix(col, worn_mark_color.rgb, dash * 0.30 * smoothstep(0.35, 0.6, n2 + 0.15 * n1));
	ALBEDO = col;
	ROUGHNESS = 0.88 + 0.06 * n2;
	METALLIC = 0.0;
	SPECULAR = 0.22;
	ALPHA = COLOR.a;
}
