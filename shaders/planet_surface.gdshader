shader_type spatial;
// Procedural planet surface (GL Compatibility safe, no textures).
//
// The deterministic PlanetGenerator supplies per-vertex attributes:
//   COLOR.rgb = biome albedo, COLOR.a = water depth, UV.x = generator snow cover,
//   UV.y = start-plateau mask, UV2 = (temperature, moisture) so biomes blend smoothly.
// This shader layers three world-space noise octave groups on top of that:
//   macro (~150 m biome patches), mid (~12 m soil / grass / rock variation), micro (~0.5 m grain),
// then adds slope-driven weathered rock strata, altitude / ledge snow dusting, wind-rippled sand,
// cracked ice, wet shoreline sand, animated coastal foam and specular ocean shimmer, and perturbs
// the normal from the noise gradient so sunlight carves real micro-relief.
// There is NO permanent grid: `grid_opacity` (default 0) fades a faint build grid in during
// building placement only.

uniform float radius = 1828.18;
uniform bool use_vertex_color = true;
uniform bool storm_world = false;
uniform vec4 fallback_color : source_color = vec4(0.22, 0.28, 0.17, 1.0);
uniform vec4 pad_color : source_color = vec4(0.33, 0.30, 0.25, 1.0);     // graded compacted-earth start pads
uniform vec4 rock_color : source_color = vec4(0.27, 0.28, 0.30, 1.0);    // weathered slate
uniform vec4 rock_warm_color : source_color = vec4(0.40, 0.36, 0.31, 1.0); // granite strata
uniform vec4 grid_color : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform float grid_opacity : hint_range(0.0, 0.2) = 0.0;
uniform float grid_cell = 4.0;
uniform float bump_strength : hint_range(0.0, 2.0) = 0.9;

varying vec3 opos;
varying vec3 onrm;
varying vec4 vcol;
varying vec2 vuv;
varying vec2 vuv2;

const vec3 WIND = vec3(0.62, 0.28, 0.73);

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

float fbm3(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 3; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec3(11.7, 3.1, 7.3);
		a *= 0.5;
	}
	return s / 0.875;
}

// Height-like relief used only to perturb the normal (metre-scale bumps).
float relief(vec3 p, float rockw, float desw, float fine) {
	float r = vnoise(p * 0.28) * 0.55 + vnoise(p * 0.95) * 0.30 + vnoise(p * 3.1) * 0.15 * fine;
	float ridged = abs(vnoise(p * 0.55) - 0.5) * 2.0;
	r = mix(r, r * 0.55 + ridged * 0.7, rockw);
	float rip = sin(dot(p, WIND) * 1.7 + vnoise(p * 0.12) * 6.0) * 0.5 + 0.5;
	return r + rip * desw * 0.9;
}

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
	vcol = use_vertex_color ? COLOR : vec4(fallback_color.rgb, 0.0);
	vuv = use_vertex_color ? UV : vec2(0.0);
	vuv2 = use_vertex_color ? UV2 : vec2(0.62, 0.5);
}

