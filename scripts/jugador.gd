class_name Jugador
extends CharacterBody3D
## Jugador con avatar visible (3ª persona por defecto en PC, alternable a 1ª con V) y soporte Meta Quest (WebXR).
## - Computador: WASD o flechas para moverse, mouse para mirar, Espacio para saltar, Shift para correr,
##   V para alternar 1ª/3ª persona, R para volver al último punto de control.
## - Meta Quest (WebXR): stick izquierdo para moverse, A o gatillo derecho para saltar,
##   stick derecho para girar de a 30°, botón B/Y para volver al último punto de control.

signal salto_realizado
signal reaparecido
signal caida_fuerte
signal camara_cambiada(es_tercera: bool)
signal reinicio_nivel_solicitado

@export var velocidad := 5.0
@export var velocidad_correr := 8.5
@export var fuerza_salto := 6.5
@export var sensibilidad_mouse := 0.0025
## Permite saltar unos instantes tras salir de un borde (coyote time).
@export var tiempo_coyote := 0.12
## Recuerda la pulsación de salto unos instantes antes de tocar el suelo (jump buffer).
@export var buffer_salto := 0.12
## En computador empieza en 3ª persona para ver el personaje; se puede alternar con V.
@export var tercera_persona := true
@export var distancia_camara := 3.8
## Si en el visor el stick va al revés, cambia este valor a true en el Inspector.
@export var invertir_stick_y := false

var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var en_vr := false
var punto_control := Vector3.ZERO
var punto_control_rotacion := 0.0
var ultimo_orden_checkpoint := 0

var _giro_listo := true
var _salto_vr_presionado := false
var _reiniciar_vr_presionado := false
var _tiempo_en_suelo := 0.0
var _tiempo_buffer_salto := 0.0
var _altura_en_aire := 0.0
var _estaba_en_suelo := true
var _fase_paso := 0.0

@onready var cabeza: Node3D = $Cabeza
@onready var brazo_camara: SpringArm3D = $Cabeza/BrazoCamara
@onready var camara: Camera3D = $Cabeza/BrazoCamara/Camara
@onready var cuerpo: Node3D = $Cuerpo
@onready var pierna_izq: Node3D = $Cuerpo/PiernaIzq
@onready var pierna_der: Node3D = $Cuerpo/PiernaDer
@onready var torso: Node3D = $Cuerpo/Torso
@onready var brazo_izq: Node3D = $Cuerpo/Torso/BrazoIzq
@onready var brazo_der: Node3D = $Cuerpo/Torso/BrazoDer
@onready var cabeza_visual: Node3D = $Cuerpo/CabezaVisual
@onready var origen_xr: XROrigin3D = $OrigenXR
@onready var camara_xr: XRCamera3D = $OrigenXR/CamaraXR
@onready var mano_izq: XRController3D = $OrigenXR/ManoIzquierda
@onready var mano_der: XRController3D = $OrigenXR/ManoDerecha


func _ready() -> void:
	punto_control = global_position
	punto_control_rotacion = rotation.y
	add_to_group("jugador")
	establecer_tercera_persona(tercera_persona)
	if tercera_persona:
		cabeza.rotation.x = deg_to_rad(-12.0)


func _unhandled_input(event: InputEvent) -> void:
	if en_vr:
		return
	# Clic en la pantalla: el mouse queda "capturado" para mirar. Esc lo libera.
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * sensibilidad_mouse)                 # guiñada (yaw): gira todo el cuerpo
		cabeza.rotate_x(-event.relative.y * sensibilidad_mouse)          # cabeceo (pitch): inclina la cámara
		var limite_min := deg_to_rad(-65.0) if tercera_persona else deg_to_rad(-85.0)
		var limite_max := deg_to_rad(45.0) if tercera_persona else deg_to_rad(85.0)
		cabeza.rotation.x = clampf(cabeza.rotation.x, limite_min, limite_max)
	elif event.is_action_pressed("cambiar_camara"):
		establecer_tercera_persona(not tercera_persona)
		camara_cambiada.emit(tercera_persona)
	elif event.is_action_pressed("reiniciar"):
		reaparecer()
	elif event.is_action_pressed("reiniciar_nivel"):
		reinicio_nivel_solicitado.emit()


