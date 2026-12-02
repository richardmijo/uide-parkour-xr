extends Area3D
## Moneda coleccionable ("crédito"). Gira y flota; al tocarla avisa y desaparece.

signal recogido

@export var velocidad_giro := 2.5
@export var amplitud_flotacion := 0.12

var _tomado := false
var _altura_base := 0.0
var _fase := 0.0


func _ready() -> void:
	add_to_group("credito")
	_altura_base = position.y
	_fase = (global_position.x + global_position.z) * 0.5
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	rotate_y(velocidad_giro * delta)
	if not _tomado:
		position.y = _altura_base + sin(Time.get_ticks_msec() / 420.0 + _fase) * amplitud_flotacion


func _al_entrar(cuerpo: Node3D) -> void:
	if _tomado or not cuerpo.is_in_group("jugador"):
		return
	_tomado = true
	recogido.emit()
	var t := create_tween()
	t.tween_property(self, "scale", Vector3.ONE * 1.35, 0.08)
	t.parallel().tween_property(self, "position:y", position.y + 0.35, 0.25)
	t.tween_property(self, "scale", Vector3.ONE * 0.01, 0.18)
	t.tween_callback(queue_free)
