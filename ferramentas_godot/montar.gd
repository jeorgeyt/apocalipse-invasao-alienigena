extends Node
## Monta res://cenas/prologo.tscn e abertura.tscn a partir dos modelos.
## ATENCAO: rodar de novo sobrescreve edicoes feitas a mao nessas cenas.
var raiz: Node3D
var casa: Node3D
var rng := RandomNumberGenerator.new()

func add(n: Node, nome: String, pai: Node, p := Vector3.ZERO, ry := 0.0) -> Node:
	n.name = nome; pai.add_child(n, true); n.owner = raiz
	if n is Node3D: n.position = p; n.rotation_degrees.y = ry
	return n

func mod(m: String, pai: Node, p := Vector3.ZERO, ry := 0.0, esc := 1.0, nome := "") -> Node3D:
	var n: Node3D = load("res://assets/modelos/%s.gltf" % m).instantiate()
	add(n, nome if nome != "" else m.to_pascal_case(), pai, p, ry); n.scale = Vector3.ONE * esc; return n

func scr(n: Node, s: String, par := {}) -> Node:
	n.set_script(load("res://scripts/%s.gd" % s))
	for k in par: n.set(k, par[k])
	return n

func inter(nome: String, pai: Node, p: Vector3, ry: float, s: String, par := {}) -> Node3D:
	return scr(add(Node3D.new(), nome, pai, p, ry), s, par)

func som(nome: String, pai: Node, bus: String, tres_d := false) -> Node:
	var n: Node = AudioStreamPlayer3D.new() if tres_d else AudioStreamPlayer.new()
	n.bus = bus; return add(n, nome, pai)

func luz(nome: String, p: Vector3, energia: float, alc: float, cor := Color(1.0, 0.72, 0.42), principal := false) -> void:
	var l := OmniLight3D.new(); l.light_color = cor; l.light_energy = energia; l.omni_range = alc; l.omni_attenuation = 1.1; l.shadow_enabled = principal; l.shadow_bias = 0.04; l.light_size = 0.09; l.light_volumetric_fog_energy = 0.4
	l.add_to_group("luz_casa", true)
	if principal: l.set_meta("principal", true)
	add(l, nome, casa, p)

func folha(pai: Node, i: int, m: String, x: float, lado: float, w: float, h: float, e := 0.05, y := 0.0) -> void:
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.set_meta("lado", lado); add(b, "Folha%d" % i, pai, Vector3(x, y, 0))
	mod(m, b, Vector3.ZERO, 0.0, 1.0, "Modelo").scale.x = lado
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(w, h, e); c.shape = s; add(c, "Col", b, Vector3(lado * w / 2, h / 2, 0))

func gaveta(nome: String, pai: Node, m: String, p: Vector3, w: float, h: float, ry := 0.0) -> Node3D:
	var g := inter(nome, pai, p, ry, "gaveta", {"caixa": Vector3(w / 2 - 0.02, h / 2 - 0.01, 0.03)}); mod(m, g, Vector3.ZERO, 0, 1, "Modelo"); return g

func nota(nome: String, pai: Node, p: Vector3, ry: float, chave: String, acao := "Ler", rx := 0.0, prio := 0.0) -> void:
	var n := inter(nome, pai, p, ry, "nota", {"chave": chave, "acao": acao, "caixa": Vector3(0.09, 0.03, 0.12), "prioridade": prio}); n.rotation_degrees.x = rx; mod("folha_papel", n, Vector3.ZERO, 0, 1, "Modelo")

func altura(x: float, z: float) -> float: return Relevo.altura(x, z)

func area(nome: String, pai: Node, p: Vector3, ry: float, tam: Vector2, n: Vector2i, alc: float, forca: float, cor := Color.WHITE) -> void:
	var l := Node3D.new(); scr(l, "luz_area", {"tamanho": tam, "amostras": n, "alcance": alc, "energia": forca, "cor": cor}); add(l, nome, pai, p, ry)
	l.sombra = nome in ["Luz", "JanelaLuzVaranda"]   # as outras so preenchem: sombra custa caro
	if nome.begins_with("Janela"): l.set_meta("forca", forca); l.add_to_group("luz_janela", true)

