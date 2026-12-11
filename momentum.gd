extends CharacterBody3D
## Controlador estilo Sonic moderno: momentum, pendientes, salto variable, pisotón y carrera de pared.
## Estados: SUELO, AIRE, PISOTON, PARED, COLUMPIO. Todos los valores se ajustan desde el Inspector.

enum Estado { SUELO, AIRE, PISOTON, PARED, COLUMPIO, JALON, ESCALAR }

## Eventos para animación, sonido, partículas, etc.
signal salto_iniciado
## Se agacha en el suelo justo antes de despegar (dura 'preparacion_salto').
signal salto_preparando
signal aterrizo(impacto: float)
signal pisoton_iniciado
signal pisoton_impacto(impacto: float)
signal pared_iniciada
signal pared_terminada
signal reaparecio
## Impulso aéreo (saltar de nuevo en el aire): pequeño empujón hacia donde va, con voltereta.
signal impulso_aire
## Lengua: sale disparada hacia un punto enganchable / se suelta (o no llegó a engancharse).
signal lengua_lanzada(punto: Vector3)
signal lengua_soltada
## Escalada en paredes del grupo grupo_escalable.
signal escalar_iniciado
signal escalar_terminado
## Salto desde la pared que escala (hacia atrás, como un wall jump).
signal salto_escalada

@export_group("Carrera")
## Velocidad que alcanzas solo con el stick/teclas.
@export var vel_max_correr := 18.0
## Tope absoluto (con momentum de rampas/pisotón puedes superar vel_max_correr).
@export var vel_max_absoluta := 60.0
@export var aceleracion_suelo := 14.0
## Frenado cuando sueltas el input en el suelo.
@export var friccion_suelo := 18.0
## Frenado cuando empujas en dirección contraria a tu velocidad.
@export var frenado := 45.0
## Cuánto pierdes por segundo el exceso de velocidad (momentum) mientras mantienes input.
@export var arrastre_exceso := 4.0
## Giro (rad/s) a velocidad baja: muy ágil.
@export var giro_lento := 14.0
## Giro (rad/s) a velocidad máxima: curvas amplias.
@export var giro_rapido := 2.5
## Ángulo (rad) a partir del cual el input se considera "frenar".
@export var angulo_frenado := 2.2

@export_group("Aire")
@export var aceleracion_aire := 9.0
@export var friccion_aire := 1.5
@export var arrastre_exceso_aire := 0.3
@export var gravedad := 32.0
@export var vel_caida_max := 60.0

@export_group("Salto")
@export var vel_salto := 12.86
## Si sueltas el botón con el salto subiendo, la velocidad vertical se limita a esto.
@export var corte_salto := 4.0
@export var tiempo_coyote := 0.12
@export var tiempo_buffer := 0.12
## Segundos agachado en el suelo antes de despegar (0 = salto instantáneo).
@export var preparacion_salto := 0.1

@export_group("Impulso aereo")
## Presiona saltar en el aire: un pequeño empujón horizontal hacia donde vas (una vez por salto).
@export var impulso_aereo_activo := true
## Velocidad que suma en la dirección del impulso (m/s).
@export var impulso_vel := 5.0
## Velocidad horizontal mínima con la que sale el impulso (m/s).
@export var impulso_vel_min := 12.0
## Tope: el impulso nunca te lleva por encima de esta velocidad (m/s). Si ya vas más rápido
## (por una rampa, etc.) solo te redirige, sin sumar: así no se acumula velocidad encadenándolo.
@export var impulso_vel_tope := 22.0
## Salto hacia arriba al impulsarse (m/s). 0 = ninguno (no cambia la velocidad vertical).
@export var impulso_subida := 0.0
## Durante este tiempo no frena en el aire; la gravedad se multiplica por impulso_gravedad (1 = normal).
@export var impulso_duracion := 0.3
@export var impulso_gravedad := 1.0

@export_group("Lengua (columpio)")
## En el aire, mantén "lengua" (E / clic derecho / X) para engancharte a una superficie del grupo
## grupo_enganche y columpiarte. Suelta para soltarte; saltar te suelta con impulso.
@export var lengua_activa := true
@export var grupo_enganche := "enganche_lengua"
## Distancia máxima a la que alcanza la lengua (m) y velocidad de la punta (m/s).
@export var lengua_alcance := 15.0
@export var lengua_velocidad := 60.0
## Altura de la boca sobre los pies (m): de ahí sale la lengua.
@export var altura_boca := 1.3
## Al engancharse la lengua se recoge hasta esta fracción (da un tirón), sin bajar de lengua_largo_min.
@export var lengua_recoger := 0.8
@export var lengua_largo_min := 3.0
## Rapidez con la que se recoge la lengua al engancharse (m/s).
@export var lengua_recoger_vel := 14.0
## Aceleración que das con el stick mientras te columpias (m/s²).
@export var columpio_fuerza := 5.0
## Velocidad vertical que suma al soltarse saltando (m/s).
@export var columpio_salto := 8.0
## Tiempo sin poder volver a engancharse después de soltarse (s).
@export var lengua_cooldown := 0.25

@export_group("Lengua (jalon)")
## Puntos de jalón: nodos del grupo grupo_jalon (p. ej. una parte marcada de una pared).
## La lengua se pega ahí y el personaje es jalado hacia ese punto (no se columpia).
@export var grupo_jalon := "jalon_lengua"
## Velocidad máxima del jalón (m/s) y qué tan rápido la alcanza (m/s²).
@export var jalon_vel := 28.0
@export var jalon_acel := 140.0
## Al llegar a esta distancia del punto (m) se suelta.
@export var jalon_llegada := 1.3
## Al llegar se impulsa hacia arriba según lo rápido que subía: base + velocidad vertical × factor (m/s),
## limitado entre mínimo y máximo. Un jalón casi horizontal apenas sube; uno muy empinado sube mucho más.
@export var jalon_salida_base := 3.0
@export var jalon_salida_factor := 0.5
@export var jalon_salida_min := 2.0
@export var jalon_salida_max := 15.0
## Pequeño empujón hacia la pared al soltarse (m/s), para poder subir a una cornisa.
@export var jalon_salida_adelante := 3.0
## Ayuda de cornisa: si al llegar el borde de arriba de la pared está a menos de esto sobre los pies (m),
## el impulso alcanza justo para subirse. 0 = desactivada.
@export var jalon_ayuda_cornisa := 4.0
## Si tarda más que esto en llegar (algo lo bloquea), se suelta (s).
@export var jalon_tiempo_max := 1.5

@export_group("Escalar")
## Paredes del grupo grupo_escalable: empujando hacia ellas (en el aire o en el suelo) se agarra y las escala.
## El stick sube/baja (hacia la pared = subir) y mueve de lado. No se puede correr por estas paredes.
@export var escalar_activo := true
@export var grupo_escalable := "pared_escalable"
## Se escala a impulsos: una pausa agarrado y luego un empujón rápido (como en la referencia).
## Velocidad PROMEDIO al subir/bajar y de lado (m/s); en el impulso va bastante más rápido.
@export var escalar_vel := 2.6
@export var escalar_vel_lateral := 1.8
## Duración de cada ciclo pausa + impulso (s), fracción del ciclo en pausa y velocidad relativa en la pausa.
@export var escalar_ciclo := 0.6
@export var escalar_pausa := 0.5
@export var escalar_vel_pausa := 0.1
## Saltar mientras escala: salto hacia atrás (alejándose de la pared) y hacia arriba (m/s).
@export var escalar_salto_atras := 9.0
@export var escalar_salto_arriba := 9.0
## Tras ese salto: durante este tiempo el control en el aire es limitado (fracción) y no puede volver
## hacia la pared; además no puede volver a agarrarse a esa misma pared hasta tocar el suelo.
@export var escalar_salto_control_t := 0.7
## Velocidad lateral máxima que puedes darle (m/s) y qué tan rápido la alcanza (m/s²).
@export var escalar_salto_lateral := 3.0
@export var escalar_salto_control := 10.0
## Al llegar arriba sube a la cornisa: impulso hacia adelante y hacia arriba (m/s).
@export var escalar_cornisa := Vector2(3.5, 9.0)
## Tiempo sin poder volver a agarrarse tras soltarse (s).
@export var escalar_cooldown := 0.35
## Distancia (desde el borde del cuerpo) a la que detecta la pared para agarrarse (m).
@export var escalar_alcance := 0.35

@export_group("Sonido")
## Suena cada vez que aparece el crosshair de la lengua (o pasa a otro punto). Vacío = sonidos/lengua_mira.wav.
@export var sonido_mira: AudioStream
@export var volumen_mira_db := -4.0
## Suena al despegar en un salto (ya en el aire, después del agachado de preparación).
## Vacío = sonidos/salto.wav.
@export var sonido_salto: AudioStream
@export var volumen_salto_db := -4.0
## Suena al hacer el impulso hacia el frente en el aire. Vacío = sonidos/impulso.wav.
@export var sonido_impulso: AudioStream
@export var volumen_impulso_db := -4.0
## Suena al caer al suelo. Vacío = sonidos/aterrizaje.ogg. Solo si cae con al menos esta velocidad (m/s),
## para que no suene en desniveles pequeños.
@export var sonido_aterrizaje: AudioStream
@export var volumen_aterrizaje_db := -4.0
@export var aterrizaje_sonido_min := 3.0

