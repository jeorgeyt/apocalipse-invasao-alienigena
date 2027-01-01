extends Node3D
## Roteiro do prologo: sofa -> fechar a casa -> queda de luz -> a nave -> a criatura.
@export var pular_abertura := false
var _feitas := {}
var _final := false
var _pulou := false

@onready var jogador: Jogador = $Jogador
@onready var hud: Hud = $Hud
@onready var clima: Clima = $Clima
@onready var gato: Gato = $Casa/Gato
@onready var monstro: Monstro = $Monstro
@onready var ovni: Ovni = $Ovni
@onready var multidao: Multidao = $Cidade/Multidao
@onready var tv: Tv = $Casa/TV
@onready var porta_varanda: Porta = $Casa/PortaVaranda
@onready var cam: Camera3D = $Jogador/Camera
@onready var tema: AudioStreamPlayer = $Tema

const PE := Vector3(-1.2, 0.02, 2.62)
const DEITADO := Vector3(-0.93, 0.85, 3.4)

func _ready() -> void:
	hud.jogador = jogador; monstro.visible = false; ovni.visible = false; gato.olhar_para = jogador
	var t := Toque.new(); t.jogador = jogador; t.theme = Estilo.tema(); $CamadaToque.add_child(t)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Jogo.toque else Input.MOUSE_MODE_CAPTURED
	porta_varanda.mudou.connect(func(a): _tarefa("varanda", not a)); $Casa/JanelaQuarto.mudou.connect(func(a): _tarefa("quarto", not a)); $Casa/PortaFundos.mudou.connect(func(a): _tarefa("fundos", not a))
	$Casa/GoteiraTeto.resolvida.connect(func(): _tarefa("teto", true)); $Casa/GoteiraPia.resolvida.connect(func(): _tarefa("pia", true)); $Casa/Balde.usado.connect(func(j): $Casa/Balde.ativo = false; j.pegar($Casa/Balde/Modelo); hud.falar("Isso deve segurar a goteira do corredor."))
	gato.segredo.connect(func(): hud.falar("Essa medalhinha… sempre teve esse desenho?", 4.0); hud.mostrar_logo())
	Jogo.repetir(tema, "musica_tema", -40.0)
	if pular_abertura: _comecar()
	else: _abertura()

func espera(s: float) -> void:
	var f := s
	while f > 0.0 and not _pulou: await get_tree().process_frame; f -= get_process_delta_time()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interagir") and not jogador.livre and not _final and Time.get_ticks_msec() > 1500 and _em_abertura: _pulou = true
var _em_abertura := false

# ------------------------------------------------------------- abertura
func _pose_deitado() -> void:
	var c := jogador.corpo; jogador.global_position = PE; jogador.rotation = Vector3.ZERO; c.deitado = 1.0
	c.top_level = true; c.global_transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(0.975, 0.22, 0).normalized(), Vector3(0.22, -0.975, 0).normalized()), Vector3(-2.52, 0.33, 3.42))
	cam.top_level = true; cam.global_position = DEITADO; _olhe(Vector3(-2.3, 0.95, -4))

func _olhe(p: Vector3) -> void: cam.look_at(p)
func _base_olhar(o: Vector3, p: Vector3) -> Quaternion: return Transform3D(Basis(), o).looking_at(p).basis.get_rotation_quaternion()

func _girar_cam(p: Vector3, tempo: float) -> void:
	var a := cam.global_basis.get_rotation_quaternion(); var b := _base_olhar(cam.global_position, p); var f := 0.0
	while f < 1.0 and not _pulou:
		f = minf(f + get_process_delta_time() / tempo, 1.0); cam.global_basis = Basis(a.slerp(b, smoothstep(0, 1, f))); await get_tree().process_frame

