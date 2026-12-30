shader_type spatial;
render_mode cull_back;
// uma "casca" de pelo; varias em sequencia (next_pass) formam a pelagem
uniform sampler2D cor : source_color, repeat_enable, filter_linear_mipmap;
uniform float h = 0.5;
uniform float comprimento = 0.009;
uniform float densidade = 330.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { VERTEX += NORMAL * comprimento * h + vec3(0.0, -0.35, 0.25) * comprimento * h * h; }
void fragment() {
	vec2 q = UV * densidade; vec2 c = floor(q); float r = hash(c); vec2 f = fract(q) - 0.5;
	if (h > 0.02 && (r < h * 0.85 || length(f) > 0.62 * (1.15 - h))) discard;
	ALBEDO = texture(cor, UV).rgb * mix(0.42, 1.12, h) * (0.85 + r * 0.3); ROUGHNESS = 0.88; SPECULAR = 0.25; RIM = 0.25; RIM_TINT = 0.8;
}
