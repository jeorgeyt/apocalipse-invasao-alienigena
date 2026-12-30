class_name Gato
extends Interativo
## O gato da casa. Respira, pisca, olha para o jogador, ronrona - e guarda o logo do estudio na medalhinha.
signal segredo

var carinhos := 0
var alerta := 0.0           ## 1 = orelhas para tras, encara a varanda
var olhar_para: Node3D
var _m: Membros
var _t := 0.0
var _prazer := 0.0
var _alvo_prazer := 0.0
var _gira := Vector2.ZERO
var _pisca := 2.0
var _ocupado := false
var _palp: Array[Node3D] = []

@onready var _ronrom: AudioStreamPlayer3D = $Ronronar

func _ready() -> void:
	super(); acao = "Acariciar o gato"
	var e: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
	_m = Membros.new(e)
	for n in ["PalpebraE", "PalpebraD"]: _palp.append(e.find_child(n + "*", true, false))
	Jogo.repetir(_ronrom, "ronronar", -60.0)
	Jogo.qualidade_mudou.connect(_pelagem); _pelagem()

func _pelagem() -> void:
	var camadas: int = [0, 12, 22][Jogo.qualidade]
	var malha: MeshInstance3D = _m.esq.find_child("Pelo*", true, false)
	for i in malha.mesh.get_surface_count():
		if camadas == 0: malha.set_surface_override_material(i, null); continue
		var tex: Texture2D = (malha.mesh.surface_get_material(i) as BaseMaterial3D).albedo_texture
		var prox: ShaderMaterial = null
		for k in range(camadas, -1, -1):
			var m := ShaderMaterial.new(); m.shader = preload("res://shaders/pelo.gdshader")
			m.set_shader_parameter("cor", tex); m.set_shader_parameter("h", float(k) / camadas); m.set_shader_parameter("densidade", 330.0 if i == 0 else 220.0)
			m.next_pass = prox; prox = m
		malha.set_surface_override_material(i, prox)

func _process(dt: float) -> void:
	_t += dt; _prazer = move_toward(_prazer, _alvo_prazer, dt * 0.9)
	_ronrom.volume_db = lerpf(-46.0, -7.0, pow(_prazer, 0.4))
	var r := sin(_t * TAU / 2.6) * (1.0 + _prazer * 0.4)
	_m.esq.set_bone_pose_scale(_m.id("corpo"), Vector3(1.0 + r * 0.013, 1.0, 1.0 + r * 0.018))
	var q := Vector2(sin(_t * 0.31) * 0.35, sin(_t * 0.23) * 0.06)
	if olhar_para and _prazer < 0.3:
		var l := to_local(olhar_para.global_position + Vector3.UP * (1.4 if olhar_para is Jogador else 0.0)) - Vector3(0, 0.22, -0.2)
		if l.length() < 4.0 or alerta > 0.0: q = Vector2(clampf(atan2(-l.x, -l.z), -1.15, 1.15), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.3, 0.6))
	if _prazer > 0.05: q = q.lerp(Vector2(sin(_t * 1.7) * 0.16, 0.34 + sin(_t * 1.3) * 0.08), _prazer)
	_gira = _gira.lerp(q, 1.0 - exp(-(6.0 if alerta > 0.0 else 2.6) * dt))
	var c := _m.id("cabeca"); var ri := _m.repouso("cabeca").basis.orthonormalized()
	_m.esq.set_bone_pose_rotation(c, _m.esq.get_bone_rest(c).basis.get_rotation_quaternion() * (ri.inverse() * Basis.from_euler(Vector3(_gira.y, _gira.x, sin(_t * 1.7) * 0.12 * _prazer)) * ri).get_rotation_quaternion())
	for l in ["E", "D"]:
		var s := -1.0 if l == "E" else 1.0
		_m.girar("orelha" + l, Vector3(0.5, 0, s).normalized(), -alerta * 0.7 - _prazer * 0.3 + maxf(0.0, sin(_t * 0.9 + s * 2.0) - 0.97) * 9.0)
	for i in 3: _m.girar("rabo%d" % (i + 1), Vector3.UP, sin(_t * (0.9 + alerta * 5.0) - i * 0.8) * (0.05 + 0.09 * i + alerta * 0.12))
	_pisca -= dt
	if _pisca < -0.13: _pisca = randf_range(2.0, 6.0)
	var fechado := _prazer > 0.45 or (_pisca < 0.0 and alerta < 0.5)
	for p in _palp: p.visible = fechado

func pode(j: Jogador) -> bool: return super(j) and not _ocupado and alerta < 0.5

func _usar(j: Jogador) -> void:
	_ocupado = true; carinhos += 1; j.soltar_controle()
	var frente := -global_basis.z; var pos0 := j.global_position
	var lado := Vector3(global_position.x + 0.02, pos0.y, global_position.z - 0.53)
	var c := j.corpo; var cam := j.camera; var rot0 := j.rotation.y; var cam0 := cam.position; var pit0 := cam.rotation.x
	var gy := rot0 + wrapf(0.0 + PI - rot0, -PI, PI)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(j, "global_position", lado, 0.9); t.tween_property(j, "rotation:y", gy, 0.9); t.tween_property(c, "agachar", 1.0, 0.9)
	t.tween_property(cam, "position", Vector3(-0.05, 1.2, -0.02), 0.9); t.tween_property(cam, "rotation", Vector3(-0.72, 0.0, 0.0), 0.9)
	await t.finished
	if randf() < 0.6 or carinhos == 1: Jogo.tocar("miado%d" % randi_range(1, 2), self, -8.0, randf_range(0.95, 1.1))
	c.palma = Vector3.DOWN; c.fechar_mao = 0.22; c.alcance = 1.0; _alvo_prazer = 1.0
	# tres passadas: do alto da cabeca ate as costas
	for i in 3:
		var p := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		p.tween_method(func(q: float): c.alvo_mao = global_transform * Vector3(0.0, lerpf(0.3, 0.225, smoothstep(0.0, 0.5, q)), lerpf(-0.22, 0.12, q)), 0.0, 1.0, 1.05)
		await p.finished
		if i < 2:
			p = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			p.tween_method(func(q: float): c.alvo_mao = global_transform * Vector3(0.0, lerpf(0.225, 0.3, q) + sin(q * PI) * 0.07, lerpf(0.12, -0.22, q)), 0.0, 1.0, 0.45)
			await p.finished
	c.alcance = 0.0
	t = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(j, "global_position", pos0, 0.8); t.tween_property(c, "agachar", 0.0, 0.8); t.tween_property(cam, "position", cam0, 0.8); t.tween_property(cam, "rotation", Vector3(-0.35, 0, 0), 0.8)
	await t.finished
	c.fechar_mao = 0.0; j.retomar_controle(); j.mira.y = -0.35; _ocupado = false
	get_tree().create_timer(5.0).timeout.connect(func(): _alvo_prazer = 0.0)
	if carinhos == 3: segredo.emit()
