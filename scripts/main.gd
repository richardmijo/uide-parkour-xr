extends Node3D
## Controla el juego (créditos, tiempo, meta, sonidos) y la entrada al visor por WebXR.

@onready var jugador: Jugador = $Jugador
@onready var estado: Label = $HUD/Estado
@onready var mensaje: Label = $HUD/Mensaje
@onready var mira: Label = $HUD/Mira
@onready var boton_vr: Button = $HUD/BotonesXR/BotonVR
@onready var boton_ar: Button = $HUD/BotonesXR/BotonAR
@onready var boton_reiniciar: Button = $HUD/BotonReiniciar
@onready var reloj_vr: Label3D = $Jugador/OrigenXR/ManoIzquierda/RelojVR
@onready var mensaje_vr: Label3D = $Jugador/OrigenXR/CamaraXR/MensajeVR
@onready var entorno: WorldEnvironment = $Entorno
@onready var confeti: CPUParticles3D = $Meta/Confeti
@onready var sonidos: Node = $Sonidos

var creditos := 0
var total_creditos := 0
var tiempo := 0.0
var terminado := false
var webxr = null  # WebXRInterface (sin tipo: esa clase solo existe en la versión web)

var _ocultos_en_ar: Array[Node] = []
var _tween_aviso: Tween = null
var _acumulador_hud := 0.0
var _ms_cuadro := 16.6
var _color_fondo_original: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color", Color(0.3, 0.3, 0.3, 1.0))


func _ready() -> void:
	for c in get_tree().get_nodes_in_group("credito"):
		c.recogido.connect(_al_recoger.bind(c.global_position))
	total_creditos = get_tree().get_nodes_in_group("credito").size()

	$Meta.alcanzada.connect(_al_llegar_meta)
	for p in get_tree().get_nodes_in_group("punto_control"):
		p.activado.connect(_al_activar_punto_control.bind(p.global_position))
	for tr in get_tree().get_nodes_in_group("trampolin"):
		tr.impulsado.connect(func(pos: Vector3) -> void: sonidos.reproducir_trampolin(pos))

	jugador.salto_realizado.connect(func() -> void: sonidos.reproducir_salto())
	jugador.reaparecido.connect(_al_reaparecer)
	jugador.caida_fuerte.connect(_al_caer_fuerte)
	jugador.camara_cambiada.connect(_al_cambiar_camara)
	jugador.reinicio_nivel_solicitado.connect(_reiniciar_partida)

	boton_reiniciar.visible = false
	boton_reiniciar.pressed.connect(_reiniciar_partida)
	mira.visible = not jugador.tercera_persona

	_actualizar_hud()
	_avisar("Llega a la terraza y gradúate.\nClic para mirar · WASD · Espacio salta · Shift corre · V cambia cámara", 5.5)
	_configurar_webxr()


func _process(delta: float) -> void:
	if not terminado:
		tiempo += delta
	_ms_cuadro = lerpf(_ms_cuadro, delta * 1000.0, 0.15)
	_acumulador_hud += delta
	if _acumulador_hud >= 0.1:
		_acumulador_hud = 0.0
		_actualizar_hud()


func _actualizar_hud() -> void:
	var texto := "Créditos: %d / %d\nTiempo: %.1f s\nCuadro: %.1f ms (%d fps)" % [
		creditos, total_creditos, tiempo, _ms_cuadro, Engine.get_frames_per_second()]
	if jugador.en_vr:
		reloj_vr.text = texto
	else:
		estado.text = texto


func _al_recoger(pos: Vector3) -> void:
	creditos += 1
	sonidos.reproducir_credito(pos)
	_actualizar_hud()
	if creditos == total_creditos:
		_avisar("¡Todos los créditos! Ahora sube a la terraza")


func _al_activar_punto_control(pos: Vector3) -> void:
	sonidos.reproducir_punto_control(pos)
	_avisar("Punto de control guardado", 2.5)


func _al_reaparecer() -> void:
	sonidos.reproducir_reaparecer()


func _al_caer_fuerte() -> void:
	var pista := "Pulsa B/Y para volver al punto de control" if jugador.en_vr else "Pulsa R para volver al último punto de control"
	_avisar(pista, 3.0)


