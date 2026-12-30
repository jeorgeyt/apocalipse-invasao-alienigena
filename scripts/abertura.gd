extends Control
## Logo do estudio (gato) e menu principal.
static var ja_viu := false
var _menu: Control

func _ready() -> void:
	theme = Estilo.tema(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var f := ColorRect.new(); f.color = Color(0.012, 0.013, 0.016); f.set_anchors_preset(PRESET_FULL_RECT); add_child(f)
	if not ja_viu: await _logo()
	ja_viu = true; _montar()

func _logo() -> void:
	var g := LogoGato.new(); add_child(g); g.anchor_left = 0.5; g.anchor_right = 0.5; g.anchor_top = 0.45; g.anchor_bottom = 0.45; g.offset_left = -150; g.offset_right = 150; g.offset_top = -150; g.offset_bottom = 150; g.modulate.a = 0.0
	var l := Label.new(); l.text = Jogo.NOME_ESTUDIO; add_child(l); l.set_anchors_preset(PRESET_CENTER); l.offset_left = -400; l.offset_right = 400; l.offset_top = 150; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.modulate.a = 0.0
	await get_tree().create_timer(0.4).timeout; Jogo.tocar("miado2", null, -14.0, 0.85, "Master")
	var t := create_tween(); t.tween_property(g, "modulate:a", 1.0, 0.8); t.parallel().tween_property(l, "modulate:a", 0.8, 1.0); t.tween_property(g, "brilho", 1.0, 0.7); t.tween_interval(0.7); t.tween_property(g, "modulate:a", 0.0, 0.6); t.parallel().tween_property(l, "modulate:a", 0.0, 0.6)
	await t.finished; g.queue_free(); l.queue_free()

func _montar() -> void:
	Jogo.repetir($Musica, "musica_tema", -7.0); Jogo.repetir($Chuva, "chuva_telhado", -20.0)
	var img := TextureRect.new(); img.set_anchors_preset(PRESET_FULL_RECT); img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; add_child(img)
	if ResourceLoader.exists("res://assets/capa.jpg"): img.texture = load("res://assets/capa.jpg")
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); gt.gradient = Gradient.new(); gt.gradient.colors = [Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.0)]; g.texture = gt; g.set_anchors_preset(PRESET_FULL_RECT); g.anchor_right = 0.72; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(g)
	_menu = VBoxContainer.new(); add_child(_menu); _menu.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); _menu.offset_left = 110; _menu.offset_right = 900; _menu.alignment = BoxContainer.ALIGNMENT_CENTER; _menu.add_theme_constant_override("separation", 6)
	for q in [["APOCALIPSE", 92, Color(0.94, 0.91, 0.86)], ["INVASÃO ALIENÍGENA", 33, Color(1, 0.52, 0.24)], ["Prólogo", 21, Color(1, 1, 1, 0.55)]]:
		var l := Label.new(); l.text = q[0]; l.add_theme_font_size_override("font_size", q[1]); l.add_theme_color_override("font_color", q[2]); _menu.add_child(l)
	var e := Control.new(); e.custom_minimum_size.y = 46; _menu.add_child(e)
	var op := Opcoes.new(); op.visible = false
	for q in [["Jogar", _jogar], ["Opções", func(): op.visible = not op.visible], ["Sair", get_tree().quit]]:
		if q[0] == "Sair" and (OS.has_feature("web") or OS.has_feature("ios")): continue
		var b := Button.new(); b.text = q[0]; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = 330; b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.pressed.connect(q[1]); _menu.add_child(b)
		if q[0] == "Jogar": b.grab_focus()
	_menu.add_child(op); modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 1.2)

func _jogar() -> void:
	var t := create_tween(); t.tween_property(self, "modulate:a", 0.0, 0.8); t.parallel().tween_property($Musica, "volume_db", -50.0, 0.8); await t.finished
	get_tree().change_scene_to_file("res://cenas/prologo.tscn")
