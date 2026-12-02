extends Area3D
## Bandera de punto de control: si caes, vuelves aquí.

signal activado

var _activo := false

@onready var bandera: MeshInstance3D = $Bandera


func _ready() -> void:
	body_entered.connect(_al_entrar)


func _al_entrar(cuerpo: Node3D) -> void:
	if _activo or not cuerpo.is_in_group("jugador"):
		return
	_activo = true
	cuerpo.punto_control = global_position + Vector3.UP * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2ecc71")
	mat.emission_enabled = true
	mat.emission = Color("2ecc71")
	bandera.material_override = mat
	activado.emit()
