shader_type sky;
// Space skybox: dark gradient, soft nebula and procedural stars.

uniform vec3 deep_color : source_color = vec3(0.01, 0.015, 0.035);
uniform vec3 nebula_color : source_color = vec3(0.10, 0.05, 0.18);
uniform vec3 nebula_color2 : source_color = vec3(0.02, 0.12, 0.2);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
				   mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
				   mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float n1 = vnoise(d * 2.5) * 0.6 + vnoise(d * 5.0) * 0.4;
	vec3 col = deep_color + nebula_color * smoothstep(0.45, 0.85, n1) * 0.8
			+ nebula_color2 * smoothstep(0.5, 0.9, vnoise(d * 3.0 + 11.0)) * 0.7;
	vec3 sd = d * 150.0;
	vec3 cell = floor(sd);
	float r = hash13(cell);
	float star = step(0.985, r);
	vec3 local = fract(sd) - 0.5;
	float size = smoothstep(0.35, 0.0, length(local));
	float tw = 0.6 + 0.4 * hash13(cell + 3.0);
	col += vec3(0.9, 0.95, 1.0) * star * size * tw * 1.5;
	COLOR = col;
}
