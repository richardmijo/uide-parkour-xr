extends Area3D
## La meta: el birrete de graduación en la terraza.

signal alcanzada

var _lograda := false


func _ready() -> void:
	body_entered.connect(func(cuerpo: Node3D) -> void:
		if not _lograda and cuerpo.is_in_group("jugador"):
			_lograda = true
			alcanzada.emit()
	)


func _process(delta: float) -> void:
	$Birrete.rotate_y(1.2 * delta)
	$Birrete.position.y = 1.3 + sin(Time.get_ticks_msec() / 400.0) * 0.15
