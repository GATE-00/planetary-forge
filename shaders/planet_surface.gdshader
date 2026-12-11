shader_type spatial;
// Procedural continental planet: weathered rock, olive plains and industrial plating
// with faint cyan seams. Pure math (no textures) so it stays lightweight.

uniform float radius = 1828.18;
uniform vec4 rock_color : source_color = vec4(0.23, 0.22, 0.21, 1.0);
uniform vec4 plains_color : source_color = vec4(0.22, 0.28, 0.17, 1.0);
uniform vec4 plate_color : source_color = vec4(0.30, 0.34, 0.38, 1.0);
uniform vec4 snow_color : source_color = vec4(0.72, 0.76, 0.8, 1.0);
uniform vec4 seam_color : source_color = vec4(0.22, 0.85, 1.0, 1.0);

varying vec3 opos;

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
	for (int i = 0; i < 5; i++) {
		s += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}

void vertex() {
	opos = VERTEX;
}

void fragment() {
	vec3 d = normalize(opos);
	float h = fbm(d * 3.6);                       // continental elevation
	float detail = fbm(d * 400.0);                 // weathering
	vec3 col = mix(plains_color.rgb, rock_color.rgb, smoothstep(0.42, 0.62, h));
	col = mix(col, snow_color.rgb, smoothstep(0.66, 0.8, h) * 0.8);
	col *= 0.75 + 0.5 * detail;

	// Industrial plating: panel grid on the dominant projection axis.
	vec3 q = opos / 4.0;   // ~4 m industrial plating panels
	vec3 an = abs(d);
	vec2 g = an.x > an.y && an.x > an.z ? q.yz : (an.y > an.z ? q.xz : q.xy);
	vec2 cell = fract(g);
	vec2 edge = min(cell, 1.0 - cell);
	float seam = 1.0 - smoothstep(0.0, 0.035, min(edge.x, edge.y));
	float plate_mask = smoothstep(0.50, 0.56, fbm(d * 5.5 + 7.0)) ;
	vec3 plate = plate_color.rgb * (0.88 + 0.24 * hash(floor(vec3(g, 0.0))));
	col = mix(col, plate, plate_mask * 0.85);
	col *= 1.0 - seam * plate_mask * 0.6;

	ALBEDO = col;
	METALLIC = plate_mask * 0.6;
	ROUGHNESS = mix(0.9, 0.45, plate_mask);
	EMISSION = seam_color.rgb * seam * plate_mask * 0.18;
}
