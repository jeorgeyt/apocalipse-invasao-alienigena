shader_type canvas_item;
// vinheta + granulado de filme + palpebras (0 aberto, 1 fechado)
uniform float palpebras = 0.0;
uniform float vinheta = 0.55;
uniform float grao = 0.045;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5); }
void fragment() {
	vec2 u = UV - 0.5; float v = smoothstep(0.35, 0.95, length(u * vec2(1.05, 1.0)) * 1.25) * vinheta;
	float n = (hash(floor(FRAGCOORD.xy / 1.5) + floor(TIME * 24.0)) - 0.5) * grao;
	float ab = (1.0 - palpebras) * 0.75 * (1.0 - u.x * u.x * 1.2); float p = palpebras <= 0.001 ? 0.0 : smoothstep(ab - 0.12, ab + 0.02, abs(u.y));
	float a = clamp(v + abs(n), 0.0, 1.0); COLOR = vec4(vec3(n > 0.0 ? n * 3.0 * (1.0 - v) : 0.0), max(a, p)); if (p > a) COLOR.rgb = vec3(0.0);
}
