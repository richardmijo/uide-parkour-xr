extends AnimatableBody3D
## Plataforma que va y vuelve. El jugador que está encima se mueve con ella.
## Cambia "desplazamiento" y "duracion" en el Inspector para cada copia.

@export var desplazamiento := Vector3(0, 0, -6)
@export var duracion := 3.0


func _ready() -> void:
	var inicio := position
	var t := create_tween().set_loops()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "position", inicio + desplazamiento, duracion)
	t.tween_property(self, "position", inicio, duracion)
