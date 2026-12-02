extends Area3D
## Al pisarlo, lanza al jugador hacia arriba con una animación de rebote.

signal impulsado(posicion: Vector3)

@export var fuerza := 13.0

@onready var malla: MeshInstance3D = $Malla


func _ready() -> void:
	add_to_group("trampolin")
	body_entered.connect(_al_entrar)


func _al_entrar(cuerpo: Node3D) -> void:
	if not cuerpo.has_method("impulsar"):
		return
	cuerpo.impulsar(fuerza)
	impulsado.emit(global_position)
	_animar_rebote()


func _animar_rebote() -> void:
	var t := create_tween()
	t.tween_property(malla, "scale", Vector3(1.18, 0.55, 1.18), 0.07)
	t.tween_property(malla, "scale", Vector3(0.92, 1.35, 0.92), 0.10)
	t.tween_property(malla, "scale", Vector3.ONE, 0.14)
