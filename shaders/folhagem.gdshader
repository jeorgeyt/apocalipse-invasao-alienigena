shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D cor : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 tom : source_color = vec3(1.0);
uniform float balanco = 1.0;
uniform float base = 0.0;
global uniform float vento;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME * 1.4;
	float k = balanco * vento * smoothstep(base, base + 1.0, VERTEX.y) * 0.06;
	VERTEX.x += (sin(t + w.x * 0.35 + w.z * 0.2) + 0.5 * sin(t * 3.1 + w.z * 1.7)) * k; VERTEX.z += (cos(t * 0.8 + w.z * 0.3) + 0.4 * sin(t * 3.7 + w.x * 1.9)) * k;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.55));
}
void fragment() {
	vec4 c = texture(cor, UV); ALBEDO = c.rgb * tom; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.4; ROUGHNESS = 0.75; BACKLIGHT = c.rgb * 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
