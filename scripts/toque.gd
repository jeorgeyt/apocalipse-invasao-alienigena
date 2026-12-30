class_name Toque
extends Control
## Controles para celular/tablet: alavanca que nasce sob o polegar esquerdo, olhar a direita.
const RAIO := 95.0
var jogador: Jogador
var _mov := -1
var _olh := -1
var _ini := Vector2.ZERO
var _pos := Vector2.ZERO
var botao_usar: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	botao_usar = _botao("USAR", Vector2(-230, -260), 150); botao_usar.pressed.connect(func(): jogador.interagir())
	_botao("II", Vector2(-100, 26), 70, true).pressed.connect(func(): get_tree().call_group("hud", "pausar"))
	_botao("?", Vector2(-190, 26), 70, true).pressed.connect(func(): get_tree().call_group("hud", "mostrar_objetivos", 5.0))

func _botao(t: String, p: Vector2, tam: float, topo := false) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = FOCUS_NONE; add_child(b)
	b.set_anchors_preset(PRESET_TOP_RIGHT if topo else PRESET_BOTTOM_RIGHT); b.offset_left = p.x; b.offset_top = p.y; b.offset_right = p.x + tam; b.offset_bottom = p.y + tam
	for e in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new(); s.bg_color = Color(1, 1, 1, 0.28 if e == "pressed" else 0.1); s.border_color = Color(1, 1, 1, 0.4); s.set_border_width_all(2); s.set_corner_radius_all(int(tam / 2)); b.add_theme_stylebox_override(e, s)
	b.add_theme_font_size_override("font_size", int(tam * 0.18) + 6); return b

func _process(_dt: float) -> void:
	visible = Jogo.toque and jogador.livre and not get_tree().paused
	if not visible: _mov = -1; _olh = -1; jogador.toque_mover = Vector2.ZERO
	botao_usar.visible = is_instance_valid(jogador.foco)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and not Jogo.toque: Jogo.toque = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not visible: return
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.x < get_viewport_rect().size.x * 0.42 and _mov < 0: _mov = e.index; _ini = e.position; _pos = e.position
			elif _olh < 0: _olh = e.index
		else:
			if e.index == _mov: _mov = -1; jogador.toque_mover = Vector2.ZERO
			if e.index == _olh: _olh = -1
	elif e is InputEventScreenDrag:
		if e.index == _mov: _pos = e.position; jogador.toque_mover = ((_pos - _ini) / RAIO).limit_length(1.0)
		elif e.index == _olh: jogador.olhar(e.relative * 0.0048 * Jogo.sensibilidade)
	queue_redraw()

func _draw() -> void:
	if _mov < 0: return
	draw_circle(_ini, RAIO, Color(1, 1, 1, 0.07)); draw_arc(_ini, RAIO, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
	draw_circle(_ini + (_pos - _ini).limit_length(RAIO), 38.0, Color(1, 1, 1, 0.3))
