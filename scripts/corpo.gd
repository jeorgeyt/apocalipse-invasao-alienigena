class_name Corpo
extends Node3D
## Corpo em primeira pessoa: pernas, pes, bracos e maos animados por codigo.

var membros: Membros
var velocidade := Vector3.ZERO   ## velocidade local (m/s)
var fase := 0.0                  ## ciclo do passo 0..1
var olhar := 0.0                 ## inclinacao da camera (rad, negativo = para baixo)
var deitado := 0.0               ## 1 = pose do sofa
var alvo_mao: Vector3            ## alvo da mao direita, no mundo
var alcance := 0.0               ## peso do alvo 0..1
var palma := Vector3.DOWN        ## direcao da palma no alvo
var fechar_mao := 0.0
var agachar := 0.0
var _peso := 0.0
var _vel := Vector3.ZERO
var _t := 0.0

@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]

func _ready() -> void:
	membros = Membros.new(esqueleto)
	for m in esqueleto.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 1.0
		if m.name.begins_with("Cabeca"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _process(dt: float) -> void:
	_t += dt
	_vel = _vel.lerp(velocidade, 1.0 - exp(-10.0 * dt))
	_peso = move_toward(_peso, alcance, dt * 3.2)
	var v := Vector2(_vel.x, _vel.z); var rapidez := v.length(); var anda := clampf(rapidez / 1.6, 0.0, 1.0)
	var resp := sin(_t * 1.5)
	var quadril := Vector3(0, 0.945 - 0.018 * anda + 0.012 * anda * cos(fase * TAU * 2.0), 0)
	quadril.y -= 0.03 * (1.0 - anda) * 0.3
	quadril += Vector3(0, -0.46, 0.12) * agachar
	var inc := Basis(Vector3.RIGHT, -0.05 * anda - 0.22 * agachar) * Basis(Vector3.UP, 0.09 * anda * sin(fase * TAU))
	esqueleto.set_bone_global_pose(membros.id("quadril"), Transform3D(inc * membros.repouso("quadril").basis, quadril))
	membros.girar("coluna", Vector3.RIGHT, 0.03 + resp * 0.006 - clampf(-olhar - 0.6, 0.0, 1.0) * 0.12 - 0.4 * agachar)
	membros.girar("peito", Vector3.UP, -0.13 * anda * sin(fase * TAU))
	# pernas
	var dir := Vector3(v.x, 0, v.y).normalized() if rapidez > 0.05 else Vector3.ZERO
	var passo := clampf(rapidez * 0.24, 0.0, 0.5)
	for l in ["E", "D"]:
		var s := -1.0 if l == "E" else 1.0
		var f := fposmod(fase + (0.5 if l == "D" else 0.0), 1.0)
		var x: float; var alto := 0.0; var ponta := 0.0
		if f < 0.58:
			x = lerpf(1.0, -1.0, f / 0.58); ponta = -smoothstep(0.38, 0.58, f) * 0.7
		else:
			var q := (f - 0.58) / 0.42
			x = lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, q)); alto = sin(q * PI) * 0.12; ponta = lerpf(-0.7, 0.28, q)
		ponta *= anda
		var pe := Vector3(s * (0.1 + 0.015 * (1.0 - anda)), 0.09 + (alto + maxf(-ponta, 0.0) * 0.09) * anda, 0.02 - 0.05 * s * (1.0 - anda)) + dir * x * passo * 0.5
		var polo := Vector3(s * 0.12, 0, -1)
		if deitado > 0.0:
			pe = pe.lerp(Vector3(s * 0.1, 0.36 + (0.1 if l == "D" else 0.0), -0.03), deitado); ponta = lerpf(ponta, -0.5, deitado)
		membros.alcancar("coxa" + l, "canela" + l, "pe" + l, pe, polo, Vector3(0, 0, -1))
		var o := membros.global_de("pe" + l).origin
		var gira := Basis(Vector3.UP, -s * 0.12) * Basis(Vector3.RIGHT, ponta)
		esqueleto.set_bone_global_pose(membros.id("pe" + l), Transform3D(gira * membros.repouso("pe" + l).basis, o))
	# bracos
	for l in ["E", "D"]:
		var s := -1.0 if l == "E" else 1.0
		var osc := sin(fase * TAU + (PI if l == "D" else 0.0)) * anda
		var alvo := Vector3(s * (0.275 + 0.01 * resp), 0.93 + 0.03 * absf(osc) + 0.004 * resp, -0.1 - 0.2 * osc)
		var polo := Vector3(s * 0.55, -0.1, 1.0)
		var dmao := Vector3(-s * 0.08, -1.0, -0.22 - 0.2 * osc); var pal := Vector3(-s, 0.0, 0.25)
		var dedo := 0.34
		if deitado > 0.0:   # maos sobre a barriga
			alvo = alvo.lerp(Vector3(s * 0.06, 1.1 + s * 0.035, -0.15 - maxf(s, 0.0) * 0.022), deitado); dmao = dmao.lerp(Vector3(-s, -0.25, -0.05), deitado); pal = pal.lerp(Vector3(0, 0, 1), deitado); polo = polo.lerp(Vector3(s, -0.3, 0.2), deitado); dedo = lerpf(dedo, 0.16, deitado)
		if l == "D" and _peso > 0.001:
			var p := smoothstep(0.0, 1.0, _peso)
			var a := esqueleto.global_transform.affine_inverse() * alvo_mao
			var omb := membros.global_de("bracoD").origin
			a = omb + (a - omb).limit_length(0.52)
			var n := (esqueleto.global_transform.basis.inverse() * palma).normalized()
			var fr := (a - omb).normalized(); fr = (fr - n * fr.dot(n)).normalized()
			alvo = alvo.lerp(a - fr * 0.07 - n * 0.02, p) + Vector3(0.05, 0.0, -0.06) * sin(p * PI)
			dmao = dmao.normalized().lerp(fr, p); pal = pal.normalized().lerp(n, p); polo = polo.lerp(Vector3(0.7, -0.8, 0.3), p); dedo = lerpf(dedo, 0.1 + fechar_mao, p)
		membros.alcancar("braco" + l, "antebraco" + l, "mao" + l, alvo, polo, Vector3(0, 0, 1))
		membros.mirar("mao" + l, membros.global_de("mao" + l).origin, dmao, pal, Vector3(s, 0, 0), Vector3.DOWN)
		var k := 0
		for d in ["indicador", "medio", "anelar", "minimo"]:
			var c := dedo * (0.8 + 0.16 * k) + 0.02 * sin(_t * 1.1 + k)
			membros.girar("%s1%s" % [d, l], Vector3(0, 0, -s), c); membros.girar("%s2%s" % [d, l], Vector3(0, 0, -s), c * 1.25); k += 1
		membros.girar("polegar1" + l, Vector3(0, -s, -s * 0.35).normalized(), 0.62); membros.girar("polegar2" + l, Vector3(0, 0, -s), dedo * 0.6)

## Estende a mao ate um ponto e volta.
func gesto(p: Vector3, normal := Vector3.DOWN, tempo := 0.3) -> void:
	alvo_mao = p; palma = normal; alcance = 1.0
	await get_tree().create_timer(tempo + 0.15).timeout
	alcance = 0.0
