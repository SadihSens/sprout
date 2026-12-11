extends Node3D
## Cara de Sprout: ojos, parpadeo, boca y lengua (Godot 4).
## Ponlo en la raíz de la escena importada desde sprout.glb (o en cualquier
## nodo padre del MeshInstance3D). Busca solo la malla con el blend shape
## "Parpadeo" y el material "Ojos".
##
## Uso desde otro script:
##   $Sprout.parpadear()                      # un parpadeo
##   $Sprout.mirar(Vector2(1, 0))             # mira a SU derecha
##   $Sprout.mirar(Vector2(0, 1))             # mira hacia arriba
##   $Sprout.cerrar_ojos(0.5)                 # ojos entrecerrados (0 = abiertos, 1 = cerrados)
##   $Sprout.guinar("L")                    # guiña el ojo izquierdo
##   $Sprout.abrir_boca(1.0)                  # 0 = cerrada, 1 = abierta
##   $Sprout.lanzar_lengua(punto_global)      # abre la boca y estira la lengua hasta el punto
##   $Sprout.retraer_lengua()                 # la recoge y cierra la boca
## Señales: lengua_pegada(punto) cuando la punta llega; lengua_recogida al terminar.
## Mientras está pegada, la lengua sigue apuntando al punto aunque el personaje se mueva
## (útil para jalarse hacia él o columpiarse).

signal lengua_pegada(punto: Vector3)
signal lengua_recogida

@export var parpadeo_automatico := true
@export var intervalo_min := 2.0          ## segundos entre parpadeos
@export var intervalo_max := 5.0
@export var duracion_parpadeo := 0.2      ## segundos (cerrar + mantener + abrir)
## Probabilidad de hacer un parpadeo doble.
@export var prob_doble := 0.18
@export var rango_mirada := Vector2(0.05, 0.05)  ## desplazamiento máximo de la textura del iris

var _mesh: MeshInstance3D
var _mat_ojos: ShaderMaterial
var _cierre_l := 0.0
var _cierre_r := 0.0
var _tw_parpadeo: Tween
const SHADER_OJOS := preload("res://ojos_parpadeo.gdshader")
var _idx := {}                 # nombre del blend shape -> índice
var _cierre_base := 0.0        # párpados entrecerrados de forma permanente
var _tiempo := 0.0
var _parpadeando := false

@export var velocidad_lengua := 60.0      ## metros por segundo al salir
@export var alcance_lengua := 17.0        ## distancia máxima

const LARGO_BASE := 0.1                   # largo del modelo de la lengua sin estirar (m)
var _raiz: Node3D
var _cuerpo: Node3D
var _punta: Node3D
var _objetivo := Vector3.ZERO
var _fraccion := 0.0                      # 0 = recogida, 1 = llega al objetivo
var _lengua_pegada := false
var _tw_lengua: Tween

func _ready() -> void:
	_mesh = _buscar_malla(self)
	if _mesh == null:
		push_warning("sprout_cara: no encontré una malla con el blend shape 'Parpadeo'")
		return
	_raiz = find_child("Lengua_Raiz", true, false) as Node3D
	_cuerpo = find_child("Lengua_Cuerpo", true, false) as Node3D
	_punta = find_child("Lengua_Punta", true, false) as Node3D
	if _raiz:
		_raiz.visible = false
	for n in ["Parpadeo", "Parpadeo_L", "Parpadeo_R", "Boca_Abierta"]:
		_idx[n] = _mesh.find_blend_shape_by_name(n)
	# Los ojos usan un shader que pinta el párpado sobre la superficie del ojo (y mueve el iris).
	# La malla de párpado con blend shape se deja quieta: se metía dentro del ojo al parpadear.
	var m := _mesh.mesh
	var col_parpado = null
	var col_borde = null
	var i_ojos := -1
	for i in m.get_surface_count():
		var mat := m.surface_get_material(i) as BaseMaterial3D
		if mat == null:
			continue
		match mat.resource_name:
			"Ojos": i_ojos = i
			"Parpado": col_parpado = mat.albedo_color
			"Ojo_Borde": col_borde = mat.albedo_color
	if i_ojos >= 0:
		var original := m.surface_get_material(i_ojos) as BaseMaterial3D
		_mat_ojos = ShaderMaterial.new()
		_mat_ojos.shader = SHADER_OJOS
		_mat_ojos.set_shader_parameter("tex_ojos", original.albedo_texture)
		if col_parpado != null:
			_mat_ojos.set_shader_parameter("color_parpado", col_parpado)
		if col_borde != null:
			_mat_ojos.set_shader_parameter("color_borde", col_borde)
		_mesh.set_surface_override_material(i_ojos, _mat_ojos)
	for n in ["Parpadeo", "Parpadeo_L", "Parpadeo_R"]:
		if _idx.get(n, -1) >= 0:
			_mesh.set_blend_shape_value(_idx[n], 0.0)
	if _mat_ojos == null:
		push_warning("sprout_cara: no encontré el material 'Ojos'")
	_tiempo = randf_range(intervalo_min, intervalo_max)

func _process(delta: float) -> void:
	if _raiz and _raiz.visible:
		_actualizar_lengua()
	if not parpadeo_automatico or _mesh == null or _parpadeando:
		return
	_tiempo -= delta
	if _tiempo <= 0.0:
		parpadear()
		_tiempo = randf_range(intervalo_min, intervalo_max)

## Un parpadeo completo de ambos ojos (a veces doble).
func parpadear() -> void:
	_animar_cierre("Parpadeo", duracion_parpadeo, randf() < prob_doble)