@export_group("Pendientes")
## Aceleración a favor/en contra de la pendiente (más alto = más Sonic).
@export var fuerza_pendiente := 14.0
## Velocidad máxima al subir, como fracción de vel_max_correr, en una pendiente de 'angulo_subida_ref'
## (en pendientes más suaves se reduce menos). 1 = sin frenar al subir.
@export var factor_vel_subida := 0.7
@export var angulo_subida_ref := 30.0

@export_group("Pisoton")
@export var vel_pisoton_inicial := 30.0
@export var gravedad_pisoton := 80.0
@export var vel_pisoton_max := 70.0
## Fracción de la velocidad horizontal que se conserva al iniciar el pisotón.
@export var factor_horizontal_pisoton := 0.25
## Cuánta velocidad de caída se convierte en velocidad de rampa.
@export var factor_impacto_rampa := 0.7
## Si la normal del suelo tiene y menor a esto, cuenta como rampa.
@export var normal_y_rampa := 0.95
@export var rebote_min := 9.0
@export var rebote_max := 22.0
@export var rebote_factor := 0.4
## true = comportamiento original: si no mantienes el botón al impactar, frenas en seco.
@export var exigir_mantener_boton := false

@export_group("Carrera de pared")
## Velocidad horizontal mínima para engancharse a una pared al saltar.
## Correr normalmente (vel_max_correr) NO basta: hace falta momentum (rampas, pisotón...).
@export var vel_min_pared := 22.0
## Distancia máxima (desde el cuerpo) a la que se detecta una pared.
@export var distancia_pared := 0.9
@export var radio_cuerpo := 0.4
## Altura de los rayos que detectan paredes (centro del cuerpo).
@export var altura_rayos := 0.9
## Velocidad de subida con la que arranca al engancharse.
@export var vel_subida_inicial_pared := 3.0
## Con qué fuerza se hunde mientras corre (m/s²) y velocidad máxima de descenso.
@export var gravedad_pared := 3.5
@export var vel_caida_pared_max := 8.0
## Pérdida de velocidad (m/s²) y cuánto aumenta por cada segundo sobre la pared.
@export var desgaste_pared := 2.0
@export var desgaste_extra := 1.5
## Si la velocidad baja de esto, se cae de la pared.
@export var vel_min_salir_pared := 7.0
## Fuerza que lo mantiene pegado a la pared.
@export var fuerza_pegado := 4.0
## Rapidez (rad/s) con la que gira para seguir esquinas o engancharse a otra pared.
@export var giro_pared := 10.0
## Salto desde la pared: velocidad vertical y empuje lateral (alejándose de la pared).
@export var vel_salto_pared := 10.5
@export var vel_salto_pared_lateral := 7.0
## Tiempo durante el cual no puede volver a engancharse a la misma pared tras saltar de ella.
@export var tiempo_cooldown_pared := 0.35
## Máximo de enganches a paredes por salto. Se reinicia al tocar el suelo.
@export var max_enganches_aire := 3
## Fracción de velocidad que se conserva al saltar de una pared (evita encadenar sin límite).
@export var factor_vel_salto_pared := 1

@export_group("Obstaculos")
## Golpe (zarzas, troncos): empuje hacia atrás y hacia arriba (m/s).
@export var golpe_empuje := 9.0
@export var golpe_subida := 7.0
## Tiempo sin control tras el golpe y tiempo de invulnerabilidad (parpadeo).
@export var golpe_aturdido := 0.45
@export var golpe_invulnerable := 1.5

@export_group("Nivel")
## false = el jugador no lo controla (p. ej. en la pantalla de título, donde solo hace su idle).
@export var control_activo := true
## Si cae por debajo de esta altura, reaparece en el último punto de control (o en el inicio).
@export var altura_muerte := -80.0

@export_group("Depuracion")
@export var depurar := true
## Muestra el panel de estado en pantalla. Se alterna con F3.
@export var mostrar_debug_hud := false

var estado: Estado = Estado.AIRE

var _vel_previa := Vector3.ZERO
var _coyote := 0.0
var _buffer_salto := 0.0
var _preparando := 0.0   # tiempo restante de agachado antes de despegar
var _saltando := false
var _spawn := Vector3.ZERO
var _bola := false
var _frenando := false
var _normal_pared := Vector3.ZERO
var _dir_pared := Vector3.FORWARD
var _rapidez_pared := 0.0
var _tiempo_pared := 0.0
var _cooldown_pared := 0.0
var _normal_ultima := Vector3.ZERO
var _paredes_usadas: Array = []
var _enganches := 0
var _factor_meta := 1.0   # reduce la velocidad máxima al subir pendientes
var _impulso_usado := false
var _t_impulso := 0.0
var _ancla := Vector3.ZERO        # punto donde está pegada la lengua
var _largo := 0.0                 # largo actual de la lengua
var _largo_obj := 0.0
var _t_lengua := -1.0             # >= 0: la lengua va en camino hacia _ancla
var _cooldown_lengua := 0.0
var _lengua_bloqueada := false    # hay que soltar el botón antes de volver a lanzar la lengua
var _tipo_objetivo := 0           # 0 = columpio, 1 = jalón
var _tipo_lengua := 0
var _t_jalon := 0.0
var _vy_jalon := 0.0              # velocidad vertical del jalón justo antes de llegar
var _normal_escalar := Vector3.ZERO
var _dist_escalar := 0.4          # distancia del eje del cuerpo a la pared que escala
var _cooldown_escalar := 0.0
var _vel_escalar := Vector2.ZERO  # x = de lado, y = vertical (para la animación)
var _u_escalar := 0.0             # fase del ciclo de escalada: 0..pausa = agarrado, luego impulso
var _ciclo_escalar := 0           # cuenta de impulsos (alterna el brazo que se estira)
var _dir_escalar := Vector2.UP    # dirección del impulso en curso (x = de lado, y = vertical)
var _rid_escalar := RID()         # pared que está escalando
var _rid_bloqueado := RID()       # pared de la que saltó (no puede volver a agarrarse hasta tocar el suelo)
var _n_bloqueado := Vector3.ZERO
var _t_salto_escalada := 0.0      # control limitado tras saltar de la pared
var _objetivo := Vector3.INF      # mejor punto enganchable al alcance (INF = ninguno)
var _candidatos: Array = []      # puntos de agarre a la vista: {"p", "tipo", "puntaje", "id"}
var _sfx_mira: AudioStreamPlayer
var _sfx_salto: AudioStreamPlayer
var _sfx_impulso: AudioStreamPlayer
var _sfx_aterrizaje: AudioStreamPlayer
var _aparecio := true             # la primera caída al aparecer/reaparecer no suena
var _punto_control := false       # true si _spawn es un punto de control (no el inicio)
var _id_mira_previo := 0           # objeto al que apuntaba el crosshair (0 = ninguno)
var _t_sonido_mira := 0.0
var _mira: Control
var _t_aturdido := 0.0
var _t_invulnerable := 0.0

@onready var camara_rig: Node3D = $CamaraRig
@onready var modelo: Node3D = $Modelo
@onready var etiqueta: Label = $HUD/Etiqueta


func _enter_tree() -> void:
	add_to_group("jugador")


func _ready() -> void:
	etiqueta.visible = mostrar_debug_hud
	floor_stop_on_slope = false
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.6
	_spawn = global_position
	_limpiar_modelo()
	_crear_indicador()
	_sfx_mira = _crear_sonido(sonido_mira, "res://sonidos/lengua_mira.wav", volumen_mira_db)
	_sfx_salto = _crear_sonido(sonido_salto, "res://sonidos/salto.wav", volumen_salto_db)
	_sfx_impulso = _crear_sonido(sonido_impulso, "res://sonidos/impulso.wav", volumen_impulso_db)
	_sfx_aterrizaje = _crear_sonido(sonido_aterrizaje, "res://sonidos/aterrizaje.ogg", volumen_aterrizaje_db)


func _physics_process(delta: float) -> void:
	_frenando = false
	_actualizar_timers(delta)
	var dir := _direccion_input() if control_activo and _t_aturdido <= 0.0 else Vector3.ZERO

	match estado:
		Estado.SUELO:
			_proc_suelo(delta, dir)
		Estado.AIRE:
			_proc_aire(delta, dir)
		Estado.PISOTON:
			_proc_pisoton(delta)
		Estado.PARED:
			_proc_pared(delta, dir)
		Estado.COLUMPIO:
			_proc_columpio(delta, dir)
		Estado.JALON:
			_proc_jalon(delta)
		Estado.ESCALAR:
			_proc_escalar(delta, dir)

	_vel_previa = velocity
	move_and_slide()
	_post_movimiento()

	_orientar_modelo(delta)
	_actualizar_hud()

	if global_position.y < altura_muerte:
		_reaparecer()


