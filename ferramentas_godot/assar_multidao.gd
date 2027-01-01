extends Node
## Grava a caminhada da criatura em texturas (uma linha por quadro) para a multidao rodar so na GPU.
## godot --headless --path . res://ferramentas_godot/assar_multidao.tscn   -> res://assets/multidao/
const Q := 24
const LARG := 2048   ## largura maxima da textura (celulares aceitam pelo menos 4096)
func _ready() -> void:
	var m: Node3D = load("res://assets/modelos/monstro_multidao.gltf").instantiate(); m.set_script(load("res://scripts/monstro.gd")); add_child(m); m.set_process(false)
	var e: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]; var partes := []; var total := 0
	var uv := PackedVector2Array(); var ind := PackedInt32Array()
	for x: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for s in x.mesh.get_surface_count():
			var a := x.mesh.surface_get_arrays(s); var n: int = a[Mesh.ARRAY_VERTEX].size(); partes.append([x, a]); uv.append_array(a[Mesh.ARRAY_TEX_UV])
			for i in a[Mesh.ARRAY_INDEX]: ind.append(i + total)
			total += n
	var lin := ceili(float(total) / LARG); var ip := Image.create_empty(LARG, Q * 3 * lin, false, Image.FORMAT_RGBAH); var inn := Image.create_empty(LARG, Q * 3 * lin, false, Image.FORMAT_RGBAH); var base := PackedVector3Array()
	for clipe in 3:
		m.passo = 1.3 if clipe < 2 else 0.0; m.ameaca = [0.0, 0.85, 0.25][clipe]
		for k in Q:
			m.fase = float(k) / Q; m._musculos = Musculos.new(m._m); m._process(0.0); var v0 := 0
			for q in partes:
				var x: MeshInstance3D = q[0]; var a: Array = q[1]; var sk := x.skin; var ossos := []
				for b in sk.get_bind_count():
					var id := sk.get_bind_bone(b); if id < 0: id = e.find_bone(sk.get_bind_name(b))
					ossos.append(e.get_bone_global_pose(id) * sk.get_bind_pose(b))
				var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var g := B.size() / V.size()
				for i in V.size():
					var p := Vector3.ZERO; var nn := Vector3.ZERO
					for j in g:
						var w := W[i * g + j]
						if w > 0.0: var t: Transform3D = ossos[B[i * g + j]]; p += t * V[i] * w; nn += t.basis * N[i] * w
					nn = nn.normalized(); var c := v0 + i; var y := (clipe * Q + k) * lin + c / LARG; ip.set_pixel(c % LARG, y, Color(p.x, p.y, p.z)); inn.set_pixel(c % LARG, y, Color(nn.x, nn.y, nn.z))
					if clipe == 0 and k == 0: base.append(p)
				v0 += V.size()
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = base; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = ind; var nz := PackedVector3Array(); nz.resize(total); nz.fill(Vector3.UP); ar[Mesh.ARRAY_NORMAL] = nz
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/multidao.gdshader"); mat.set_shader_parameter("posicoes", ImageTexture.create_from_image(ip)); mat.set_shader_parameter("normais", ImageTexture.create_from_image(inn))
	mat.set_shader_parameter("cor", load("res://assets/texturas/monstro_cor.jpg")); mat.set_shader_parameter("orm", load("res://assets/texturas/monstro_orm.jpg")); mat.set_shader_parameter("quadros", Q); mat.set_shader_parameter("linhas", lin)
	var malha := ArrayMesh.new(); malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); malha.surface_set_material(0, mat); malha.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.6), Vector3(3.2, 3.2, 3.2))
	DirAccess.make_dir_recursive_absolute("res://assets/multidao"); var r := ResourceSaver.save(malha, "res://assets/multidao/criatura.res", ResourceSaver.FLAG_COMPRESS)
	print("multidao: %d vertices, %d triangulos, %s" % [total, ind.size() / 3, error_string(r)]); get_tree().quit()
