class_name Multidao
extends MultiMeshInstance3D
## Multidao procedural: as criaturas sobem da cidade ate a cerca. Cada uma tem tamanho, ritmo e caminho
## proprios, desvia das casas e das vizinhas e para encarando a casa. A animacao roda na GPU.

@export var total := 130
@export var semente := 11
const CERCA := -8.3
const FATIAS := 6   ## a direcao de cada criatura e recalculada a cada 6 quadros
var ativa := false
var pos := PackedVector2Array()
var _alvo := PackedVector2Array(); var _vel := PackedVector2Array(); var _quer := PackedVector2Array()
var _dados := []     ## [escala, rapidez, tom, ameaca]
var _fase := PackedFloat32Array(); var _giro := PackedFloat32Array(); var _anda := PackedFloat32Array()
var _obst := []      ## [centro, raio]
var _buf := PackedFloat32Array()
var _q := 0

func _ready() -> void:
	visible = false; set_process(false)
	for n in get_parent().get_children():
		if n.name.begins_with("Vizinha") or n.name.begins_with("Igreja"): _obst.append([Vector2(n.position.x, n.position.z), 6.6])
		elif n.name.begins_with("Poste"): _obst.append([Vector2(n.position.x, n.position.z), 0.7])
		elif n.name.begins_with("Caminhonete"): _obst.append([Vector2(n.position.x, n.position.z), 3.2])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = load("res://assets/multidao/criatura.res"); mm.instance_count = total; multimesh = mm
	custom_aabb = AABB(Vector3(-60, -25, -110), Vector3(120, 40, 110))
	Jogo.qualidade_mudou.connect(_qualidade); _qualidade()

func _qualidade() -> void:
	multimesh.visible_instance_count = mini(total, [35, 80, total][Jogo.qualidade])
	cast_shadow = SHADOW_CASTING_SETTING_ON if Jogo.qualidade == 2 else SHADOW_CASTING_SETTING_OFF

func livre(p: Vector2, folga := 0.0) -> bool:
	for o in _obst: if p.distance_squared_to(o[0]) < (o[1] + folga) * (o[1] + folga): return false
	return true

func comecar() -> void:
	var r := RandomNumberGenerator.new(); r.seed = semente
	for a in [pos, _alvo, _vel, _quer, _dados, _fase, _giro, _anda]: a.clear()
	while pos.size() < total:
		# as primeiras da lista ficam mais perto: sao as que aparecem tambem nos graficos leves
		var k := float(pos.size()) / total; var p := Vector2(r.randf_range(-26, 20) * (1.0 + k), -r.randf_range(15.0 + 10.0 * k, 30.0 + 62.0 * k))
		if not livre(p, 0.4): continue
		pos.append(p); _alvo.append(Vector2(clampf(p.x * 0.6, -19, 13) + r.randf_range(-3, 3), CERCA - r.randf() * r.randf() * 9.0)); _vel.append(Vector2.ZERO); _quer.append(Vector2.ZERO)
		_dados.append([r.randf_range(0.82, 1.14), r.randf_range(0.75, 1.55), r.randf(), maxf(0.0, r.randf_range(-0.6, 0.9))]); _fase.append(r.randf()); _giro.append(PI); _anda.append(1.0)
	_buf.resize(total * 16); ativa = true; visible = true; set_process(true); _process(0.0)

func parar() -> void: ativa = false; visible = false; set_process(false)

func _direcao(i: int) -> void:
	var p := pos[i]; var v := _alvo[i] - p; var d := v.length()
	var w := v / maxf(d, 0.01) * clampf((d - 0.5) / 1.5, 0.0, 1.0)
	for o in _obst:   # contorna: empurra para fora e para o lado do alvo
		var q: Vector2 = p - o[0]; var f: float = q.length() - o[1]
		if f < 2.5:
			var n := q.normalized(); var t := n.orthogonal(); t = t if t.dot(v) > 0.0 else -t; w += (n * 0.9 + t * 1.1) * (1.0 - maxf(f, 0.0) / 2.5)
	for j in multimesh.visible_instance_count:
		if j == i: continue
		var q := p - pos[j]; var s := q.length_squared()
		if s < 2.9 and s > 0.0001: w += q / s * 0.75
	_quer[i] = w.limit_length(1.0) * _dados[i][1] if w.length() > 0.22 else Vector2.ZERO

func _process(dt: float) -> void:
	dt = minf(dt, 0.1); _q = (_q + 1) % FATIAS; var n := multimesh.visible_instance_count
	for i in n:
		if i % FATIAS == _q or dt == 0.0: _direcao(i)
		_vel[i] = _vel[i].lerp(_quer[i], 1.0 - exp(-3.0 * dt)); var p := pos[i] + _vel[i] * dt
		for o in _obst:
			var q: Vector2 = p - o[0]; if q.length_squared() < o[1] * o[1]: p = o[0] + q.normalized() * o[1]
		p.y = minf(p.y, CERCA); pos[i] = p
		var v := _vel[i].length(); var e: float = _dados[i][0]; _fase[i] = fposmod(_fase[i] + dt * v / (1.9 * e), 1.0); _anda[i] = move_toward(_anda[i], clampf(v / 0.6, 0.0, 1.0), dt * 2.0)
		var g := atan2(-_vel[i].x, -_vel[i].y) if v > 0.25 else atan2(p.x + 2.4, p.y)   # parada: encara a casa
		_giro[i] = lerp_angle(_giro[i], g, 1.0 - exp(-4.0 * dt)); var b := Basis(Vector3.UP, _giro[i]).scaled(Vector3.ONE * e); var k := i * 16; var y := Relevo.altura(p.x, p.y)
		_buf[k] = b.x.x; _buf[k + 1] = b.y.x; _buf[k + 2] = b.z.x; _buf[k + 3] = p.x; _buf[k + 4] = b.x.y; _buf[k + 5] = b.y.y; _buf[k + 6] = b.z.y; _buf[k + 7] = y; _buf[k + 8] = b.x.z; _buf[k + 9] = b.y.z; _buf[k + 10] = b.z.z; _buf[k + 11] = p.y
		_buf[k + 12] = _fase[i]; _buf[k + 13] = _dados[i][3]; _buf[k + 14] = _dados[i][2]; _buf[k + 15] = _anda[i]
	multimesh.buffer = _buf
