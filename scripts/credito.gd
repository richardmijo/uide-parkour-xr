extends Area3D
## Moneda coleccionable ("crédito"). Gira, y al tocarla avisa y desaparece.

signal recogido

@export var velocidad_giro := 2.5
var _tomado := false


func _ready() -> void:
	add_to_group("credito")
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	rotate_y(velocidad_giro * delta)


func _al_entrar(cuerpo: Node3D) -> void:
	if _tomado or not cuerpo.is_in_group("jugador"):
		return
	_tomado = true
	recogido.emit()
	var t := create_tween()
	t.tween_property(self, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(queue_free)
