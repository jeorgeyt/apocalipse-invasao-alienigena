class_name Hud
extends CanvasLayer
## Interface: aviso de interacao, legendas, objetivos, leitura de notas, pausa e efeitos de tela.
signal nota_fechada

var jogador: Jogador
var objetivos: Array = []   ## [{id, texto, feito}]
var lendo := false
var _fila: Array = []
var _falando := false
var _raiz: Control
var _aviso: Label
var _ponto: Panel
var _legenda: Label
var _lista: VBoxContainer
var _tempo_lista := 0.0
var _nota: Control
var _pausa: Control
var _filme: ColorRect
var _preto: ColorRect
var _centro: Label
var _logo: LogoGato

func _ready() -> void:
	add_to_group("hud"); process_mode = Node.PROCESS_MODE_ALWAYS; layer = 5
	_raiz = Control.new(); _raiz.set_anchors_preset(Control.PRESET_FULL_RECT); _raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE; _raiz.theme = Estilo.tema(); add_child(_raiz)
	_filme = _cheio(Color.WHITE); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/filme.gdshader"); _filme.material = m
	_ponto = Panel.new(); _raiz.add_child(_ponto); var s := StyleBoxFlat.new(); s.bg_color = Color(1, 1, 1, 0.55); s.set_corner_radius_all(4); _ponto.add_theme_stylebox_override("panel", s); _ancora(_ponto, 0.5, 0.5, Vector2(-2.5, -2.5), Vector2(5, 5)); _ponto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso = _rotulo(23, 0.5, 0.62); _legenda = _rotulo(27, 0.5, 0.86); _centro = _rotulo(30, 0.5, 0.5)
	_lista = VBoxContainer.new(); _raiz.add_child(_lista); _lista.position = Vector2(48, 40); _lista.add_theme_constant_override("separation", 7); _lista.modulate.a = 0.0; _lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo = LogoGato.new(); _raiz.add_child(_logo); _ancora(_logo, 0.5, 0.42, Vector2(-120, -120), Vector2(240, 240)); _logo.modulate.a = 0.0; _logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preto = _cheio(Color.BLACK); _preto.modulate.a = 0.0; _raiz.move_child(_centro, -1)

func _cheio(c: Color) -> ColorRect:
	var r := ColorRect.new(); r.color = c; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; _raiz.add_child(r); return r

func _ancora(c: Control, ax: float, ay: float, p: Vector2, t: Vector2) -> void:
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = p.x; c.offset_top = p.y; c.offset_right = p.x + t.x; c.offset_bottom = p.y + t.y

func _rotulo(t: int, ax: float, ay: float) -> Label:
	var l := Label.new(); _raiz.add_child(l); _ancora(l, ax, ay, Vector2(-600, -60), Vector2(1200, 120)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", t); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85)); l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_constant_override("shadow_outline_size", 7); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

func palpebras(v: float) -> void: (_filme.material as ShaderMaterial).set_shader_parameter("palpebras", v)
func escurecer(v: float, tempo: float) -> void:
	var t := create_tween(); t.tween_property(_preto, "modulate:a", v, tempo); await t.finished
func centro(txt: String, dur: float) -> void:
	_centro.text = txt; _centro.modulate.a = 0.0; var t := create_tween(); t.tween_property(_centro, "modulate:a", 1.0, 0.9); t.tween_interval(dur); t.tween_property(_centro, "modulate:a", 0.0, 0.9); await t.finished
func mostrar_logo() -> void:
	var t := create_tween(); t.tween_property(_logo, "modulate:a", 0.9, 0.8); t.parallel().tween_property(_logo, "brilho", 1.0, 1.4); t.tween_interval(1.6); t.tween_property(_logo, "modulate:a", 0.0, 1.0)

func falar(txt: String, dur := -1.0) -> void:
	if _fila.size() > 0 and _fila[-1][0] == txt: return
	_fila.append([txt, dur if dur > 0.0 else 1.6 + txt.length() * 0.052])
	if _falando: return
	_falando = true
	while _fila.size() > 0:
		var f: Array = _fila[0]; _legenda.text = f[0]; _legenda.modulate.a = 0.0
		var t := create_tween(); t.tween_property(_legenda, "modulate:a", 1.0, 0.2); t.tween_interval(f[1]); t.tween_property(_legenda, "modulate:a", 0.0, 0.3)
		await t.finished
		_fila.pop_front()
	_falando = false
func calar() -> void: _fila.resize(mini(_fila.size(), 1))

func definir_objetivos(l: Array) -> void: objetivos = l; _refazer(); mostrar_objetivos(8.0)
func concluir(id: String, txt := "") -> void:
	for o in objetivos:
		if o.id == id:
			if txt != "": o.texto = txt
			else: o.feito = true
	_refazer(); mostrar_objetivos(4.5)
func mostrar_objetivos(t := 5.0) -> void: _tempo_lista = maxf(_tempo_lista, t)
func _refazer() -> void:
	for f in _lista.get_children(): f.queue_free()
	for o in objetivos:
		var l := Label.new(); l.text = ("✓  " if o.feito else "—  ") + o.texto; l.add_theme_font_size_override("font_size", 22); l.modulate.a = 0.45 if o.feito else 1.0
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("shadow_outline_size", 6); _lista.add_child(l)

func _process(dt: float) -> void:
	_tempo_lista -= dt
	if Input.is_action_pressed("objetivos"): _tempo_lista = maxf(_tempo_lista, 0.3)
	_lista.modulate.a = move_toward(_lista.modulate.a, 1.0 if _tempo_lista > 0.0 else 0.0, dt * 2.5)
	var l := jogador != null and jogador.livre and not lendo
	_ponto.visible = l
	if l and is_instance_valid(jogador.foco):
		_aviso.text = jogador.foco.texto() if Jogo.toque else "[ %s ]   %s" % ["A" if Input.get_connected_joypads().size() > 0 else "E", jogador.foco.texto()]; _ponto.scale = Vector2(1.7, 1.7)
	else: _aviso.text = ""; _ponto.scale = Vector2.ONE

func _input(e: InputEvent) -> void:
	if lendo and ((e.is_action_pressed("interagir") or e.is_action_pressed("pausa")) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)):
		get_viewport().set_input_as_handled(); fechar_nota()
	elif e.is_action_pressed("pausa") and not lendo: get_viewport().set_input_as_handled(); pausar()