func _physics_process(delta: float) -> void:
	if is_on_floor():
		_tiempo_en_suelo = tiempo_coyote
		if not _estaba_en_suelo:
			var caida := _altura_en_aire - global_position.y
			if caida > 2.5 and global_position.y < 0.6 and punto_control.y > 1.0:
				caida_fuerte.emit()
		_estaba_en_suelo = true
		_altura_en_aire = global_position.y
	else:
		_tiempo_en_suelo = maxf(_tiempo_en_suelo - delta, 0.0)
		velocity.y -= gravedad * delta
		if _estaba_en_suelo:
			_altura_en_aire = global_position.y
			_estaba_en_suelo = false
		else:
			_altura_en_aire = maxf(_altura_en_aire, global_position.y)

	var direccion := Vector3.ZERO
	var pulso_salto := false
	var corre := false

	if en_vr:
		# Moverse hacia donde mira la cabeza (solo en el plano horizontal)
		var stick := mano_izq.get_vector2("primary")
		if invertir_stick_y:
			stick.y = -stick.y
		var base := camara_xr.global_transform.basis
		var frente := -base.z
		frente.y = 0.0
		# Si el jugador mira casi recto hacia abajo o arriba, usamos el eje vertical de la cámara como respaldo
		if frente.length_squared() < 0.01:
			frente = base.y if (-base.z).y < 0.0 else -base.y
			frente.y = 0.0
		if frente.length_squared() > 0.0001:
			frente = frente.normalized()
		var lado := base.x
		lado.y = 0.0
		if lado.length_squared() > 0.0001:
			lado = lado.normalized()
		direccion = lado * stick.x + frente * stick.y
		if direccion.length() > 1.0:
			direccion = direccion.normalized()

		# Salto por flanco (evita rebotar en bucle al mantener el botón presionado)
		var boton_salto := mano_der.is_button_pressed("ax_button") or mano_der.is_button_pressed("trigger_click")
		pulso_salto = boton_salto and not _salto_vr_presionado
		_salto_vr_presionado = boton_salto

		corre = mano_izq.is_button_pressed("primary_click")

		# Botón B o Y: volver al último punto de control en VR
		var boton_reiniciar := mano_izq.is_button_pressed("by_button") or mano_der.is_button_pressed("by_button")
		if boton_reiniciar and not _reiniciar_vr_presionado:
			reaparecer()
		_reiniciar_vr_presionado = boton_reiniciar

		# Giro por pasos con el stick derecho alrededor de la cabeza (reduce mareo)
		var giro := mano_der.get_vector2("primary").x
		if absf(giro) > 0.7 and _giro_listo:
			_girar_en_vr(-signf(giro) * deg_to_rad(30.0))
			_giro_listo = false
		elif absf(giro) < 0.3:
			_giro_listo = true
	else:
		var entrada := Input.get_vector("izquierda", "derecha", "adelante", "atras")
		direccion = transform.basis * Vector3(entrada.x, 0.0, entrada.y)
		pulso_salto = Input.is_action_just_pressed("saltar")
		corre = Input.is_action_pressed("correr")

	if pulso_salto:
		_tiempo_buffer_salto = buffer_salto
	else:
		_tiempo_buffer_salto = maxf(_tiempo_buffer_salto - delta, 0.0)

	var v := velocidad_correr if corre else velocidad
	velocity.x = direccion.x * v
	velocity.z = direccion.z * v

	if _tiempo_buffer_salto > 0.0 and _tiempo_en_suelo > 0.0:
		velocity.y = fuerza_salto
		_tiempo_buffer_salto = 0.0
		_tiempo_en_suelo = 0.0
		salto_realizado.emit()

	move_and_slide()
	_animar_cuerpo(delta, corre)

	# Si cae del mundo, vuelve al último punto de control
	if global_position.y < -15.0:
		reaparecer()


func _girar_en_vr(angulo: float) -> void:
	var pos_cam_antes := camara_xr.global_position
	rotate_y(angulo)
	var ajuste := pos_cam_antes - camara_xr.global_position
	ajuste.y = 0.0
	global_position += ajuste