# ---------------------------------------------------------------- Input

func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla and tecla.pressed and not tecla.echo and tecla.keycode == KEY_F3:
		etiqueta.visible = not etiqueta.visible


func _actualizar_timers(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_buffer_salto = maxf(_buffer_salto - delta, 0.0)
	_cooldown_pared = maxf(_cooldown_pared - delta, 0.0)
	_t_impulso = maxf(_t_impulso - delta, 0.0)
	_cooldown_lengua = maxf(_cooldown_lengua - delta, 0.0)
	_cooldown_escalar = maxf(_cooldown_escalar - delta, 0.0)
	_t_sonido_mira = maxf(_t_sonido_mira - delta, 0.0)
	_t_salto_escalada = maxf(_t_salto_escalada - delta, 0.0)
	_t_aturdido = maxf(_t_aturdido - delta, 0.0)
	if _t_invulnerable > 0.0:
		_t_invulnerable = maxf(_t_invulnerable - delta, 0.0)
		modelo.visible = _t_invulnerable <= 0.0 or fmod(_t_invulnerable, 0.14) > 0.05
	if control_activo and _t_aturdido <= 0.0 and Input.is_action_just_pressed("saltar"):
		_buffer_salto = tiempo_buffer


## Dirección deseada en el plano XZ, relativa a la cámara.
func _direccion_input() -> Vector3:
	var entrada := Input.get_vector("mover_izq", "mover_der", "mover_adelante", "mover_atras")
	var base := camara_rig.global_transform.basis
	var adelante := -base.z
	adelante.y = 0.0
	adelante = adelante.normalized()
	var derecha := base.x
	derecha.y = 0.0
	derecha = derecha.normalized()
	return derecha * entrada.x + adelante * (-entrada.y)


# ---------------------------------------------------------------- Estados

func _proc_suelo(delta: float, dir: Vector3) -> void:
	var n := get_floor_normal() if is_on_floor() else Vector3.UP
	var horiz := Vector3(velocity.x, 0.0, velocity.z)

	# La pendiente empuja hacia abajo (ayuda al bajar, frena al subir).
	horiz += Vector3(n.x, 0.0, n.z) * fuerza_pendiente * delta

	# Cuesta arriba la velocidad máxima corriendo es menor.
	_factor_meta = 1.0
	if horiz.length() > 0.5:
		var subida := -Vector3(n.x, 0.0, n.z).dot(horiz.normalized()) / sin(deg_to_rad(angulo_subida_ref))
		_factor_meta = lerpf(1.0, factor_vel_subida, clampf(subida, 0.0, 1.0))
	horiz = _mover_horizontal(horiz, dir, delta, true)
	_factor_meta = 1.0
	horiz = horiz.limit_length(vel_max_absoluta)

	# Empujando contra una pared escalable: se agarra
	if _intentar_escalar(dir, horiz):
		return

	velocity.x = horiz.x
	velocity.z = horiz.z

	# Preparación del salto: agachado en el suelo, luego despega
	if _preparando > 0.0:
		_preparando -= delta
		if _preparando <= 0.0:
			_preparando = 0.0
			_saltar()
			return
	elif _buffer_salto > 0.0:
		if _intentar_pared(horiz):
			return
		if preparacion_salto > 0.0:
			_preparando = preparacion_salto
			_buffer_salto = 0.0
			salto_preparando.emit()
		else:
			_saltar()
			return

	# Mantener la velocidad pegada a la superficie de la pendiente.
	velocity.y = -(n.x * horiz.x + n.z * horiz.z) / n.y


func _proc_aire(delta: float, dir: Vector3) -> void:
	# Si dejó el suelo a mitad de la preparación (borde de plataforma), salta ya
	if _preparando > 0.0:
		_preparando = 0.0
		_saltar()
		return
	# Lengua: buscar dónde engancharse, lanzarla y esperar a que llegue
	if _actualizar_lengua_aire(delta):
		return
	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	if _t_salto_escalada > 0.0:
		# Tras saltar de la pared: solo un poco de movimiento lateral, nunca de vuelta hacia ella
		var tang := Vector3.UP.cross(_n_bloqueado).normalized()
		var v_lat := move_toward(horiz.dot(tang), dir.dot(tang) * escalar_salto_lateral, escalar_salto_control * delta)
		var v_fuera := maxf(horiz.dot(_n_bloqueado), 0.0)
		horiz = tang * v_lat + _n_bloqueado * v_fuera
	elif _t_impulso <= 0.0:
		horiz = _mover_horizontal(horiz, dir, delta, false)
	horiz = horiz.limit_length(vel_max_absoluta)
	velocity.x = horiz.x
	velocity.z = horiz.z

	var g := gravedad * (impulso_gravedad if _t_impulso > 0.0 else 1.0)
	velocity.y = maxf(velocity.y - g * delta, -vel_caida_max)

	# Salto de altura variable.
	if _saltando:
		if velocity.y <= 0.0:
			_saltando = false
		elif not Input.is_action_pressed("saltar"):
			velocity.y = minf(velocity.y, corte_salto)
			_saltando = false

	# Empujando contra una pared escalable: se agarra
	if _intentar_escalar(dir, horiz):
		return

	# Saltar cerca de una pared a suficiente velocidad: carrera de pared.
	if _buffer_salto > 0.0 and _intentar_pared(horiz):
		return

	# Coyote time: saltar justo después de salir de una plataforma.
	if _buffer_salto > 0.0 and _coyote > 0.0:
		_saltar()
		return

	# Impulso aéreo: saltar de nuevo en el aire
	if _buffer_salto > 0.0 and impulso_aereo_activo and not _impulso_usado:
		_impulso_aereo(horiz, dir)
		return

	if Input.is_action_just_pressed("pisoton"):
		_iniciar_pisoton()


func _proc_pisoton(delta: float) -> void:
	velocity.y = maxf(velocity.y - gravedad_pisoton * delta, -vel_pisoton_max)


func _post_movimiento() -> void:
	var en_suelo := is_on_floor()
	# Al tocar el suelo se "recargan" las paredes.
	if en_suelo and (estado == Estado.SUELO or _vel_previa.y <= 0.0):
		_reiniciar_paredes()
	match estado:
		Estado.SUELO:
			# Al subir una rampa la velocidad apunta hacia arriba y move_and_slide no pega
			# al suelo: se pega a mano para no "despegar" en cada desnivel.
			if not en_suelo:
				apply_floor_snap()
				en_suelo = is_on_floor()
			if not en_suelo:
				_coyote = tiempo_coyote
				_cambiar_estado(Estado.AIRE)
		Estado.AIRE:
			# También aterriza en una rampa aunque vaya subiendo (si no está en pleno salto)
			if en_suelo and (_vel_previa.y <= 0.0 or (not _saltando and _vel_previa.dot(get_floor_normal()) <= 0.5)):
				_aterrizar()
		Estado.PISOTON:
			if en_suelo:
				_impacto_pisoton()
		Estado.PARED:
			if en_suelo and _vel_previa.y <= 0.0:
				_salir_pared(Estado.SUELO)
		Estado.COLUMPIO:
			if en_suelo and _vel_previa.y <= 0.0:
				_soltar_lengua(false)
				_aterrizar()
		Estado.ESCALAR:
			# Bajando hasta tocar el suelo: deja de escalar
			if en_suelo and _vel_escalar.y < -0.1:
				_terminar_escalar(Estado.SUELO)
		Estado.JALON:
			# Choca con la pared junto al punto: llegó
			if get_slide_collision_count() > 0 and (global_position + Vector3.UP * altura_boca).distance_to(_ancla) < 3.0:
				_fin_jalon()
	_actualizar_indicador()


# ---------------------------------------------------------------- Movimiento horizontal con momentum

## Acelera/gira/frena la velocidad horizontal sin sobrescribirla: así se conserva el momentum.
func _mover_horizontal(horiz: Vector3, dir: Vector3, delta: float, en_suelo: bool) -> Vector3:
	var rapidez := horiz.length()
	var accel := aceleracion_suelo if en_suelo else aceleracion_aire
	var fric := friccion_suelo if en_suelo else friccion_aire
	var exceso := arrastre_exceso if en_suelo else arrastre_exceso_aire

	if dir.length() > 0.01:
		var intensidad := minf(dir.length(), 1.0)
		var objetivo := dir.normalized()
		var meta := vel_max_correr * intensidad * _factor_meta

		# Casi parado: arrancar directamente hacia donde apunta el input.
		if rapidez < 0.5:
			rapidez = move_toward(rapidez, meta, accel * delta)
			return objetivo * rapidez

		var actual := horiz / rapidez
		var ang := actual.signed_angle_to(objetivo, Vector3.UP)

		# Input contrario a la velocidad: frenar en vez de girar en seco.
		if en_suelo and absf(ang) > angulo_frenado and rapidez > 3.0:
			rapidez = move_toward(rapidez, 0.0, frenado * delta)
			_frenando = true
			return actual * rapidez

		# Cuanto más rápido vas, menos puedes girar.
		var t := clampf(rapidez / vel_max_correr, 0.0, 1.0)
		var giro := lerpf(giro_lento, giro_rapido, t)
		ang = clampf(ang, -giro * delta, giro * delta)
		actual = actual.rotated(Vector3.UP, ang)

		if rapidez < meta:
			rapidez = move_toward(rapidez, meta, accel * delta)
		elif rapidez > meta:
			rapidez = move_toward(rapidez, meta, exceso * delta)
		return actual * rapidez

	# Sin input: fricción.
	rapidez = move_toward(rapidez, 0.0, fric * delta)
	if rapidez < 0.01:
		return Vector3.ZERO
	return horiz.normalized() * rapidez


# ---------------------------------------------------------------- Acciones

func _saltar() -> void:
	_preparando = 0.0
	_sonar(_sfx_salto)   # ya despega: el agachado de preparación terminó
	velocity.y = vel_salto
	_saltando = true
	_bola = true
	_coyote = 0.0
	_buffer_salto = 0.0
	_cambiar_estado(Estado.AIRE)
	salto_iniciado.emit()


## Pequeño empujón en el aire hacia donde va el jugador (como un homing attack, pero suave).
func _impulso_aereo(horiz: Vector3, dir: Vector3) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.1:
		d = horiz if horiz.length() > 0.5 else -modelo.global_transform.basis.z
		d.y = 0.0
	d = d.normalized()
	var actual := maxf(horiz.dot(d), 0.0)
	# Suma impulso_vel sin pasar del tope; si ya ibas más rápido que el tope, conservas tu velocidad
	var rapidez := maxf(actual, minf(maxf(actual + impulso_vel, impulso_vel_min), impulso_vel_tope))
	rapidez = minf(rapidez, vel_max_absoluta)
	velocity.x = d.x * rapidez
	velocity.z = d.z * rapidez
	if impulso_subida > 0.0:
		velocity.y = maxf(velocity.y, impulso_subida)
	_impulso_usado = true
	_t_impulso = impulso_duracion
	_buffer_salto = 0.0
	_saltando = false
	_bola = false
	# Gira el modelo de inmediato hacia el impulso (la mortal va en esa dirección)
	modelo.rotation.y = atan2(-d.x, -d.z)
	_sonar(_sfx_impulso)
	impulso_aire.emit()


func _aterrizar() -> void:
	if _t_lengua >= 0.0:
		_t_lengua = -1.0
		lengua_soltada.emit()
	var impacto := maxf(-_vel_previa.y, 0.0)
	# Conservar la velocidad horizontal de antes del choque (move_and_slide la altera en pendientes).
	velocity.x = _vel_previa.x
	velocity.z = _vel_previa.z
	_saltando = false
	_bola = false
	_cambiar_estado(Estado.SUELO)
	if impacto >= aterrizaje_sonido_min and not _aparecio:
		_sonar(_sfx_aterrizaje)
	_aparecio = false
	aterrizo.emit(impacto)


func _iniciar_pisoton() -> void:
	velocity.x *= factor_horizontal_pisoton
	velocity.z *= factor_horizontal_pisoton
	velocity.y = minf(velocity.y, -vel_pisoton_inicial)
	_saltando = false
	_bola = false
	_cambiar_estado(Estado.PISOTON)
	pisoton_iniciado.emit()


func _impacto_pisoton() -> void:
	# _vel_previa conserva la velocidad de caída real (move_and_slide ya la anuló).
	var impacto := maxf(-_vel_previa.y, 0.0)
	var horiz := Vector3(_vel_previa.x, 0.0, _vel_previa.z)
	var n := get_floor_normal()
	_bola = false

	if exigir_mantener_boton and not Input.is_action_pressed("pisoton"):
		velocity = Vector3.ZERO
		_cambiar_estado(Estado.SUELO)
		pisoton_impacto.emit(impacto)
		if depurar:
			print("Freno en seco: mal timing")
		return

	if n.y < normal_y_rampa:
		# Rampa: la caída se convierte en velocidad cuesta abajo.
		var bajada := Vector3(n.x, 0.0, n.z).normalized()
		var rapidez := minf(horiz.length() + impacto * factor_impacto_rampa, vel_max_absoluta)
		var h := bajada * rapidez
		velocity = Vector3(h.x, -(n.x * h.x + n.z * h.z) / n.y, h.z)
		_cambiar_estado(Estado.SUELO)
		pisoton_impacto.emit(impacto)
		if depurar:
			print("¡Momentum en rampa! velocidad: %.1f" % rapidez)
	else:
		# Suelo plano: súper rebote (puedes encadenar otro pisotón en el aire).
		var rebote := clampf(impacto * rebote_factor, rebote_min, rebote_max)
		velocity = Vector3(horiz.x, rebote, horiz.z)
		_saltando = false
		_bola = true
		_cambiar_estado(Estado.AIRE)
		pisoton_impacto.emit(impacto)
		if depurar:
			print("Súper rebote: %.1f" % rebote)


# ---------------------------------------------------------------- Lengua (columpio)

## Maneja la lengua estando en el aire. Devuelve true si empezó a columpiarse (ya no hay que procesar el aire).
func _actualizar_lengua_aire(delta: float) -> bool:
	if not lengua_activa:
		return false
	if _t_lengua >= 0.0:
		# La lengua va en camino: si sueltas el botón antes de que llegue, se recoge
		if not Input.is_action_pressed("lengua"):
			_t_lengua = -1.0
			_cooldown_lengua = lengua_cooldown
			lengua_soltada.emit()
			return false
		_t_lengua += delta
		var boca := global_position + Vector3.UP * altura_boca
		var dist := boca.distance_to(_ancla)
		if _t_lengua * lengua_velocidad >= dist:
			if _tipo_lengua == 1:
				_empezar_jalon()
			else:
				_empezar_columpio(dist)
			return true
		return false
	# Manteniendo el botón, sale en cuanto haya un punto al alcance (para repetir hay que volver a presionarlo)
	if not Input.is_action_pressed("lengua"):
		_lengua_bloqueada = false
	elif not _lengua_bloqueada and _cooldown_lengua <= 0.0 and _objetivo != Vector3.INF:
		_ancla = _objetivo
		_tipo_lengua = _tipo_objetivo
		_t_lengua = 0.0
		_lengua_bloqueada = true
		_bola = false        # se desenrolla para lanzar la lengua
		_saltando = false
		lengua_lanzada.emit(_ancla)
	return false


func _empezar_columpio(dist: float) -> void:
	_t_lengua = -1.0
	_largo = clampf(dist, lengua_largo_min, lengua_alcance)
	_largo_obj = maxf(dist * lengua_recoger, lengua_largo_min)
	# Que en lo más bajo del balanceo los pies no rocen el suelo que hay bajo el ancla
	var espacio := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(_ancla + Vector3.DOWN * 0.3, _ancla + Vector3.DOWN * 60.0, collision_mask, [get_rid()])
	var piso := espacio.intersect_ray(q)
	if not piso.is_empty():
		var tope := _ancla.y - (piso["position"] as Vector3).y - altura_boca - 0.5
		_largo_obj = maxf(minf(_largo_obj, tope), lengua_largo_min)
	_saltando = false
	_bola = false
	_t_impulso = 0.0
	_cambiar_estado(Estado.COLUMPIO)


func _proc_columpio(delta: float, dir: Vector3) -> void:
	# Soltarse: dejar de mantener el botón, o saltar (con impulso)
	if _buffer_salto > 0.0:
		_soltar_lengua(true)
		return
	if not Input.is_action_pressed("lengua"):
		_soltar_lengua(false)
		return
	var boca := global_position + Vector3.UP * altura_boca
	var r := boca - _ancla
	var n := r.normalized() if r.length() > 0.001 else Vector3.DOWN
	velocity.y -= gravedad * delta
	# El stick empuja el balanceo (solo la parte perpendicular a la lengua)
	if dir.length() > 0.1:
		var tangente := dir - n * dir.dot(n)
		if tangente.length() > 0.01:
			velocity += tangente.normalized() * minf(dir.length(), 1.0) * columpio_fuerza * delta
	# La lengua se recoge un poco al principio (tirón)
	_largo = move_toward(_largo, _largo_obj, lengua_recoger_vel * delta)
	# Restricción del péndulo: la boca no puede alejarse del ancla más que el largo de la lengua
	var sig := boca + velocity * delta
	var off := sig - _ancla
	if off.length() > _largo:
		sig = _ancla + off.normalized() * _largo
		velocity = (sig - boca) / delta
	velocity = velocity.limit_length(vel_max_absoluta)


func _soltar_lengua(con_salto: bool) -> void:
	_cooldown_lengua = lengua_cooldown
	_lengua_bloqueada = Input.is_action_pressed("lengua")   # si ya soltó el botón, puede volver a lanzarla
	_impulso_usado = false
	_cambiar_estado(Estado.AIRE)
	lengua_soltada.emit()
	if con_salto:
		_sonar(_sfx_salto)
		velocity.y = maxf(velocity.y, 0.0) + columpio_salto
		_buffer_salto = 0.0
		_saltando = true
		_bola = true
		salto_iniciado.emit()


# ---- Jalón: la lengua se pega a un punto marcado y lo jala hacia él

func _empezar_jalon() -> void:
	_t_lengua = -1.0
	_t_jalon = 0.0
	_vy_jalon = 0.0
	_saltando = false
	_bola = false
	_t_impulso = 0.0
	_cambiar_estado(Estado.JALON)


func _proc_jalon(delta: float) -> void:
	_t_jalon += delta
	if _buffer_salto > 0.0:
		_fin_jalon()     # saltar lo suelta antes de llegar
		return
	var v := _ancla - (global_position + Vector3.UP * altura_boca)
	var dist := v.length()
	if dist < jalon_llegada or _t_jalon > jalon_tiempo_max:
		_fin_jalon()
		return
	# Sin gravedad: vuela directo hacia el punto, acelerando rápido
	velocity = velocity.move_toward(v / dist * jalon_vel, jalon_acel * delta)
	_vy_jalon = velocity.y


## Llega al punto: se impulsa hacia arriba según lo rápido que subía (y un poco hacia la pared,
## para poder subir a una cornisa).
func _fin_jalon() -> void:
	var h := _ancla - global_position
	h.y = 0.0
	var adel := h.normalized() if h.length() > 0.1 else -modelo.global_transform.basis.z
	# Si el punto está en una pared, el empujón va hacia la pared (para subir a la cornisa si está cerca del borde)
	var boca := global_position + Vector3.UP * altura_boca
	var q := PhysicsRayQueryParameters3D.create(boca, _ancla + (_ancla - boca).normalized() * 0.5, collision_mask, [get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		var n: Vector3 = r["normal"]
		if absf(n.y) < 0.5:
			adel = -Vector3(n.x, 0.0, n.z).normalized()
	var arriba := clampf(jalon_salida_base + _vy_jalon * jalon_salida_factor, jalon_salida_min, jalon_salida_max)
	# Ayuda de cornisa: busca la parte de arriba de la pared justo detrás del punto
	if jalon_ayuda_cornisa > 0.0:
		var sobre := _ancla + adel * 0.6 + Vector3.UP * (jalon_ayuda_cornisa + 0.5)
		var qc := PhysicsRayQueryParameters3D.create(sobre, sobre + Vector3.DOWN * (jalon_ayuda_cornisa + 3.0), collision_mask, [get_rid()])
		var rc := get_world_3d().direct_space_state.intersect_ray(qc)
		if not rc.is_empty() and (rc["normal"] as Vector3).y > 0.7:
			var falta := (rc["position"] as Vector3).y - global_position.y
			if falta > 0.0 and falta < jalon_ayuda_cornisa:
				arriba = maxf(arriba, sqrt(2.0 * gravedad * (falta + 0.35)))
	velocity = Vector3.UP * arriba + adel * jalon_salida_adelante
	_buffer_salto = 0.0
	_cooldown_lengua = lengua_cooldown
	_impulso_usado = false
	_cambiar_estado(Estado.AIRE)
	lengua_soltada.emit()
	_saltando = false
	_bola = true
	salto_iniciado.emit()


# ---- Selección del punto de agarre: candidatos a la vista de la cámara; gana el más cercano al centro

## Recalcula los candidatos (puntos de jalón y superficies de columpio) visibles en cámara y al alcance.
func _buscar_candidatos(cam: Camera3D) -> void:
	var espacio := get_world_3d().direct_space_state
	var origen := global_position + Vector3.UP * altura_boca
	var cam_pos := cam.global_position
	var cam_dir := -cam.global_transform.basis.z
	# --- Puntos de jalón (nodos del grupo)
	for nodo in get_tree().get_nodes_in_group(grupo_jalon):
		var n3 := nodo as Node3D
		if n3 == null or not n3.is_visible_in_tree():
			continue
		var punto := n3.global_position
		var v := punto - origen
		var dist := v.length()
		if dist > lengua_alcance or dist < 1.5 or v.y / dist < -0.35:
			continue
		if not cam.is_position_in_frustum(punto):
			continue
		# A la vista desde la boca: nada en medio (puede chocar con la pared justo detrás del punto)
		var q := PhysicsRayQueryParameters3D.create(origen, punto, collision_mask, [get_rid()])
		var r := espacio.intersect_ray(q)
		if not r.is_empty() and not _es_de_grupo(r["collider"], grupo_jalon) \
				and (r["position"] as Vector3).distance_to(punto) > 0.8:
			continue
		_candidatos.append({"p": punto, "tipo": 1, "puntaje": _puntaje_camara(punto, cam_pos, cam_dir, dist), "id": n3.get_instance_id()})
	# --- Superficies de columpio: rayo desde el centro de la cámara + abanico desde la boca hacia donde mira
	var golpes: Array = []
	var largo_cam := cam_pos.distance_to(origen) + lengua_alcance
	var rc := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(cam_pos, cam_pos + cam_dir * largo_cam, collision_mask, [get_rid()]))
	if not rc.is_empty():
		golpes.append(rc)
	var adel := Vector3(cam_dir.x, 0.0, cam_dir.z)
	adel = adel.normalized() if adel.length() > 0.01 else _direccion_mirada()
	# Abanico denso (cada 6°) para no saltarse vigas delgadas
	for i_e in 12:
		var elev := 16.0 + 6.0 * i_e
		for giro in [-50.0, -32.0, -16.0, -6.0, 0.0, 6.0, 16.0, 32.0, 50.0]:
			var e := deg_to_rad(elev)
			var h := adel.rotated(Vector3.UP, deg_to_rad(giro))
			var d := (h * cos(e) + Vector3.UP * sin(e)).normalized()
			var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(origen, origen + d * lengua_alcance, collision_mask, [get_rid()]))
			if not r.is_empty():
				golpes.append(r)
	var mejor_por_objeto := {}
	# Vigas (cajas CSG del grupo): se revisan puntos a lo largo de su eje largo, por la cara de abajo,
	# para no depender de que un rayo del abanico le atine a una viga delgada
	for nodo in get_tree().get_nodes_in_group(grupo_enganche):
		var caja := nodo as CSGBox3D
		if caja == null or not caja.is_visible_in_tree():
			continue
		var xf := caja.global_transform
		var tam := caja.size
		var eje := 0 if (tam.x >= tam.y and tam.x >= tam.z) else (1 if tam.y >= tam.z else 2)
		if eje == 1:
			continue    # una caja más alta que larga no es una viga
		var dir_eje: Vector3 = (xf.basis.x if eje == 0 else xf.basis.z).normalized()
		var medio_alto := absf(xf.basis.y.y) * tam.y * 0.5
		for i in 11:
			var punto := xf.origin + dir_eje * ((float(i) / 10.0 - 0.5) * tam[eje] * 0.92) - Vector3.UP * medio_alto
			var v := punto - origen
			var dist := v.length()
			if dist > lengua_alcance or dist < lengua_largo_min or v.y / dist < 0.25:
				continue
			if not cam.is_position_in_frustum(punto):
				continue
			var rv := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(origen, punto + v / dist * 0.05, collision_mask, [get_rid()]))
			if not rv.is_empty() and rv["collider"] != caja and (rv["position"] as Vector3).distance_to(punto) > 0.3:
				continue
			var cand_v := {"p": punto, "tipo": 0, "puntaje": _puntaje_camara(punto, cam_pos, cam_dir, dist), "id": caja.get_instance_id()}
			var idv: int = caja.get_instance_id()
			if not mejor_por_objeto.has(idv) or cand_v["puntaje"] < mejor_por_objeto[idv]["puntaje"]:
				mejor_por_objeto[idv] = cand_v
	for r in golpes:
		if not _es_de_grupo(r["collider"], grupo_enganche):
			continue
		var punto: Vector3 = r["position"]
		var v := punto - origen
		var dist := v.length()
		if dist > lengua_alcance or dist < lengua_largo_min or v.y / dist < 0.25:
			continue    # el columpio necesita un punto por encima
		if not cam.is_position_in_frustum(punto):
			continue
		var q := PhysicsRayQueryParameters3D.create(origen, punto + v / dist * 0.05, collision_mask, [get_rid()])
		var r2 := espacio.intersect_ray(q)
		if not r2.is_empty() and r2["collider"] != r["collider"] and (r2["position"] as Vector3).distance_to(punto) > 0.3:
			continue
		var id: int = r["collider_id"]
		var cand := {"p": punto, "tipo": 0, "puntaje": _puntaje_camara(punto, cam_pos, cam_dir, dist), "id": id}
		if not mejor_por_objeto.has(id) or cand["puntaje"] < mejor_por_objeto[id]["puntaje"]:
			mejor_por_objeto[id] = cand
	for c in mejor_por_objeto.values():
		_candidatos.append(c)


