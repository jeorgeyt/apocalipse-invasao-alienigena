extends Node
## Teste automatico: joga o prologo do inicio ao fim.  godot --path . res://ferramentas_godot/teste.tscn [-- rapido]
var cena: Node3D
var j: Jogador
var falhas := 0
var t0 := 0

func ok(c: bool, m: String) -> void:
	if not c: falhas += 1
	print("[%s] %s" % ["ok" if c else "FALHOU", m])

func seg(s: float) -> void: await get_tree().create_timer(s).timeout

## Fica em "de", mira no objeto e aperta USAR; confere se o jogo escolheu o objeto certo.
func usar(cam: String, de: Vector3) -> void:
	var o: Interativo = cena.get_node("Casa/" + cam); var ate := Time.get_ticks_msec() + 4000
	while not j.livre and Time.get_ticks_msec() < ate: await get_tree().process_frame
	j.global_position = de; var a := o.global_transform * o.centro; var v := a - (de + Vector3.UP * Jogador.OLHOS)
	j.mira = Vector2(atan2(-v.x, -v.z), atan2(v.y, Vector2(v.x, v.z).length()))
	for i in 4:   # a camera avanca ao olhar para baixo: remirar a partir dela
		await get_tree().process_frame; v = a - j.camera.global_position; j.mira = Vector2(atan2(-v.x, -v.z), atan2(v.y, Vector2(v.x, v.z).length())); await get_tree().physics_frame
	await get_tree().physics_frame
	var f := j.foco; ok(f == o, "mirar em %s%s" % [cam, "" if f == o else "  (pegou %s)" % (f.name if f else &"nada")])
	if f != o:
		for g in cena.get_node("Casa").find_children("Gaveta*", "Node3D", true, false):
			if g is Gaveta and g.global_position.distance_to(a) < 0.8: print("   ", g.get_path(), " aberta=", g.aberta, " movendo=", g.movendo, " pos=", g.position, " ponto=", g.ponto_perto(j.camera.global_position, -j.camera.global_basis.z), " alvo=", a, " cam=", j.camera.global_position)
	if f == o: j.interagir()
	await seg(0.7)
	if o is Nota: ok(cena.hud.lendo, "nota %s abriu" % cam); await seg(0.3); cena.hud.fechar_nota(); await seg(0.3)

func andar(p: Vector3) -> void:
	var ate := Time.get_ticks_msec() + 6000
	while Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length() > 0.2 and Time.get_ticks_msec() < ate:
		j.mira.x = atan2(-(p.x - j.global_position.x), -(p.z - j.global_position.z)); Input.action_press("frente"); await get_tree().physics_frame
	Input.action_release("frente"); if not j.livre: return
	ok(Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length() < 0.25, "andar ate (%.1f, %.1f), parou em (%.1f, %.1f, %.1f)" % [p.x, p.z, j.global_position.x, j.global_position.y, j.global_position.z])