func _ready() -> void:
	rng.seed = 7; raiz = Node3D.new(); raiz.name = "Prologo"
	_clima(); _casa(); _cidade(); _atores(); _salvar(raiz, "prologo")
	var a := Control.new(); a.name = "Abertura"; a.set_anchors_preset(Control.PRESET_FULL_RECT); a.set_script(load("res://scripts/abertura.gd"))
	for n in ["Musica", "Chuva"]: var s := AudioStreamPlayer.new(); s.name = n; s.bus = "Musica" if n == "Musica" else "Casa"; a.add_child(s); s.owner = a
	_salvar(a, "abertura"); a.free(); raiz.free(); get_tree().quit()

func _salvar(n: Node, nome: String) -> void:
	var p := PackedScene.new(); var e := p.pack(n); e = ResourceSaver.save(p, "res://cenas/%s.tscn" % nome) if e == OK else e; print("cena ", nome, " -> ", error_string(e))

func _clima() -> void:
	var c := scr(add(Node3D.new(), "Clima", raiz), "clima")
	var e := Environment.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/ceu.gdshader"); sm.set_shader_parameter("ruido", load("res://materiais/ruido.tres"))
	var s := Sky.new(); s.sky_material = sm; s.process_mode = Sky.PROCESS_MODE_REALTIME; s.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.85; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	e.ssao_radius = 0.9; e.ssao_intensity = 2.2; e.ssil_intensity = 1.1; e.fog_enabled = true; e.fog_density = 0.0011; e.fog_sky_affect = 0.12; e.fog_sun_scatter = 0.05; e.fog_aerial_perspective = 0.0
	e.volumetric_fog_density = 0.006; e.volumetric_fog_length = 48.0; e.volumetric_fog_ambient_inject = 0.0; e.volumetric_fog_sky_affect = 0.0; e.adjustment_enabled = true; e.adjustment_saturation = 1.0; e.adjustment_contrast = 1.06
	var w := WorldEnvironment.new(); w.environment = e; add(w, "Mundo", c)
	var l := DirectionalLight3D.new(); l.light_color = Color(1.0, 0.56, 0.27); l.light_energy = 2.6; l.shadow_enabled = true; l.directional_shadow_max_distance = 70.0; l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; l.light_angular_distance = 0.6; l.shadow_blur = 1.3
	add(l, "Sol", c); l.transform = Transform3D().looking_at(Vector3(0.22, -0.14, 1.0))
	var r := DirectionalLight3D.new(); r.light_color = Color(0.66, 0.75, 1.0); r.light_energy = 0.0; r.shadow_enabled = true; r.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; r.directional_shadow_max_distance = 40.0; r.light_angular_distance = 1.2; r.visible = false; r.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add(r, "Clarao", c)
	for q in [["ChuvaFora", "Fora"], ["ChuvaTelhado", "Casa"], ["Vento", "Fora"]]: som(q[0], c, q[1])
	# chuva: quatro volumes em volta da casa (nunca por cima do telhado)
	var gota := QuadMesh.new(); gota.size = Vector2(0.006, 0.5); var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.albedo_color = Color(0.7, 0.77, 0.88, 0.17); gm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; gm.billboard_keep_scale = true; gm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; gm.distance_fade_min_distance = 0.8; gm.distance_fade_max_distance = 4.0; gota.material = gm
	for q in [["Frente", Vector3(0, 9, -12.6), Vector3(17, 0.5, 8.6), 3600], ["Fundos", Vector3(0, 9, 18.2), Vector3(17, 0.5, 6.8), 1700], ["Oeste", Vector3(-12, 9, 3.7), Vector3(6, 0.5, 7.2), 1100], ["Leste", Vector3(12, 9, 3.7), Vector3(6, 0.5, 7.2), 1100]]:
		_part("Chuva" + q[0], c, q[1], q[2], q[3], 0.75, Vector3(0.05, -1, 0.02), 14.5, gota, AABB(Vector3(-22, -13, -13), Vector3(44, 16, 26)))
	var pg := SphereMesh.new(); pg.radius = 0.005; pg.height = 0.04; pg.radial_segments = 6; pg.rings = 3; var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.75, 0.82, 0.9, 0.55); pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.roughness = 0.05; pg.material = pm
	for q in [["BeiralFrente", -3.52], ["BeiralFundos", 11.02]]: _part(q[0], c, Vector3(0, 2.56, q[1]), Vector3(5.6, 0.01, 0.02), 110, 0.78, Vector3.DOWN, 0.4, pg, AABB(Vector3(-6, -4, -1), Vector3(12, 5, 2)), true)
	var rq := QuadMesh.new(); rq.size = Vector2(0.05, 0.03); var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; rm.albedo_color = Color(0.72, 0.8, 0.9, 0.12); rm.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.8); gt.fill_to = Vector2(0.95, 0.8); gt.gradient = Gradient.new(); gt.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]; gt.width = 32; gt.height = 32; rm.albedo_texture = gt; rq.material = rm
	_part("Respingos", c, Vector3(0, -0.42, -8.2), Vector3(12, 0.01, 4.6), 900, 0.16, Vector3.UP, 0.35, rq, AABB(Vector3(-13, -1, -6), Vector3(26, 2, 12)))