func _abertura() -> void:
	_pose_deitado(); hud.palpebras(1.0); _em_abertura = true
	create_tween().tween_property(tema, "volume_db", -9.0, 4.0)
	await hud.centro("Interior. Inverno.\n17h42", 2.2)
	for q in [[0.35, 0.9], [0.9, 0.5], [0.0, 1.4]]:
		var t := create_tween(); t.tween_method(hud.palpebras, q[0] + 0.3 if q[0] > 0.5 else 1.0, q[0], q[1]).set_trans(Tween.TRANS_SINE); await t.finished
	hud.falar("Seis da tarde e já parece noite…", 3.0); await espera(3.6)
	_girar_cam(Vector3(-2.6, 1.6, -10), 5.0)
	hud.falar("Pra lá, o sol ainda insiste.", 2.8); await espera(4.6)
	clima.raio(0.7, Vector3(0.4, 0.3, 0.8), 1.2); await espera(1.4)
	_girar_cam(Vector3(-2.62, 0.7, 3.1), 2.2); hud.falar("Do outro lado, está tudo preto. Você também ouviu, né?", 3.6); await espera(4.2)
	hud.falar("Melhor fechar a casa antes que desabe. E ver se não está vazando nada.", 4.2); _girar_cam(Vector3(-1.9, 1.1, -4), 2.4); await espera(3.4)
	await _levantar(); _comecar()

func _levantar() -> void:
	var c := jogador.corpo; var c0 := c.global_transform; var p0 := cam.global_position; var q0 := cam.global_basis.get_rotation_quaternion(); var f := 0.0; var dur := 3.4
	var fim := jogador.global_transform * Transform3D(Basis(), Vector3(0, 0, 0.13)); var sentado := Vector3(-1.2, 1.18, 3.0); var pe := Vector3(PE.x, PE.y + Jogador.OLHOS, PE.z)
	while f < 1.0:
		f = minf(f + get_process_delta_time() / dur * (3.0 if _pulou else 1.0), 1.0)
		var a := smoothstep(0.0, 0.5, f); var b := smoothstep(0.45, 1.0, f)
		cam.global_position = p0.lerp(sentado, a).lerp(pe, b) + Vector3(0, sin(b * PI) * -0.05, 0)
		var q := q0.slerp(_base_olhar(sentado, sentado + Vector3(-0.25, -0.5, -1)), a).slerp(Quaternion.IDENTITY, b); cam.global_basis = Basis(q) * Basis(Vector3.BACK, sin(f * PI) * 0.06)
		c.visible = f < 0.12 or f > 0.93   # evita ver a gola por dentro durante o giro
		var m := smoothstep(0.15, 0.6, f); c.deitado = 1.0 - m; c.agachar = sin(clampf((f - 0.1) / 0.85, 0, 1) * PI) * 0.9
		c.global_transform = Transform3D(Basis(c0.basis.get_rotation_quaternion().slerp(fim.basis.get_rotation_quaternion(), m)), c0.origin.lerp(fim.origin, m)); await get_tree().process_frame

func _comecar() -> void:
	_em_abertura = false; var c := jogador.corpo; jogador.global_position = PE; jogador.rotation = Vector3.ZERO
	c.visible = true; c.top_level = false; c.transform = Transform3D(Basis(), Vector3(0, 0, 0.13)); c.deitado = 0.0; c.agachar = 0.0; cam.top_level = false; cam.transform = Transform3D(Basis(), Vector3(0, Jogador.OLHOS, 0)); hud.palpebras(0.0)
	jogador.retomar_controle(); tema.volume_db = -11.0
	hud.definir_objetivos([{"id": "varanda", "texto": "Fechar a porta da varanda", "feito": false}, {"id": "quarto", "texto": "Fechar a janela do quarto", "feito": false}, {"id": "fundos", "texto": "Fechar a porta dos fundos", "feito": false}, {"id": "vaza", "texto": "Verificar vazamentos", "feito": false}])
	clima.alvo_tempestade = 0.4; clima.relampagos = true
	await get_tree().create_timer(14.0).timeout
	if _final: return
	clima.alvo_chuva = maxf(clima.alvo_chuva, 0.45); hud.falar("Começou.", 1.6); await get_tree().create_timer(9.0).timeout
	if _final: return
	$Casa/GoteiraTeto.pingando = true; $Casa/GoteiraPia.pingando = true
	hud.falar("Que barulho é esse? Parece água pingando no corredor.", 3.4)