## Cuanto más cerca del centro de la cámara, mejor (un poco de distancia para desempatar).
func _puntaje_camara(punto: Vector3, cam_pos: Vector3, cam_dir: Vector3, dist: float) -> float:
	return rad_to_deg(cam_dir.angle_to((punto - cam_pos).normalized())) + dist / lengua_alcance * 4.0


func _direccion_mirada() -> Vector3:
	var adel := Vector3(velocity.x, 0.0, velocity.z)
	if adel.length() < 1.0:
		adel = -modelo.global_transform.basis.z
		adel.y = 0.0
	return adel.normalized()


func _es_de_grupo(obj: Object, grupo: String) -> bool:
	var n := obj as Node
	for i in 3:
		if n == null:
			return false
		if n.is_in_group(grupo):
			return true
		n = n.get_parent()
	return false


## Mira en pantalla: marca los puntos de agarre a la vista y un crosshair verde en el elegido.
func _crear_indicador() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	_mira = MiraLengua.new()
	_mira.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_mira)


func _actualizar_indicador() -> void:
	_objetivo = Vector3.INF
	_candidatos.clear()
	var cam := get_viewport().get_camera_3d()
	var mostrar := lengua_activa and cam != null and _t_lengua < 0.0 \
		and (estado == Estado.AIRE or estado == Estado.SUELO)
	if mostrar:
		_buscar_candidatos(cam)
	# Solo se puede lanzar en el aire
	var puede := estado == Estado.AIRE and _cooldown_lengua <= 0.0
	var mejor := -1
	if puede:
		var mejor_p := INF
		for i in _candidatos.size():
			if _candidatos[i]["puntaje"] < mejor_p:
				mejor_p = _candidatos[i]["puntaje"]
				mejor = i
		if mejor >= 0:
			_objetivo = _candidatos[mejor]["p"]
			_tipo_objetivo = _candidatos[mejor]["tipo"]
	# Sonido: cuando aparece el crosshair o pasa a otro punto (no mientras sigue apuntando al mismo)
	var id_mira: int = _candidatos[mejor]["id"] if mejor >= 0 else 0
	if id_mira != 0 and id_mira != _id_mira_previo and _t_sonido_mira <= 0.0 and _sfx_mira and _sfx_mira.stream:
		_sfx_mira.play()
		_t_sonido_mira = 0.1
	_id_mira_previo = id_mira
	if _mira:
		var pts: Array = []
		var sel := Vector2.INF
		for i in _candidatos.size():
			var p: Vector3 = _candidatos[i]["p"]
			if cam.is_position_behind(p):
				continue
			var pos := cam.unproject_position(p)
			if i == mejor:
				sel = pos
			else:
				pts.append({"pos": pos, "tipo": _candidatos[i]["tipo"]})
		_mira.actualizar(pts, sel, puede)