func _part(nome: String, pai: Node, p: Vector3, ext: Vector3, n: int, vida: float, dir: Vector3, vel: float, malha: Mesh, aabb: AABB, grav := false) -> void:
	var g := GPUParticles3D.new(); g.amount = n; g.lifetime = vida; g.preprocess = vida; g.emitting = false; g.visibility_aabb = aabb; g.draw_pass_1 = malha; g.fixed_fps = 0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.local_coords = false; g.randomness = 1.0
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = ext; m.direction = dir; m.spread = 1.0; m.initial_velocity_min = vel * 0.9; m.initial_velocity_max = vel * 1.1; m.gravity = Vector3(0, -9.8, 0) if grav else Vector3.ZERO; g.process_material = m
	g.add_to_group("particulas_chuva", true); add(g, nome, pai, p)

func _casa() -> void:
	casa = add(Node3D.new(), "Casa", raiz); mod("casa", casa, Vector3.ZERO, 0, 1, "Estrutura")
	var p := ReflectionProbe.new(); p.size = Vector3(10.2, 3.0, 10.2); p.interior = true; p.box_projection = true; p.ambient_mode = ReflectionProbe.AMBIENT_COLOR; p.ambient_color = Color(0.5, 0.42, 0.36); p.ambient_color_energy = 0.26; p.enable_shadows = false; p.intensity = 0.7; p.blend_distance = 0.3; p.origin_offset = Vector3(-1.5, 0.1, -2.5); add(p, "SondaCasa", casa, Vector3(0, 1.4, 5.0))
	# --- aberturas
	var pv := inter("PortaVaranda", casa, Vector3(-1.8, 0, 0), 0, "porta", {"aberta": true, "angulos": [100.0, -100.0] as Array[float], "nome": "a porta da varanda", "caixa": Vector3(1.15, 1.05, 0.06), "centro": Vector3(0, 1.05, 0), "duracao": 1.2}); pv.add_to_group("externa", true)
	folha(pv, 0, "porta_varanda", -1.195, 1, 1.19, 2.19); folha(pv, 1, "porta_varanda", 1.195, -1, 1.19, 2.19)
	var jq := inter("JanelaQuarto", casa, Vector3(-2.8, 1.0, 10), 0, "porta", {"aberta": true, "angulos": [-105.0, 105.0] as Array[float], "nome": "a janela", "janela": true, "caixa": Vector3(0.78, 0.54, 0.06), "centro": Vector3(0, 0.55, 0), "folga": 0.6, "distancia": 2.2}); jq.add_to_group("externa", true)
	folha(jq, 0, "janela_folha", -0.795, 1, 0.795, 1.09); folha(jq, 1, "janela_folha", 0.795, -1, 0.795, 1.09)
	var pf := inter("PortaFundos", casa, Vector3(3.65, 0, 10), 0, "porta", {"aberta": true, "angulos": [78.0] as Array[float], "nome": "a porta dos fundos", "caixa": Vector3(0.42, 1.0, 0.06), "centro": Vector3(0, 1.0, 0)}); pf.add_to_group("externa", true); folha(pf, 0, "porta_fundos", -0.445, 1, 0.89, 2.09)
	for q in [["PortaQuarto", -1.775, 88.0, true], ["PortaBanheiro", 0.525, -88.0, false], ["PortaServico", 3.025, -88.0, true]]:
		var d := inter(q[0], casa, Vector3(q[1], 0, 6.3), 0, "porta", {"aberta": q[3], "angulos": [q[2] if q[2] < 0 else -q[2]] as Array[float], "nome": "a porta", "caixa": Vector3(0.4, 1.0, 0.06), "centro": Vector3(0, 1.0, 0)}); folha(d, 0, "porta_interna", -0.42, 1, 0.84, 2.09)
	mod("janela_cozinha", casa, Vector3(5, 1.155, 3.0), 90, 1, "JanelaCozinhaLeste"); mod("janela_folha", casa, Vector3(2.405, 1.005, 0), 0, 1, "JanelaCozinhaE"); mod("janela_folha", casa, Vector3(3.2, 1.005, 0), 0, 1, "JanelaCozinhaD"); mod("janela_banheiro", casa, Vector3(0.305, 1.605, 10), 0)
	# --- sala
	mod("tapete", casa, Vector3(-1.8, 0, 1.95)); mod("sofa", casa, Vector3(-1.8, 0, 3.4)); mod("mesa_centro", casa, Vector3(-1.8, 0.014, 1.75)); mod("caneca", casa, Vector3(-2.15, 0.424, 1.68), 40)
	nota("Lembretes", casa, Vector3(-1.62, 0.427, 1.78), 14, "lembretes", "Ler lembretes")
	var rk := add(Node3D.new(), "Rack", casa, Vector3(-4.69, 0, 2.4), -90) as Node3D; mod("rack_tv", rk, Vector3.ZERO, 0, 1, "Movel")
	for k in 3:
		var g := gaveta("Gaveta%d" % (k + 1), rk, "gaveta_rack", Vector3((k - 1) * 0.5667, 0.335, -0.196), 0.5667, 0.27)
		if k == 1: nota("Jornal", g, Vector3(0.05, -0.108, 0.17), 170, "jornal", "Ler recorte de jornal")
		if k == 2: mod("caneca", g, Vector3(0.1, -0.11, 0.14))
	mod("radio", rk, Vector3(-0.68, 0.5, 0.02), 12)
	var tv := inter("TV", casa, Vector3(-4.86, 1.28, 2.4), -90, "tv"); mod("tv", tv, Vector3(0, 0, -0.02), 0, 1, "Modelo"); som("Som", tv, "Casa", true); area("Luz", tv, Vector3(0, 0, -0.06), 0, Vector2(1.15, 0.65), Vector2i(2, 1), 5.5, 2.2, Color(0.55, 0.7, 1.0))
	mod("poltrona", casa, Vector3(-4.15, 0, 0.85), -135); mod("estante", casa, Vector3(-4.76, 0, 4.25), -90); mod("planta_vaso", casa, Vector3(-0.25, 0, 0.45)); mod("cortina", casa, Vector3(-1.8, 2.36, 0.16))
	var cl := add(Node3D.new(), "MesaLateral", casa, Vector3(-0.22, 0, 3.55)) as Node3D; mod("criado_mudo", cl); gaveta("Gaveta1", cl, "gaveta_criado", Vector3(0, 0.4325, -0.176), 0.46, 0.195); gaveta("Gaveta2", cl, "gaveta_criado", Vector3(0, 0.2375, -0.176), 0.46, 0.195); mod("abajur", cl, Vector3(0.02, 0.56, 0.02))
	var ap := add(Node3D.new(), "Aparador", casa, Vector3(0.72, 0, 0.29), 180) as Node3D; mod("aparador", ap, Vector3.ZERO, 0, 1, "Movel"); mod("vaso_flores", ap, Vector3(-0.3, 0.82, 0.02)); var f3 := mod("foto_3", ap, Vector3(0.12, 0.93, 0.03), 180); f3.rotation_degrees.x = 10
	var ga := gaveta("Gaveta1", ap, "gaveta_aparador", Vector3(-0.275, 0.705, -0.166), 0.55, 0.17); nota("Recibo", ga, Vector3(0.05, -0.058, 0.15), 180, "recibo", "Ver recibo de compras")
	ga = gaveta("Gaveta2", ap, "gaveta_aparador", Vector3(0.275, 0.705, -0.166), 0.55, 0.17); nota("CarteirinhaGato", ga, Vector3(-0.04, -0.058, 0.15), 172, "gato", "Ver carteirinha do gato")
	mod("quadro_1", casa, Vector3(-2.7, 1.72, 4.92), 180); mod("quadro_3", casa, Vector3(-4.0, 1.65, 4.92), 180); mod("relogio", casa, Vector3(0.9, 1.95, 4.92), 180)
	for q in [["Foto1", "foto_1", Vector3(1.42, 1.62, 4.35), "Nós três, no alto da serra. Foi a última viagem com os dois."], ["Foto2", "foto_2", Vector3(1.42, 1.58, 3.85), "Meu avô. Ele dizia que dali de cima via luzes que não eram estrelas."]]:
		mod(q[1], inter(q[0], casa, q[2], -90, "interativo", {"acao": "Olhar a foto", "fala": q[3], "caixa": Vector3(0.14, 0.12, 0.02)}), Vector3.ZERO, 0, 1, "Modelo")
	# --- cozinha
	var bc := add(Node3D.new(), "Bancada", casa, Vector3(4.325, 0, 0.9)) as Node3D; mod("bancada", bc, Vector3.ZERO, 0, 1, "Movel"); var gc := gaveta("Gaveta1", bc, "gaveta_cozinha", Vector3(-0.002, 0.7, 2.03), 0.575, 0.24, 90); nota("Orcamento", gc, Vector3(0, -0.09, 0.15), 180, "telhado", "Ler orçamento"); gaveta("Gaveta2", bc, "gaveta_cozinha", Vector3(-0.002, 0.46, 2.03), 0.575, 0.24, 90); gaveta("Gaveta3", bc, "gaveta_cozinha", Vector3(-0.002, 0.22, 2.03), 0.575, 0.24, 90)
	mod("armario_alto", casa, Vector3(4.585, 1.5, 3.12)); mod("fogao", casa, Vector3(4.61, 0, 4.4), 90); mod("mesa_jantar", casa, Vector3(2.75, 0, 3.95)); mod("cadeira", casa, Vector3(2.5, 0, 3.4), 172); mod("cadeira", casa, Vector3(2.95, 0, 4.52), 6, 1, "Cadeira2"); mod("caneca", casa, Vector3(3.0, 0.765, 3.8), 200, 1, "Caneca2")
	var gl := add(Node3D.new(), "Geladeira", casa, Vector3(4.58, 0, 0.42), 90) as Node3D; mod("geladeira", gl, Vector3.ZERO, 0, 1, "Movel"); nota("Bilhete", gl, Vector3(0.08, 1.32, -0.329), 0, "geladeira", "Ler bilhete", -90)
	# --- corredor
	mod("quadro_2", casa, Vector3(-2.2, 1.6, 5.08)); mod("quadro_3", casa, Vector3(2.0, 1.6, 5.08), 0, 1, "Quadro3b")
	var gt := inter("GoteiraTeto", casa, Vector3(-3.5, 0, 5.68), 0, "goteira", {"distancia": 2.7}); var pc := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.42; cy.bottom_radius = 0.43; cy.height = 0.004; cy.radial_segments = 32; var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.05, 0.035, 0.025, 0.6); pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.roughness = 0.02; cy.material = pm; pc.mesh = cy; add(pc, "Poca", gt, Vector3(0, 0.003, 0))
	inter("GoteiraPia", casa, Vector3(4.665, 1.11, 2.01), 0, "goteira", {"tipo": "pia", "altura": 0.4, "caixa": Vector3(0.22, 0.16, 0.16), "folga": 0.7})
	# --- quarto
	mod("cama", casa, Vector3(-4.9, 0, 8.1)); mod("guarda_roupa", casa, Vector3(-0.99, 0, 8.6), 90); mod("cortina_janela", casa, Vector3(-2.8, 2.25, 9.8))
	var cm := add(Node3D.new(), "CriadoMudo", casa, Vector3(-4.7, 0, 6.98), -90) as Node3D; mod("criado_mudo", cm, Vector3.ZERO, 0, 1, "Movel"); mod("abajur", cm, Vector3(-0.1, 0.56, 0.03))
	ga = gaveta("Gaveta1", cm, "gaveta_criado", Vector3(0, 0.4325, -0.176), 0.46, 0.195); nota("CartaIrma", ga, Vector3(0.02, -0.07, 0.15), 185, "irma", "Ler carta"); ga = gaveta("Gaveta2", cm, "gaveta_criado", Vector3(0, 0.2375, -0.176), 0.46, 0.195); nota("Noites", ga, Vector3(-0.03, -0.07, 0.14), 160, "noites", "Ler folha arrancada")
	# --- banheiro e area de servico
	mod("vaso_sanitario", casa, Vector3(1.27, 0, 7.6), 90); mod("pia_banheiro", casa, Vector3(-0.2, 0, 7.5), -90); mod("chuveiro", casa, Vector3(0.52, 0, 9.92))
	mod("maquina_lavar", casa, Vector3(4.58, 0, 7.1), 90); mod("tanque", casa, Vector3(4.6, 0, 8.1), 90); mod("prateleira", casa, Vector3(1.92, 1.25, 8.3), 90)
	var bl := inter("Balde", casa, Vector3(2.15, 0, 9.35), 0, "interativo", {"acao": "Pegar o balde", "caixa": Vector3(0.15, 0.15, 0.15), "centro": Vector3(0, 0.14, 0)}); mod("balde", bl, Vector3.ZERO, 30, 1, "Modelo")
	# --- varanda
	mod("cadeira_balanco", casa, Vector3(-4.1, 0, -1.3), 160); mod("planta_vaso", casa, Vector3(-0.1, 0, -0.45), 60, 1, "PlantaVaranda"); mod("planta_vaso", casa, Vector3(4.4, 0, -0.5), 200, 1.15, "PlantaVaranda2")
	# --- luzes (as janelas sao luzes de area; a cor segue o ceu, ver clima.gd)
	area("JanelaLuzVaranda", casa, Vector3(-1.8, 1.2, 0.24), 180, Vector2(2.2, 1.9), Vector2i(1, 1), 5.5, 1.5); area("JanelaLuzCozinha", casa, Vector3(3.2, 1.55, 0.1), 180, Vector2(1.5, 1.0), Vector2i(2, 1), 4.5, 0.8); area("JanelaLuzQuarto", casa, Vector3(-2.8, 1.55, 9.72), 0, Vector2(1.3, 1.0), Vector2i(2, 1), 4.0, 0.9)
	luz("LuzAbajur", Vector3(-0.2, 0.92, 3.57), 1.5, 5.5, Color(1.0, 0.66, 0.36), true)
	for q in [["Cozinha", Vector3(2.75, 2.75, 2.6), 1.9, 5.5, true], ["Corredor", Vector3(-1.0, 2.75, 5.65), 1.0, 5.0, false], ["Quarto", Vector3(-2.7, 2.75, 7.9), 1.1, 5.0, false], ["Servico", Vector3(3.2, 2.75, 8.2), 1.1, 4.5, false], ["Banheiro", Vector3(0.5, 2.75, 8.0), 0.9, 3.5, false]]:
		mod("luminaria", casa, q[1], 0, 1, "Luminaria" + q[0]); luz("Luz" + q[0], q[1] - Vector3(0, 0.62, 0), q[2], q[3], Color(1.0, 0.76, 0.48), q[4])

