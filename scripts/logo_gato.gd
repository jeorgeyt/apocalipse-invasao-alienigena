class_name LogoGato
extends Control
## Logo provisorio do estudio: um gato dentro de um ovo de luz. Substitua quando a arte final existir.
@export var cor := Color(0.95, 0.9, 0.82)
@export var brilho := 0.0:
	set(v): brilho = v; queue_redraw()

func _draw() -> void:
	var c := size * 0.5; var r := minf(size.x, size.y) * 0.5
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * r
	for i in 5: _ovo(c, r * (0.98 + i * 0.012), Color(1.0, 0.5, 0.2, (0.5 - i * 0.09) * (0.35 + brilho)), 2.0)
	var pts := PackedVector2Array()
	# cabeca com orelhas, descendo para o corpo sentado
	for q in [[-0.36, -0.02], [-0.4, -0.52], [-0.17, -0.34], [0.17, -0.34], [0.4, -0.52], [0.36, -0.02], [0.27, 0.13], [0.36, 0.32], [0.42, 0.6], [0.36, 0.74], [-0.36, 0.74], [-0.42, 0.6], [-0.36, 0.32], [-0.27, 0.13]]: pts.append(p.call(q[0], q[1]))
	draw_colored_polygon(pts, cor); draw_polyline(pts + PackedVector2Array([pts[0]]), cor, r * 0.03, true)
	var esc := Color(0.03, 0.03, 0.035)
	for s: float in [-1.0, 1.0]:
		var o := PackedVector2Array()
		for i in 20: var a := i * TAU / 20; o.append(p.call(s * 0.16 + cos(a) * 0.09, -0.1 + sin(a) * 0.075 - cos(a) * s * 0.02))
		draw_colored_polygon(o, esc.lerp(Color(1.0, 0.55, 0.2), brilho))
		var f := PackedVector2Array()
		for i in 14: var a := i * TAU / 14; f.append(p.call(s * 0.16 + cos(a) * 0.017, -0.1 + sin(a) * 0.066))
		draw_colored_polygon(f, cor.lerp(esc, brilho))
		for k in 3: draw_line(p.call(s * 0.13, 0.05 + k * 0.018), p.call(s * (0.5), 0.0 + k * 0.06), cor, maxf(r * 0.008, 1.0), true)
	draw_colored_polygon(PackedVector2Array([p.call(-0.035, 0.0), p.call(0.035, 0.0), p.call(0.0, 0.04)]), esc)
	draw_line(p.call(0, 0.3), p.call(0, 0.74), esc, r * 0.012, true)

func _ovo(c: Vector2, r: float, co: Color, w: float) -> void:
	var o := PackedVector2Array()
	for i in 65: var a := i * TAU / 64; o.append(c + Vector2(sin(a) * r * (0.72 + 0.12 * -cos(a) * -1.0), -cos(a) * r))
	draw_polyline(o, co, w, true)
