@tool
extends EditorScenePostImport
## Troca materiais especiais (pelo nome dado no Blender) pelos .tres da pasta materiais/.
const ESPECIAIS := ["vidro", "folhagem", "capim", "terreno", "asfalto", "tela_tv", "cupula", "cortina", "ovni_luz"]

func _post_import(cena: Node) -> Object:
	_trocar(cena)
	return cena

func _trocar(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m and m.resource_name in ESPECIAIS:
				var p := "res://materiais/%s.tres" % m.resource_name
				if ResourceLoader.exists(p):
					n.mesh.surface_set_material(i, load(p))
			if m and m.resource_name in ["vidro", "ovni_luz"]:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for f in n.get_children():
		_trocar(f)
