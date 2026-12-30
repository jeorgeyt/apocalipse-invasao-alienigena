class_name Gaveta
extends Interativo
@export var curso := 0.27
var aberta := false
var movendo := false
var _z := 0.0

func _ready() -> void:
	super(); _z = 0.0
	for f in get_children():
		if f is Interativo: f.ativo = false

func pode(j: Jogador) -> bool: return super(j) and not movendo
func texto() -> String: return "Fechar gaveta" if aberta else "Abrir gaveta"

func _usar(j: Jogador) -> void:
	movendo = true; aberta = not aberta
	j.corpo.gesto(global_position, -j.camera.global_basis.z)
	Jogo.tocar("gaveta_abre" if aberta else "gaveta_fecha", self, -6.0, randf_range(0.93, 1.07))
	for f in get_children():
		if f is Interativo: f.ativo = aberta
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", position + basis * Vector3(0, 0, -curso if aberta else curso), 0.45)
	await t.finished
	movendo = false
