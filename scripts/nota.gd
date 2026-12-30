class_name Nota
extends Interativo
@export var chave := ""
var lida := false
func _usar(j: Jogador) -> void:
	super(j); lida = true
	Jogo.tocar("papel", self, -8.0, randf_range(0.95, 1.1))
	get_tree().call_group("hud", "abrir_nota", chave)
