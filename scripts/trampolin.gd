extends Area3D
## Al pisarlo, lanza al jugador hacia arriba.

@export var fuerza := 13.0


func _ready() -> void:
	body_entered.connect(func(cuerpo: Node3D) -> void:
		if cuerpo.has_method("impulsar"):
			cuerpo.impulsar(fuerza)
	)