func abrir_nota(chave: String) -> void:
	if lendo: return
	var d: Dictionary = Textos.NOTAS[chave]; jogador.soltar_controle(); var rot := jogador.mira
	_nota = Control.new(); _nota.set_anchors_preset(Control.PRESET_FULL_RECT); _nota.mouse_filter = Control.MOUSE_FILTER_IGNORE; _raiz.add_child(_nota)
	var v := ColorRect.new(); v.color = Color(0, 0, 0, 0.6); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; _nota.add_child(v)
	var tam := Vector2(430, 790) if d.tipo == "recibo" else Vector2(640, 780)
	var p := TextureRect.new(); p.texture = load("res://assets/texturas/papel_cor.jpg"); p.stretch_mode = TextureRect.STRETCH_SCALE; p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _nota.add_child(p); _ancora(p, 0.5, 0.48, -tam / 2, tam); p.pivot_offset = tam / 2; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if d.tipo == "recibo": p.modulate = Color(1.12, 1.12, 1.1)
	var c := VBoxContainer.new(); p.add_child(c); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.offset_left = 46; c.offset_right = -46; c.offset_top = 44; c.offset_bottom = -30; c.add_theme_constant_override("separation", 18)
	var fonte: Font = {"mao": Estilo.manuscrita(), "recibo": Estilo.mono(), "impresso": Estilo.serifa()}[d.tipo]; var t: int = {"mao": 25, "recibo": 17, "impresso": 22}[d.tipo]
	for q in [[d.titulo, int(t * 1.3)], [d.texto, t]]:
		var l := Label.new(); l.text = q[0]; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_override("font", fonte); l.add_theme_font_size_override("font_size", q[1]); l.add_theme_color_override("font_color", Color(0.08, 0.1, 0.24) if d.tipo == "mao" else Color(0.1, 0.09, 0.08)); c.add_child(l)
		if d.tipo == "recibo" and q[1] != t: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dica := Label.new(); dica.text = "Toque para guardar" if Jogo.toque else "[ E ]   Guardar"; _nota.add_child(dica); _ancora(dica, 0.5, 0.97, Vector2(-200, -22), Vector2(400, 30)); dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; dica.add_theme_font_size_override("font_size", 19)
	_nota.modulate.a = 0.0; p.rotation = -0.07; p.scale = Vector2(0.92, 0.92)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_property(_nota, "modulate:a", 1.0, 0.25); tw.tween_property(p, "rotation", randf_range(-0.02, 0.02), 0.4); tw.tween_property(p, "scale", Vector2.ONE, 0.4)
	await tw.finished
	lendo = true; await nota_fechada
	jogador.retomar_controle(); jogador.mira = rot

func fechar_nota() -> void:
	if not lendo: return
	lendo = false; var n := _nota; Jogo.tocar("papel", null, -14.0, 0.9)
	var t := create_tween(); t.tween_property(n, "modulate:a", 0.0, 0.18); t.tween_callback(n.queue_free); nota_fechada.emit()

func pausar() -> void:
	if _pausa: _pausa.queue_free(); _pausa = null; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Jogo.toque else Input.MOUSE_MODE_CAPTURED; return
	get_tree().paused = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pausa = Control.new(); _pausa.set_anchors_preset(Control.PRESET_FULL_RECT); _raiz.add_child(_pausa); var v := ColorRect.new(); v.color = Color(0, 0, 0, 0.72); v.set_anchors_preset(Control.PRESET_FULL_RECT); _pausa.add_child(v)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); _pausa.add_child(cc); var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 18); cc.add_child(c)
	var l := Label.new(); l.text = "PAUSA"; l.add_theme_font_size_override("font_size", 40); c.add_child(l); c.add_child(Opcoes.new())
	for q in [["Continuar", pausar], ["Voltar ao menu", func(): get_tree().paused = false; get_tree().change_scene_to_file("res://cenas/abertura.tscn")]]:
		var b := Button.new(); b.text = q[0]; b.pressed.connect(q[1]); c.add_child(b)
	c.get_child(2).grab_focus()
