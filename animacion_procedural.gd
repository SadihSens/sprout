extends Node3D
## Animación del cuerpo completo (nivel "pivote"). Va en el nodo Pivote, en el centro del cuerpo.
##  - inclinación hacia adelante según la velocidad y alineación con la pendiente
##  - ladeo en curvas, rebote al correr, respiración en reposo
##  - esfera giratoria (con textura) en salto, súper rebote y pisotón
##  - estiramiento/aplastamiento (squash & stretch) al saltar y aterrizar
## Los movimientos de brazos y piernas están en animacion_esqueleto.gd.

@export_group("Nodos")
## Modelo del personaje (hijo de este nodo). Se oculta mientras va hecho una bola.
@export var nodo_modelo: NodePath = ^"Sonic"
## Esfera que reemplaza al modelo en salto y pisotón.
@export var nodo_bola: NodePath = ^"Bola"

@export_group("Cuerpo")
## Altura del pivote sobre los pies (centro del cuerpo).
@export var altura_pivote := 0.9
## Radio de la esfera: el centro baja a esta altura para que toque el suelo.
@export var radio_bola := 0.5
## Carrera de pared: inclinación del cuerpo respecto a la vertical (90 = horizontal, pies en la pared).
@export var inclinacion_pared := 38.0
## Inclinación extra hacia adelante en la pared (grados; se suma a la de carrera).
@export var inclinacion_pared_adelante := 0.0
## Distancia del centro del personaje a la superficie de la pared (m). Se usa para que los pies la toquen.
@export var contacto_pared := 0.4
@export var suavizado := 12.0

@export_group("Carrera")
## Inclinación hacia adelante (grados) a velocidad máxima.
@export var inclinacion_adelante := 18.0
## Cuánto se ladea en las curvas.
@export var ladeo_curva := 0.08
@export var ladeo_max := 0.45
@export var rebote_paso := 0.05
@export var vaiven_paso := 0.04
@export var frecuencia_paso := 1.4
## Inclinación hacia atrás (grados) al frenar.
@export var inclinacion_freno := 16.0

@export_group("Bola")
## false: el personaje se enrolla y gira (recomendado). true: vuelve a la esfera con textura.
@export var usar_bola_textura := false
## Segundos en pose de salto (brazos arriba) antes de enrollarse.
@export var retraso_giro := 0.06
## Segundos que tarda en enrollarse / desenrollarse.
@export var tiempo_enrollar := 0.07
## Cuánto baja el cuerpo en la pose agachada previa al salto (para que los pies sigan en el suelo).
@export var bajada_agachado := 0.15
## Igual, para la pose de estocada al saltar en movimiento.
@export var bajada_agachado_mov := 0.46
## Velocidades (m/s) entre las que se pasa de la pose quieta a la de movimiento.
@export var rango_salto_mov := Vector2(1.5, 5.0)
## Rastro de polvo continuo en los pies mientras derrapa al frenar.
@export var polvo_derrape := true
## Anillo de polvo al aterrizar (solo si cae a más de 'polvo_aterrizaje_min' m/s).
@export var polvo_aterrizaje := true
@export var polvo_aterrizaje_min := 7.0
## Polvo que levanta al despegar.
@export var polvo_al_saltar := true
## Cuánto se desplaza el modelo para que la bolita gire sobre su centro.
@export var centro_bolita := Vector3(0.0, 0.08, 0.17)
## Cuánto entrecierra los ojos al girar (0 = nada, 1 = cerrados).
@export var ojos_al_girar := 0.55
@export var giro_salto := 18.0
@export var giro_pisoton := 32.0
@export var escala_bola := 1.0
## Escala de la bola en el pisotón (alargada hacia abajo).
@export var escala_pisoton := Vector3(0.85, 1.2, 0.85)

@export_group("Impulso aereo")
## Duración de la voltereta hacia el frente (s) y cuánto mantiene la pose final
## (rodilla arriba y brazos abiertos) antes de volver a la pose de caída.
@export var duracion_mortal := 0.28
@export var duracion_pose_final := 0.35
## Inclinación del cuerpo en la pose final (grados, + = hacia atrás).
@export var inclinacion_pose_final := 0.0
## Escalando: inclinación hacia atrás (grados, para que la cabeza no choque con la pared)
## y distancia del eje del cuerpo a la pared (m).
@export var escalar_inclinacion := 9.0
@export var escalar_separacion := 0.24
## Wall jump (saltar desde la pared que escala): cuánto se echa hacia atrás el cuerpo (grados).
@export var wall_jump_inclinacion := 18.0
## Estela de aire mientras da la mortal.
@export var estela_impulso := true

