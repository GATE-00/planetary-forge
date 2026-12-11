shader_type spatial;
// Sci-fi metallic armor PBR: procedural beveled panel-line seams, panel roughness variation,
// dark obsidian/gunmetal/olive albedo, subtle rim sheen, optional emissive accent.

uniform vec4 armor_color : source_color = vec4(0.16, 0.18, 0.21, 1.0);
uniform float metallic_value : hint_range(0.0, 1.0) = 0.82;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.34;
uniform float panel_scale = 1.6;            // panels per meter (local space)
uniform float seam_width : hint_range(0.0, 0.2) = 0.035;
uniform float seam_depth : hint_range(0.0, 2.0) = 0.25;
uniform float panel_variation : hint_range(0.0, 1.0) = 0.35;
uniform vec4 rim_color : source_color = vec4(0.45, 0.7, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.22;
uniform vec4 accent_color : source_color = vec4(0.22, 0.85, 1.0, 1.0);
uniform float accent_energy : hint_range(0.0, 8.0) = 0.0;   // >0 turns seams/vents into glowing accents
uniform float team_tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 team_color : source_color = vec4(0.22, 0.85, 1.0, 1.0);

varying vec3 lpos;
varying vec3 lnrm;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	lpos = VERTEX;
	lnrm = NORMAL;
}

// distance to nearest panel edge in a 2D grid, and the cell id
vec3 panel(vec2 uv) {
	vec2 g = uv * panel_scale;
	// slight brick offset per row for a plated look
	g.x += step(0.5, fract(floor(g.y) * 0.5)) * 0.5;
	vec2 cell = floor(g);
	vec2 f = fract(g);
	vec2 e = min(f, 1.0 - f);
	float d = min(e.x, e.y);
	return vec3(d, cell);
}

void fragment() {
	vec3 an = abs(normalize(lnrm));
	vec3 pr;
	if (an.x > an.y && an.x > an.z) {
		pr = panel(lpos.zy);
	} else if (an.y > an.z) {
		pr = panel(lpos.xz);
	} else {
		pr = panel(lpos.xy);
	}
	float seam = 1.0 - smoothstep(seam_width * 0.5, seam_width * 1.6, pr.x);
	float rnd = hash13(vec3(pr.yz, 1.0));

	vec3 base = mix(armor_color.rgb, team_color.rgb, team_tint_amount);
	base *= 1.0 - seam * 0.55;                                   // dark recessed seams
	base *= 1.0 + (rnd - 0.5) * panel_variation * 0.5;           // panel-to-panel tone variation

	ALBEDO = base;
	METALLIC = metallic_value;
	ROUGHNESS = clamp(roughness_value + (rnd - 0.5) * 0.14 * panel_variation + seam * 0.25, 0.05, 1.0);
	SPECULAR = 0.6;

	// bevel illusion: perturb the normal toward the seam using screen-space derivatives of seam mask
	float h = seam * seam_depth;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.12);

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	EMISSION = rim_color.rgb * fres * rim_strength * 0.6 + accent_color.rgb * seam * accent_energy * 0.5;
}