func _ready() -> void:
	reparent.call_deferred(get_tree().root); await get_tree().process_frame; await get_tree().process_frame
	Engine.time_scale = 3.0; t0 = Time.get_ticks_msec()
	cena = load("res://cenas/prologo.tscn").instantiate(); cena.pular_abertura = "rapido" in OS.get_cmdline_user_args(); get_tree().root.add_child(cena); get_tree().current_scene = cena; j = cena.get_node("Jogador")
	while not j.livre: await get_tree().process_frame
	ok(true, "abertura terminou, jogador livre"); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for p in [Vector3(-0.35, 0, 2.5), Vector3(0.6, 0, 3.0), Vector3(2.0, 0, 2.3), Vector3(3.6, 0, 2.4), Vector3(2.0, 0, 2.3), Vector3(0.7, 0, 3.0), Vector3(0.5, 0, 4.3), Vector3(-0.3, 0, 5.0), Vector3(-0.3, 0, 5.65), Vector3(-1.78, 0, 5.65), Vector3(-1.9, 0, 7.4), Vector3(-1.78, 0, 5.65), Vector3(3.0, 0, 5.65), Vector3(3.1, 0, 7.4), Vector3(3.65, 0, 9.3), Vector3(3.65, 0, 11.6), Vector3(3.65, 0, 9.2), Vector3(3.1, 0, 7.4), Vector3(3.0, 0, 5.65), Vector3(-0.3, 0, 5.65), Vector3(0.4, 0, 4.4), Vector3(-0.35, 0, 2.6), Vector3(-1.6, 0, 0.8), Vector3(-1.6, 0, -1.2), Vector3(1.1, 0, -2.0), Vector3(1.1, 0, -5.2), Vector3(1.1, 0, -2.2), Vector3(-1.6, 0, -1.2), Vector3(-1.6, 0, 0.9)]: await andar(p)
	ok(cena.find_children("*", "LuzArea", true, false).size() == 4, "quatro luzes de area"); await usar("Lembretes", Vector3(-1.5, 0.02, 2.5)); await usar("Gato", Vector3(-2.4, 0.02, 2.55)); await seg(6.5); ok(cena.gato.carinhos == 1 and j.livre, "carinho no gato terminou")
	for g in [["Rack/Gaveta2", Vector3(-3.7, 0.02, 2.4)], ["Rack/Gaveta2/Jornal", Vector3(-3.9, 0.02, 2.4)], ["TV", Vector3(-3.0, 0.02, 2.5)], ["Aparador/Gaveta1", Vector3(1.0, 0.02, 1.3)], ["Aparador/Gaveta1/Recibo", Vector3(1.0, 0.02, 1.1)], ["Aparador/Gaveta2", Vector3(0.45, 0.02, 1.3)], ["Aparador/Gaveta2/CarteirinhaGato", Vector3(0.45, 0.02, 1.1)], ["Foto1", Vector3(0.4, 0.02, 4.3)], ["Foto2", Vector3(0.4, 0.02, 3.9)], ["Bancada/Gaveta1", Vector3(3.4, 0.02, 2.7)], ["Bancada/Gaveta1/Orcamento", Vector3(3.5, 0.02, 2.75)], ["Geladeira/Bilhete", Vector3(3.3, 0.02, 0.5)], ["CriadoMudo/Gaveta1", Vector3(-3.7, 0.02, 6.98)], ["CriadoMudo/Gaveta1/CartaIrma", Vector3(-3.85, 0.02, 6.98)], ["CriadoMudo/Gaveta1", Vector3(-3.5, 0.02, 6.98)], ["CriadoMudo/Gaveta2", Vector3(-3.6, 0.02, 6.98)], ["CriadoMudo/Gaveta2/Noites", Vector3(-3.8, 0.02, 6.98)]]: await usar(g[0], g[1])
	var ate := Time.get_ticks_msec() + 15000
	while not cena.get_node("Casa/GoteiraTeto").pingando and Time.get_ticks_msec() < ate: await get_tree().process_frame
	await usar("PortaVaranda", Vector3(-1.8, 0.02, 1.1)); await seg(1.5); await usar("JanelaQuarto", Vector3(-2.7, 0.02, 9.2)); await seg(1.5); await usar("PortaFundos", Vector3(3.6, 0.02, 8.9)); await seg(1.5)
	await usar("GoteiraPia", Vector3(3.8, 0.02, 2.0)); await seg(1.6); await usar("Balde", Vector3(2.5, 0.02, 8.6)); ok(j.carregando != null, "carregando o balde"); await usar("GoteiraTeto", Vector3(-2.3, 0.02, 5.65)); await seg(1.0)
	ok(cena._feitas.size() == 5 and cena._final, "cinco tarefas feitas, final disparado %s" % [cena._feitas.keys()])
	j.global_position = Vector3(-0.8, 0.02, 2.4); await seg(26.0); ok(not cena.clima.energia, "luz caiu"); j.mira = Vector2(0.2, 0); await andar(Vector3(-0.7, 0, 1.0)); ate = Time.get_ticks_msec() + 5000
	while j.livre and Time.get_ticks_msec() < ate: await get_tree().process_frame
	ok(not j.livre, "revelacao comecou"); ate = Time.get_ticks_msec() + 30000
	var mult := false; var dentro := 0; var longe0 := 0.0; var longe1 := 0.0; var bic := [9.0, -9.0]
	while is_instance_valid(cena) and Time.get_ticks_msec() < ate:
		var u: Multidao = cena.multidao
		if u.ativa:
			var s := 0.0; var n: int = u.multimesh.visible_instance_count
			for i in n: s -= u.pos[i].y / n; dentro += int(not u.livre(u.pos[i], -0.05))
			if not mult: mult = true; longe0 = s
			longe1 = s
		if cena.monstro.visible: var b: float = cena.monstro._musculos.contracao("mus_biceps_supD"); bic = [minf(bic[0], b), maxf(bic[1], b)]
		await get_tree().process_frame
	ok(mult and longe1 < longe0 - 4.0, "multidao avanca (distancia media %.1f -> %.1f m)" % [longe0, longe1]); ok(dentro == 0, "nenhuma criatura dentro das casas (%d)" % dentro)
	ok(bic[1] - bic[0] > 0.1, "biceps da criatura contrai (%.2f a %.2f)" % bic)
	await seg(1.0); ok(not is_instance_valid(cena) and get_tree().current_scene != null and get_tree().current_scene.name == "Abertura", "voltou ao menu no fim")
	print("FIM: %d falhas em %.0f s" % [falhas, (Time.get_ticks_msec() - t0) / 1000.0]); get_tree().quit(falhas)