@export_group("Squash")
@export var rigidez := 260.0
@export var amortiguacion := 16.0
@export var squash_max := 0.4

var _giro := 0.0
var _pitch := 0.0
var _roll := 0.0
var _escala := Vector3.ONE
var _squash := 0.0
var _squash_vel := 0.0
var _fase := 0.0
var _tiempo := 0.0
var _yaw_previo := 0.0
var _era_bola := false
var _desplazamiento := Vector3.ZERO
## 0..1: cuánto está enrollado (lo lee animacion_esqueleto.gd).
var bolita := 0.0
## 0..1: pose de despegue al iniciar el salto (lo lee animacion_esqueleto.gd).
var despegue := 0.0
## 0..1: agachado breve justo antes de despegar (lo lee animacion_esqueleto.gd).
var agacho := 0.0
## 0 = salto desde quieto, 1 = salto en movimiento (se fija al empezar a agacharse).
var prep_movimiento := 0.0
var _preparando_previo := false
var _t_bola := 0.0
var _desde_salto := false
var _pos_visual0 := Vector3.ZERO
var _ojos_previo := 0.0
var _polvo_derrape: CPUParticles3D
## 0..1: encogido durante la mortal del impulso aéreo (lo lee animacion_esqueleto.gd).
var mortal := 0.0
## 0..1: pose final tras la voltereta, rodilla arriba y brazos abiertos (lo lee animacion_esqueleto.gd).
var pose_final := 0.0
var _t_mortal := -1.0
## 0..1: cuánto está colgado de la lengua (lo lee animacion_esqueleto.gd).
var columpio := 0.0
## 0..1: cuánto está siendo jalado por la lengua hacia un punto (lo lee animacion_esqueleto.gd).
var jalon := 0.0
## 0..1: cuánto está escalando una pared (lo lee animacion_esqueleto.gd).
var escalar := 0.0
## 0..1: pose del salto hacia atrás desde la pared que escala (wall jump; lo lee animacion_esqueleto.gd).
var salto_pared := 0.0
var _t_salto_pared := -1.0
var _giro_ini := 0.0
var _giro_fin := 0.0

# Sin tipo a propósito: es el script momentum.gd del personaje.
@onready var jugador = owner
@onready var modelo: Node3D = get_parent() as Node3D
@onready var _visual: Node3D = get_node_or_null(nodo_modelo) as Node3D
@onready var _bola: Node3D = get_node_or_null(nodo_bola) as Node3D


func _ready() -> void:
	jugador.salto_iniciado.connect(_al_saltar)
	jugador.aterrizo.connect(_al_aterrizar)
	jugador.pisoton_impacto.connect(_al_impacto_pisoton)
	if jugador.has_signal("impulso_aire"):
		jugador.impulso_aire.connect(_al_impulso)
	if jugador.has_signal("salto_escalada"):
		jugador.salto_escalada.connect(func():
			_t_salto_pared = 0.0
			_squash_vel = 3.5)
	# La lengua de verdad (boca + lengua del modelo) sigue a la del controlador
	if jugador.has_signal("lengua_lanzada"):
		jugador.lengua_lanzada.connect(func(punto: Vector3):
			if _visual and _visual.has_method("lanzar_lengua"):
				_visual.lanzar_lengua(punto))
		jugador.lengua_soltada.connect(func():
			if _visual and _visual.has_method("retraer_lengua"):
				_visual.retraer_lengua(0.12))
	_yaw_previo = modelo.rotation.y
	if _visual:
		_pos_visual0 = _visual.position
	_mostrar_bola(false)
	if polvo_derrape:
		_crear_polvo_derrape()


func _al_saltar() -> void:
	_squash_vel = 4.0   # estirón al despegar
	_desde_salto = true
	_t_bola = 0.0
	if polvo_al_saltar and not usar_bola_textura and jugador.is_on_floor():
		_polvo()


## Impulso aéreo: voltereta hacia el frente que termina con la rodilla arriba y los brazos abiertos.
## Empieza desde el giro actual (si venía hecho bolita) y termina derecho.
func _al_impulso() -> void:
	_t_mortal = 0.0
	_giro_ini = fmod(_giro, TAU)
	if _giro_ini > 0.0:
		_giro_ini -= TAU
	_giro_fin = -TAU if _giro_ini >= -PI else -2.0 * TAU
	_squash_vel = 3.0
	if estela_impulso and not usar_bola_textura:
		_estela()


