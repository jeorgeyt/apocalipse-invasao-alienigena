class_name LuzArea
extends Node3D
## Luz de area retangular (ilumina para -Z). A Godot 4.6 nao tem AreaLight3D (so a partir da 4.7):
## a superficie e dividida em amostras, cada uma com queda de cosseno, como um painel luminoso de verdade.

@export var tamanho := Vector2(1, 1)
@export var amostras := Vector2i(2, 1)   ## usadas na qualidade alta
@export var sombra := true
@export var alcance := 5.0
@export var brilho_especular := 0.0   ## acima de 0 a amostra aparece como um disco nos vidros
@export var energia := 1.0:
	set(v): energia = v; _aplicar()
@export var cor := Color.WHITE:
	set(v): cor = v; _aplicar()
var luzes: Array[SpotLight3D] = []

func _ready() -> void: Jogo.qualidade_mudou.connect(_montar); _montar()

func _montar() -> void:
	for l in luzes: l.queue_free()
	luzes.clear(); var q := Jogo.qualidade; var n := amostras if q == 2 else Vector2i.ONE
	for i in n.x:
		for j in n.y:
			var l := SpotLight3D.new(); var passo := tamanho / Vector2(n)
			l.position = Vector3((i + 0.5) * passo.x - tamanho.x / 2, (j + 0.5) * passo.y - tamanho.y / 2, 0)
			l.spot_range = alcance; l.spot_angle = 78.0; l.spot_angle_attenuation = 1.0; l.spot_attenuation = 1.0; l.light_specular = brilho_especular
			l.light_size = minf(passo.x, passo.y) * 0.3; l.shadow_enabled = sombra and q == 2; l.shadow_bias = 0.05; l.shadow_normal_bias = 1.5
			l.distance_fade_enabled = true; l.distance_fade_begin = 8.0; l.distance_fade_length = 2.5; l.distance_fade_shadow = 6.0
			add_child(l); luzes.append(l)
	_aplicar()

func _aplicar() -> void:
	for l in luzes: l.light_energy = energia / luzes.size(); l.light_color = cor; l.visible = energia > 0.004
