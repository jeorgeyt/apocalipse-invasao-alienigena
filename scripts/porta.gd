class_name Porta
extends Interativo
## Porta ou janela com uma ou mais folhas (filhos AnimatableBody3D chamados Folha*).
signal mudou(aberta: bool)

@export var aberta := false
@export var angulos: Array[float] = [90.0]
@export var nome := "porta"
@export var janela := false
@export var trancada_msg := ""
@export var duracao := 0.95
var movendo := false
var folhas: Array[Node3D] = []

func _ready() -> void:
	super()
	for f in get_children():
		if f.name.begins_with("Folha"): folhas.append(f)
	_por(1.0 if aberta else 0.0)

func _por(q: float) -> void:
	for i in folhas.size(): folhas[i].rotation.y = deg_to_rad(angulos[i]) * q

func pode(j: Jogador) -> bool: return super(j) and not movendo
func texto() -> String: return ("Fechar " if aberta else "Abrir ") + nome

func ponto_perto(o: Vector3, d: Vector3) -> Vector3:
	# mira no vao ou na folha aberta, o que estiver mais perto do olhar
	var m := super(o, d); var a := d.angle_to(m - o)
	for f in folhas:
		var p := f.global_transform * Vector3(caixa.x / folhas.size() * 1.6 * signf(f.get_meta("lado", 1.0)), clampf((f.global_transform.affine_inverse() * (o + d)).y, 0.2, caixa.y * 1.8), 0)
		if d.angle_to(p - o) < a: a = d.angle_to(p - o); m = p
	return m

func _usar(j: Jogador) -> void:
	if trancada_msg != "" and not aberta:
		get_tree().call_group("hud", "falar", trancada_msg); return
	var l := to_local(j.global_position)
	if absf(l.z) < 0.42 and absf(l.x - centro.x) < caixa.x and not janela:
		get_tree().call_group("hud", "falar", "Preciso sair do caminho primeiro."); return
	j.corpo.gesto(ponto_perto(j.camera.global_position, -j.camera.global_basis.z), -j.camera.global_basis.z)
	alternar()

func alternar() -> void:
	movendo = true
	var abrir := not aberta
	if abrir: aberta = true
	for f in folhas:
		if f is AnimatableBody3D: f.collision_layer = 0
	Jogo.tocar("janela" if janela else ("porta_abre" if abrir else "porta_fecha"), global_transform * centro, -4.0, randf_range(0.95, 1.05))
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(_por, 0.0 if abrir else 1.0, 1.0 if abrir else 0.0, duracao if not janela else 0.7)
	await t.finished
	for f in folhas:
		if f is AnimatableBody3D: f.collision_layer = 1
	aberta = abrir; movendo = false; mudou.emit(aberta)
