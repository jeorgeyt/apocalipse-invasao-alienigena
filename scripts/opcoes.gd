class_name Opcoes
extends VBoxContainer
## Painel de opcoes usado no menu e na pausa.
func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_barra("Sensibilidade", 0.3, 2.5, Jogo.sensibilidade, func(v): Jogo.sensibilidade = v)
	_barra("Volume", 0.0, 1.0, Jogo.volume, func(v): Jogo.volume = v; AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001))))
	var h := _linha("Gráficos"); var o := OptionButton.new(); o.custom_minimum_size.x = 260
	for n in ["Leve (celular)", "Médio", "Alto"]: o.add_item(n)
	o.selected = Jogo.qualidade; o.item_selected.connect(func(i): Jogo.qualidade = i; Jogo.aplicar(); Jogo.salvar()); h.add_child(o)

func _linha(n: String) -> HBoxContainer:
	var h := HBoxContainer.new(); var l := Label.new(); l.text = n; l.custom_minimum_size.x = 190; l.add_theme_font_size_override("font_size", 21); h.add_child(l); add_child(h); return h

func _barra(n: String, a: float, b: float, v: float, f: Callable) -> void:
	var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = 0.01; s.value = v; s.custom_minimum_size = Vector2(260, 34)
	s.value_changed.connect(f); s.drag_ended.connect(func(_x): Jogo.salvar()); _linha(n).add_child(s)
