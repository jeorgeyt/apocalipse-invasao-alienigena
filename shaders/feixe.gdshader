shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 cor : source_color = vec3(1.0, 0.45, 0.18);
uniform float forca = 1.0;
void fragment() { float b = pow(abs(dot(NORMAL, VIEW)), 2.5); ALBEDO = cor * forca * b * (0.25 + 0.75 * pow(1.0 - UV.y, 1.5)) * (0.9 + 0.1 * sin(TIME * 7.0 + UV.y * 30.0)) * 0.5; }
