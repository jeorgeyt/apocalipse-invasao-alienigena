shader_type spatial;
uniform sampler2D imagem : source_color, filter_linear;
uniform float ligada = 0.0;
uniform float chiado = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5); }
void fragment() {
	vec2 u = UV; u.x = u.x; float t = floor(TIME * 24.0); u.x += chiado * (hash(vec2(floor(u.y * 60.0), t)) - 0.5) * 0.08;
	vec3 c = texture(imagem, u).rgb; float n = hash(floor(UV * vec2(320.0, 180.0)) + t);
	c = mix(c, vec3(n) * vec3(0.8, 0.9, 1.0), chiado); c *= 0.9 + 0.1 * sin(UV.y * 700.0);
	ALBEDO = vec3(0.012); ROUGHNESS = 0.14; EMISSION = c * ligada * 1.3;
}
