extends Node3D
## Controla el juego (créditos, tiempo, meta) y la entrada al visor por WebXR.

@onready var jugador: CharacterBody3D = $Jugador
@onready var estado: Label = $HUD/Estado
@onready var mensaje: Label = $HUD/Mensaje
@onready var boton_vr: Button = $HUD/BotonesXR/BotonVR
@onready var boton_ar: Button = $HUD/BotonesXR/BotonAR
@onready var reloj_vr: Label3D = $Jugador/OrigenXR/ManoIzquierda/RelojVR
@onready var mensaje_vr: Label3D = $Jugador/OrigenXR/CamaraXR/MensajeVR
@onready var entorno: WorldEnvironment = $Entorno
@onready var confeti: CPUParticles3D = $Meta/Confeti

var creditos := 0
var total_creditos := 0
var tiempo := 0.0
var terminado := false
var webxr = null  # WebXRInterface (sin tipo: esa clase solo existe en la versión web)
var _ocultos_en_ar: Array[Node] = []


func _ready() -> void:
	for c in get_tree().get_nodes_in_group("credito"):
		c.recogido.connect(_al_recoger)
	total_creditos = get_tree().get_nodes_in_group("credito").size()
	$Meta.alcanzada.connect(_al_llegar_meta)
	for p in get_tree().get_nodes_in_group("punto_control"):
		p.activado.connect(func() -> void: _avisar("Punto de control"))
	_avisar("Llega a la terraza y gradúate.\nClic para mirar con el mouse · WASD · Espacio salta · Shift corre")
	_configurar_webxr()


func _process(delta: float) -> void:
	if not terminado:
		tiempo += delta
	var ms: float = 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)
	var texto := "Créditos: %d / %d\nTiempo: %.1f s\nCuadro: %.1f ms (%d fps)" % [
		creditos, total_creditos, tiempo, ms, Engine.get_frames_per_second()]
	estado.text = texto
	reloj_vr.text = texto


func _al_recoger() -> void:
	creditos += 1
	if creditos == total_creditos:
		_avisar("¡Todos los créditos! Ahora sube a la terraza")


func _al_llegar_meta() -> void:
	terminado = true
	confeti.emitting = true
	_avisar("¡TE GRADUASTE!\nTiempo: %.1f s · Créditos: %d de %d\n(R para volver al último punto)" % [tiempo, creditos, total_creditos], 8.0)


func _avisar(texto: String, segundos := 4.0) -> void:
	mensaje.text = texto
	mensaje_vr.text = texto
	mensaje.modulate.a = 1.0
	mensaje_vr.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(segundos)
	t.tween_property(mensaje, "modulate:a", 0.0, 0.8)
	t.parallel().tween_property(mensaje_vr, "modulate:a", 0.0, 0.8)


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
			n.visible = false
	_avisar("Stick izq: moverte · A o gatillo: saltar · Stick der: girar")


func _al_terminar_sesion() -> void:
	get_viewport().use_xr = false
	get_viewport().transparent_bg = false
	entorno.environment.background_mode = Environment.BG_SKY
	for n in _ocultos_en_ar:
		n.visible = true
	jugador.activar_vr(false)
	$HUD.visible = true