func _animar_cuerpo(delta: float, corre: bool) -> void:
	var vel_horiz := Vector2(velocity.x, velocity.z).length()
	var mezcla := minf(12.0 * delta, 1.0)
	if is_on_floor():
		if vel_horiz > 0.2:
			_fase_paso += delta * vel_horiz * 2.1
			var amp := 0.75 if corre else 0.5
			var osc := sin(_fase_paso)
			pierna_izq.rotation.x = osc * amp
			pierna_der.rotation.x = -osc * amp
			brazo_izq.rotation.x = -osc * amp * 0.85
			brazo_der.rotation.x = osc * amp * 0.85
			var rebote := absf(osc) * (0.05 if corre else 0.03)
			torso.position.y = 0.98 + rebote
			cabeza_visual.position.y = 1.46 + rebote
		else:
			pierna_izq.rotation.x = lerpf(pierna_izq.rotation.x, 0.0, mezcla)
			pierna_der.rotation.x = lerpf(pierna_der.rotation.x, 0.0, mezcla)
			brazo_izq.rotation.x = lerpf(brazo_izq.rotation.x, 0.0, mezcla)
			brazo_der.rotation.x = lerpf(brazo_der.rotation.x, 0.0, mezcla)
			torso.position.y = lerpf(torso.position.y, 0.98, mezcla)
			cabeza_visual.position.y = lerpf(cabeza_visual.position.y, 1.46, mezcla)
	else:
		# Pose de salto/caída
		pierna_izq.rotation.x = lerpf(pierna_izq.rotation.x, 0.35, mezcla)
		pierna_der.rotation.x = lerpf(pierna_der.rotation.x, -0.25, mezcla)
		brazo_izq.rotation.x = lerpf(brazo_izq.rotation.x, -0.45, mezcla)
		brazo_der.rotation.x = lerpf(brazo_der.rotation.x, -0.45, mezcla)
		torso.position.y = lerpf(torso.position.y, 0.98, mezcla)
		cabeza_visual.position.y = lerpf(cabeza_visual.position.y, 1.46, mezcla)


func _configurar_visibilidad_mallas(raiz: Node, solo_sombras: bool) -> void:
	var modo := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if solo_sombras else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for hijo in raiz.find_children("*", "MeshInstance3D", true, false):
		(hijo as MeshInstance3D).cast_shadow = modo


## Alterna entre tercera persona (cuerpo completo visible) y primera persona (solo piernas visibles, sin tapar la vista).
func establecer_tercera_persona(activo: bool) -> void:
	tercera_persona = activo
	if not is_node_ready():
		return
	if activo:
		brazo_camara.spring_length = distancia_camara
		brazo_camara.position = Vector3(0.0, 0.25, 0.0)
		_configurar_visibilidad_mallas(cuerpo, false)
	else:
		brazo_camara.spring_length = 0.0
		brazo_camara.position = Vector3(0.0, 0.05, 0.0)
		# Mantiene la sombra completa pero oculta cabeza y torso para no obstruir la cámara en 1ª persona
		_configurar_visibilidad_mallas(pierna_izq, false)
		_configurar_visibilidad_mallas(pierna_der, false)
		_configurar_visibilidad_mallas(torso, true)
		_configurar_visibilidad_mallas(cabeza_visual, true)


## Lo llaman los puntos de control al activarse.
func guardar_punto_control(pos: Vector3, rotacion_y: float, orden: int = 0) -> bool:
	if orden > 0 and orden < ultimo_orden_checkpoint:
		return false
	punto_control = pos
	punto_control_rotacion = rotacion_y
	if orden > 0:
		ultimo_orden_checkpoint = orden
	return true


## Lo llaman los trampolines
func impulsar(fuerza: float) -> void:
	velocity.y = fuerza
	_tiempo_en_suelo = 0.0


func reaparecer() -> void:
	global_position = punto_control
	rotation.y = punto_control_rotacion
	velocity = Vector3.ZERO
	_tiempo_en_suelo = 0.0
	_tiempo_buffer_salto = 0.0
	_altura_en_aire = global_position.y
	reaparecido.emit()


## Cambia entre la cámara normal y la del visor
func activar_vr(activo: bool) -> void:
	en_vr = activo
	origen_xr.current = activo
	camara.current = not activo
	# Los textos y mallas de manos del visor solo se ven dentro del visor
	$OrigenXR/CamaraXR/MensajeVR.visible = activo
	$OrigenXR/ManoIzquierda/RelojVR.visible = activo
	$OrigenXR/ManoIzquierda/FondoReloj.visible = activo
	$OrigenXR/ManoIzquierda/Mano.visible = activo
	$OrigenXR/ManoDerecha/Mano.visible = activo
	if activo:
		cabeza.rotation = Vector3.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_configurar_visibilidad_mallas(cuerpo, true)
	else:
		establecer_tercera_persona(tercera_persona)
