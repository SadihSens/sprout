extends Node3D
## Cámara en tercera persona. Es hija del personaje pero con top_level = true,
## así no hereda su rotación. Gira con el ratón / stick derecho, se aleja y abre el
## FOV con la velocidad, y el SpringArm evita que atraviese paredes.

@export var sensibilidad_raton := 0.003
@export var sensibilidad_stick := 3.0
@export var altura_objetivo := 1.2
@export var suavizado_posicion := 18.0
@export var distancia_base := 7.0
@export var distancia_maxima := 9.5
@export var fov_base := 70.0
@export var fov_maximo := 100.0
## Velocidad a la que se alcanza el FOV/distancia máximos.
@export var vel_referencia := 40.0
@export var pitch_min := -75.0
@export var pitch_max := 20.0
@export var pitch_inicial := -15.0

@export_group("Acercamiento al saltar")
## Golpe de zoom al presionar saltar: se acerca rápido y vuelve a la normalidad ya en el aire.
## Cuánto se acerca (0.22 = 22 % más cerca).
@export var acercamiento_salto := 0.22
## Segundos para acercarse (desde que presionas saltar).
@export var tiempo_acercar := 0.1
## Segundos que se mantiene cerca después de despegar.
@export var tiempo_mantener := 0.06
## Segundos para volver a la distancia normal (ya en el aire).
@export var tiempo_alejar := 0.35

@export_group("Sacudida al aterrizar")
## Solo en caídas fuertes: impacto (m/s) desde el que empieza y en el que es máxima.
@export var sacudida_impacto := Vector2(14.0, 30.0)
## Desplazamiento máximo de la cámara (m) y duración (s).
@export var sacudida_max := 0.14
@export var sacudida_duracion := 0.3

@export_group("Zoom con la rueda")
@export var zoom_min := 0.35      ## multiplicador de distancia más cercano
@export var zoom_max := 1.6       ## más lejano
@export var paso_zoom := 0.1
@export var suavizado_zoom := 10.0

var _pitch := 0.0
var _salto := 0.0          # 0..1 acercamiento actual por salto
var _fase_zoom := 0        # 0 = nada, 1 = acercando (preparación), 2 = mantener, 3 = alejando
var _t_zoom := 0.0
var _zoom := 1.0           # objetivo de la rueda
var _zoom_suave := 1.0
var _dist_vel := 7.0
var _sacudida := 0.0       # intensidad actual (m)
var _t_sacudida := 0.0

@onready var objetivo: CharacterBody3D = get_parent() as CharacterBody3D
@onready var pivote_pitch: Node3D = $Pitch
@onready var brazo: SpringArm3D = $Pitch/SpringArm3D
@onready var camara: Camera3D = $Pitch/SpringArm3D/Camera3D


