class_name Monstro
extends Node3D
## Criatura biologica: ereta, quatro bracos, cabeca em placas que se abrem. Caca pelo som.

var abertura := 0.0   ## placas da cabeca 0..1
var passo := 0.0      ## velocidade atual (m/s)
var fase := 0.0
var ameaca := 0.0     ## bracos erguidos
var olhar_para: Node3D
var _m: Membros
var _musculos: Musculos
var _t := 0.0
var _tique := Vector3.ZERO
var _prox := 0.0

func _ready() -> void:
	_m = Membros.new(find_children("*", "Skeleton3D", true, false)[0])
	_musculos = Musculos.new(_m)
	for x in _m.esq.find_children("*", "MeshInstance3D", true, false): x.extra_cull_margin = 2.0

func andar_ate(p: Vector3, vel: float) -> Signal:
	var v := p - global_position; v.y = 0
	rotation.y = atan2(-v.x, -v.z); passo = vel
	var t := create_tween(); t.tween_property(self, "global_position", p, v.length() / vel); t.tween_callback(func(): passo = 0.0)
	return t.finished

func _process(dt: float) -> void:
	_t += dt; fase = fposmod(fase + dt * passo / 1.9, 1.0)
	var a := clampf(passo / 1.5, 0.0, 1.0)
	_prox -= dt
	if _prox < 0.0: _prox = randf_range(0.1, 1.4); _tique = Vector3(randf_range(-0.2, 0.2), randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
	var e := _m.esq; var f := fase * TAU
	e.set_bone_global_pose(_m.id("quadril"), Transform3D(Basis(Vector3.UP, sin(f) * 0.12 * a) * Basis(Vector3.RIGHT, -0.16) * _m.repouso("quadril").basis, Vector3(sin(f) * 0.04 * a, 1.24 + cos(f * 2) * 0.03 * a + sin(_t * 1.2) * 0.008, 0.08)))
	_m.girar("coluna", Vector3.RIGHT, -0.3 + ameaca * 0.3 + sin(_t * 1.2) * 0.02); _m.girar("peito", Vector3(0.6, 1, 0).normalized(), 0.12 - sin(f) * 0.16 * a + ameaca * 0.15)
	_m.girar("pescoco", Vector3.RIGHT, 0.38 - ameaca * 0.3)
	var ci := _m.id("cabeca"); var q := e.get_bone_pose_rotation(ci); var ri := _m.repouso("cabeca").basis.orthonormalized()
	var alvo := (e.get_bone_rest(ci).basis.get_rotation_quaternion() * (ri.inverse() * Basis.from_euler(_tique * (1.0 - ameaca * 0.6)) * ri).get_rotation_quaternion())
	e.set_bone_pose_rotation(ci, q.slerp(alvo, 1.0 - exp(-16.0 * dt)))
	for l in ["E", "D"]:
		var s := -1.0 if l == "E" else 1.0
		# pernas digitigradas
		var g := fposmod(fase + (0.5 if l == "D" else 0.0), 1.0); var z: float; var y := 0.0
		if g < 0.6: z = lerpf(-0.42, 0.42, g / 0.6)
		else: z = lerpf(0.42, -0.42, smoothstep(0, 1, (g - 0.6) / 0.4)); y = sin((g - 0.6) / 0.4 * PI) * 0.26
		var bola := Vector3(s * 0.2, 0.06 + y * a, 0.02 + z * a - 0.12 * s * (1.0 - a)); var jarrete := bola + Vector3(0, 0.33 - y * 0.15 * a, 0.18 + y * 0.4 * a)
		_m.alcancar("coxa" + l, "canela" + l, "pe" + l, jarrete, Vector3(s * 0.25, 0, -1), Vector3(0, 0, -1))
		var oj := _m.global_de("pe" + l).origin; _m.mirar("pe" + l, oj, bola - oj, Vector3(0, 0, -1), Vector3(0, -0.32, -0.18), Vector3(0, 0, -1))
		e.set_bone_global_pose(_m.id("dedos" + l), Transform3D(Basis(Vector3.RIGHT, -y * 2.0 * a) * _m.repouso("dedos" + l).basis, _m.global_de("dedos" + l).origin))
		# quatro bracos
		var o := sin(f + (PI if l == "E" else 0.0)) * a; var tr := sin(_t * 1.7 + s) * 0.03
		var sup := Vector3(s * 0.52, 1.02 + tr, -0.42 + o * 0.3).lerp(Vector3(s * 0.95, 2.3 + tr, -0.62), ameaca); var inf := Vector3(s * 0.2, 1.32 + tr, -0.62 - o * 0.12).lerp(Vector3(s * 0.5, 1.5 - tr, -0.75), ameaca)
		_m.alcancar("braco_sup" + l, "ante_sup" + l, "mao_sup" + l, sup, Vector3(s, 0.35 + ameaca * 0.4, 0.75), Vector3(0, 0, 1)); _m.alcancar("braco_inf" + l, "ante_inf" + l, "mao_inf" + l, inf, Vector3(s, -0.5, 0.5), Vector3(0, 0, 1))
		for n in ["sup", "inf"]:
			for k in 4: _m.girar("garra%d_%s%s" % [k, n, l], Vector3(0, 0, -s), 0.35 - ameaca * 0.45 + sin(_t * 3.1 + k * 1.3 + s) * 0.14)
	for d in [["placaSE", -1.0, 1.0], ["placaSD", 1.0, 1.0], ["placaIE", -1.0, -1.0], ["placaID", 1.0, -1.0]]:
		_m.girar(d[0], Vector3(d[2], -d[1] * 0.9, 0).normalized(), abertura * 0.95 + sin(_t * 23.0) * 0.015 * abertura)
	_musculos.esforco = ameaca * (0.85 + 0.15 * sin(_t * 31.0)); _musculos.atualizar(dt)
