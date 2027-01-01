class_name Musculos
extends RefCounted
## Sistema muscular: cada osso "mus_*" incha quando o musculo contrai e balanca com o impacto.
## Os volumes e pesos de pele sao criados em fonte/blender/personagens.py (tabela M).

## [musculo, osso a, osso b, osso c, contrai ao dobrar?, inchaco maximo]; a articulacao medida fica em b
const TABELA := [
	["mus_biceps_sup", "braco_sup", "ante_sup", "mao_sup", true, 0.5], ["mus_triceps_sup", "braco_sup", "ante_sup", "mao_sup", false, 0.38],
	["mus_biceps_inf", "braco_inf", "ante_inf", "mao_inf", true, 0.5], ["mus_triceps_inf", "braco_inf", "ante_inf", "mao_inf", false, 0.38],
	["mus_quadriceps", "coxa", "canela", "pe", false, 0.34], ["mus_isquiotibial", "coxa", "canela", "pe", true, 0.34], ["mus_panturrilha", "canela", "pe", "dedos", false, 0.36],
	["mus_deltoide", "peito", "braco_sup", "ante_sup", false, 0.3], ["mus_peitoral", "peito", "braco_sup", "ante_sup", true, 0.3]]
const RIGIDEZ := 190.0
const FREIO := 11.0   ## abaixo do amortecimento critico: o musculo passa um pouco do ponto e treme

var esforco := 0.0    ## 0..1, tensao geral (ameaca)
var _m: Membros
var _l := []

func _init(m: Membros) -> void:
	_m = m
	for l in ["E", "D"]:
		for t in TABELA:
			_l.append({"id": m.id(t[0] + l), "a": m.id("peito" if t[1] == "peito" else t[1] + l), "b": m.id(t[2] + l), "c": m.id(t[3] + l), "dobra": t[4], "max": t[5], "v": 0.0, "x": -1.0, "nome": t[0] + l, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "sol": Vector3.ZERO, "vsol": Vector3.ZERO})

func contracao(nome: String) -> float:
	for q in _l: if q.nome == nome: return q.x
	return 0.0

## Chamar depois de posar os ossos.
func atualizar(dt: float) -> void:
	dt = minf(dt, 0.033); var e := _m.esq; var mundo := e.global_transform
	for q in _l:
		var a := e.get_bone_global_pose(q.a).origin; var b := e.get_bone_global_pose(q.b).origin; var c := e.get_bone_global_pose(q.c).origin
		var flex := clampf((b - a).angle_to(c - b) / 2.1, 0.0, 1.0)   # 0 = esticado, 1 = todo dobrado
		var alvo := clampf((flex if q.dobra else 0.75 - flex) + esforco * 0.4, 0.0, 1.15)
		var p := mundo * e.get_bone_global_pose(q.id).origin
		if q.x < 0.0: q.x = alvo; q.pos = p
		if dt > 0.0:
			q.v += ((alvo - q.x) * RIGIDEZ - q.v * FREIO) * dt; q.x = clampf(q.x + q.v * dt, 0.0, 1.3)
			# inercia: o ventre do musculo atrasa em relacao ao osso
			var vel: Vector3 = (p - q.pos) / dt; var ac: Vector3 = ((vel - q.vel) / dt).limit_length(60.0)
			if vel.length() > 15.0: ac = Vector3.ZERO; vel = Vector3.ZERO   # teletransporte de cena
			q.pos = p; q.vel = vel; q.vsol += (-ac * 0.35 - q.sol * RIGIDEZ - q.vsol * FREIO) * dt; q.sol = (q.sol + q.vsol * dt).limit_length(0.014)
		var s: float = q.x * q.max
		e.set_bone_pose_scale(q.id, Vector3(1.0 + s, 1.0 - s * 0.12, 1.0 + s))
		var pai := mundo.basis * e.get_bone_global_pose(e.get_bone_parent(q.id)).basis
		e.set_bone_pose_position(q.id, e.get_bone_rest(q.id).origin + pai.inverse() * q.sol)
