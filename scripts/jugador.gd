extends CharacterBody3D
## Jugador en primera persona.
## - En el computador: WASD o flechas para moverse, mouse para mirar, Espacio para saltar, Shift para correr.
## - En el Meta Quest (WebXR): stick izquierdo para moverse, A o gatillo derecho para saltar,
##   stick derecho para girar de a 30 grados (giro por pasos: marea menos que el giro continuo).

@export var velocidad := 5.0
@export var velocidad_correr := 8.5
@export var fuerza_salto := 6.5
@export var sensibilidad_mouse := 0.0025
## Si en el visor el stick va al revés, cambia este valor a true en el Inspector.
@export var invertir_stick_y := false

var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var en_vr := false
var punto_control := Vector3.ZERO
var _giro_listo := true

@onready var cabeza: Node3D = $Cabeza
@onready var camara: Camera3D = $Cabeza/Camara
@onready var origen_xr: XROrigin3D = $OrigenXR
@onready var camara_xr: XRCamera3D = $OrigenXR/CamaraXR
@onready var mano_izq: XRController3D = $OrigenXR/ManoIzquierda
@onready var mano_der: XRController3D = $OrigenXR/ManoDerecha


func _ready() -> void:
	punto_control = global_position
	add_to_group("jugador")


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
		cabeza.rotate_x(-event.relative.y * sensibilidad_mouse)          # cabeceo (pitch): solo la cabeza
		cabeza.rotation.x = clamp(cabeza.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	elif event.is_action_pressed("reiniciar"):
		reaparecer()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta

	var direccion := Vector3.ZERO
	var quiere_saltar := false
	var corre := false

	if en_vr:
		# Moverse hacia donde mira la cabeza (solo en el plano horizontal)
		var stick := mano_izq.get_vector2("primary")
		if invertir_stick_y:
			stick.y = -stick.y
		var base := camara_xr.global_transform.basis
		var frente := -base.z
		frente.y = 0.0
		var lado := base.x
		lado.y = 0.0
		direccion = lado.normalized() * stick.x + frente.normalized() * stick.y
		if direccion.length() > 1.0:
			direccion = direccion.normalized()
		quiere_saltar = mano_der.is_button_pressed("ax_button") or mano_der.is_button_pressed("trigger_click")
		corre = mano_izq.is_button_pressed("primary_click")
		# Giro por pasos con el stick derecho
		var giro := mano_der.get_vector2("primary").x
		if abs(giro) > 0.7 and _giro_listo:
			rotate_y(-sign(giro) * deg_to_rad(30))
			_giro_listo = false
		elif abs(giro) < 0.3:
			_giro_listo = true
	else:
		var entrada := Input.get_vector("izquierda", "derecha", "adelante", "atras")
		direccion = transform.basis * Vector3(entrada.x, 0.0, entrada.y)
		quiere_saltar = Input.is_action_just_pressed("saltar")
		corre = Input.is_action_pressed("correr")

	var v := velocidad_correr if corre else velocidad
	velocity.x = direccion.x * v
	velocity.z = direccion.z * v

	if quiere_saltar and is_on_floor():
		velocity.y = fuerza_salto

	move_and_slide()

	# Si cae del mundo, vuelve al último punto de control
	if global_position.y < -15.0:
		reaparecer()


## Lo llaman los trampolines
func impulsar(fuerza: float) -> void:
	velocity.y = fuerza


func reaparecer() -> void:
	global_position = punto_control
	velocity = Vector3.ZERO


## Cambia entre la cámara normal y la del visor
func activar_vr(activo: bool) -> void:
	en_vr = activo
	origen_xr.current = activo
	camara.current = not activo
	# Los textos del visor solo se ven dentro del visor
	$OrigenXR/CamaraXR/MensajeVR.visible = activo
	$OrigenXR/ManoIzquierda/RelojVR.visible = activo
	if activo:
		cabeza.rotation = Vector3.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