## Dibuja las marcas y la mira (en coordenadas de pantalla).
class MiraLengua extends Control:
	const VERDE := Color(0.3, 1.0, 0.35)
	var puntos: Array = []
	var sel := Vector2.INF
	var activo := false
	var t := 0.0

	func actualizar(p: Array, s: Vector2, a: bool) -> void:
		puntos = p
		sel = s
		activo = a
		queue_redraw()

	func _process(delta: float) -> void:
		t += delta

	func _draw() -> void:
		var sombra := Color(0, 0, 0, 0.45)
		# Candidatos: círculo (columpio) o rombo (jalón), pequeños y semitransparentes
		for pt in puntos:
			var pos: Vector2 = pt["pos"]
			var col := Color(VERDE, 0.6 if activo else 0.3)
			if int(pt["tipo"]) == 1:
				var rombo := PackedVector2Array([pos + Vector2(0, -7), pos + Vector2(7, 0), pos + Vector2(0, 7), pos + Vector2(-7, 0), pos + Vector2(0, -7)])
				draw_polyline(rombo, sombra, 4.0, true)
				draw_polyline(rombo, col, 2.0, true)
			else:
				draw_arc(pos, 7.0, 0.0, TAU, 20, sombra, 4.0, true)
				draw_arc(pos, 7.0, 0.0, TAU, 20, col, 2.0, true)
			draw_circle(pos, 2.0, col)
		# Elegido: crosshair verde grande que late
		if sel != Vector2.INF:
			var r := 17.0 + 2.5 * sin(t * 9.0)
			draw_arc(sel, r, 0.0, TAU, 40, sombra, 6.0, true)
			draw_arc(sel, r, 0.0, TAU, 40, VERDE, 3.0, true)
			for k in 4:
				var dir := Vector2.RIGHT.rotated(k * PI * 0.5)
				draw_line(sel + dir * (r - 6.0), sel + dir * (r + 10.0), sombra, 6.0, true)
				draw_line(sel + dir * (r - 6.0), sel + dir * (r + 10.0), VERDE, 3.0, true)
			draw_circle(sel, 4.0, sombra)
			draw_circle(sel, 3.0, VERDE)