func _al_cambiar_camara(es_tercera: bool) -> void:
	mira.visible = not es_tercera
	_avisar("Cámara: tercera persona" if es_tercera else "Cámara: primera persona", 1.8)


func _al_llegar_meta() -> void:
	terminado = true
	confeti.emitting = true
	sonidos.reproducir_meta($Meta.global_position)
	_actualizar_hud()
	boton_reiniciar.visible = not jugador.en_vr
	if not jugador.en_vr:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pie := "Pulsa N o el botón inferior para jugar de nuevo" if not jugador.en_vr else "Pulsa B/Y para volver al último punto"
	_avisar("¡TE GRADUASTE!\nTiempo: %.1f s · Créditos: %d de %d\n%s" % [tiempo, creditos, total_creditos, pie], 10.0)


func _reiniciar_partida() -> void:
	get_tree().reload_current_scene()


func _avisar(texto: String, segundos := 4.0) -> void:
	if _tween_aviso != null and _tween_aviso.is_valid():
		_tween_aviso.kill()
	mensaje.text = texto
	mensaje_vr.text = texto
	mensaje.modulate.a = 1.0
	mensaje_vr.modulate.a = 1.0
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(segundos)
	_tween_aviso.tween_property(mensaje, "modulate:a", 0.0, 0.8)
	_tween_aviso.parallel().tween_property(mensaje_vr, "modulate:a", 0.0, 0.8)


# ------------------------------------------------------------------
# WebXR: solo existe cuando el juego corre en un navegador (exportación web).
# En el editor o en Windows/Mac los botones quedan ocultos.
# ------------------------------------------------------------------
func _configurar_webxr() -> void:
	boton_vr.visible = false
	boton_ar.visible = false
	webxr = XRServer.find_interface("WebXR")
	if webxr == null:
		return
	webxr.session_supported.connect(_al_consultar_soporte)
	webxr.session_started.connect(_al_iniciar_sesion)
	webxr.session_ended.connect(_al_terminar_sesion)
	webxr.session_failed.connect(func(motivo: String) -> void: _avisar("No se pudo entrar: " + motivo))
	boton_vr.pressed.connect(_entrar.bind("immersive-vr"))
	boton_ar.pressed.connect(_entrar.bind("immersive-ar"))
	webxr.is_session_supported("immersive-vr")
	webxr.is_session_supported("immersive-ar")


func _al_consultar_soporte(modo: String, soportado: bool) -> void:
	if modo == "immersive-vr":
		boton_vr.visible = soportado
	elif modo == "immersive-ar":
		boton_ar.visible = soportado


func _entrar(modo: String) -> void:
	webxr.session_mode = modo
	webxr.requested_reference_space_types = "local-floor, local"
	webxr.required_features = ""
	webxr.optional_features = "local-floor, bounded-floor, hand-tracking"
	if not webxr.initialize():
		_avisar("El navegador no permitió iniciar " + modo)


func _al_iniciar_sesion() -> void:
	get_viewport().use_xr = true
	jugador.activar_vr(true)
	$HUD.visible = false
	if webxr.session_mode == "immersive-ar":
		# Realidad mixta: fondo transparente para ver el aula real (cámaras del Quest 3)
		get_viewport().transparent_bg = true
		entorno.environment.background_mode = Environment.BG_CLEAR_COLOR
		RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
		_ocultos_en_ar = get_tree().get_nodes_in_group("oculto_en_ar")
		for n in _ocultos_en_ar:
			if is_instance_valid(n):
				n.visible = false
	_actualizar_hud()
	_avisar("Stick izq: moverte · A/gatillo: saltar · Stick der: girar · B/Y: punto de control", 5.0)


func _al_terminar_sesion() -> void:
	get_viewport().use_xr = false
	get_viewport().transparent_bg = false
	entorno.environment.background_mode = Environment.BG_SKY
	RenderingServer.set_default_clear_color(_color_fondo_original)
	for n in _ocultos_en_ar:
		if is_instance_valid(n):
			n.visible = true
	_ocultos_en_ar.clear()
	jugador.activar_vr(false)
	$HUD.visible = true
	boton_reiniciar.visible = terminado
	_actualizar_hud()