func _cidade() -> void:
	var c := add(Node3D.new(), "Cidade", raiz); mod("terreno", c)
	var lista := [["a", -23, -25, 170], ["b", 2.5, -28, 184], ["c", 21, -23, 178], ["a", -37, -30, 166], ["b", 3, -46, 180], ["c", -30, -47, 186], ["a", 21, -42, 176], ["b", -41, -52, 175], ["c", 22, -60, 183], ["a", -2, -64, 180], ["b", -9, -70, 172], ["c", 36, -52, 178], ["a", -38, -72, 182], ["b", 24, -80, 180], ["a", 3, -86, 175], ["c", -14, -92, 185], ["b", 40, -76, 182], ["c", -27, 6, 95], ["b", 28, 4, -92]]
	for i in lista.size(): var q: Array = lista[i]; mod("casa_vizinha_" + q[0], c, Vector3(q[1], altura(q[1], q[2]) + 0.4, q[2]), q[3], 1, "Vizinha%d" % i)
	mod("igreja", c, Vector3(-32, altura(-32, -112) + 1, -112), 170); mod("caixa_dagua", c, Vector3(48, altura(48, -100), -100)); mod("caminhonete", c, Vector3(5.6, -0.45, -6.3), 82)
	for k in 6: mod("poste", c, Vector3(-46 + k * 18, altura(-46 + k * 18, -7.6), -7.75), 0, 1, "Poste%d" % k)
	for k in 5: mod("poste", c, Vector3(13, altura(13, -20 - k * 18), -20 - k * 18), 90, 1, "PosteRua%d" % k)
	for k in 14:
		var x := -14.0 + k * 2.0
		if x > -0.6 and x < 2.4: continue
		mod("cerca", c, Vector3(x, -0.45, -7.4), 0, 1, "Cerca%d" % k)
	for k in 9: mod("cerca", c, Vector3(-14, -0.45, -7.4 + k * 2.0), -90, 1, "CercaO%d" % k); mod("cerca", c, Vector3(14, -0.45, -5.4 + k * 2.0), 90, 1, "CercaL%d" % k)
	var pos := []
	for q in [[-9.5, -4.5, 1.0], [-11, 13, 1.1], [10.5, 14, 0.95], [17, -16, 1.0], [-22, -17, 1.1]]: pos.append(["araucaria", Vector3(q[0], altura(q[0], q[1]), q[1]), q[2]])
	for k in 150:
		var a := rng.randf() * TAU; var d := rng.randf_range(38, 230); var x := cos(a) * d; var z := sin(a) * d
		if z < -14 and z > -100 and absf(x - 2) < 44 and rng.randf() < 0.8: continue
		if absf(x - 9.5) < 6: continue
		pos.append(["araucaria" if rng.randf() < 0.4 else "pinheiro", Vector3(x, altura(x, z) - 0.2, z), rng.randf_range(0.75, 1.35)])
	var porTipo := {}
	for q in pos: porTipo.get_or_add(q[0], []).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * q[2]), q[1]))
	porTipo["arbusto"] = []; porTipo["tufo_capim"] = []
	for k in 34: var x := rng.randf_range(-13, 13); var z: float = [-6.7, 13.5, 0.0][k % 3] + rng.randf_range(-0.5, 0.5); x = x if k % 3 < 2 else signf(x) * rng.randf_range(12.4, 13.4); z = z if k % 3 < 2 else rng.randf_range(-6, 12); if absf(x - 1.1) > 1.7 and Vector2(x - 5.6, z + 6.3).length() > 3.0: porTipo["arbusto"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), Vector3(x, -0.47, z)))
	for k in 1500:
		var x := rng.randf_range(-19, 19); var z := rng.randf_range(-7.6, 16)
		if (absf(x) < 5.5 and z > -3.4 and z < 10.6) or absf(x - 1.1) < 1.1 and z < 0 or Vector2(x - 5.6, z + 6.3).length() < 2.2: continue
		porTipo["tufo_capim"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.5, 1.2), 1) * rng.randf_range(0.6, 1.2)), Vector3(x, -0.46, z)))
	for t in porTipo:
		var i := 0; var ms := []; var cena: Node = load("res://assets/modelos/%s.gltf" % t).instantiate()
		for m in cena.find_children("*", "MeshInstance3D", true, false): ms.append(m.mesh)
		if cena is MeshInstance3D: ms.append(cena.mesh)
		for malha in ms:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha; mm.instance_count = porTipo[t].size()
			var bf := PackedFloat32Array()   # buffer direto: no modo sem tela set_instance_transform nao e gravado
			for x: Transform3D in porTipo[t]:
				for l in 3: bf.append_array([x.basis.x[l], x.basis.y[l], x.basis.z[l], x.origin[l]])
			mm.buffer = bf
			var n := MultiMeshInstance3D.new(); n.multimesh = mm
			if t == "tufo_capim": n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add(n, "%s%d" % [t.to_pascal_case(), i], c); i += 1
		cena.free()
	add(scr(MultiMeshInstance3D.new(), "multidao"), "Multidao", c)
	# limites do quintal
	var b := StaticBody3D.new(); add(b, "Limites", c)
	for q in [[Vector3(0, 1, -7.4), Vector3(30, 4, 0.2)], [Vector3(0, 1, 13), Vector3(30, 4, 0.2)], [Vector3(-13.6, 1, 3), Vector3(0.2, 4, 22)], [Vector3(13.6, 1, 3), Vector3(0.2, 4, 22)]]: var s := BoxShape3D.new(); s.size = q[1]; var k := CollisionShape3D.new(); k.shape = s; add(k, "Limite", b, q[0])