# ---------------------------------------------------------------- Escalar

## Busca una pared escalable delante (dir horizontal) a la altura del pecho. Devuelve {normal, dist} o {}.
func _buscar_escalable(dir: Vector3, extra: float) -> Dictionary:
	var espacio := get_world_3d().direct_space_state
	for alto: float in [0.9, 0.5]:
		var origen: Vector3 = global_position + Vector3.UP * alto
		var q := PhysicsRayQueryParameters3D.create(origen, origen + dir * (radio_cuerpo + extra), collision_mask, [get_rid()])
		var r := espacio.intersect_ray(q)
		if r.is_empty():
			continue
		var n: Vector3 = r["normal"]
		if absf(n.y) > 0.35 or not _es_de_grupo(r["collider"], grupo_escalable):
			continue
		var nh := Vector3(n.x, 0.0, n.z).normalized()
		# La cara de la que saltó queda bloqueada hasta tocar el suelo
		if r["rid"] == _rid_bloqueado and nh.dot(_n_bloqueado) > 0.8:
			continue
		return {"normal": nh, "dist": origen.distance_to(r["position"]) * absf(dir.dot(-nh))}
	return {}


## Si empuja contra una pared escalable, empieza a escalar.
func _intentar_escalar(dir: Vector3, horiz: Vector3) -> bool:
	if not escalar_activo or _cooldown_escalar > 0.0:
		return false
	var d := dir if dir.length() > 0.3 else horiz
	if d.length() < 0.3:
		return false
	d = Vector3(d.x, 0.0, d.z).normalized()
	var hit := _buscar_escalable(d, escalar_alcance)
	if hit.is_empty():
		return false
	var n: Vector3 = hit["normal"]
	# Hay que empujar hacia la pared (con el stick, o yendo hacia ella)
	if dir.dot(-n) < 0.55 and horiz.dot(-n) < 2.0:
		return false
	_normal_escalar = n
	_dist_escalar = hit["dist"]
	_preparando = 0.0
	_saltando = false
	_bola = false
	_t_impulso = 0.0
	velocity = Vector3.ZERO
	_vel_escalar = Vector2.ZERO
	_u_escalar = 0.0
	_cambiar_estado(Estado.ESCALAR)
	escalar_iniciado.emit()
	return true


