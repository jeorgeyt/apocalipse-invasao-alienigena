extends Node
## Cria os materiais especiais em res://materiais. Rode a cena criar_materiais.tscn.
func t(n: String) -> Texture2D:
	return load("res://assets/texturas/%s.%s" % [n, "png" if n in ["folhagem_cor", "capim_cor"] else "jpg"])

func sh(nome: String, arq: String, par: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = load("res://shaders/%s.gdshader" % arq)
	for k in par: m.set_shader_parameter(k, par[k])
	ResourceSaver.save(m, "res://materiais/%s.tres" % nome)

func _ready() -> void:
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; f.frequency = 0.006; f.fractal_octaves = 5
	var r := NoiseTexture2D.new()
	r.width = 512; r.height = 512; r.seamless = true; r.noise = f
	ResourceSaver.save(r, "res://materiais/ruido.tres")
	r = load("res://materiais/ruido.tres")
	var solo := {"lama_cor": t("lama_cor"), "lama_normal": t("lama_normal"), "grama_cor": t("grama_cor"), "grama_normal": t("grama_normal"), "ruido": r}
	sh("terreno", "terreno", solo)
	solo.lama_cor = t("asfalto_cor"); solo.lama_normal = t("asfalto_normal"); solo.asfalto = 1.0
	sh("asfalto", "terreno", solo)
	sh("folhagem", "folhagem", {"cor": t("folhagem_cor"), "base": 0.4})
	sh("capim", "folhagem", {"cor": t("capim_cor"), "balanco": 1.6})
	sh("vidro", "vidro", {})
	sh("tela_tv", "tela_tv", {})
	for n in ["cupula", "cortina"]:
		var m := StandardMaterial3D.new()
		m.resource_name = n; m.roughness = 0.95; m.backlight_enabled = true
		if n == "cortina":
			m.albedo_texture = t("cortina_cor"); m.normal_enabled = true; m.normal_texture = t("cortina_normal"); m.backlight = Color(0.35, 0.3, 0.24); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		else:
			m.albedo_color = Color(0.8, 0.66, 0.46); m.backlight = Color(0.7, 0.5, 0.3)
		ResourceSaver.save(m, "res://materiais/%s.tres" % n)
	var l := StandardMaterial3D.new()
	l.resource_name = "ovni_luz"; l.albedo_color = Color(0.1, 0.02, 0.0); l.emission_enabled = true; l.emission = Color(1, 0.33, 0.1); l.emission_energy_multiplier = 7.0; l.disable_fog = true
	ResourceSaver.save(l, "res://materiais/ovni_luz.tres")
	print("materiais criados")
	get_tree().quit()
