extends Area3D
## Bandera de punto de control: si caes o pulsas R / B-Y, vuelves aquí orientado al siguiente tramo.

signal activado

## Orden del punto de control (evita que un punto anterior sobrescriba uno más avanzado).
@export var orden := 0
## Orientación en grados (eje Y) con la que reaparecerá el jugador.
@export var rotacion_salida_grados := 0.0

var _activo := false

@onready var bandera: MeshInstance3D = $Bandera


func _ready() -> void:
	body_entered.connect(_al_entrar)


func _al_entrar(cuerpo: Node3D) -> void:
	if _activo or not cuerpo.is_in_group("jugador"):
		return
	var pos_salida := global_position + Vector3.UP * 0.5
	var rot_salida := deg_to_rad(rotacion_salida_grados)
	var guardado := true
	if cuerpo.has_method("guardar_punto_control"):
		guardado = cuerpo.guardar_punto_control(pos_salida, rot_salida, orden)
	else:
		cuerpo.punto_control = pos_salida
	if not guardado:
		return
	_activo = true
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2ecc71")
	mat.emission_enabled = true
	mat.emission = Color("2ecc71")
	bandera.material_override = mat
	activado.emit()