## Estela blanquecina que deja al dar la mortal (las partículas quedan en el mundo).
func _estela() -> void:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.amount = 20
	p.lifetime = 0.26
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.09
	p.scale_amount_max = 0.16
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1.0)); curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var m := SphereMesh.new(); m.radius = 0.5; m.height = 1.0; m.radial_segments = 8; m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.95, 1.0, 0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	add_child(p)
	p.position = Vector3.ZERO
	p.emitting = true
	get_tree().create_timer(duracion_mortal).timeout.connect(func(): if is_instance_valid(p): p.emitting = false)
	get_tree().create_timer(duracion_mortal + 0.6).timeout.connect(func(): if is_instance_valid(p): p.queue_free())


## Pequeña nube de polvo en los pies.
func _polvo() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 14
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0, -1.5, 0)
	p.damping_min = 3.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.42
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.6)); curva.add_point(Vector2(0.3, 1.0)); curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var m := SphereMesh.new(); m.radius = 0.5; m.height = 1.0; m.radial_segments = 8; m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.82, 0.72, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	jugador.get_parent().add_child(p)
	p.global_position = jugador.global_position + Vector3.UP * 0.05
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _crear_polvo_derrape() -> void:
	var p := CPUParticles3D.new()
	p.name = "PolvoDerrape"
	p.emitting = false
	p.local_coords = false
	p.amount = 40
	p.lifetime = 0.55
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -2.0, 0)
	p.damping_min = 2.5
	p.damping_max = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.34
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.4)); curva.add_point(Vector2(0.25, 1.0)); curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var m := SphereMesh.new(); m.radius = 0.5; m.height = 1.0; m.radial_segments = 8; m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.82, 0.72, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	jugador.add_child.call_deferred(p)
	_polvo_derrape = p


func _actualizar_polvo_derrape(vel_h: float) -> void:
	if _polvo_derrape == null or not _polvo_derrape.is_inside_tree():
		return
	var activo: bool = jugador.esta_frenando() and jugador.is_on_floor() and vel_h > 2.5
	_polvo_derrape.emitting = activo
	if activo:
		var v: Vector3 = jugador.velocity
		v.y = 0.0
		var dir := v.normalized()
		# Sale del pie de adelante, hacia adelante y arriba (el polvo "salta" por delante del talón)
		_polvo_derrape.global_position = jugador.global_position + dir * 0.45 + Vector3.UP * 0.06
		_polvo_derrape.direction = (dir * 0.8 + Vector3.UP).normalized()
		_polvo_derrape.speed_scale = clampf(vel_h / 10.0, 0.6, 1.4)


func _al_aterrizar(impacto: float) -> void:
	# El agachado del esqueleto ya amortigua; el aplastamiento es solo un toque extra
	_squash_vel = -clampf(impacto * 0.18, 0.6, 4.5)
	if polvo_aterrizaje and impacto >= polvo_aterrizaje_min:
		_anillo_polvo(impacto)


func _al_impacto_pisoton(impacto: float) -> void:
	_squash_vel = -clampf(impacto * 0.2, 3.0, 8.0)
	if polvo_aterrizaje:
		_anillo_polvo(maxf(impacto, 20.0))


## Anillo de polvo que se expande desde los pies; más grande cuanto más fuerte el impacto.
func _anillo_polvo(impacto: float) -> void:
	var k := smoothstep(polvo_aterrizaje_min, 25.0, impacto)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.local_coords = false
	p.amount = int(lerpf(8.0, 24.0, k))
	p.lifetime = lerpf(0.35, 0.7, k)
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.25
	p.emission_ring_inner_radius = 0.15
	p.emission_ring_height = 0.02
	p.direction = Vector3(1, 0.15, 0)
	p.spread = 180.0
	p.flatness = 0.85
	p.initial_velocity_min = lerpf(1.5, 3.5, k)
	p.initial_velocity_max = lerpf(2.5, 6.0, k)
	p.gravity = Vector3(0, 0.6, 0)
	p.damping_min = lerpf(4.0, 6.0, k)
	p.damping_max = lerpf(6.0, 9.0, k)
	p.scale_amount_min = lerpf(0.12, 0.22, k)
	p.scale_amount_max = lerpf(0.22, 0.36, k)
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5)); curva.add_point(Vector2(0.25, 1.0)); curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var m := SphereMesh.new(); m.radius = 0.5; m.height = 1.0; m.radial_segments = 8; m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.82, 0.72, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	# Gira particle "direction" alrededor del eje vertical: con spread 180 y flatness alto sale en anillo
	jugador.get_parent().add_child(p)
	p.global_position = jugador.global_position + Vector3.UP * 0.05
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _mostrar_bola(valor: bool) -> void:
	if not usar_bola_textura:
		valor = false   # el modelo nunca se oculta: se enrolla y gira él mismo
	if _visual:
		_visual.visible = not valor
	if _bola:
		_bola.visible = valor