func _proc_escalar(delta: float, dir: Vector3) -> void:
	var n := _normal_escalar
	var der := (-n).cross(Vector3.UP).normalized()
	# Stick: hacia la pared = subir, alejándose = bajar, de lado = moverse de lado
	var v_up := clampf(dir.dot(-n), -1.0, 1.0)
	var v_lado := clampf(dir.dot(der), -1.0, 1.0)
	if _buffer_salto > 0.0:
		# Salto hacia atrás (wall jump): se aleja de la pared, con poco control y sin poder volver a ella
		_buffer_salto = 0.0
		_terminar_escalar(Estado.AIRE)
		velocity = n * escalar_salto_atras + Vector3.UP * escalar_salto_arriba
		_sonar(_sfx_salto)
		_saltando = false
		_bola = false
		_rid_bloqueado = _rid_escalar
		_n_bloqueado = n
		_t_salto_escalada = escalar_salto_control_t
		salto_escalada.emit()
		return
	if Input.is_action_just_pressed("pisoton"):
		_terminar_escalar(Estado.AIRE)   # se suelta y cae
		return
	# Seguir la pared a la altura del pecho
	var espacio := get_world_3d().direct_space_state
	var pecho := global_position + Vector3.UP * 0.9
	var q := PhysicsRayQueryParameters3D.create(pecho, pecho - n * (radio_cuerpo + 0.8), collision_mask, [get_rid()])
	var r := espacio.intersect_ray(q)
	if r.is_empty() or not _es_de_grupo(r["collider"], grupo_escalable) or absf((r["normal"] as Vector3).y) > 0.35:
		# Ya no hay pared en el pecho: si la hay más abajo, llegó arriba -> sube a la cornisa
		var pies := global_position + Vector3.UP * 0.25
		var q2 := PhysicsRayQueryParameters3D.create(pies, pies - n * (radio_cuerpo + 0.8), collision_mask, [get_rid()])
		var r2 := espacio.intersect_ray(q2)
		_terminar_escalar(Estado.AIRE)
		if not r2.is_empty() and v_up > -0.3:
			velocity = -n * escalar_cornisa.x + Vector3.UP * escalar_cornisa.y
		else:
			velocity = n * 1.5   # se salió por un lado: cae
		return
	_rid_escalar = r["rid"]
	var nueva: Vector3 = r["normal"]
	nueva = Vector3(nueva.x, 0.0, nueva.z).normalized()
	_normal_escalar = _normal_escalar.slerp(nueva, 1.0 - exp(-12.0 * delta)).normalized()
	_dist_escalar = pecho.distance_to(r["position"]) * absf((-n).dot(-nueva))
	# Ciclo a impulsos: con el stick avanza; si lo suelta durante el impulso, lo termina y se queda en la pausa
	var entrada := Vector2(v_lado, v_up)
	var moviendo := entrada.length() > 0.2
	if moviendo and _u_escalar < escalar_pausa:
		_dir_escalar = entrada.normalized() * minf(entrada.length(), 1.0)
	if moviendo or _u_escalar >= escalar_pausa:
		_u_escalar += delta / maxf(escalar_ciclo, 0.05)
		if _u_escalar >= 1.0:
			_u_escalar -= 1.0
			_ciclo_escalar += 1
			if not moviendo:
				_u_escalar = 0.0
	var k := _perfil_escalar(_u_escalar) if (moviendo or _u_escalar >= escalar_pausa) else 0.0
	_vel_escalar = Vector2(_dir_escalar.x * escalar_vel_lateral, _dir_escalar.y * escalar_vel) * k
	# Sin gravedad: se mueve sobre la pared y se mantiene pegado a ella
	var pegado := (_dist_escalar - radio_cuerpo - 0.02) * 10.0
	velocity = Vector3.UP * _vel_escalar.y + der * _vel_escalar.x - n * clampf(pegado, -2.0, 4.0)


## Velocidad relativa (promedio 1) a lo largo del ciclo: lenta en la pausa, un pico en el impulso.
func _perfil_escalar(u: float) -> float:
	var largo := maxf(1.0 - escalar_pausa - 0.08, 0.1)
	var pico := (1.0 - escalar_vel_pausa) * 2.0 / largo
	if u < escalar_pausa or u > escalar_pausa + largo:
		return escalar_vel_pausa
	var x := (u - escalar_pausa) / largo
	return escalar_vel_pausa + pico * pow(sin(PI * x), 2.0)


func _terminar_escalar(a_estado: Estado) -> void:
	_cooldown_escalar = escalar_cooldown
	_impulso_usado = false
	_vel_escalar = Vector2.ZERO
	_cambiar_estado(a_estado)
	escalar_terminado.emit()


# ---------------------------------------------------------------- Carrera de pared

const ANGULOS_RAYOS := [-90.0, -60.0, -30.0, 0.0, 30.0, 60.0, 90.0]


## Intenta engancharse a una pared cercana. Devuelve true si empezó la carrera de pared.
func _intentar_pared(horiz: Vector3) -> bool:
	if _enganches >= max_enganches_aire:
		return false
	var rapidez := horiz.length()
	if rapidez < vel_min_pared:
		return false
	var dir := horiz / rapidez
	var hit := _detectar_pared(dir)
	if hit.is_empty():
		return false

	var desde_suelo := estado == Estado.SUELO
	_registrar_pared(hit["rid"], hit["normal"])
	_enganches += 1
	_normal_pared = hit["normal"]
	_dir_pared = hit["dir"]
	_rapidez_pared = rapidez
	_tiempo_pared = 0.0
	_saltando = false
	_bola = false
	_buffer_salto = 0.0
	_coyote = 0.0
	# El impulso de subida solo se da desde el suelo; en el aire nunca te regala altura.
	velocity.y = vel_subida_inicial_pared if desde_suelo else minf(velocity.y, vel_subida_inicial_pared)
	_cambiar_estado(Estado.PARED)
	pared_iniciada.emit()
	if depurar:
		print("Carrera de pared a %.1f" % rapidez)
	return true


## Lanza rayos horizontales en abanico y devuelve la mejor pared: {normal, dir, dist, rid} o {}.
## n_ref (pared actual) activa el modo "ya estoy corriendo": admite esquinas y paredes de frente.
func _detectar_pared(dir: Vector3, n_ref: Vector3 = Vector3.ZERO) -> Dictionary:
	var espacio := get_world_3d().direct_space_state
	var origen := global_position + Vector3.UP * altura_rayos
	var alcance := radio_cuerpo + distancia_pared
	var limite := 0.98 if n_ref != Vector3.ZERO else 0.87
	var mejor := {}
	var mejor_puntaje := INF

	for grados in ANGULOS_RAYOS:
		var d := dir.rotated(Vector3.UP, deg_to_rad(grados))
		var consulta := PhysicsRayQueryParameters3D.create(origen, origen + d * alcance, collision_mask, [get_rid()])
		var r := espacio.intersect_ray(consulta)
		if r.is_empty():
			continue
		var n: Vector3 = r["normal"]
		if absf(n.y) > 0.3:
			continue    # suelo o techo, no pared
		if _es_de_grupo(r["collider"], grupo_escalable):
			continue    # en las paredes escalables no se corre, se escala
		var nh := Vector3(n.x, 0.0, n.z).normalized()
		if n_ref == Vector3.ZERO and _cooldown_pared > 0.0 and nh.dot(_normal_ultima) > 0.9:
			continue    # no volver a la pared de la que acabo de saltar
		var misma := n_ref != Vector3.ZERO and nh.dot(n_ref) > 0.9
		if not misma and _pared_usada(r["rid"], nh):
			continue    # esa pared ya se usó en este salto
		if absf(dir.dot(nh)) > limite:
			continue    # demasiado de frente para correr por ella
		var dist := origen.distance_to(r["position"])
		var puntaje := dist
		if n_ref != Vector3.ZERO:
			if not misma and absf(grados) <= 30.0:
				puntaje -= 2.0   # pared de frente (esquina): tiene prioridad
			elif not misma:
				puntaje += 1.0
		if puntaje < mejor_puntaje:
			mejor_puntaje = puntaje
			mejor = {"normal": nh, "dir": _dir_sobre_pared(dir, nh, n_ref), "dist": dist, "rid": r["rid"]}
	return mejor


## Dirección de carrera a lo largo de una pared.
func _dir_sobre_pared(dir: Vector3, nh: Vector3, n_ref: Vector3) -> Vector3:
	var a := dir.slide(nh)
	if a.length() >= 0.3:
		return a.normalized()
	# De frente (esquina interior): salir por el lado contrario a la pared anterior.
	a = Vector3.UP.cross(nh).normalized()
	var ref := n_ref if n_ref != Vector3.ZERO else dir
	if a.dot(ref) < 0.0:
		a = -a
	return a


func _proc_pared(delta: float, dir: Vector3) -> void:
	_tiempo_pared += delta

	# Seguir la pared (o saltar a otra cercana, p. ej. en una esquina).
	var hit := _detectar_pared(_dir_pared, _normal_pared)
	if hit.is_empty():
		_salir_pared()
		return
	if (hit["normal"] as Vector3).dot(_normal_pared) < 0.9:
		_registrar_pared(hit["rid"], hit["normal"])   # pasó a otra pared (esquina)
	var ang := _dir_pared.signed_angle_to(hit["dir"], Vector3.UP)
	ang = clampf(ang, -giro_pared * delta, giro_pared * delta)
	_dir_pared = _dir_pared.rotated(Vector3.UP, ang)
	_normal_pared = _normal_pared.lerp(hit["normal"], 1.0 - exp(-15.0 * delta)).normalized()

	# Desgaste: cuanto más corre sobre la pared, más velocidad pierde.
	_rapidez_pared -= (desgaste_pared + desgaste_extra * _tiempo_pared) * delta

	# Salidas
	if _buffer_salto > 0.0:
		_salto_de_pared()
		return
	if Input.is_action_just_pressed("pisoton"):
		_salir_pared()
		_iniciar_pisoton()
		return
	if dir.length() > 0.5 and dir.dot(_normal_pared) > 0.7:
		_salir_pared(Estado.AIRE, 4.0)   # empujar el stick alejándose de la pared
		return
	if _rapidez_pared < vel_min_salir_pared:
		_salir_pared()
		return

	# Avance sobre la pared: se hunde poco a poco y se mantiene pegado.
	velocity.y = move_toward(velocity.y, -vel_caida_pared_max, gravedad_pared * delta)
	var h := _dir_pared * _rapidez_pared - _normal_pared * fuerza_pegado
	velocity.x = h.x
	velocity.z = h.z


