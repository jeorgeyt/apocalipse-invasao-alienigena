extends Node
## Autoload: configuracoes, controles, qualidade grafica e som.
signal qualidade_mudou

const NOME_ESTUDIO := ""  ## preencha com o nome da empresa: aparece sob o logo do gato
const ARQ := "user://opcoes.cfg"

var sensibilidade := 1.0
var volume := 0.9
var qualidade := 1  ## 0 leve (celular), 1 media, 2 alta
var toque := false
var _sons := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var movel := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	toque = movel
	qualidade = 0 if movel else 2
	var c := ConfigFile.new()
	if c.load(ARQ) == OK:
		sensibilidade = c.get_value("opcoes", "sensibilidade", sensibilidade)
		volume = c.get_value("opcoes", "volume", volume)
		qualidade = c.get_value("opcoes", "qualidade", qualidade)
	_controles()
	aplicar()

func _controles() -> void:
	var mapa := {
		"frente": [KEY_W, KEY_UP], "tras": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
		"interagir": [KEY_E, KEY_ENTER], "correr": [KEY_SHIFT], "objetivos": [KEY_TAB], "pausa": [KEY_ESCAPE, KEY_P]}
	var botoes := {"interagir": JOY_BUTTON_A, "correr": JOY_BUTTON_LEFT_STICK, "objetivos": JOY_BUTTON_Y, "pausa": JOY_BUTTON_START}
	var eixos := {"frente": [JOY_AXIS_LEFT_Y, -1.0], "tras": [JOY_AXIS_LEFT_Y, 1.0], "esquerda": [JOY_AXIS_LEFT_X, -1.0], "direita": [JOY_AXIS_LEFT_X, 1.0],
		"olhar_cima": [JOY_AXIS_RIGHT_Y, -1.0], "olhar_baixo": [JOY_AXIS_RIGHT_Y, 1.0], "olhar_esq": [JOY_AXIS_RIGHT_X, -1.0], "olhar_dir": [JOY_AXIS_RIGHT_X, 1.0]}
	for a in mapa.keys() + eixos.keys():
		if not InputMap.has_action(a): InputMap.add_action(a, 0.18)
	for a in mapa:
		for k in mapa[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for a in botoes:
		var e := InputEventJoypadButton.new(); e.button_index = botoes[a]; InputMap.action_add_event(a, e)
	for a in eixos:
		var e := InputEventJoypadMotion.new(); e.axis = eixos[a][0]; e.axis_value = eixos[a][1]; InputMap.action_add_event(a, e)

func aplicar() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	var v := get_viewport()
	v.scaling_3d_scale = [0.72, 0.9, 1.0][qualidade]
	# MSAA junto com SSAO/SSIL gera blocos pretos em algumas GPUs AMD (visto na RX 580): so usar no perfil leve
	v.msaa_3d = Viewport.MSAA_2X if qualidade == 0 else Viewport.MSAA_DISABLED
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if qualidade == 0 else Viewport.SCREEN_SPACE_AA_SMAA
	v.positional_shadow_atlas_size = [1024, 2048, 4096][qualidade]
	# sombras suaves: quantas amostras a penumbra usa
	var f: int = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW][qualidade]   # MEDIUM e HIGH derrubam o FPS pela metade na RX 580
	RenderingServer.positional_soft_shadow_filter_set_quality(f); RenderingServer.directional_soft_shadow_filter_set_quality(f)
	qualidade_mudou.emit()

func salvar() -> void:
	var c := ConfigFile.new()
	c.set_value("opcoes", "sensibilidade", sensibilidade); c.set_value("opcoes", "volume", volume); c.set_value("opcoes", "qualidade", qualidade)
	c.save(ARQ)

func som(nome: String) -> AudioStream:
	if not _sons.has(nome): _sons[nome] = load("res://assets/audio/%s.ogg" % nome)
	return _sons[nome]

## Toca um som; com "onde" (Node3D ou Vector3) ele e espacial.
func tocar(nome: String, onde: Variant = null, vol := 0.0, tom := 1.0, bus := "Casa") -> Node:
	var p: Node
	var cena := get_tree().current_scene
	if cena == null: cena = self
	if onde == null: p = AudioStreamPlayer.new()
	else:
		p = AudioStreamPlayer3D.new(); p.unit_size = 4.0; p.max_distance = 60.0
	p.stream = som(nome); p.volume_db = vol; p.pitch_scale = tom; p.bus = bus
	cena.add_child(p)
	if onde is Node3D: p.global_position = onde.global_position
	elif onde is Vector3: p.global_position = onde
	p.finished.connect(p.queue_free); p.play()
	return p

## Prepara um som em repeticao num player que ja existe na cena.
func repetir(p: Node, nome: String, vol := 0.0) -> void:
	var s: AudioStream = som(nome).duplicate(); s.loop = true
	p.stream = s; p.volume_db = vol; p.play()