func _atores() -> void:
	var j := CharacterBody3D.new(); scr(j, "jogador"); j.collision_layer = 2; j.collision_mask = 1; j.floor_max_angle = deg_to_rad(50); j.floor_snap_length = 0.3; add(j, "Jogador", raiz, Vector3(-1.2, 0.02, 2.62))
	var cs := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = 0.24; cp.height = 1.72; cs.shape = cp; add(cs, "Colisao", j, Vector3(0, 0.86, 0))
	var cam := Camera3D.new(); cam.fov = 68; cam.near = 0.03; cam.far = 900; cam.current = true; add(cam, "Camera", j, Vector3(0, 1.63, 0)); var ca := CameraAttributesPractical.new(); ca.auto_exposure_enabled = true; ca.auto_exposure_scale = 0.3; ca.auto_exposure_speed = 0.8; ca.auto_exposure_min_sensitivity = 60.0; ca.auto_exposure_max_sensitivity = 300.0; cam.attributes = ca
	scr(mod("jogador", j, Vector3(0, 0, 0.13), 0, 1, "Corpo"), "corpo")
	var g := inter("Gato", casa, Vector3(-2.62, 0.525, 3.12), -55, "gato", {"caixa": Vector3(0.12, 0.12, 0.24), "centro": Vector3(0, 0.13, 0), "distancia": 2.1, "folga": 0.8}); mod("gato", g, Vector3.ZERO, 0, 1, "Modelo"); som("Ronronar", g, "Casa", true)
	scr(mod("monstro", raiz, Vector3(-3.3, -0.45, -9.5), 180, 1, "Monstro"), "monstro")
	var o := Node3D.new(); scr(o, "ovni"); add(o, "Ovni", raiz, Vector3(-63, 120, -225)); mod("ovni", o, Vector3.ZERO, 0, 1, "Malha")
	var f := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 3; cy.bottom_radius = 17; cy.height = 60; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 48; f.mesh = cy; var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/feixe.gdshader"); f.material_override = fm; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add(f, "Feixe", o, Vector3(0, -60, 0))
	var sl := SpotLight3D.new(); sl.spot_range = 90; sl.spot_angle = 26; sl.light_color = Color(1, 0.5, 0.22); add(sl, "Foco", o, Vector3(0, -32, 0)); sl.rotation_degrees.x = -90
	var lm := OmniLight3D.new(); lm.light_color = Color(0.5, 0.6, 0.85); lm.light_energy = 1.1; lm.omni_range = 7.0; lm.visible = false; add(lm, "LuzMonstro", raiz, Vector3(-1.5, 2.2, -4.2))
	add(Marker3D.new(), "AlvoGato", raiz, Vector3(-1.8, 1.5, -3))
	for q in [["Tema", "Musica"], ["Drone", "Master"], ["Coracao", "Master"]]: som(q[0], raiz, q[1])
	var ct := CanvasLayer.new(); ct.layer = 4; add(ct, "CamadaToque", raiz); var h := CanvasLayer.new(); scr(h, "hud"); add(h, "Hud", raiz)
	raiz.set_script(load("res://scripts/diretor.gd"))