## Guiño de un solo ojo: "L" (izquierdo del personaje) o "R".
func guinar(lado: String) -> void:
	_animar_cierre("Parpadeo_" + lado, duracion_parpadeo * 3.0)

## 0 = ojos abiertos, 1 = cerrados. Útil para cara de sueño o enojo.
func cerrar_ojos(cantidad: float) -> void:
	_cierre_base = clampf(cantidad, 0.0, 1.0)
	if _mat_ojos:
		_mat_ojos.set_shader_parameter("cierre_l", maxf(_cierre_l, _cierre_base))
		_mat_ojos.set_shader_parameter("cierre_r", maxf(_cierre_r, _cierre_base))

## Dirección de la mirada desde el punto de vista del personaje.
## x: -1 = su izquierda, 1 = su derecha. y: -1 = abajo, 1 = arriba.
func mirar(direccion: Vector2) -> void:
	if _mat_ojos == null:
		return
	var d := direccion.limit_length(1.0)
	_mat_ojos.set_shader_parameter("mirada", Vector2(d.x * rango_mirada.x, d.y * rango_mirada.y))

## 0 = boca cerrada, 1 = abierta.
func abrir_boca(cantidad: float) -> void:
	_set_shape("Boca_Abierta", clampf(cantidad, 0.0, 1.0))

## Abre la boca y estira la lengua hasta un punto en coordenadas globales.
## Devuelve false si el punto está fuera de alcance.
func lanzar_lengua(punto_global: Vector3) -> bool:
	if _raiz == null:
		return false
	var dist := _raiz.global_position.distance_to(punto_global)
	if dist > alcance_lengua:
		return false
	_objetivo = punto_global
	_lengua_pegada = false
	_raiz.visible = true
	if _tw_lengua: _tw_lengua.kill()
	_tw_lengua = create_tween()
	_tw_lengua.tween_method(_set_fraccion, _fraccion, 1.0, maxf(dist / velocidad_lengua, 0.05))
	_tw_lengua.tween_callback(func():
		_lengua_pegada = true
		lengua_pegada.emit(_objetivo))
	return true

## Recoge la lengua y cierra la boca.
func retraer_lengua(duracion := 0.15) -> void:
	if _raiz == null or not _raiz.visible:
		return
	_lengua_pegada = false
	if _tw_lengua: _tw_lengua.kill()
	_tw_lengua = create_tween()
	_tw_lengua.tween_method(_set_fraccion, _fraccion, 0.0, duracion)
	_tw_lengua.tween_callback(func():
		_raiz.visible = false
		lengua_recogida.emit())

func esta_pegada() -> bool:
	return _lengua_pegada

func _set_fraccion(f: float) -> void:
	_fraccion = f
	abrir_boca(minf(f * 4.0, 1.0))        # la boca se abre rápido al inicio
	_actualizar_lengua()

func _actualizar_lengua() -> void:
	var origen := _raiz.global_position
	var hacia := _objetivo - origen
	var dist := hacia.length() * _fraccion
	if hacia.length() > 0.001:
		var arriba := Vector3.UP if absf(hacia.normalized().dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
		_raiz.look_at(_objetivo, arriba, true)   # +Z del modelo apunta al objetivo
	var escala := _raiz.global_transform.basis.get_scale().z
	var largo := maxf(dist / maxf(escala, 0.0001), 0.001)
	_cuerpo.scale = Vector3(1, 1, largo / LARGO_BASE)
	_punta.position = Vector3(0, 0, largo)

## Parpadeo con ritmo natural: cierra rápido, se queda un instante cerrado y abre más despacio.
func _animar_cierre(shape: String, duracion := duracion_parpadeo, doble := false) -> void:
	if _mesh == null:
		return
	_parpadeando = true
	if _tw_parpadeo:
		_tw_parpadeo.kill()
	_tw_parpadeo = create_tween()
	var veces := 2 if doble else 1
	for n in veces:
		var d := duracion * (0.8 if doble else 1.0)
		_tw_parpadeo.tween_method(_cierre_parpado.bind(shape), 0.0, 1.0, d * 0.32) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tw_parpadeo.tween_interval(d * 0.13)
		_tw_parpadeo.tween_method(_cierre_parpado.bind(shape), 1.0, 0.0, d * 0.55) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if n < veces - 1:
			_tw_parpadeo.tween_interval(0.07)
	_tw_parpadeo.finished.connect(func():
		_parpadeando = false
		_set_shape(shape, 0.0))

func _cierre_parpado(v: float, shape: String) -> void:
	_set_shape(shape, v)

func _set_shape(shape: String, valor: float) -> void:
	if shape.begins_with("Parpadeo"):
		# Los párpados van por el shader de los ojos (el cierre base de cerrar_ojos se respeta)
		if shape == "Parpadeo":
			_cierre_l = valor
			_cierre_r = valor
		elif shape == "Parpadeo_L":
			_cierre_l = valor
		else:
			_cierre_r = valor
		if _mat_ojos:
			_mat_ojos.set_shader_parameter("cierre_l", maxf(_cierre_l, _cierre_base))
			_mat_ojos.set_shader_parameter("cierre_r", maxf(_cierre_r, _cierre_base))
		return
	var i: int = _idx.get(shape, -1)
	if i >= 0:
		_mesh.set_blend_shape_value(i, valor)

func _buscar_malla(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and n.mesh and n.find_blend_shape_by_name("Parpadeo") >= 0:
		return n
	for c in n.get_children():
		var r := _buscar_malla(c)
		if r:
			return r
	return null
