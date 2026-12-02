extends Node
var main: Node3D
var j: CharacterBody3D

func _ready() -> void:
	main = load("res://escenas/main.tscn").instantiate()
	add_child(main)
	j = main.get_node("Jugador")
	await _correr()
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _soltar(nombre: String, p: Vector3) -> void:
	j.global_position = p
	j.velocity = Vector3.ZERO
	await _frames(90)
	print("SOLTAR %-14s -> pos=%s suelo=%s" % [nombre, str(j.global_position.snapped(Vector3.ONE*0.01)), j.is_on_floor()])

func _mirar(hacia: Vector3) -> void:
	var d := hacia - j.global_position
	j.rotation.y = atan2(-d.x, -d.z)

func _recorrido(nombre: String, desde: Vector3, hacia: Vector3, frames: int, salto_cuando: Callable = Callable(), correr := false) -> void:
	j.global_position = desde
	j.velocity = Vector3.ZERO
	await _frames(30)
	_mirar(hacia)
	Input.action_press("adelante")
	if correr: Input.action_press("correr")
	var salto := false
	var ymax := -100.0
	for i in frames:
		if not salto and salto_cuando.is_valid() and salto_cuando.call():
			Input.action_press("saltar"); salto = true
			await get_tree().physics_frame
			Input.action_release("saltar")
		await get_tree().physics_frame
		ymax = maxf(ymax, j.global_position.y)
	Input.action_release("adelante"); Input.action_release("correr")
	await _frames(40)
	print("RECORRIDO %-12s -> pos=%s suelo=%s ymax=%.1f" % [nombre, str(j.global_position.snapped(Vector3.ONE*0.01)), j.is_on_floor(), ymax])

func _correr() -> void:
	await _frames(10)
	print("creditos totales:", main.total_creditos)
	await _soltar("inicio", Vector3(0, 1, 22))
	await _soltar("rampa medio", Vector3(12, 3, 3))
	await _soltar("plataforma1", Vector3(12, 4, -3.3))
	await _soltar("plataforma2", Vector3(9, 5, -7.8))
	await _soltar("plataforma3", Vector3(13, 6, -19.0))
	await _soltar("terraza", Vector3(4, 9, -10))
	await _soltar("dentro", Vector3(-4, 1, -8))
	await _soltar("rampa salto", Vector3(-12, 3, 2))
	# 1) caminar desde el inicio hasta dentro del edificio
	await _recorrido("entrar_UIDE", Vector3(0, 0.1, 22), Vector3(0, 0, -8), 360)
	# 2) subir la rampa naranja hasta la plataforma 1
	await _recorrido("subir_rampa", Vector3(12, 0.1, 10.5), Vector3(12, 0, -3.3), 150)
	# 3) saltar de plataforma 1 a plataforma 2
	await _recorrido("P1_a_P2", Vector3(12, 2.9, -3.3), Vector3(9, 0, -7.8), 45, func(): return j.global_position.distance_to(Vector3(12, j.global_position.y, -3.3)) > 1.1)
	# 4) montarse en la plataforma movil
	var plat: Node3D = main.get_node("PlataformaMovil")
	await _soltar("plat_movil", plat.global_position + Vector3(0, 1.2, 0))
	var z0 := j.global_position.z
	await _frames(120)
	print("PLAT MOVIL: z antes=%.2f despues=%.2f suelo=%s" % [z0, j.global_position.z, j.is_on_floor()])
	# 5) trampolin hacia la terraza
	await _recorrido("trampolin", Vector3(12, 4.9, -18.8), Vector3(3, 0, -12), 260)
	print("META alcanzada:", main.terminado, " creditos:", main.creditos)
	# 6) salto entre rampas corriendo
	await _recorrido("salto_rampas", Vector3(-12, 0.1, 9), Vector3(-12, 0, -12), 140, func(): return j.global_position.z < 1.6, true)
	# 7) caer al vacio y reaparecer
	j.punto_control = Vector3(0, 1, 22)
	j.global_position = Vector3(0, -20, 0)
	await _frames(5)
	print("REAPARECER ->", j.global_position)