func _salto_de_pared() -> void:
	_sonar(_sfx_salto)
	_rapidez_pared *= factor_vel_salto_pared
	var h := _dir_pared * _rapidez_pared + _normal_pared * vel_salto_pared_lateral
	velocity = Vector3(h.x, vel_salto_pared, h.z)
	_normal_ultima = _normal_pared
	_cooldown_pared = tiempo_cooldown_pared
	_buffer_salto = 0.0
	_impulso_usado = false
	_saltando = true
	_bola = true
	_cambiar_estado(Estado.AIRE)
	pared_terminada.emit()
	salto_iniciado.emit()


## Termina la carrera de pared conservando la velocidad.
func _salir_pared(a_estado: Estado = Estado.AIRE, empuje: float = 0.0) -> void:
	var h := _dir_pared * _rapidez_pared + _normal_pared * empuje
	velocity.x = h.x
	velocity.z = h.z
	_normal_ultima = _normal_pared
	_cooldown_pared = tiempo_cooldown_pared
	_cambiar_estado(a_estado)
	pared_terminada.emit()


func _pared_usada(rid: RID, nh: Vector3) -> bool:
	for u in _paredes_usadas:
		if u["rid"] == rid and (u["normal"] as Vector3).dot(nh) > 0.9:
			return true
	return false


func _registrar_pared(rid: RID, nh: Vector3) -> void:
	_paredes_usadas.append({"rid": rid, "normal": nh})


func _reiniciar_paredes() -> void:
	_paredes_usadas.clear()
	_enganches = 0
	_impulso_usado = false
	_rid_bloqueado = RID()
	_t_salto_escalada = 0.0


# ---------------------------------------------------------------- Utilidades

func _cambiar_estado(nuevo: Estado) -> void:
	if nuevo == estado:
		return
	estado = nuevo


func _orientar_modelo(delta: float) -> void:
	var dir_h := Vector2(velocity.x, velocity.z)
	if estado == Estado.PARED:
		dir_h = Vector2(_dir_pared.x, _dir_pared.z)
	elif estado == Estado.ESCALAR:
		dir_h = Vector2(-_normal_escalar.x, -_normal_escalar.z) * 2.0   # mira a la pared
	if dir_h.length() > 1.0:
		var objetivo := atan2(-dir_h.x, -dir_h.y)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, objetivo, 1.0 - exp(-14.0 * delta))


func _actualizar_hud() -> void:
	var vel_h := Vector2(velocity.x, velocity.z).length()
	etiqueta.text = "Estado: %s\nVelocidad: %.1f\nVertical: %.1f" % [Estado.keys()[estado], vel_h, velocity.y]


func _reaparecer() -> void:
	if _t_lengua >= 0.0 or estado == Estado.COLUMPIO or estado == Estado.JALON:
		lengua_soltada.emit()
	_t_lengua = -1.0
	_aparecio = true
	_t_aturdido = 0.0
	_t_invulnerable = 0.0
	modelo.visible = true
	if estado == Estado.ESCALAR:
		_terminar_escalar(Estado.AIRE)
	global_position = _spawn
	velocity = Vector3.ZERO
	_bola = false
	_reiniciar_paredes()
	_cambiar_estado(Estado.AIRE)
	reaparecio.emit()


## El FBX trae luces y una cámara de "turntable" del visor donde se exportó.
## Se eliminan para que no alumbren la escena ni compitan con la cámara del juego.
func _crear_sonido(stream: AudioStream, ruta: String, volumen_db: float) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = stream
	if s.stream == null and ResourceLoader.exists(ruta):
		s.stream = load(ruta)
	s.volume_db = volumen_db
	add_child(s)
	return s


func _sonar(s: AudioStreamPlayer) -> void:
	if s and s.stream:
		s.play()


func _limpiar_modelo() -> void:
	for nodo in modelo.find_children("*", "Light3D", true, false):
		nodo.queue_free()
	for nodo in modelo.find_children("*", "Camera3D", true, false):
		nodo.queue_free()


# ---------------------------------------------------------------- Consultas (para animación/efectos)

func esta_en_suelo() -> bool:
	return estado == Estado.SUELO


## true durante el agachado previo al salto.
func esta_preparando_salto() -> bool:
	return _preparando > 0.0


## true durante el impulso aéreo (gravedad reducida).
func esta_en_impulso() -> bool:
	return _t_impulso > 0.0


func esta_en_pisoton() -> bool:
	return estado == Estado.PISOTON


## true mientras Sonic va hecho una bola (salto o súper rebote).
func en_bola() -> bool:
	return _bola


## true mientras empujas en dirección contraria a tu velocidad (derrape/frenado).
func esta_frenando() -> bool:
	return _frenando


## Guarda un punto de control: al caer al vacío reaparece aquí (el cronómetro sigue corriendo).
func establecer_punto_control(pos: Vector3) -> void:
	_spawn = pos
	_punto_control = true


func punto_control_activo() -> bool:
	return _punto_control


## Reaparece en el punto de control actual (o en el inicio).
func reaparecer() -> void:
	_reaparecer()


## true mientras cuelga de la lengua.
func esta_en_columpio() -> bool:
	return estado == Estado.COLUMPIO


## true mientras la lengua lo jala hacia un punto.
func esta_escalando() -> bool:
	return estado == Estado.ESCALAR


## Normal de la pared que escala (apunta hacia afuera), distancia a ella y velocidad (x = de lado, y = vertical).
func normal_escalar() -> Vector3:
	return _normal_escalar


func dist_escalar() -> float:
	return _dist_escalar


func vel_escalar() -> Vector2:
	return _vel_escalar


## Fase del ciclo de escalada (0..1), cuántos impulsos lleva y fracción de pausa (para la animación).
func fase_escalar() -> float:
	return _u_escalar


func ciclo_escalar() -> int:
	return _ciclo_escalar


func esta_en_jalon() -> bool:
	return estado == Estado.JALON


## Punto donde está pegada la lengua.
func ancla_lengua() -> Vector3:
	return _ancla


func esta_en_pared() -> bool:
	return estado == Estado.PARED


## Normal horizontal de la pared sobre la que corre (apunta hacia afuera de la pared).
func normal_pared() -> Vector3:
	return _normal_pared

# ---------------------------------------------------------------- Objetos del nivel (hongos, aceleradores, obstáculos)

## Señal al recibir un golpe (para sonido/efectos).
signal golpeado
## Señal al ser lanzado por un hongo/resorte.
signal lanzado


## Corta lo que esté haciendo (lengua, escalada, pared, salto preparado) y lo deja en el aire.
func _soltar_todo() -> void:
	if _t_lengua >= 0.0 or estado == Estado.COLUMPIO or estado == Estado.JALON:
		lengua_soltada.emit()
		_cooldown_lengua = lengua_cooldown
	_t_lengua = -1.0
	if estado == Estado.ESCALAR:
		_terminar_escalar(Estado.AIRE)
	elif estado == Estado.PARED:
		pared_terminada.emit()
	_preparando = 0.0
	_coyote = 0.0
	_buffer_salto = 0.0
	_t_impulso = 0.0
	_cambiar_estado(Estado.AIRE)


## Hongos saltarines: lanza con esa velocidad. conservar_horizontal = solo cambia la vertical.
func lanzar(vel: Vector3, conservar_horizontal := false) -> void:
	_soltar_todo()
	if conservar_horizontal:
		velocity.y = vel.y
	else:
		velocity = vel
	_saltando = false           # sin corte de salto: el lanzamiento es completo aunque no se mantenga saltar
	_bola = false
	_impulso_usado = false      # tras un hongo se puede volver a usar el impulso aéreo
	_reiniciar_paredes()
	_aparecio = false
	lanzado.emit()


## Placas aceleradoras: en el suelo pone la velocidad horizontal en esa dirección (como mínimo "rapidez").
func acelerar(dir: Vector3, rapidez: float) -> void:
	if estado == Estado.ESCALAR or estado == Estado.COLUMPIO or estado == Estado.JALON:
		return
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	var actual := maxf(Vector3(velocity.x, 0.0, velocity.z).dot(d), 0.0)
	var v := minf(maxf(actual, rapidez), vel_max_absoluta)
	velocity.x = d.x * v
	velocity.z = d.z * v
	modelo.rotation.y = atan2(-d.x, -d.z)
	_sonar(_sfx_impulso)


## Obstáculos (zarzas, troncos): empujón hacia atrás, un momento sin control y parpadeo.
func recibir_golpe(origen: Vector3) -> void:
	if _t_invulnerable > 0.0 or not control_activo:
		return
	_soltar_todo()
	var lejos := global_position - origen
	lejos.y = 0.0
	if lejos.length() < 0.1:
		lejos = Vector3(velocity.x, 0.0, velocity.z) * -1.0
	if lejos.length() < 0.1:
		lejos = modelo.global_transform.basis.z
	lejos = lejos.normalized()
	velocity = lejos * golpe_empuje + Vector3.UP * golpe_subida
	_saltando = false
	_bola = false
	_t_aturdido = golpe_aturdido
	_t_invulnerable = golpe_invulnerable
	golpeado.emit()


## true mientras parpadea tras un golpe.
func esta_invulnerable() -> bool:
	return _t_invulnerable > 0.0