void fragment() {
	vec3 d = normalize(opos);
	vec3 n0 = normalize(onrm);
	float alt = length(opos) - radius;                    // metres above sea level
	float dist = length(VERTEX);                           // distance to camera
	float lod_f = 1.0 - smoothstep(140.0, 700.0, dist);    // fine detail fades with distance
	float lod_m = 1.0 - smoothstep(500.0, 2600.0, dist);
	float slope = 1.0 - clamp(dot(n0, d), 0.0, 1.0);       // 0 flat .. 1 vertical

	float temp = vuv2.x;
	float moist = vuv2.y;
	float depth = vcol.a;
	float water = smoothstep(0.02, 0.09, depth);

	// ---- three-frequency noise ----
	float macro = fbm3(opos * 0.0065);                     // ~150 m biome patches
	float mid = mix(0.5, fbm3(opos * 0.075), lod_m);       // ~12 m soil / grass / rock variation
	float mid2 = mix(0.5, vnoise(opos * 0.21 + 3.7), lod_m);
	float micro = mix(0.5, vnoise(opos * 1.7) * 0.6 + vnoise(opos * 4.3) * 0.4, lod_f);   // ~0.5 m grain

	// ---- climate weights ----
	vec3 base = vcol.rgb;
	float green = smoothstep(0.0, 0.07, base.g - base.r);
	float dryness = 1.0 - smoothstep(0.30, 0.62, moist);
	float desert_w = (1.0 - smoothstep(0.30, 0.42, moist)) * smoothstep(0.45, 0.55, temp) * (1.0 - vuv.x) * (1.0 - smoothstep(0.2, 0.45, slope));
	float sea_level = 1.0 - smoothstep(0.002, 0.03, abs(alt));
	float ice_w = use_vertex_color ? sea_level * (1.0 - water) : 0.0;

	// ---- land palette: meadow / moss / buff variation on the biome albedo ----
	vec3 lush = base * vec3(0.82, 1.12, 0.78);
	vec3 dry = mix(base, vec3(0.52, 0.45, 0.25), 0.38) * 1.08;
	vec3 soil = vec3(0.27, 0.20, 0.14);
	vec3 land = base * (0.86 + 0.28 * mid);
	land = mix(land, lush, smoothstep(0.52, 0.74, mid2) * 0.65 * green);
	land = mix(land, dry, smoothstep(0.55, 0.82, macro) * (0.25 + 0.55 * dryness) * green);
	land = mix(land, soil, smoothstep(0.66, 0.80, mid2 + (micro - 0.5) * 0.15) * 0.42 * (1.0 - desert_w) * (1.0 - vuv.x));
	land *= 0.86 + 0.28 * micro;

	// wind-rippled dunes
	float rp = dot(opos, WIND) * 1.7 + mid * 6.0 + macro * 9.0;
	float ripple = 0.5 + 0.5 * sin(rp);
	land = mix(land, land * (0.9 + 0.2 * ripple), desert_w * lod_m);

	// ---- slope rock + strata ----
	float rock_w = smoothstep(0.14, 0.34, slope + (mid - 0.5) * 0.12 + (micro - 0.5) * 0.04);
	float warp = vnoise(opos * 0.04) * 6.0;
	float band = sin(alt * 1.35 + warp * 3.0 + mid * 1.5) * 0.5 + 0.5;
	float band2 = sin(alt * 4.1 + warp * 5.0 + micro * 1.2) * 0.5 + 0.5;
	vec3 rock = mix(rock_color.rgb, rock_warm_color.rgb, smoothstep(0.3, 0.7, band));
	rock *= 0.78 + 0.30 * band2 + 0.18 * (micro - 0.5);
	rock = mix(rock, rock * 0.6, smoothstep(0.82, 0.96, band2) * 0.5);
	vec3 tint = base / max(dot(base, vec3(0.3333)), 0.05);
	rock *= mix(vec3(1.0), clamp(tint, vec3(0.6), vec3(1.5)), 0.45);
	land = mix(land, rock, rock_w * 0.9);

	// ---- start-site pads: graded compacted earth (no panel seams) ----
	float pad = vuv.y * smoothstep(0.35, 0.60, mid + vuv.y * 0.45);
	vec3 padc = pad_color.rgb * (0.82 + 0.3 * mid2 + 0.2 * (micro - 0.5));
	land = mix(land, padc, pad * 0.5);

	// ---- snow: altitude line, flat alpine ledges, windblown drifts ----
	float snow_line = 52.0 + temp * 80.0 + (macro - 0.5) * 24.0;
	float snowy = smoothstep(snow_line, snow_line + 30.0, alt);
	float ledge = 1.0 - smoothstep(0.18, 0.42, slope);
	float snow = max(vuv.x * (1.0 - smoothstep(0.5, 0.8, slope)), snowy * mix(0.35, 1.0, ledge));
	snow = clamp(snow + (micro - 0.5) * 0.3 + (mid2 - 0.5) * 0.2, 0.0, 1.0) * (1.0 - ice_w) * (1.0 - water);
	float drift = 0.5 + 0.5 * sin(dot(opos, WIND.zyx) * 0.9 + mid * 6.0);
	vec3 snow_col = mix(vec3(0.80, 0.85, 0.93), vec3(0.62, 0.70, 0.85), clamp(rock_w * 0.5 + (1.0 - drift) * 0.35, 0.0, 1.0)) * (0.92 + 0.1 * mid);
	land = mix(land, snow_col, smoothstep(0.1, 0.6, snow));

	// ---- cracked sea ice ----
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(vnoise(opos * 0.33) - 0.5));
	vec3 ice_col = mix(base, vec3(0.70, 0.80, 0.90), 0.3) * (0.9 + 0.2 * mid);
	ice_col = mix(ice_col, vec3(0.30, 0.45, 0.62), crack * 0.55 * lod_m);
	land = mix(land, ice_col, ice_w);

	// ---- wet dark shoreline sand ----
	float wet = (1.0 - smoothstep(0.15, 1.3, alt)) * step(0.03, alt) * (1.0 - snow) * (1.0 - water);
	land *= mix(1.0, 0.62, wet);

	// ---- optional faint placement grid ----
	if (grid_opacity > 0.0) {
		vec3 q = opos / grid_cell;
		vec3 an = abs(d);
		vec2 g = an.x > an.y && an.x > an.z ? q.yz : (an.y > an.z ? q.xz : q.xy);
		vec2 cell = fract(g);
		vec2 edge = min(cell, 1.0 - cell);
		float seam = 1.0 - smoothstep(0.0, 0.035, min(edge.x, edge.y));
		land = mix(land, grid_color.rgb, seam * grid_opacity * lod_m * (1.0 - water));
	}

	// ---- water: animated ripples, shimmer, shoreline foam ----
	float t = TIME * (storm_world ? 1.6 : 0.6);
	float rip = vnoise(opos * 0.5 + vec3(t, 0.0, t * 0.7)) - 0.5;
	float rip2 = vnoise(opos * 1.7 - vec3(t * 1.3, t, 0.0)) - 0.5;
	float rip3 = (vnoise(opos * 5.0 + vec3(0.0, t * 2.0, t * 1.5)) - 0.5) * lod_f;
	vec3 wcol = vcol.rgb * (0.9 + 0.2 * rip);
	wcol += vec3(0.05, 0.09, 0.1) * (1.0 - smoothstep(0.08, 0.3, depth)) * (0.6 + rip2);   // shallow shelf
	wcol += vec3(0.5, 0.62, 0.7) * smoothstep(0.30, 0.50, rip3 + rip2 * 0.4 + 0.5) * 0.12 * lod_f;   // glints
	float fd = clamp((depth - 0.08) / 0.16, 0.0, 1.0);
	float wave = sin((fd * 9.0 - TIME * (storm_world ? 1.3 : 0.8) + vnoise(opos * 0.4) * 3.0)) * 0.5 + 0.5;
	float foam = smoothstep(0.62, 0.92, wave) * (1.0 - smoothstep(0.25, 0.9, fd)) * (0.55 + 0.45 * vnoise(opos * 2.5));
	foam += (1.0 - smoothstep(0.0, 0.22, fd)) * 0.45;
	foam = clamp(foam, 0.0, 1.0) * smoothstep(0.04, 0.09, depth) * (storm_world ? 1.0 : 0.8) * lod_m;
	wcol = mix(wcol, vec3(0.88, 0.93, 0.95), foam * 0.75);

	ALBEDO = mix(land, wcol, water);
	METALLIC = 0.0;
	float rough_land = 0.82 + 0.13 * clamp(micro * 0.6 + rock_w * 0.4 + mid2 * 0.2, 0.0, 1.0);
	rough_land = mix(rough_land, 0.74, snow);
	rough_land = mix(rough_land, 0.35, wet);
	rough_land = mix(rough_land, 0.32, ice_w);
	float rough_water = mix(0.28, 0.15, smoothstep(0.1, 0.6, depth)) + rip3 * 0.04;
	rough_water = mix(rough_water, 0.55, foam);
	ROUGHNESS = clamp(mix(rough_land, rough_water, water), 0.12, 0.95);
	SPECULAR = mix(mix(0.32, 0.55, max(wet, ice_w)), 0.75, water);

	// ---- procedural normal perturbation (noise gradient -> real micro-relief) ----
	vec3 n_obj = n0;
	if (water < 0.99 && lod_m > 0.0) {
		float eps = 0.2;
		float desw = desert_w * (1.0 - snow);
		float r0 = relief(opos, rock_w, desw, lod_f);
		vec3 g = vec3(relief(opos + vec3(eps, 0.0, 0.0), rock_w, desw, lod_f) - r0,
				relief(opos + vec3(0.0, eps, 0.0), rock_w, desw, lod_f) - r0,
				relief(opos + vec3(0.0, 0.0, eps), rock_w, desw, lod_f) - r0) / eps;
		g -= n0 * dot(g, n0);
		float k = bump_strength * lod_m * (0.45 + 0.5 * lod_f + 0.6 * rock_w) * (1.0 - 0.5 * snow) * (1.0 - 0.8 * ice_w);
		n_obj = normalize(n0 - g * k);
	}
	if (water > 0.01) {
		vec3 wn = normalize(d + vec3(rip, rip2, -rip) * 0.06 + vec3(rip3, -rip3, rip3) * 0.04);
		n_obj = normalize(mix(n_obj, wn, water));
	}
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n_obj, 0.0)).xyz);
}