# ------------------------------------------------------------- tarefas
func _tarefa(id: String, ok: bool) -> void:
	if _final: return
	if ok: _feitas[id] = true
	else: _feitas.erase(id)
	if ok:
		match id:
			"varanda": hud.falar("Pronto. O vento já estava entrando com tudo."); hud.concluir(id)
			"quarto": hud.falar("Quarto fechado."); hud.concluir(id)
			"fundos": hud.falar("Os cachorros do vizinho… por que tão quietos hoje?"); hud.concluir(id)
	else:
		for o in hud.objetivos:
			if o.id == id: o.feito = false
		hud._refazer(); hud.mostrar_objetivos()
	if id in ["teto", "pia"]:
		var n := int(_feitas.has("teto")) + int(_feitas.has("pia"))
		if n == 1: hud.concluir("vaza", "Verificar vazamentos (1/2): " + ("pia da cozinha" if _feitas.has("teto") else "goteira no corredor"))
		else: hud.concluir("vaza", "Verificar vazamentos (2/2)"); hud.concluir("vaza")
	var q := _feitas.size() / 5.0
	clima.alvo_tempestade = maxf(clima.alvo_tempestade, 0.4 + q * 0.6)
	if _feitas.size() >= 2: clima.alvo_chuva = maxf(clima.alvo_chuva, 0.45 + q * 0.55)
	if _feitas.size() == 5: _apagao()

# ------------------------------------------------------------- final
func _apagao() -> void:
	_final = true; clima.alvo_chuva = 1.0; clima.alvo_tempestade = 1.0
	hud.falar("Tudo fechado. Agora é só esperar passar."); create_tween().tween_property(tema, "volume_db", -60.0, 6.0)
	await get_tree().create_timer(6.0).timeout
	Jogo.repetir($Drone, "ovni_loop", -34.0); create_tween().tween_property($Drone, "volume_db", -13.0, 14.0)
	gato.alerta = 1.0; gato.olhar_para = $AlvoGato; await clima.piscar_casa(5)
	clima.apagar_casa(); Jogo.tocar("queda_luz", null, -3.0); if tv.ligada: tv.ligar(false)
	tv.energia = false; await get_tree().create_timer(2.4).timeout
	hud.falar("Ótimo. Lá se foi a luz.", 2.2); await get_tree().create_timer(3.6).timeout
	tv.chiado = 1.0; tv.ligar(true); await get_tree().create_timer(1.6).timeout
	hud.falar("…A TV ligou? Sem energia?", 2.6); await get_tree().create_timer(3.6).timeout
	tv.ligar(false); Jogo.repetir(tema, "musica_tensao", -50.0); create_tween().tween_property(tema, "volume_db", -10.0, 8.0)
	for p in get_tree().get_nodes_in_group("externa"): p.ativo = false
	hud.falar("O gato está encarando a varanda.", 2.6)
	hud.definir_objetivos([{"id": "olhar", "texto": "Olhar pelo vidro da varanda", "feito": false}])
	while true:
		await get_tree().physics_frame
		var p := jogador.global_position
		if jogador.livre and p.z < 1.35 and p.z > 0.0 and p.x < -0.4 and p.x > -3.3: break
	_revelacao()

