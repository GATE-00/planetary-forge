shader_type spatial;
// Procedural planet surface. Biome albedo, water depth, snow and start-site plating come from the
// deterministic PlanetGenerator as vertex attributes (COLOR.rgb = albedo, COLOR.a = water depth,
// UV.x = snow, UV.y = plate mask); this shader adds micro-detail, crisp specular water with
// animated ripples, rocky slope shading and industrial plating on start plateaus. No textures.

uniform float radius = 1828.18;
uniform bool use_vertex_color = true;
uniform bool storm_world = false;
uniform vec4 fallback_color : source_color = vec4(0.22, 0.28, 0.17, 1.0);
uniform vec4 plate_color : source_color = vec4(0.30, 0.34, 0.38, 1.0);
uniform vec4 seam_color : source_color = vec4(0.22, 0.85, 1.0, 1.0);
uniform vec4 rock_color : source_color = vec4(0.25, 0.24, 0.23, 1.0);

varying vec3 opos;
varying vec3 onrm;
varying vec4 vcol;
varying vec2 vuv;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
				   mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
				   mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
	vcol = use_vertex_color ? COLOR : vec4(fallback_color.rgb, 0.0);
	vuv = use_vertex_color ? UV : vec2(0.0);
}

void fragment() {
	vec3 d = normalize(opos);
	float detail = fbm(opos * 0.35);                      // ~3 m weathering
	float macro = fbm(opos * 0.02);
	float water = smoothstep(0.02, 0.09, vcol.a);
	float depth = vcol.a;
	float slope = 1.0 - clamp(dot(normalize(onrm), d), 0.0, 1.0);   // 0 flat .. 1 vertical

	// ---- land ----
	vec3 land = vcol.rgb * (0.82 + 0.3 * detail) * (0.9 + 0.2 * macro);
	float rocky = smoothstep(0.25, 0.55, slope) * (1.0 - vuv.x);
	land = mix(land, rock_color.rgb * (0.75 + 0.4 * detail), rocky * 0.8);
	land = mix(land, vec3(0.88, 0.9, 0.94) * (0.92 + 0.1 * detail), clamp(vuv.x * (1.0 - smoothstep(0.55, 0.8, slope)), 0.0, 1.0));

	// industrial plating on start-site plateaus
	vec3 q = opos / 4.0;
	vec3 an = abs(d);
	vec2 g = an.x > an.y && an.x > an.z ? q.yz : (an.y > an.z ? q.xz : q.xy);
	vec2 cell = fract(g);
	vec2 edge = min(cell, 1.0 - cell);
	float seam = 1.0 - smoothstep(0.0, 0.035, min(edge.x, edge.y));
	float plate_mask = vuv.y * smoothstep(0.45, 0.6, fbm(opos * 0.045 + 7.0) + vuv.y * 0.35);
	vec3 plate = plate_color.rgb * (0.88 + 0.24 * hash(floor(vec3(g, 0.0))));
	land = mix(land, plate, plate_mask * 0.85);
	land *= 1.0 - seam * plate_mask * 0.6;

	// ---- water: animated ripples, crisp specular ----
	float t = TIME * (storm_world ? 1.6 : 0.6);
	float rip = vnoise(opos * 0.5 + vec3(t, 0.0, t * 0.7)) - 0.5;
	float rip2 = vnoise(opos * 1.7 - vec3(t * 1.3, t, 0.0)) - 0.5;
	vec3 wcol = vcol.rgb * (0.9 + 0.2 * rip);
	wcol += vec3(0.05, 0.09, 0.1) * (1.0 - smoothstep(0.08, 0.3, depth)) * (0.6 + rip2);   // shallow shelf

	ALBEDO = mix(land, wcol, water);
	METALLIC = mix(plate_mask * 0.6, 0.0, water);
	ROUGHNESS = mix(mix(0.92, 0.45, plate_mask) - vuv.x * 0.25, storm_world ? 0.16 : 0.07, water);
	SPECULAR = mix(0.4, 0.75, water);
	if (water > 0.01) {
		vec3 bump = (VIEW_MATRIX * vec4(normalize(d + (vec3(rip, rip2, -rip) * 0.06)), 0.0)).xyz;
		NORMAL = normalize(mix(NORMAL, bump, water));
	}
	EMISSION = seam_color.rgb * seam * plate_mask * 0.08;
}