func _ready() -> void:
	# La cámara se mueve en _process, así que se excluye de la interpolación física.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = objetivo.global_position + Vector3.UP * altura_objetivo
	brazo.add_excluded_object(objetivo.get_rid())
	_pitch = deg_to_rad(pitch_inicial)
	_dist_vel = distancia_base
	if objetivo.has_signal("aterrizo"):
		objetivo.aterrizo.connect(_sacudir)
	if objetivo.has_signal("pisoton_impacto"):
		objetivo.pisoton_impacto.connect(_sacudir)
	pivote_pitch.rotation.x = _pitch
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Al presionar saltar empieza a acercarse; al despegar se mantiene un momento y luego vuelve
	if objetivo.has_signal("salto_preparando"):
		objetivo.salto_preparando.connect(func():
			_fase_zoom = 1
			_t_zoom = 0.0)
	if objetivo.has_signal("salto_iniciado"):
		objetivo.salto_iniciado.connect(func():
			_fase_zoom = 2   # sin preparación (pared/coyote) empieza aquí directamente
			_t_zoom = 0.0)
	if objetivo.has_signal("reaparecio"):
		objetivo.reaparecio.connect(func():
			_fase_zoom = 0
			_salto = 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var rueda := event as InputEventMouseButton
	if rueda and rueda.pressed:
		if rueda.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom - paso_zoom, zoom_min, zoom_max)
			return
		elif rueda.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom + paso_zoom, zoom_min, zoom_max)
			return
	var movimiento := event as InputEventMouseMotion
	if movimiento and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := _sens()
		rotation.y -= movimiento.relative.x * sensibilidad_raton * k
		_pitch = clampf(_pitch - movimiento.relative.y * sensibilidad_raton * k, deg_to_rad(pitch_min), deg_to_rad(pitch_max))
		pivote_pitch.rotation.x = _pitch
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	# Stick derecho
	rotation.y -= Input.get_axis("camara_izq", "camara_der") * sensibilidad_stick * _sens() * delta
	_pitch = clampf(
		_pitch + Input.get_axis("camara_abajo", "camara_arriba") * sensibilidad_stick * _sens() * delta,
		deg_to_rad(pitch_min), deg_to_rad(pitch_max))
	pivote_pitch.rotation.x = _pitch

	# Seguir al personaje (posición interpolada para que no tiemble)
	var destino := objetivo.get_global_transform_interpolated().origin + Vector3.UP * altura_objetivo
	global_position = global_position.lerp(destino, 1.0 - exp(-suavizado_posicion * delta))

	# Sensación de velocidad
	# Solo la velocidad horizontal: saltar o caer no debe alejar/acercar la cámara
	var vel_h := Vector2(objetivo.velocity.x, objetivo.velocity.z).length()
	var t := clampf(vel_h / vel_referencia, 0.0, 1.0)
	var suave := 1.0 - exp(-4.0 * delta)
	camara.fov = lerpf(camara.fov, lerpf(fov_base, fov_maximo, t), suave)
	# Golpe de zoom: acerca al presionar saltar, mantiene un instante al despegar y vuelve en el aire
	_t_zoom += delta
	match _fase_zoom:
		1, 2:
			_salto = move_toward(_salto, 1.0, delta / maxf(tiempo_acercar, 0.01))
			if _fase_zoom == 2 and _t_zoom >= tiempo_mantener and _salto >= 1.0:
				_fase_zoom = 3
		3:
			_salto = move_toward(_salto, 0.0, delta / maxf(tiempo_alejar, 0.01))
			if _salto <= 0.0:
				_fase_zoom = 0
		_:
			_salto = move_toward(_salto, 0.0, delta / maxf(tiempo_alejar, 0.01))
	# Entrada rápida (ease-out) y salida suave
	var curva := (1.0 - pow(1.0 - _salto, 3.0)) if _fase_zoom != 3 else smoothstep(0.0, 1.0, _salto)
	var k_salto := 1.0 - acercamiento_salto * curva
	# Zoom de la rueda (suavizado)
	_zoom_suave = lerpf(_zoom_suave, _zoom, 1.0 - exp(-suavizado_zoom * delta))
	var distancia := lerpf(distancia_base, distancia_maxima, t) * _zoom_suave
	# La velocidad suaviza la distancia; el salto y la rueda se aplican directo para que se sientan al instante
	_dist_vel = lerpf(_dist_vel, distancia, suave)
	brazo.spring_length = _dist_vel * k_salto

	# Sacudida: un golpe hacia abajo que rebota y se apaga, con un poco de temblor lateral
	if _sacudida > 0.0:
		_t_sacudida += delta
		var r := clampf(_t_sacudida / maxf(sacudida_duracion, 0.01), 0.0, 1.0)
		var env := (1.0 - r) * (1.0 - r)
		camara.v_offset = -_sacudida * env * cos(_t_sacudida * 38.0)
		camara.h_offset = _sacudida * 0.35 * env * sin(_t_sacudida * 51.0)
		if r >= 1.0:
			_sacudida = 0.0
			camara.v_offset = 0.0
			camara.h_offset = 0.0


## Multiplicador de sensibilidad elegido en Opciones (autoload Ajustes); 1 si no existe.
func _sens() -> float:
	var ajustes := get_node_or_null("/root/Ajustes")
	return float(ajustes.sensibilidad) if ajustes else 1.0


func _sacudir(impacto: float) -> void:
	var k := smoothstep(sacudida_impacto.x, sacudida_impacto.y, impacto)
	if k <= 0.0:
		return
	_sacudida = sacudida_max * k
	_t_sacudida = 0.0
