extends Node
## Fotografa a abertura e o final em sequencia.  -- pasta [final]
func _ready() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]; reparent.call_deferred(get_tree().root); await get_tree().process_frame; await get_tree().process_frame
	var c: Node3D = load("res://cenas/prologo.tscn").instantiate(); c.pular_abertura = "final" in OS.get_cmdline_user_args(); get_tree().root.add_child(c); get_tree().current_scene = c; Engine.time_scale = 1.6; var n := 0; var fim := false
	while is_instance_valid(c) and get_tree().current_scene == c and n < 60:
		await get_tree().create_timer(1.6 if not fim else 1.7).timeout; await RenderingServer.frame_post_draw
		if not is_instance_valid(c): break
		if c.jogador.livre and not fim:
			fim = true; for p in [c.porta_varanda, c.get_node("Casa/JanelaQuarto"), c.get_node("Casa/PortaFundos")]: p._por(0.0); p.aberta = false
			c.clima.tempestade = 0.95; c.clima.chuva = 0.9; c.clima.alvo_tempestade = 1.0; c.clima.alvo_chuva = 1.0; c.clima.apagar_casa(); c.jogador.global_position = Vector3(-1.2, 0.02, 1.2); c._final = true; c.gato.alerta = 1.0; Jogo.repetir(c.tema, "musica_tensao", -12.0); await get_tree().create_timer(1.0).timeout; c._revelacao()
		var i := get_viewport().get_texture().get_image(); i.resize(640, 360); i.save_jpg("%s/q%02d.jpg" % [pasta, n], 0.88); n += 1
	print("quadros ", n); get_tree().quit()
