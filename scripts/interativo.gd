class_name Interativo
extends Node3D
## Base de tudo que o jogador pode usar. "caixa" = meia medida da area de mira, em espaco local.
signal usado(quem: Jogador)

@export var acao := "Examinar"
@export var caixa := Vector3(0.12, 0.12, 0.12)
@export var centro := Vector3.ZERO
@export var distancia := 1.9
@export var prioridade := 0.0   ## em radianos: maior = vence objetos vizinhos
@export var folga := 0.4        ## tolerancia da linha de visao
@export var ativo := true
@export_multiline var fala := ""

func _ready() -> void: add_to_group("interativo")
func pode(_j: Jogador) -> bool: return ativo and is_visible_in_tree()
func texto() -> String: return acao

func ponto_perto(o: Vector3, d: Vector3) -> Vector3:
	var inv := global_transform.affine_inverse(); var c := global_transform * centro
	var q := c
	for i in 4:   # aproxima o ponto da caixa mais perto da linha do olhar
		q = global_transform * ((inv * (o + d * maxf((q - o).dot(d), 0.05)) - centro).clamp(-caixa, caixa) + centro)
	return q

func usar(j: Jogador) -> void:
	usado.emit(j); _usar(j)
	if fala != "": get_tree().call_group("hud", "falar", fala)

func _usar(j: Jogador) -> void: j.corpo.gesto(global_transform * centro)
