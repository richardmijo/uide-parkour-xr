extends Node
## Saca capturas desde varias posiciones (solo para revisar; no es parte del juego)
var main: Node3D


func _ready() -> void:
	main = load("res://escenas/main.tscn").instantiate()
	add_child(main)
	var j: Jugador = main.get_node("Jugador")
	j.set_physics_process(false)

	# Primera captura en tercera persona para revisar el avatar del jugador
	j.establecer_tercera_persona(true)
	j.global_position = Vector3(0, 0.1, 22)
	j.rotation.y = 0.0
	j.get_node("Cabeza").rotation.x = deg_to_rad(-12.0)
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://prueba/0_jugador_3p.png")

	# Capturas panorámicas en primera persona
	j.establecer_tercera_persona(false)
	var tomas := [
		["1_inicio", Vector3(0, 0, 22), 0.0, -5.0],
		["2_rampas_este", Vector3(20, 3, 12), 35.0, -12.0],
		["3_terraza", Vector3(-6, 9.5, 2), -25.0, -18.0],
		["4_salto_rampas", Vector3(-19, 2, 9), -40.0, -8.0],
		["5_dentro", Vector3(0, 0, -5), 0.0, 0.0],
	]
	for t in tomas:
		j.global_position = t[1]
		j.rotation.y = deg_to_rad(t[2])
		j.get_node("Cabeza").rotation.x = deg_to_rad(t[3])
		for i in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://prueba/" + t[0] + ".png")
	main.get_node("Meta/Confeti").emitting = true
	j.global_position = Vector3(0, 7.4, -3)
	j.rotation.y = 0.0
	j.get_node("Cabeza").rotation.x = deg_to_rad(5.0)
	for i in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://prueba/6_meta.png")
	get_tree().quit()
