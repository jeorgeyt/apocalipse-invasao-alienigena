shader_type spatial;
// Multidao: cada vertice le sua posicao numa textura de animacao (ver ferramentas_godot/assar_multidao.gd)
uniform sampler2D posicoes : filter_nearest, repeat_disable;
uniform sampler2D normais : filter_nearest, repeat_disable;
uniform sampler2D cor : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap;
uniform int quadros = 24;
uniform int linhas = 1;   // linhas da textura por quadro (2048 vertices em cada)
global uniform float chuva;
varying float tom;
vec3 ler(sampler2D t, int v, int quadro) { return texelFetch(t, ivec2(v % 2048, quadro * linhas + v / 2048), 0).xyz; }
vec3 amostra(sampler2D t, int v, int clipe, float fase) {
	float f = fract(fase) * float(quadros); int a = int(f); int b = (a + 1) % quadros; a = a % quadros;
	return mix(ler(t, v, clipe * quadros + a), ler(t, v, clipe * quadros + b), fract(f));
}
// INSTANCE_CUSTOM: fase do passo, ameaca, tom da pele, quanto anda (0 parado)
void vertex() {
	vec4 c = INSTANCE_CUSTOM; tom = c.b;
	vec3 p = mix(amostra(posicoes, VERTEX_ID, 0, c.r), amostra(posicoes, VERTEX_ID, 1, c.r), c.g);
	vec3 n = mix(amostra(normais, VERTEX_ID, 0, c.r), amostra(normais, VERTEX_ID, 1, c.r), c.g);
	p = mix(ler(posicoes, VERTEX_ID, 2 * quadros), p, c.a); n = mix(ler(normais, VERTEX_ID, 2 * quadros), n, c.a);
	p.x += sin(TIME * (0.7 + c.b) + c.b * 40.0) * 0.022 * p.y * (1.0 - c.a);
	VERTEX = p; NORMAL = normalize(n);
}
void fragment() {
	vec3 o = texture(orm, UV).rgb; ALBEDO = texture(cor, UV).rgb * (0.6 + tom * 0.6); AO = o.r; ROUGHNESS = o.g * (1.0 - chuva * 0.45); METALLIC = o.b;
}
