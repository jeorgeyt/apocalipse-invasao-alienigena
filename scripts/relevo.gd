class_name Relevo
## Altura do terreno em qualquer ponto. Mesma formula de altura() em fonte/blender/cenario.py.
static func altura(x: float, z: float) -> float:
	var y := -0.45 - 11.0 * smoothstep(13.0, 85.0, -z); var d := Vector2(x, z - 3.0).length()
	y += smoothstep(18.0, 70.0, d) * (sin(x * 0.031 + 1.0) * cos(z * 0.027) * 1.8 + sin(x * 0.011) * 1.5)
	var s := sin(x * 0.012 + 2.0) * 0.5 + sin(x * 0.031) * 0.25 + sin(z * 0.017 + x * 0.006) * 0.3
	return y + smoothstep(190.0, 420.0, d) * (30.0 + 22.0 * s) + 16.0 * smoothstep(45.0, 160.0, z) * (1.0 + 0.3 * s)
