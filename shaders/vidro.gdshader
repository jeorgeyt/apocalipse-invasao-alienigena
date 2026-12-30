shader_type spatial;
render_mode cull_disabled, depth_draw_never;
global uniform float chuva;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec2 uv = UV * vec2(1.0, 1.6); float m = 0.0;
	for (int k = 0; k < 3; k++) {
		float e = 16.0 + float(k) * 17.0; vec2 q = uv * e; float col = floor(q.x); q.y -= TIME * (0.12 + hash(vec2(col, float(k))) * 0.5) * (k == 0 ? 3.0 : 0.0) - hash(vec2(col, 9.0));
		vec2 c = floor(q); vec2 f = fract(q) - 0.5; float h = hash(c + float(k) * 13.0); f += (vec2(hash(c + 3.0), hash(c + 5.0)) - 0.5) * 0.5; f.y *= k == 0 ? 0.55 : 1.0;
		m += (1.0 - smoothstep(0.03 * h, 0.13 * h, length(f))) * step(1.0 - 0.6 * chuva, h);
	}
	m = clamp(m, 0.0, 1.0);
	ALBEDO = vec3(0.55, 0.62, 0.66) * mix(0.25, 0.6, m); ROUGHNESS = 0.04; SPECULAR = 0.6; ALPHA = 0.07 + m * 0.16 + pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0) * 0.3;
}
