shader_type sky;
render_mode use_quarter_res_pass;
// Poente em -Z, tempestade em +Z. "tempestade" fecha o ceu todo.
uniform float tempestade : hint_range(0, 1) = 0.0;
uniform float relampago = 0.0;
uniform vec3 relampago_dir = vec3(0.2, 0.3, -1.0);
uniform float tempo = 0.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

vec4 nuvens(vec3 d) {
	vec2 p = d.xz / (max(d.y, 0.0) + 0.16);
	float a = textureLod(ruido, p * 0.055 + vec2(0.0, -tempo * 0.004), 0.0).r;
	float b = textureLod(ruido, p * 0.17 + vec2(tempo * 0.004, -tempo * 0.009) + a * 0.12, 0.0).r;
	float c = textureLod(ruido, p * 0.5 - vec2(0.0, tempo * 0.012), 0.0).r;
	float n = a * 0.55 + b * 0.3 + c * 0.15;
	float leste = smoothstep(-0.75, 0.55, d.z);              // lado da tempestade
	float cob = mix(0.4 + leste * 0.38, 0.95, tempestade);
	float dens = smoothstep(1.0 - cob, 1.0 - cob + 0.32, n + 0.12);
	return vec4(n, b, dens, leste);
}
void sky() {
	vec3 d = EYEDIR;
	vec3 sol = normalize(vec3(-0.22, 0.075, -1.0));
	float h = clamp(d.y, 0.0, 1.0);
	float oeste = clamp(dot(normalize(d.xz + 1e-4), normalize(sol.xz)) * 0.5 + 0.5, 0.0, 1.0);
	vec3 zen = mix(vec3(0.09, 0.12, 0.19), vec3(0.12, 0.17, 0.28), oeste);
	vec3 hor = mix(vec3(0.16, 0.17, 0.21), vec3(0.75, 0.235, 0.04), pow(oeste, 3.0));
	vec3 c = mix(hor, zen, pow(h, 0.42));
	c += vec3(1.0, 0.5, 0.18) * pow(max(dot(d, sol), 0.0), 14.0) * 0.32 + vec3(1.0, 0.75, 0.45) * smoothstep(0.9994, 0.9998, dot(d, sol)) * 7.0;
	c = mix(c, vec3(0.075, 0.083, 0.1) * (1.0 + 0.6 * oeste), tempestade * 0.93);
	vec4 n = AT_QUARTER_RES_PASS ? nuvens(d) : QUARTER_RES_COLOR;
	if (!AT_QUARTER_RES_PASS && d.y > -0.05) {
		float luz = pow(oeste, 2.5) * (1.0 - tempestade);
		float forma = smoothstep(0.35, 0.72, n.x + (n.y - 0.5) * 0.4);
		vec3 esc = mix(vec3(0.028, 0.032, 0.042), vec3(0.12, 0.065, 0.065), luz);
		vec3 cla = mix(vec3(0.15, 0.16, 0.19), vec3(0.85, 0.32, 0.13), luz);
		vec3 nu = mix(cla, esc, forma) * mix(1.0, 0.75, n.w * (1.0 - tempestade * 0.4));
		float f = pow(max(dot(d, normalize(relampago_dir)), 0.0), 5.0);
		nu += vec3(0.62, 0.7, 1.0) * relampago * (0.06 + f * 0.4) * (1.25 - forma);
		c = mix(c, nu, n.z * smoothstep(-0.03, 0.05, d.y));
	}
	c = mix(c, c * 0.5, smoothstep(0.0, -0.12, d.y));
	if (AT_QUARTER_RES_PASS) { COLOR = n.rgb; ALPHA = n.a; } else { COLOR = c; }
}