func _revelacao() -> void:
	jogador.soltar_controle(); hud.concluir("olhar"); hud.mostrar_objetivos(0.1); clima.relampagos = false
	clima.nevoa = 0.45; ovni.visible = true; ovni.global_position = Vector3(-63, 120, -225); ovni.luz = 0.15
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); t.tween_property(jogador, "global_position", Vector3(-2.35, jogador.global_position.y, 0.4), 1.6)
	t.parallel().tween_property(cam, "position:y", 1.36, 1.6)   # abaixa para ver por baixo do beiral
	jogador.virar_para(Vector3(-63, 22, -225), 1.8); await get_tree().create_timer(2.4).timeout
	clima.raio(1.2, Vector3(-0.2, 0.35, -1), 1.0); await get_tree().create_timer(1.3).timeout
	Jogo.tocar("ovni_chegada", null, 0.0, 1.0, "Master"); clima.raio(1.0, Vector3(-0.1, 0.5, -1), 3.0)
	t = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); t.tween_property(ovni, "global_position", Vector3(-63, 24, -225), 7.0); t.tween_property(ovni, "luz", 1.0, 5.0)
	hud.falar("Meu Deus…", 2.4); await get_tree().create_timer(4.6).timeout
	clima.raio(1.3, Vector3(-0.15, 0.3, -1), 1.5); await get_tree().create_timer(2.2).timeout
	t = create_tween(); t.tween_property(ovni, "feixe", 1.0, 1.6); hud.falar("Não é o vento. Nunca foi.", 2.8); await get_tree().create_timer(2.2).timeout
	# o relampago mostra a multidao subindo da cidade; a camera sobe porque a travessa da porta cobria a rua
	clima.raio(1.3, Vector3(0.1, 0.5, 0.8), 1.2); multidao.comecar(); jogador.virar_para(Vector3(-4, 0.2, -30), 1.4); create_tween().tween_property(cam, "position:y", 1.66, 1.2).set_trans(Tween.TRANS_SINE); await get_tree().create_timer(1.6).timeout
	hud.falar("Tem gente na rua… não. Aquilo não é gente.", 3.0); clima.raio(1.1, Vector3(-0.3, 0.5, 0.7), 1.6); await get_tree().create_timer(3.2).timeout
	# a criatura: cada relampago, mais perto
	monstro.visible = true; monstro.ameaca = 0.0; monstro.global_position = Vector3(-3.3, -0.45, -9.5); monstro.rotation.y = PI
	jogador.virar_para(Vector3(-3.2, 1.2, -9.5), 1.0); Jogo.tocar("monstro_cliques", monstro, 4.0, 0.9); await get_tree().create_timer(1.1).timeout
	clima.raio(1.3, Vector3(0.3, 0.6, -0.6), 2.0); $LuzMonstro.visible = true; Jogo.repetir($Coracao, "coracao", -8.0); await get_tree().create_timer(1.0).timeout
	await monstro.andar_ate(Vector3(-2.75, -0.45, -5.6), 1.35); await get_tree().create_timer(0.5).timeout
	clima.raio(0.5, Vector3(0.3, 0.6, 0.6), 2.5); Jogo.tocar("monstro_cliques", monstro, 6.0, 1.0); await get_tree().create_timer(1.6).timeout
	monstro.global_position = Vector3(-2.4, 0.0, -1.75); jogador.virar_para(Vector3(-2.4, 2.05, -2.2), 0.5)
	clima.raio(1.4, Vector3(0.2, 0.5, 0.8), 0.4); await get_tree().create_timer(1.3).timeout
	t = create_tween(); t.tween_property(monstro, "abertura", 1.0, 0.7).set_trans(Tween.TRANS_BACK); t.parallel().tween_property(monstro, "ameaca", 1.0, 0.6); Jogo.tocar("monstro_grito", null, 2.0, 1.0, "Master")
	for i in 22: cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.012; await get_tree().create_timer(0.04).timeout
	await hud.escurecer(1.0, 0.05)
	$Drone.stop(); $Coracao.stop(); clima.alvo_chuva = 0.0; tema.volume_db = -60.0; await get_tree().create_timer(2.6).timeout
	Jogo.repetir(tema, "musica_tema", -9.0); await hud.centro("APOCALIPSE\nINVASÃO ALIENÍGENA", 4.0); await hud.centro("Fim do prólogo", 2.4)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().change_scene_to_file("res://cenas/abertura.tscn")
