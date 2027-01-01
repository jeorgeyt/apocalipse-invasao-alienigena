class_name Clima
extends Node3D
## Ceu, sol, chuva, relampagos, luz da casa e som ambiente.

@export_range(0, 1) var tempestade := 0.0
@export_range(0, 1) var chuva := 0.0
var alvo_tempestade := 0.0
var alvo_chuva := 0.0
var relampagos := false
var energia := true
var nevoa := 1.0   ## multiplicador da neblina (baixa no final para a nave aparecer)
var _raio := 0.0
var _prox := 9.0
var _t := 0.0
var _acum := 0.0
var _dentro := 1.0
var _ceu: ShaderMaterial
@onready var ambiente: Environment = $Mundo.environment
@onready var sol: DirectionalLight3D = $Sol
@onready var clarao: DirectionalLight3D = $Clarao

func _ready() -> void:
	add_to_group("clima"); _ceu = ambiente.sky.sky_material
	for m in get_parent().find_children("Bulbo*", "MeshInstance3D", true, false): m.add_to_group("bulbo")
	Jogo.repetir($ChuvaFora, "chuva_fora", -80.0); Jogo.repetir($ChuvaTelhado, "chuva_telhado", -80.0); Jogo.repetir($Vento, "vento", -22.0)
	Jogo.qualidade_mudou.connect(_qualidade); _qualidade()

func _qualidade() -> void:
	var q := Jogo.qualidade
	ambiente.ssao_enabled = q >= 1; ambiente.ssil_enabled = q >= 2; ambiente.volumetric_fog_enabled = q >= 2; ambiente.glow_enabled = true; ambiente.ssr_enabled = q >= 2
	for p in get_tree().get_nodes_in_group("particulas_chuva"): p.amount_ratio = [0.35, 0.7, 1.0][q]
	for l in get_tree().get_nodes_in_group("luz_casa"): l.shadow_enabled = q >= 2 or (q == 1 and l.has_meta("principal"))

func raio(forca := 1.0, dir := Vector3.ZERO, atraso := -1.0) -> void:
	if dir == Vector3.ZERO: dir = Vector3(randf_range(-1, 1), 0.3, randf_range(-1.0, 0.4)).normalized()
	_ceu.set_shader_parameter("relampago_dir", dir); clarao.look_at_from_position(Vector3.ZERO, -Vector3(dir.x, maxf(dir.y, 0.35), dir.z), Vector3.UP)
	var t := create_tween()
	t.tween_property(self, "_raio", forca, 0.03); t.tween_property(self, "_raio", forca * 0.15, 0.07); t.tween_property(self, "_raio", forca * 0.9, 0.04); t.tween_property(self, "_raio", 0.0, 0.5).set_ease(Tween.EASE_OUT)
	if atraso < 0.0: atraso = randf_range(0.6, 2.4)
	get_tree().create_timer(atraso).timeout.connect(func(): Jogo.tocar("trovao%d" % randi_range(1, 3), null, -7.0 + 5.0 * forca - atraso * 2.0, randf_range(0.85, 1.05), "Fora"))

func apagar_casa() -> void:
	energia = false
	for l in get_tree().get_nodes_in_group("luz_casa"): l.visible = false
	for m in get_tree().get_nodes_in_group("bulbo"): m.visible = false

func piscar_casa(vezes := 4) -> void:
	for i in vezes:
		for l in get_tree().get_nodes_in_group("luz_casa"): l.visible = false
		await get_tree().create_timer(randf_range(0.04, 0.12)).timeout
		for l in get_tree().get_nodes_in_group("luz_casa"): l.visible = energia
		await get_tree().create_timer(randf_range(0.05, 0.25)).timeout

func _process(dt: float) -> void:
	_t += dt
	tempestade = move_toward(tempestade, alvo_tempestade, dt * 0.022); chuva = move_toward(chuva, alvo_chuva, dt * 0.06)
	_acum += dt
	if _raio > 0.001 or _acum > (0.0 if Jogo.qualidade == 2 else 0.12):
		_acum = 0.0; _ceu.set_shader_parameter("tempo", _t); _ceu.set_shader_parameter("tempestade", tempestade); _ceu.set_shader_parameter("relampago", _raio)
	RenderingServer.global_shader_parameter_set("chuva", chuva); RenderingServer.global_shader_parameter_set("vento", 0.35 + tempestade * 1.5)
	sol.light_energy = lerpf(2.6, 0.0, smoothstep(0.0, 0.8, tempestade)); sol.visible = sol.light_energy > 0.02
	sol.light_angular_distance = lerpf(0.6, 4.0, smoothstep(0.1, 0.7, tempestade))   # nuvens espalham o sol: sombra mais suave
	# janelas como luz de area: ceu do entardecer -> tempestade -> relampago
	var ceu := Color(1.0, 0.6, 0.36).lerp(Color(0.5, 0.62, 0.85), smoothstep(0.0, 0.6, tempestade)).lerp(Color(0.72, 0.82, 1.0), clampf(_raio, 0.0, 1.0))
	for l: LuzArea in get_tree().get_nodes_in_group("luz_janela"): l.cor = ceu; l.energia = l.get_meta("forca") * (lerpf(1.0, 0.3, tempestade) + _raio * 1.8)
	clarao.light_energy = _raio * 1.5; clarao.visible = _raio > 0.01
	ambiente.ambient_light_energy = lerpf(0.85, 0.5, tempestade) + _raio * 0.4
	ambiente.fog_density = lerpf(0.0011, 0.0052, tempestade * 0.6 + chuva * 0.4) * nevoa; ambiente.fog_light_color = Color(0.34, 0.17, 0.11).lerp(Color(0.1, 0.115, 0.14), smoothstep(0.0, 0.7, tempestade)).lerp(Color(0.5, 0.57, 0.75), _raio * 0.15)
	for p in get_tree().get_nodes_in_group("particulas_chuva"): p.emitting = chuva > 0.03; p.transparency = 1.0 - clampf(chuva * 1.2, 0.0, 1.0)
	if relampagos:
		_prox -= dt
		if _prox < 0.0: _prox = randf_range(7.0, 17.0); raio(randf_range(0.35, 0.9))
	_audio(dt)

func _audio(dt: float) -> void:
	var j: Node3D = get_tree().get_first_node_in_group("jogador")
	if j == null: return
	var p := j.global_position; var dentro := absf(p.x) < 5.0 and p.z > 0.0 and p.z < 10.0
	var fresta := 0.0
	for x: Porta in get_tree().get_nodes_in_group("externa"):
		if x.aberta: fresta = maxf(fresta, clampf(1.0 - x.global_position.distance_to(p) / 9.0, 0.15, 1.0))
	var alvo := (1.0 - 0.75 * fresta) if dentro else 0.0
	_dentro = lerpf(_dentro, alvo, 1.0 - exp(-4.0 * dt))
	var f: AudioEffectLowPassFilter = AudioServer.get_bus_effect(AudioServer.get_bus_index("Fora"), 0)
	f.cutoff_hz = lerpf(18000.0, 620.0, pow(_dentro, 0.5))
	$ChuvaFora.volume_db = linear_to_db(maxf(chuva * lerpf(0.75, 0.3, _dentro), 0.0001)); $ChuvaTelhado.volume_db = linear_to_db(maxf(chuva * (0.42 if dentro else 0.2), 0.0001))
	$Vento.volume_db = linear_to_db(1.0 * (0.1 + tempestade * 0.35) * lerpf(1.0, 0.55, _dentro))
