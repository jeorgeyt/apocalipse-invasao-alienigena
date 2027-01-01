extends Node
## Tira fotos do prologo para conferencia.
## godot --path . res://ferramentas_godot/fotos.tscn -- pasta nome:x,y,z:giro:inclinacao:tempestade:chuva[:extra] ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var cena: Node3D = load("res://cenas/prologo.tscn").instantiate(); cena.pular_abertura = true
	get_tree().root.add_child.call_deferred(cena); await cena.ready; get_tree().current_scene = cena
	var j: Jogador = cena.get_node("Jogador"); var c: Clima = cena.get_node("Clima"); c.relampagos = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for q in a.slice(1):
		if q.begins_with("ICONE"):   # icone e capa do menu
			var vp := SubViewport.new(); vp.size = Vector2i(512, 512); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var fu := ColorRect.new(); fu.color = Color(0.03, 0.032, 0.04); fu.size = Vector2(512, 512); vp.add_child(fu)
			var lg := LogoGato.new(); lg.size = Vector2(440, 440); lg.position = Vector2(36, 36); lg.brilho = 1.0; vp.add_child(lg); await get_tree().create_timer(0.3).timeout; vp.get_texture().get_image().save_png("res://assets/icone.png"); continue
		if q.begins_with("MENU"):
			var ab: Control = load("res://cenas/abertura.tscn").instantiate(); ab.set_script(load("res://scripts/abertura.gd")); ab.ja_viu = true; var cl := CanvasLayer.new(); cl.layer = 20; add_child(cl); cl.add_child(ab); await get_tree().create_timer(1.6).timeout; await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], "MENU"], 0.9); cl.queue_free(); continue
		var p := q.split(":"); var v := p[1].split(","); var ex := p[6] if p.size() > 6 else ""
		j.livre = false; j.global_position = Vector3(float(v[0]), float(v[1]), float(v[2])); j.velocity = Vector3.ZERO; j.mira = Vector2(deg_to_rad(float(p[2])), deg_to_rad(float(p[3]))); j.livre = true
		c.tempestade = float(p[4]); c.alvo_tempestade = c.tempestade; c.chuva = float(p[5]); c.alvo_chuva = c.chuva
		if "-ssr" in ex: c.ambiente.ssr_enabled = false
		if "-ssil" in ex: c.ambiente.ssil_enabled = false
		if "-ssao" in ex: c.ambiente.ssao_enabled = false
		if "-vol" in ex: c.ambiente.volumetric_fog_enabled = false
		if "-chao" in ex: cena.get_node("Cidade/Terreno").visible = false
		if "-mato" in ex:
			for m in cena.get_node("Cidade").get_children(): if m is MultiMeshInstance3D: m.visible = false
		if "+ao" in ex: c.ambiente.ssao_enabled = true
		if "+il" in ex: c.ambiente.ssil_enabled = true
		if "+ssr" in ex: c.ambiente.ssr_enabled = true
		for l in cena.find_children("*", "LuzArea", true, false): l.visible = not "-area" in ex
		if "+filtro" in ex: RenderingServer.positional_soft_shadow_filter_set_quality(4); RenderingServer.directional_soft_shadow_filter_set_quality(4)
		if "-sol" in ex: c.sol.shadow_enabled = false
		if "near" in ex: j.camera.near = 0.06
		if "far" in ex: j.camera.far = 400.0
		if "expo" in ex: j.camera.attributes = null
		if "msaa" in ex: get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		if "fecha" in ex:
			for x in ["PortaVaranda", "JanelaQuarto", "PortaFundos"]: cena.get_node("Casa/" + x)._por(0.0)
		if "gavetas" in ex:
			for g in cena.find_children("Gaveta*", "Node3D", true, false):
				if g is Gaveta and not g.aberta: g._usar(j)
		cena.hud.visible = not "semhud" in ex
		if "nota" in ex: cena.hud.abrir_nota(["recibo", "lembretes"][int("nota2" in ex)])
		Jogo.toque = "toque" in ex
		if "tv" in ex: cena.tv.ligar(true)
		if "apaga" in ex: c.apagar_casa()
		if "ovni" in ex: cena.ovni.visible = true; cena.ovni.global_position = Vector3(-63, 24, -225); cena.ovni.feixe = 1.0; c.nevoa = 0.45
		if "monstro" in ex: cena.monstro.visible = true; cena.monstro.global_position = Vector3(-2.4, -0.45, -5.6); cena.get_node("LuzMonstro").visible = true
		if "perto" in ex: cena.monstro.global_position = Vector3(-2.4, 0.0, -1.75); cena.monstro.abertura = 1.0; cena.monstro.ameaca = 1.0
		if "multidao" in ex: cena.multidao.comecar(); await get_tree().create_timer(8.0).timeout
		if "raio" in ex: c.set_process(true); c.create_tween().tween_property(c, "_raio", 1.2, 0.2).set_delay(1.0)
		if "serie" in ex:
			await get_tree().create_timer(1.0).timeout; cena.gato._usar(j)
			for k in 12:
				await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(640, 360); im.save_jpg("%s/c%02d.jpg" % [a[0], k], 0.9)
			continue
		if ex.begins_with("gato"): cena.gato._usar(j); await get_tree().create_timer(1.4).timeout
		if "deitado" in ex: j.livre = false; cena._pose_deitado(); if "vegato" in ex: cena._olhe(Vector3(-2.62, 0.7, 3.1))
		await get_tree().create_timer(1.6 if "deitado" not in ex else 1.0).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], p[0]], 0.9)
		print("foto ", p[0], "  fps ", Engine.get_frames_per_second(), "  desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if "nota" in ex: cena.hud.fechar_nota(); await get_tree().create_timer(0.3).timeout
		if "capa" in ex: get_viewport().get_texture().get_image().save_jpg("res://assets/capa.jpg", 0.9)
		if "raio" in ex: c._raio = 0.0
		if "deitado" in ex: cena._comecar()
	get_tree().quit()
