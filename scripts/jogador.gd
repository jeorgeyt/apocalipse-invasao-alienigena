class_name Jogador
extends CharacterBody3D
## Primeira pessoa: teclado+mouse, controle e toque.

const ANDAR := 1.75
const CORRER := 2.9
const OLHOS := 1.63

var livre := false          ## false = cena roteirizada
var mira := Vector2.ZERO    ## x = giro, y = inclinacao
var toque_mover := Vector2.ZERO
var foco: Interativo
var carregando: Node3D
var superficie := "madeira"
var _pe := 0
var _balanco := 0.0
var _t := 0.0

@onready var camera: Camera3D = $Camera
@onready var corpo: Corpo = $Corpo

func _ready() -> void:
	add_to_group("jogador")
	mira.x = rotation.y

func olhar(delta: Vector2) -> void:
	mira.x = wrapf(mira.x - delta.x, -PI, PI)
	mira.y = clampf(mira.y - delta.y, -1.4, 1.35)

func _unhandled_input(e: InputEvent) -> void:
	if not livre: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		olhar(e.relative * 0.0021 * Jogo.sensibilidade)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		interagir()
	elif e.is_action_pressed("interagir"): interagir()

func interagir() -> void:
	if livre and is_instance_valid(foco): foco.usar(self)

func _physics_process(dt: float) -> void:
	if not livre: return
	var j := Input.get_vector("olhar_esq", "olhar_dir", "olhar_cima", "olhar_baixo")
	olhar(j * j.length() * 2.6 * dt * Jogo.sensibilidade)
	rotation.y = mira.x
	var m := Input.get_vector("esquerda", "direita", "frente", "tras") + toque_mover
	m = m.limit_length(1.0)
	var vmax := CORRER if Input.is_action_pressed("correr") or toque_mover.length() > 0.98 else ANDAR
	var alvo := basis * Vector3(m.x, 0, m.y) * vmax * (0.8 if m.y > 0.1 else 1.0)
	velocity.x = move_toward(velocity.x, alvo.x, dt * 9.0); velocity.z = move_toward(velocity.z, alvo.z, dt * 9.0)
	velocity.y = -2.0 if is_on_floor() else velocity.y - 9.8 * dt
	move_and_slide()
	_passos(dt)
	_procurar()

func _passos(dt: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	if v > 0.15:
		corpo.fase = fposmod(corpo.fase + dt * v / (0.55 + v * 0.36) * 0.62, 1.0)
	var p := int(corpo.fase * 2.0)
	if p != _pe:
		_pe = p
		if v > 0.4:
			superficie = _chao()
			Jogo.tocar("passo_%s%d" % [superficie, randi_range(1, 4)], global_position, -13.0 + v * 2.5, randf_range(0.92, 1.08))

func _chao() -> String:
	var p := global_position
	if p.y < -0.12: return "lama"
	if p.z < 0.0 or (p.x > 1.5 and p.z < 5.0) or (p.x > -0.6 and p.z > 6.3): return "piso"
	return "madeira"

func _process(dt: float) -> void:
	_t += dt
	if not livre: return
	var local := basis.inverse() * velocity
	corpo.velocidade = local; corpo.olhar = mira.y
	_balanco = move_toward(_balanco, clampf(Vector2(local.x, local.z).length() / 2.0, 0, 1), dt * 3.0)
	var f := corpo.fase * TAU
	# ao olhar para baixo a cabeca avanca um pouco, como um pescoco de verdade
	var baixo := clampf(-mira.y, 0.0, 1.4)
	camera.position = Vector3(sin(f) * 0.012 * _balanco, OLHOS + cos(f * 2.0) * 0.016 * _balanco + sin(_t * 1.5) * 0.003 - baixo * 0.035, -sin(baixo) * 0.1)
	camera.rotation = Vector3(mira.y, 0, -sin(f) * 0.0035 * _balanco)

func _procurar() -> void:
	var o := camera.global_position; var d := -camera.global_basis.z; var melhor: Interativo = null; var nota := 0.38
	for i: Interativo in get_tree().get_nodes_in_group("interativo"):
		if not i.pode(self): continue
		var q := i.ponto_perto(o, d); var v := q - o; var dist := v.length()
		if dist > i.distancia: continue
		var a := d.angle_to(v) + dist * 0.02 - i.prioridade   # empate: vence o mais proximo
		if a < nota:
			var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, q, 1))
			if r and r.position.distance_to(q) > i.folga: continue
			nota = a; melhor = i
	foco = melhor

func pegar(n: Node3D) -> void:
	carregando = n
	n.reparent(self); n.position = Vector3(0.3, 0.62, -0.28); n.rotation = Vector3.ZERO

## Cena roteirizada: leva a camera (global) ate a transformacao dada.
func soltar_controle() -> void:
	livre = false; velocity = Vector3.ZERO; corpo.velocidade = Vector3.ZERO; foco = null

func retomar_controle() -> void:
	mira.x = rotation.y; mira.y = 0.0; livre = true

func virar_para(p: Vector3, tempo: float) -> Tween:
	var o := global_position + Vector3.UP * OLHOS; var v := p - o
	var gy := rotation.y + wrapf(atan2(-v.x, -v.z) - rotation.y, -PI, PI); var gp := atan2(v.y, Vector2(v.x, v.z).length())
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "rotation:y", gy, tempo); t.tween_property(self, "mira", Vector2(gy, gp), tempo); t.tween_property(camera, "rotation", Vector3(gp, 0, 0), tempo)
	return t
