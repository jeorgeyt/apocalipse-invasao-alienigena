class_name Membros
extends RefCounted
## Cinematica inversa simples, compartilhada pelo corpo do jogador e pelo monstro.
## Poses em espaco do esqueleto; "polo" e o lado para onde o cotovelo/joelho aponta.

var esq: Skeleton3D
var _id := {}

func _init(e: Skeleton3D) -> void:
	esq = e
	for i in e.get_bone_count(): _id[e.get_bone_name(i)] = i

func id(n: String) -> int: return _id[n]
func repouso(n: String) -> Transform3D: return esq.get_bone_global_rest(_id[n])
func global_de(n: String) -> Transform3D: return esq.get_bone_global_pose(_id[n])

static func base(dir: Vector3, polo: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(polo)
	if x.length_squared() < 0.000001: x = y.cross(Vector3(0.31, 0.57, 0.76))
	x = x.normalized()
	return Basis(x, y, x.cross(y))

## Orienta o osso: em repouso ele aponta para dir0/polo0; passa a apontar para dir/polo.
func mirar(n: String, origem: Vector3, dir: Vector3, polo: Vector3, dir0: Vector3, polo0: Vector3) -> void:
	var b := base(dir, polo) * base(dir0, polo0).inverse() * repouso(n).basis
	esq.set_bone_global_pose(_id[n], Transform3D(b, origem))

## Cadeia de dois ossos a->b->c ate "alvo". Devolve a posicao do meio.
func alcancar(a: String, b: String, c: String, alvo: Vector3, polo: Vector3, polo0: Vector3) -> Vector3:
	var ra := repouso(a).origin; var rb := repouso(b).origin; var rc := repouso(c).origin
	var o := global_de(a).origin
	var l1 := ra.distance_to(rb); var l2 := rb.distance_to(rc)
	var v := alvo - o
	var d := clampf(v.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var u := v.normalized()
	var p := (polo - u * polo.dot(u)).normalized()
	var cosa := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var meio := o + u * (l1 * cosa) + p * (l1 * sqrt(1.0 - cosa * cosa))
	mirar(a, o, meio - o, p, rb - ra, polo0)
	mirar(b, meio, o + u * d - meio, p, rc - rb, polo0)
	return meio

## Gira o osso em torno de um eixo dado no espaco de repouso do esqueleto.
func girar(n: String, eixo: Vector3, ang: float) -> void:
	var i: int = _id[n]
	var e := (repouso(n).basis.orthonormalized().inverse() * eixo).normalized()
	esq.set_bone_pose_rotation(i, esq.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(e, ang))
