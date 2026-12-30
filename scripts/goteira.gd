class_name Goteira
extends Interativo
## Vazamento. tipo "teto": precisa do balde. tipo "pia": fechar o registro.
signal resolvida
@export_enum("teto", "pia") var tipo := "teto"
@export var altura := 2.7   ## queda ate o chao
var pingando := false
var pronta := false
var _gota: MeshInstance3D
var _y := 0.0
var _v := 0.0
var _espera := 1.0

func _ready() -> void:
	super(); acao = "Colocar o balde" if tipo == "teto" else "Fechar o registro da pia"
	if tipo == "teto": caixa = Vector3(0.35, 0.1, 0.35)
	_gota = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.007; s.height = 0.022; s.radial_segments = 8; s.rings = 4
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.7, 0.8, 0.9, 0.7); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.02; s.material = m
	_gota.mesh = s; _gota.visible = false; add_child(_gota)
	if has_node("Poca"): $Poca.scale = Vector3(0.01, 1, 0.01)

func pode(j: Jogador) -> bool: return super(j) and pingando and not pronta
func texto() -> String:
	if tipo == "teto" and get_tree().get_first_node_in_group("jogador").carregando == null: return "Goteira! Preciso de um balde"
	return acao

func _usar(j: Jogador) -> void:
	if tipo == "teto":
		if j.carregando == null:
			get_tree().call_group("hud", "falar", "Preciso de um balde. Deve ter um na área de serviço."); return
		var b := j.carregando; j.carregando = null; b.reparent(self)
		var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); t.tween_property(b, "position", Vector3.ZERO, 0.5); t.parallel().tween_property(b, "rotation", Vector3.ZERO, 0.5)
		await t.finished; Jogo.tocar("balde", self, -4.0)
	else:
		j.corpo.gesto(global_position, -j.camera.global_basis.z, 1.0); Jogo.tocar("registro", self, -6.0); await get_tree().create_timer(1.3).timeout
		pingando = false; _gota.visible = false
	pronta = true; resolvida.emit()

func _process(dt: float) -> void:
	if not pingando: return
	if has_node("Poca") and not pronta: $Poca.scale = $Poca.scale.move_toward(Vector3.ONE, dt * 0.012)
	if _espera > 0.0:
		_espera -= dt
		if _espera <= 0.0: _y = altura if tipo == "teto" else 0.0; _v = 0.0; _gota.visible = true
		return
	_v += 9.8 * dt; _y -= _v * dt; _gota.position = Vector3(0, _y, 0)
	var fundo := (0.02 if not pronta else 0.06) if tipo == "teto" else -altura
	if _y <= fundo:
		_gota.visible = false; _espera = randf_range(0.5, 0.95) if tipo == "teto" else randf_range(0.35, 0.6)
		if pronta: Jogo.tocar("balde", self, -22.0, randf_range(1.7, 2.0))
		else: Jogo.tocar("goteira%d" % randi_range(1, 3), self, -6.0, randf_range(0.9, 1.1))