func _physics_process(delta: float) -> void:
	_tiempo += delta
	var vel_h := Vector2(jugador.velocity.x, jugador.velocity.z).length()
	var t := clampf(vel_h / jugador.vel_max_correr, 0.0, 1.0)
	var suave := 1.0 - exp(-suavizado * delta)
	_actualizar_polvo_derrape(vel_h)

	# Velocidad de giro del personaje (para ladearse en curvas)
	var yaw := modelo.rotation.y
	var giro_yaw := angle_difference(_yaw_previo, yaw) / delta
	_yaw_previo = yaw

	var en_pisoton: bool = jugador.esta_en_pisoton()
	var girando: bool = jugador.en_bola() or en_pisoton
	var en_suelo: bool = jugador.esta_en_suelo() and jugador.is_on_floor()
	var en_pared: bool = jugador.esta_en_pared()
	var en_columpio: bool = jugador.has_method("esta_en_columpio") and jugador.esta_en_columpio()
	columpio = lerpf(columpio, 1.0 if en_columpio else 0.0, 1.0 - exp(-14.0 * delta))
	var en_jalon: bool = jugador.has_method("esta_en_jalon") and jugador.esta_en_jalon()
	jalon = lerpf(jalon, 1.0 if en_jalon else 0.0, 1.0 - exp(-18.0 * delta))
	var en_escalar: bool = jugador.has_method("esta_escalando") and jugador.esta_escalando()
	escalar = lerpf(escalar, 1.0 if en_escalar else 0.0, 1.0 - exp(-14.0 * delta))
	# Wall jump: empuja estirado, se arquea hacia atrás mientras gira y luego pasa a la pose de caída
	if _t_salto_pared >= 0.0:
		_t_salto_pared += delta
		salto_pared = smoothstep(0.0, 0.05, _t_salto_pared) * (1.0 - smoothstep(0.38, 0.6, _t_salto_pared))
		if _t_salto_pared > 0.6 or en_suelo or en_escalar:
			_t_salto_pared = -1.0
			salto_pared = 0.0

	if girando != _era_bola:
		_era_bola = girando
		_mostrar_bola(girando)

	# Despegue -> enrollarse -> girar
	if girando:
		_t_bola += delta
	else:
		_t_bola = 0.0
		_desde_salto = false
	var b_obj := 0.0
	var d_obj := 0.0
	if girando and not usar_bola_textura:
		var espera := retraso_giro if (_desde_salto and not en_pisoton) else 0.0
		b_obj = smoothstep(espera, espera + tiempo_enrollar, _t_bola)
		if _desde_salto and not en_pisoton:
			d_obj = 1.0 - b_obj
	elif not usar_bola_textura and _giro < -0.6 and _t_mortal < 0.0:
		b_obj = 1.0   # sigue enrollado hasta terminar la voltereta al aterrizar
	if b_obj >= bolita:
		bolita = b_obj
	else:
		bolita = move_toward(bolita, b_obj, delta / maxf(tiempo_enrollar, 0.01))
	var preparando: bool = jugador.has_method("esta_preparando_salto") and jugador.esta_preparando_salto()
	if preparando and not _preparando_previo:
		prep_movimiento = smoothstep(rango_salto_mov.x, rango_salto_mov.y, vel_h)
	_preparando_previo = preparando
	var a_obj := 1.0 if preparando else 0.0
	agacho = lerpf(agacho, a_obj, 1.0 - exp(-60.0 * delta))
	despegue = lerpf(despegue, d_obj, 1.0 - exp(-45.0 * delta))
	if _visual and not usar_bola_textura:
		_visual.position = _pos_visual0 + centro_bolita * bolita
		var ojos := bolita * ojos_al_girar
		if absf(ojos - _ojos_previo) > 0.001 and _visual.has_method("cerrar_ojos"):
			_visual.cerrar_ojos(ojos)
			_ojos_previo = ojos

	var pitch_obj := 0.0
	var roll_obj := 0.0
	var escala_obj := Vector3.ONE
	var rebote := 0.0
	var desplazamiento_obj := Vector3.ZERO

	# Voltereta del impulso aéreo: gira rápido al principio y frena al llegar a la pose final
	if _t_mortal >= 0.0:
		_t_mortal += delta
		var pr := clampf(_t_mortal / maxf(duracion_mortal, 0.01), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - pr, 1.6)
		# Sale de la bolita estirado (brazos en cruz) y termina con la rodilla arriba y los brazos abiertos
		mortal = smoothstep(0.0, 0.15, pr) * (1.0 - smoothstep(0.55, 0.9, pr))
		pose_final = smoothstep(0.55, 0.9, pr)
		var t_post := _t_mortal - duracion_mortal
		if t_post > duracion_pose_final:
			pose_final *= 1.0 - smoothstep(duracion_pose_final, duracion_pose_final + 0.25, t_post)
		var fin := t_post > duracion_pose_final + 0.25
		if en_suelo or en_pared or girando or fin:
			# Termina (o lo corta el aterrizaje / la pared / otro salto)
			if pr < 1.0 and not girando:
				_giro = fmod(lerpf(_giro_ini, _giro_fin, e), TAU)
			elif pr >= 1.0:
				_giro = 0.0
			_t_mortal = -1.0
			mortal = 0.0
			pose_final = 0.0
		else:
			_giro = lerpf(_giro_ini, _giro_fin, e) if pr < 1.0 else 0.0
	if girando:
		var w: float = giro_pisoton if en_pisoton else giro_salto
		var k := 1.0 if usar_bola_textura else bolita   # no gira hasta que se enrolla
		_giro = fmod(_giro - w * k * delta, TAU)   # negativo = voltereta hacia adelante
		escala_obj = escala_pisoton if en_pisoton else Vector3.ONE * escala_bola
		if not usar_bola_textura and _desde_salto and not en_pisoton:
			# Estirón vertical -> bolita alargada -> bolita redonda (el agachado ocurre antes, en el suelo)
			if bolita < 0.999:
				escala_obj = Vector3(0.9, 1.18, 0.9)
			elif _t_bola < retraso_giro + tiempo_enrollar + 0.06:
				escala_obj = Vector3(0.94, 1.1, 0.94)
	elif _t_mortal >= 0.0:
		# Durante la mortal el giro ya está puesto arriba; el cuerpo se estira un poco al patear
		escala_obj = Vector3(1.0 - 0.04 * pose_final, 1.0 + 0.06 * pose_final, 1.0 - 0.04 * pose_final)
		pitch_obj = deg_to_rad(inclinacion_pose_final) * pose_final
	else:
		if usar_bola_textura or _giro > -0.6:
			_giro = lerp_angle(_giro, 0.0, suave)  # volver a la posición normal
		else:
			# Terminar la voltereta hacia adelante para caer de pie (no deshacerla hacia atrás)
			_giro -= giro_salto * 1.6 * delta
			if _giro <= -TAU:
				_giro = 0.0
		if en_suelo or en_pared:
			# Alinear con la pendiente (o con la pared), relativa a la dirección del modelo
			var normal: Vector3 = jugador.normal_pared() if en_pared else jugador.get_floor_normal()
			var n_local: Vector3 = modelo.global_transform.basis.orthonormalized().inverse() * normal
			if en_pared:
				# Cuerpo en diagonal: pies sobre la pared, cabeza hacia afuera.
				# El modelo se desplaza lo justo para que los pies toquen la pared.
				var th := deg_to_rad(inclinacion_pared)
				pitch_obj = -deg_to_rad(inclinacion_pared_adelante)
				roll_obj = signf(-n_local.x) * th
				var n_h := Vector3(n_local.x, 0.0, n_local.z).normalized()
				desplazamiento_obj = n_h * (altura_pivote * sin(th) - contacto_pared)
			else:
				pitch_obj = atan2(n_local.z, n_local.y)
				roll_obj = atan2(-n_local.x, n_local.y)
			if jugador.esta_frenando():
				pitch_obj += deg_to_rad(inclinacion_freno)
			else:
				pitch_obj -= deg_to_rad(inclinacion_adelante) * t
			roll_obj += clampf(giro_yaw * ladeo_curva * t, -ladeo_max, ladeo_max)
			# Paso: rebote y vaivén
			if vel_h > 1.0:
				_fase += vel_h * frecuencia_paso * delta
				rebote = absf(sin(_fase)) * rebote_paso * t
				roll_obj += sin(_fase) * vaiven_paso * t
			# Respiración en reposo
			escala_obj.y += sin(_tiempo * 2.5) * 0.012 * (1.0 - t)
			# Agachado previo al salto: se aplasta
			if jugador.has_method("esta_preparando_salto") and jugador.esta_preparando_salto() and not usar_bola_textura:
				escala_obj = Vector3(1.04, 0.95, 1.04)
		elif en_escalar:
			# Escalando: cuerpo derecho frente a la pared, algo echado hacia atrás y acercado a ella
			pitch_obj = deg_to_rad(escalar_inclinacion)
			var n_l: Vector3 = modelo.global_transform.basis.orthonormalized().inverse() * (-jugador.normal_escalar())
			var n_h := Vector3(n_l.x, 0.0, n_l.z).normalized()
			desplazamiento_obj = n_h * maxf(float(jugador.dist_escalar()) - escalar_separacion, 0.0)
		elif en_columpio or en_jalon:
			# Colgado o jalado por la lengua: el cuerpo se alinea con ella (la cabeza apunta al ancla)
			var boca: Vector3 = jugador.global_position + Vector3.UP * float(jugador.altura_boca)
			var d: Vector3 = (jugador.ancla_lengua() - boca).normalized()
			var d_local: Vector3 = modelo.global_transform.basis.orthonormalized().inverse() * d
			var k_al := 0.85 if en_columpio else 0.95
			pitch_obj = atan2(d_local.z, d_local.y) * k_al
			roll_obj = atan2(-d_local.x, d_local.y) * k_al
		else:
			# En el aire sin estar hecho bolita: algo hacia atrás al caer, adelante si va rápido,
			# y se estira un poco cuanto más rápido cae
			var vy: float = jugador.velocity.y
			var k_rap := smoothstep(10.0, 22.0, vel_h)
			var k_cae := smoothstep(2.0, 16.0, -vy)
			pitch_obj = deg_to_rad(lerpf(lerpf(3.0, 9.0, k_cae), -14.0, k_rap))
			escala_obj = Vector3(1.0 - 0.03 * k_cae, 1.0 + 0.06 * k_cae, 1.0 - 0.03 * k_cae)
			# Wall jump: el cuerpo se echa hacia atrás (arqueado) y se estira
			pitch_obj = lerpf(pitch_obj, deg_to_rad(wall_jump_inclinacion), salto_pared)
			escala_obj = escala_obj.lerp(Vector3(0.95, 1.08, 0.95), salto_pared)

	# Squash & stretch con un muelle amortiguado
	var aceleracion := -rigidez * _squash - amortiguacion * _squash_vel
	_squash_vel += aceleracion * delta
	_squash = clampf(_squash + _squash_vel * delta, -squash_max, squash_max)

	_pitch = lerpf(_pitch, pitch_obj, suave)
	_roll = lerpf(_roll, roll_obj, suave)
	var rapido: bool = (_desde_salto and _t_bola < retraso_giro + tiempo_enrollar + 0.1) \
		or (jugador.has_method("esta_preparando_salto") and jugador.esta_preparando_salto())
	_escala = _escala.lerp(escala_obj, (1.0 - exp(-45.0 * delta)) if rapido else suave)

	rotation = Vector3(_giro + _pitch, 0.0, _roll)
	scale = _escala * Vector3(1.0 - _squash * 0.5, 1.0 + _squash, 1.0 - _squash * 0.5)
	# Mantener los pies (o la base de la bola) en el suelo aunque cambie la escala vertical
	var altura := radio_bola if girando else altura_pivote
	if not usar_bola_textura:
		altura = lerpf(altura_pivote, radio_bola, bolita)
	_desplazamiento = _desplazamiento.lerp(desplazamiento_obj, suave)
	position = Vector3(_desplazamiento.x, altura * scale.y + rebote - lerpf(bajada_agachado, bajada_agachado_mov, prep_movimiento) * agacho, _desplazamiento.z)
