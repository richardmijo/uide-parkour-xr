extends Node
## Pruebas automáticas de física y recorrido. Devuelve código de salida 1 si algún tramo falla.

var main: Node3D
var j: Jugador
var _fallos: Array[String] = []


func _ready() -> void:
	main = load("res://escenas/main.tscn").instantiate()
	add_child(main)
	j = main.get_node("Jugador")
	await _correr()
	if _fallos.is_empty():
		print("TODAS LAS PRUEBAS PASARON")
		get_tree().quit(0)
	else:
		push_error("FALLOS EN PRUEBAS (%d):" % _fallos.size())
		for f in _fallos:
			push_error(" - " + f)
		get_tree().quit(1)


func _verificar(condicion: bool, descripcion: String) -> void:
	if condicion:
		print("[OK]   ", descripcion)
	else:
		print("[FAIL] ", descripcion)
		_fallos.append(descripcion)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _soltar(nombre: String, p: Vector3) -> void:
	j.global_position = p
	j.velocity = Vector3.ZERO
	await _frames(90)
	print("SOLTAR %-14s -> pos=%s suelo=%s" % [nombre, str(j.global_position.snapped(Vector3.ONE * 0.01)), j.is_on_floor()])
	_verificar(j.is_on_floor(), "Aterrizaje en %s" % nombre)


func _mirar(hacia: Vector3) -> void:
	var d := hacia - j.global_position
	j.rotation.y = atan2(-d.x, -d.z)


func _recorrido(nombre: String, desde: Vector3, hacia: Vector3, frames: int, salto_cuando: Callable = Callable(), correr := false) -> float:
	j.global_position = desde
	j.velocity = Vector3.ZERO
	await _frames(30)
	_mirar(hacia)
	Input.action_press("adelante")
	if correr:
		Input.action_press("correr")
	var salto := false
	var ymax := -100.0
	for i in frames:
		if not salto and salto_cuando.is_valid() and salto_cuando.call():
			Input.action_press("saltar")
			salto = true
			await get_tree().physics_frame
			Input.action_release("saltar")
		await get_tree().physics_frame
		ymax = maxf(ymax, j.global_position.y)
	Input.action_release("adelante")
	Input.action_release("correr")
	await _frames(40)
	print("RECORRIDO %-12s -> pos=%s suelo=%s ymax=%.1f" % [nombre, str(j.global_position.snapped(Vector3.ONE * 0.01)), j.is_on_floor(), ymax])
	return ymax


func _correr() -> void:
	await _frames(10)
	print("creditos totales:", main.total_creditos)
	_verificar(main.total_creditos == 15, "Total de créditos es 15")

	# Verificar cambio de cámara 3ª / 1ª persona
	_verificar(j.tercera_persona, "Inicia en tercera persona")
	j.establecer_tercera_persona(false)
	_verificar(not j.tercera_persona and is_zero_approx(j.brazo_camara.spring_length), "Cambia correctamente a primera persona")
	j.establecer_tercera_persona(true)
	_verificar(j.tercera_persona and j.brazo_camara.spring_length > 1.0, "Vuelve correctamente a tercera persona")

	await _soltar("inicio", Vector3(0, 1, 22))
	await _soltar("rampa medio", Vector3(12, 3, 3))
	await _soltar("plataforma1", Vector3(12, 4, -3.3))
	await _soltar("plataforma2", Vector3(9, 5, -7.8))
	await _soltar("plataforma3", Vector3(12, 6, -18.5))
	await _soltar("terraza", Vector3(4, 9, -10))
	await _soltar("dentro", Vector3(-4, 1, -8))
	await _soltar("rampa salto", Vector3(-12, 3, 2))

	# 1) caminar desde el inicio hasta dentro del edificio
	await _recorrido("entrar_UIDE", Vector3(0, 0.1, 22), Vector3(0, 0, -8), 360)
	_verificar(j.global_position.z < -4.0 and j.is_on_floor(), "Entra al edificio UIDE")

	# 2) subir la rampa naranja hasta la plataforma 1
	await _recorrido("subir_rampa", Vector3(12, 0.1, 10.5), Vector3(12, 0, -3.3), 150)
	_verificar(j.global_position.y > 2.4 and j.is_on_floor(), "Sube la rampa hasta Plataforma 1")

	# 3) saltar de plataforma 1 a plataforma 2
	await _recorrido("P1_a_P2", Vector3(12, 2.9, -3.3), Vector3(9, 0, -7.8), 45, func() -> bool: return j.global_position.distance_to(Vector3(12, j.global_position.y, -3.3)) > 1.1)
	_verificar(j.global_position.y > 3.2 and j.is_on_floor(), "Salta de Plataforma 1 a Plataforma 2")

	# 4) montarse en la plataforma móvil
	var plat: Node3D = main.get_node("PlataformaMovil")
	await _soltar("plat_movil", plat.global_position + Vector3(0, 1.2, 0))
	var z0 := j.global_position.z
	await _frames(120)
	print("PLAT MOVIL: z antes=%.2f despues=%.2f suelo=%s" % [z0, j.global_position.z, j.is_on_floor()])
	_verificar(j.is_on_floor() and absf(j.global_position.z - z0) > 0.5, "La plataforma móvil arrastra al jugador")

	# 5) trampolín hacia la terraza
	var ymax_tramp := await _recorrido("trampolin", Vector3(12, 4.9, -18.8), Vector3(3, 0, -12), 260)
	print("META alcanzada:", main.terminado, " creditos:", main.creditos)
	_verificar(ymax_tramp > 8.0, "El trampolín eleva al jugador sobre la terraza")
	_verificar(main.terminado, "Alcanza la meta en la terraza")
	_verificar(main.creditos > 0, "Recoge créditos en el recorrido")

	# 6) salto entre rampas corriendo
	await _recorrido("salto_rampas", Vector3(-12, 0.1, 9), Vector3(-12, 0, -12), 140, func() -> bool: return j.global_position.z < 1.6, true)
	_verificar(j.global_position.z < -4.0 and j.is_on_floor(), "Cruza el salto entre rampas corriendo")

	# 7) caer al vacío y reaparecer en el punto de control
	j.guardar_punto_control(Vector3(0, 1, 22), deg_to_rad(15.0), 99)
	j.global_position = Vector3(0, -20, 0)
	await _frames(5)
	print("REAPARECER ->", j.global_position)
	_verificar(j.global_position.distance_to(Vector3(0, 1, 22)) < 0.5, "Reaparece en el punto de control al caer")
	_verificar(absf(j.rotation.y - deg_to_rad(15.0)) < 0.05, "Restaura la orientación del punto de control")
