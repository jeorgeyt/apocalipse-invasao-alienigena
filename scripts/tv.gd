class_name Tv
extends Interativo
var ligada := false
var energia := true
var chiado := 0.0:
	set(v): chiado = v; _mat.set_shader_parameter("chiado", v)
var _mat: ShaderMaterial
var _faixa: Label
var _vp: SubViewport

func _ready() -> void:
	super(); caixa = Vector3(0.6, 0.36, 0.05); distancia = 3.2
	_vp = SubViewport.new(); _vp.size = Vector2i(640, 360); _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_vp)
	_estudio()
	var tela: MeshInstance3D = find_child("Tela*", true, false)
	_mat = tela.mesh.surface_get_material(0).duplicate(); _mat.set_shader_parameter("imagem", _vp.get_texture()); tela.set_surface_override_material(0, _mat)
	$Luz.visible = false

func _ret(cor: Color, r: Rect2) -> ColorRect:
	var c := ColorRect.new(); c.color = cor; c.position = r.position; c.size = r.size; _vp.add_child(c); return c

func _rot(txt: String, p: Vector2, t: int, cor := Color.WHITE) -> Label:
	var l := Label.new(); l.text = txt; l.position = p; l.add_theme_font_size_override("font_size", t); l.add_theme_color_override("font_color", cor); _vp.add_child(l); return l

func _estudio() -> void:
	_ret(Color(0.05, 0.09, 0.17), Rect2(0, 0, 640, 360))
	for i in 9: _ret(Color(0.08, 0.15, 0.27).lerp(Color(0.12, 0.2, 0.33), i / 9.0), Rect2(20 + i * 70, 20, 60, 190))
	# imagem de arquivo: serra e um clarao em forma de ovo
	_ret(Color(0.02, 0.025, 0.04), Rect2(330, 40, 280, 180))
	var ovo := Polygon2D.new(); var p := PackedVector2Array()
	for i in 28: var a := i * TAU / 28; p.append(Vector2(sin(a) * (15.0 + 3.0 * cos(a)), -cos(a) * 24.0) + Vector2(480, 105))
	ovo.polygon = p; ovo.color = Color(1, 0.55, 0.22); _vp.add_child(ovo)
	var serra := Polygon2D.new(); serra.polygon = PackedVector2Array([Vector2(330, 220), Vector2(330, 170), Vector2(390, 140), Vector2(440, 165), Vector2(500, 130), Vector2(560, 168), Vector2(610, 150), Vector2(610, 220)]); serra.color = Color(0.07, 0.08, 0.09); _vp.add_child(serra)
	_rot("IMAGEM DE MORADOR", Vector2(338, 44), 13, Color(1, 1, 1, 0.7))
	# apresentador em silhueta
	for q in [[Vector2(165, 130), Vector2(34, 42), Color(0.55, 0.38, 0.29)], [Vector2(165, 108), Vector2(37, 26), Color(0.09, 0.06, 0.05)], [Vector2(165, 245), Vector2(88, 72), Color(0.1, 0.11, 0.15)]]:
		var o := Polygon2D.new(); var v := PackedVector2Array()
		for i in 28: v.append(q[0] + Vector2(cos(i * TAU / 28) * q[1].x, sin(i * TAU / 28) * q[1].y))
		o.polygon = v; o.color = q[2]; _vp.add_child(o)
	_ret(Color(0.62, 0.05, 0.05), Rect2(0, 250, 640, 40)); _rot("PLANTÃO  |  LUZES SOBRE A SERRA", Vector2(16, 253), 24)
	_ret(Color(0.88, 0.88, 0.88), Rect2(0, 290, 640, 34))
	_faixa = _rot("Defesa Civil pede que moradores fechem portas e janelas   •   Sinal de telefone instável em três cidades   •   Frente fria: temporal deve durar a noite toda   •   “Não se aproximem”, diz nota do Exército   •   ", Vector2(640, 293), 20, Color(0.05, 0.05, 0.05))

func pode(j: Jogador) -> bool: return super(j) and energia
func texto() -> String: return "Desligar TV" if ligada else "Ligar TV"
func _usar(_j: Jogador) -> void:
	Jogo.tocar("interruptor", self, -10.0, 1.4); ligar(not ligada)

func ligar(v: bool) -> void:
	ligada = v; _mat.set_shader_parameter("ligada", 1.0 if v else 0.0); $Luz.visible = v
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if v else SubViewport.UPDATE_DISABLED
	if v: Jogo.repetir($Som, "tv_chiado" if chiado > 0.5 else "tv_voz", -12.0)
	else: $Som.stop()

func _process(dt: float) -> void:
	if not ligada: return
	_faixa.position.x -= dt * 95.0
	if _faixa.position.x < -_faixa.size.x: _faixa.position.x = 640.0
	$Luz.light_energy = 0.7 + 0.25 * sin(Time.get_ticks_msec() * 0.004) + randf() * 0.3 * chiado
