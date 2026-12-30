shader_type spatial;
// Lama + grama + pocas; a chuva alaga e cria ondulacoes
uniform sampler2D lama_cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lama_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grama_cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grama_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float asfalto = 0.0;
global uniform float chuva;
varying vec3 pos;
varying vec3 normal_mundo;
vec2 hash(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
vec2 ondas(vec2 p, float t) {
	vec2 g = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (1.0 + float(k) * 0.37) + float(k) * 7.3; vec2 c = floor(q); vec2 h = hash(c); vec2 f = fract(q) - 0.25 - h * 0.5;
		float fase = fract(t * 1.3 + h.x * 7.0); float d = length(f); float o = sin((d - fase * 0.32) * 75.0) * smoothstep(0.07, 0.0, abs(d - fase * 0.32)) * (1.0 - fase);
		g += normalize(f + 1e-4) * o;
	}
	return g;
}
void vertex() { normal_mundo = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n1 = texture(ruido, pos.xz * 0.021).r; float n2 = texture(ruido, pos.xz * 0.11).r; float n3 = texture(ruido, pos.xz * 0.6).r;
	float trilha = smoothstep(1.7, 0.4, abs(pos.x - 1.1 + (n2 - 0.5) * 1.5)) * step(pos.z, -2.0) * step(-14.0, pos.z);
	float g = smoothstep(0.42, 0.6, n1 * 0.6 + n2 * 0.3 + n3 * 0.2 - trilha * 0.4) * (1.0 - asfalto);
	vec2 uv = asfalto > 0.5 ? UV : pos.xz / 2.6;
	vec3 cl = texture(lama_cor, uv).rgb; vec3 cg = texture(grama_cor, pos.xz / 1.7).rgb * (0.75 + n1 * 0.6);
	float altura = cl.r * 0.9 + n2 * 0.55 + n3 * 0.25;
	float agua = smoothstep(0.06, 0.0, altura - 0.3 - 0.09 * chuva - trilha * 0.05) * (1.0 - g * 0.85);
	agua *= (1.0 - smoothstep(25.0, 70.0, length(pos.xz))) * smoothstep(0.985, 0.998, normalize(normal_mundo).y);
	vec3 c = mix(cl, cg, g) * mix(0.85, 0.6, chuva);
	ALBEDO = mix(c, c * 0.35, agua);
	ROUGHNESS = mix(mix(0.6, 0.92, g) - chuva * 0.3 * (1.0 - g), 0.03, agua);
	SPECULAR = 0.5;
	vec3 nm = mix(texture(lama_normal, uv).rgb, texture(grama_normal, pos.xz / 1.7).rgb, g);
	float perto = smoothstep(22.0, 6.0, length(VERTEX));
	vec2 o = perto > 0.0 ? ondas(pos.xz * 3.2, TIME) * chuva * perto : vec2(0.0);
	NORMAL_MAP = mix(nm, vec3(0.5 + o * 0.3, 1.0), agua); NORMAL_MAP_DEPTH = 1.1;
	AO = 1.0 - g * 0.15;
}
