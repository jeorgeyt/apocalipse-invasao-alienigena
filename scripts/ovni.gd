class_name Ovni
extends Node3D
## A nave do vilao: um ovo colossal com aneis quebrados girando.
var luz := 1.0:
	set(v): luz = v; _acender()
var feixe := 0.0:
	set(v): feixe = v; _acender()
var _t := 0.0
var _mat: StandardMaterial3D
@onready var _aneis := [find_child("Anel1*", true, false), find_child("Anel2*", true, false)]
@onready var _cone: MeshInstance3D = $Feixe
@onready var _foco: SpotLight3D = $Foco

func _ready() -> void:
	for m in find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var x: Material = m.mesh.surface_get_material(i)
			if x and x.resource_name == "ovni_luz":
				if _mat == null: _mat = x.duplicate()
				m.set_surface_override_material(i, _mat)
	_acender()

func _acender() -> void:
	if _mat == null: return
	_mat.emission_energy_multiplier = 9.0 * luz
	(_cone.material_override as ShaderMaterial).set_shader_parameter("forca", feixe); _cone.visible = feixe > 0.01
	_foco.light_energy = feixe * 60.0; _foco.visible = feixe > 0.01

func _process(dt: float) -> void:
	_t += dt
	_aneis[0].rotate_y(dt * 0.16); _aneis[1].rotate_y(-dt * 0.11)
	$Malha.position.y = sin(_t * 0.35) * 0.8; $Malha.rotation.y += dt * 0.02
