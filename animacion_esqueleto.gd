extends Node
## Animación procedural de esqueleto: reposo, caminar, correr, caída, frenado y agachado al aterrizar.
##
## Es independiente del personaje: solo necesita un Skeleton3D dentro del nodo indicado y los
## NOMBRES DE LOS HUESOS (diccionario "huesos"). Para un personaje nuevo cambia esos nombres en el
## Inspector (o deja un rol vacío para ignorarlo). Si el personaje nuevo ya trae animaciones
## propias (AnimationPlayer/AnimationTree), puedes desactivar este nodo.
##
## Los ejes (derecha/arriba/adelante) se calculan solos a partir de cómo está colocado el modelo,
## así que no importa hacia dónde mire el modelo original.

## Nodo donde buscar el Skeleton3D (por defecto el Pivote, padre de este nodo).
@export var buscar_en: NodePath = ^".."
## rol -> nombre del hueso. Si el nombre exacto no existe se busca uno que termine igual.
@export var huesos: Dictionary = {
	"muslo_d": "Thigh_R", "rodilla_d": "Calf_R", "pie_d": "Foot_R",
	"muslo_i": "Thigh_L", "rodilla_i": "Calf_L", "pie_i": "Foot_L",
	"brazo_d": "UpperArm_R", "codo_d": "ForeArm_R",
	"brazo_i": "UpperArm_L", "codo_i": "ForeArm_L",
	"columna": "Spine", "pecho": "Spine1", "cabeza": "Head",
}

@export_group("Locomoción")
## Poses clave de caminar / correr / sprint / idle (ver poses_locomocion.gd).
@export var poses: Script = preload("res://poses_locomocion.gd")
## Metros que recorre en un ciclo completo (2 pasos) al caminar, correr y en sprint.
@export var zancada_caminar := 1.5
@export var zancada_correr := 2.7
@export var zancada_sprint := 4.0
## Tope de ciclos por segundo (a muy alta velocidad las piernas no van más rápido que esto).
@export var frecuencia_max := 3.4
@export var frecuencia_max_sprint := 4.6
## Velocidades (m/s) entre las que se pasa de caminar a correr.
@export var rango_caminar_correr := Vector2(3.0, 9.0)
## Velocidades (m/s) entre las que se pasa de correr al sprint (brazos atrás).
@export var rango_sprint := Vector2(19.0, 24.0)
## Multiplicador de la amplitud de todos los movimientos de locomoción.
@export_range(0.0, 2.0) var intensidad := 1.0

@export_group("Idle")
@export var respiracion := 1.0
## Cada cuántos segundos (aprox.) mira a un lado.
@export var intervalo_mirar := Vector2(3.5, 7.0)
@export var angulo_mirar := 28.0
## Balanceo de los brazos hacia adelante y atrás (grados) y ciclos por segundo.
@export var balanceo_brazos := 22.0
@export var ritmo_idle := 0.62
## Rebote de las rodillas al ritmo de los brazos (m).
@export var rebote_idle := 0.014
## Segundos quieto antes del primer estiramiento de piernas, y cada cuánto lo repite.
@export var tiempo_estiramiento := 6.0
@export var intervalo_estiramiento := Vector2(10.0, 16.0)
## Estiramiento: cuánto abre el pie (m), cuánto baja la cadera (m) y cuánto se desplaza de lado (m).
@export var estiramiento_ancho := 0.26
@export var estiramiento_bajada := 0.13
@export var estiramiento_lateral := 0.13
## Altura del tobillo sobre el suelo estando de pie (m).
@export var idle_tobillo := 0.135

@export_group("Aire (grados)")
## Subiendo (lanzado por un resorte, rampa, etc.): brazos arriba, una pierna recogida.
@export var aire_brazos := 5.0
@export var aire_brazos_apertura := 138.0
@export var aire_muslo := 30.0
@export var aire_rodilla := 35.0
@export_subgroup("Caída")
## Velocidad vertical (m/s) a la que la caída llega a su máxima intensidad.
@export var caida_vel_max := 14.0
## Brazos agitándose arriba al caer (grados) y amplitud del aleteo.
@export var caida_brazos := 0.0
@export var caida_aleteo := 35.0
## Apertura lateral de los brazos al caer (110 = arriba en "V" sobre la cabeza).
@export var caida_apertura := 130.0
## Pedaleo de piernas al caer: velocidad (ciclos/s) y amplitud (grados).
@export var caida_pedaleo := 1.6
@export var caida_pedaleo_amp := 36.0
## Cuánto mira hacia abajo al caer (grados).
@export var caida_mirar_abajo := 14.0
@export_subgroup("Aire a alta velocidad")
## Velocidades horizontales (m/s) en las que pasa a la pose de "planeo" (brazos atrás, cuerpo adelante).
@export var aire_rango_rapido := Vector2(10.0, 22.0)
@export_subgroup("Antes de aterrizar")
## Segundos antes del impacto en que estira las piernas y abre los brazos para aterrizar.
@export var anticipar_aterrizaje := 0.28

@export_group("Frenado y aterrizaje (grados)")
@export_subgroup("Derrape al frenar")
## Pierna de adelante estirada clavando el talón; la de atrás doblada bajo el cuerpo.
@export var freno_muslo := 55.0
@export var freno_rodilla_atras := 80.0
## Distancia del pie de adelante frente a la cadera (m) y cuánto levanta la punta (grados).
@export var freno_pie_adelante := 0.55
@export var freno_talon := 28.0
## Cuánto baja la cadera (m).
@export var freno_bajada := 0.22
## Inclinación hacia atrás del torso (grados por hueso) y giro hacia la pierna de adelante.
@export var freno_espalda := 11.0
@export var freno_torsion := 16.0
## Brazos abiertos para equilibrarse: uno adelante y arriba, el otro atrás.
@export var freno_brazo := 30.0
@export var freno_brazo_atras := 55.0
@export var freno_codo := 25.0
## Cuánto se abren los brazos hacia los lados (grados).
@export var freno_abrir := 50.0
## Aleteo de brazos (grados) mientras derrapa.
@export var freno_aleteo := 9.0
## Velocidades (m/s) entre las que el derrape pasa de suave a completo.
@export var freno_rango_vel := Vector2(1.0, 6.0)
@export_subgroup("Aterrizaje")
@export var agachado_muslo := 55.0
@export var agachado_rodilla := 100.0
## Impactos (m/s de caída) entre los que pasa de aterrizaje suave a fuerte.
@export var aterr_rango_impacto := Vector2(5.0, 22.0)
## Cuánto baja la cadera en el agachado completo (m); los pies quedan plantados con IK.
@export var aterr_bajada := 0.26
## En un aterrizaje fuerte se queda agachado este tiempo (s) antes de levantarse.
@export var aterr_pausa := 0.14
## Torso hacia adelante, brazos abiertos/abajo y cabeza que cae con retraso (grados).
@export var aterr_espalda := 16.0
@export var aterr_brazo := 20.0
@export var aterr_brazo_abrir := 55.0
@export var aterr_cabeza := 16.0
## Si aterriza corriendo a más de esta velocidad (m/s) no se detiene: solo amortigua y sigue corriendo.
@export var aterr_rango_correr := Vector2(4.0, 11.0)

@export_group("Preparar salto (grados)")
## Pose agachada en el suelo antes de despegar: torso adelante, brazos atrás.
@export var prep_muslo := 60.0
@export var prep_rodilla := 100.0
@export var prep_brazo := 80.0       ## hacia atrás
@export var prep_codo := 12.0
@export var prep_espalda := 24.0     ## inclinación adelante por hueso (columna y pecho)
@export var prep_cabeza := 30.0      ## levanta la cabeza para mirar al frente

@export_group("Preparar salto en movimiento (grados)")
## Estocada a mitad de zancada: pierna de adelante doblada, la de atrás estirada,
## un brazo bajo hacia adelante y el otro atrás y arriba.
@export var mov_muslo_adelante := 70.0
@export var mov_rodilla_adelante := 105.0
@export var mov_muslo_atras := -30.0
@export var mov_rodilla_atras := 55.0
@export var mov_brazo_bajo := 55.0      ## brazo que baja hacia adelante
@export var mov_codo_bajo := 10.0
@export var mov_brazo_atras := 95.0     ## brazo que va atrás y arriba
@export var mov_codo_atras := 25.0
@export var mov_espalda := 22.0   ## se suma a la inclinación de carrera del Pivote
@export var mov_torsion := 12.0
## Inclinación adelante de la cadera (necesita el rol "cadera"; las piernas se corrigen con IK).
@export var mov_cadera := 28.0
@export var mov_cabeza := 55.0

@export_group("Preparar salto en movimiento (IK)")
## Mano y pies se colocan sobre el suelo con cinemática inversa.
@export var ik_activo := true
## Mano baja: adelante y hacia afuera del hombro (m).
@export var mano_adelante := 0.08
@export var mano_afuera := 0.1
## Altura de la muñeca sobre el suelo (los dedos tocan el piso).
@export var mano_altura := 0.06
## Pies: cuánto adelante va el de adelante y cuánto atrás el de atrás (m, desde la cadera).
@export var pie_adelante := 0.2
@export var pie_atras := 0.36
## Altura del tobillo sobre el suelo.
@export var tobillo_altura := 0.07
## El pie de atrás apoya solo la punta (talón levantado, grados).
@export var talon_atras := 35.0
## La palma de la mano baja se apoya plana en el suelo.
@export var palma_al_suelo := true
## Hacia dónde apuntan los dedos de la mano apoyada (0 = adelante, 90 = hacia afuera).
@export var dedos_angulo := 35.0

@export_group("Carrera de pared")
## Curva del torso hacia la pared (grados por hueso: columna y pecho) para que la mano la alcance.
@export var pared_curva := 34.0
## Mano que roza la pared: cuánto atrás y abajo del hombro se apoya (m).
@export var pared_mano_atras := 0.12
@export var pared_mano_abajo := 0.1
## Brazo libre (lado de afuera): hacia atrás y abierto para equilibrar (grados).
@export var pared_brazo_libre := 55.0
@export var pared_brazo_abrir := 35.0
## Polvo que suelta la mano al rozar la pared.
@export var pared_polvo := true

@export_group("Cabeza")
## La cabeza siempre mira hacia donde va el cuerpo (cancela el giro del torso).
@export var cabeza_al_frente := true

@export_group("Despegue (grados)")
## Pose breve al despegar, antes de enrollarse.
@export var despegue_brazos := 160.0
@export var despegue_muslo := -8.0
@export var despegue_rodilla := 5.0
@export var despegue_cabeza := 12.0

@export_group("Bolita (grados)")
@export_group("Voltereta (impulso aereo)")
## Durante la vuelta va estirado: piernas largas (la derecha algo adelantada) y brazos en cruz (grados).
@export var mortal_muslo := 24.0
@export var mortal_rodilla := 6.0
@export var mortal_muslo_otra := -10.0
@export var mortal_rodilla_otra := 28.0
@export var mortal_pie := 30.0
@export var mortal_brazo := 4.0
@export var mortal_brazo_abrir := 82.0
@export var mortal_codo := 10.0
## + = arquea la espalda hacia atrás.
@export var mortal_espalda := 6.0
@export var mortal_cabeza := 6.0
## Pose al terminar la voltereta: rodilla derecha arriba (suela al frente), pierna izquierda
## estirada hacia abajo y brazos abiertos a los lados.
@export var final_muslo := 88.0
@export var final_rodilla := 128.0
## Cuánto abre hacia afuera la rodilla levantada (grados).
@export var final_muslo_abrir := 16.0
@export var final_pie := 40.0
@export var final_muslo_atras := -6.0
@export var final_rodilla_atras := 8.0
@export var final_pie_atras := 30.0
@export var final_brazo := 10.0
@export var final_brazo_abrir := 58.0
@export var final_codo := 22.0
## + = espalda hacia atrás.
@export var final_espalda := 3.0
@export var final_cabeza := 4.0

@export_group("Columpio (lengua)")
## Piernas: atrás al bajar y adelante al subir (como en un columpio), en grados.
@export var columpio_muslo := Vector2(-12.0, 40.0)
@export var columpio_rodilla := Vector2(35.0, 12.0)
## Brazos abiertos para equilibrarse.
@export var columpio_brazo := 28.0
@export var columpio_brazo_abrir := 55.0
@export var columpio_codo := 35.0
## La cabeza mira hacia arriba (hacia donde sale la lengua).
@export var columpio_cabeza := 22.0

@export_group("Jalon (lengua)")
## Volando hacia el punto: piernas estiradas hacia atrás, brazos pegados atrás (grados).
@export var jalon_muslo := -14.0
@export var jalon_rodilla := 14.0
@export var jalon_brazo := -42.0
@export var jalon_brazo_abrir := 18.0
@export var jalon_codo := 12.0
@export var jalon_cabeza := 16.0

@export_group("Borde de plataforma")
## Quieto al borde de una plataforma (mirando hacia el vacío): de puntillas sobre el pie derecho,
## la otra pierna estirada atrás y enrollada hacia arriba, inclinado al frente y con la mano
## derecha en la frente como visera, mirando a lo lejos.
@export var borde_activo := true
## Cuánto delante de los pies se busca el vacío (m) y caída mínima para considerarlo borde (m).
@export var borde_distancia := 0.5
@export var borde_caida := 1.2
## Pierna levantada (grados).
@export var borde_muslo_atras := -36.0
@export var borde_rodilla_atras := 110.0
@export var borde_pie_atras := 40.0
## Pie de apoyo de puntillas: talón arriba y la parte de adelante (metatarso y dedos) plana en el piso.
## Inclinación del pie bajo la horizontal (grados) y altura de la articulación de los dedos (m).
@export var borde_pie_angulo := 50.0
@export var borde_altura_dedos := 0.07
## Torso inclinado al frente y cabeza levantada para mirar lejos (grados).
@export var borde_espalda := 26.0
@export var borde_cabeza := 14.0
## Brazo libre (izquierdo) atrás y abierto para equilibrarse.
@export var borde_brazo_libre := -30.0
@export var borde_brazo_abrir := 58.0
## Punto de la frente (sobre el ojo derecho) que tocan los dedos, relativo al hueso de la cabeza (m): afuera, arriba, adelante.
## Va por delante de la cara (que sobresale ~0.25 m) para que la mano no la atraviese.
@export var borde_mano := Vector3(0.17, 0.24, 0.35)
## Cuánto se estira el brazo para alcanzar la frente (1 = nada; estilo caricatura).
@export var borde_estirar_brazo := 1.25
## Cuánto sube y se adelanta el hombro derecho para que la mano alcance la frente (m).
@export var borde_hombro := Vector2(0.11, 0.07)

@export_group("Escalar")
## Escalada a impulsos (sincronizada con la fase de momentum.gd): pausa agazapado y luego un empujón
## en el que las piernas se estiran y un brazo (alternando) sale disparado hacia arriba.
## Manos: altura sobre el hombro en la pausa, cuánto sube la que se estira (m) y separación lateral (m).
@export var escalar_mano_alto := 0.04
@export var escalar_alcance_mano := 0.42
@export var escalar_mano_sep := 0.2
## Pies: uno apoyado en la pared con la punta (el talón queda afuera, sin tocarla) y el otro un poco más
## abajo; se intercambian en cada impulso. Altura bajo la cadera del pie apoyado y del pie bajo (m),
## cuánto bajan al estirarse en el impulso (m), separación lateral (m) y distancia del tobillo a la pared (m).
@export var escalar_pie_alto := 0.26
@export var escalar_pie_bajo := 0.44
@export var escalar_pie_estira := 0.22
@export var escalar_pie_sep := 0.14
@export var escalar_pie_pared := 0.27
@export var escalar_pie_pared_bajo := 0.33
## La cabeza mira hacia arriba (grados) y los brazos se estiran un poco para alcanzar la pared.
@export var escalar_cabeza := 24.0
@export var escalar_estirar := 1.2
@export_group("Wall jump (desde la escalada)")
## Piernas estiradas hacia atrás tras empujar la pared (la izquierda algo doblada), brazos abiertos hacia
## arriba, espalda arqueada y cabeza hacia atrás (grados).
@export var wj_muslo := -30.0
@export var wj_rodilla := 10.0
@export var wj_rodilla_otra := 70.0
@export var wj_brazo := -60.0
@export var wj_brazo_abrir := 112.0
@export var wj_codo := 18.0
@export var wj_espalda := 14.0
@export var wj_cabeza := 16.0

@export_group("Bolita")
## Pose hecho bolita mientras gira en el aire.
@export var bolita_muslo := 115.0
@export var bolita_rodilla := 140.0
@export var bolita_pie := 35.0
@export var bolita_brazo := 70.0
@export var bolita_codo := 110.0
@export var bolita_espalda := 28.0   ## por cada hueso (columna y pecho)
@export var bolita_cabeza := 30.0

var jugador   # script momentum.gd del personaje (sin tipo a propósito)
var _prep_activo := false
var _k_freno_vel := 0.0
var _w_pared := 0.0
# Aire
var _k_sube := 0.0
var _k_cae := 0.0
var _k_aire_rapido := 0.0
var _k_aterriza := 0.0
var _fase_aire := 0.0
var _t_aire := 0.0
var _lado_pared := 0         # brazo que toca la pared (0 = derecho)
var _polvo_pared: CPUParticles3D
var _mano_en_pared := false
var _punto_pared := Vector3.ZERO
var _dir_pared_polvo := Vector3.UP
var _lado_freno := 0          # pierna que va adelante en el derrape (0 = derecha)
var _freno_activo := false
var _adelante := Vector3.FORWARD
var _manos: Array[int] = []
var _dedos: Array = []          # [idx, signo, rest_local, rest_global, es_pulgar]
var _k_sprint := 0.0
var _escala_sk := 1.0
var _P                          # tablas de poses
# Idle
var _t_idle := 0.0
var _mirar := 0.0
var _mirar_obj := 0.0
var _t_mirar := 4.0
var _t_quieto := 0.0
var _estirando := false
var _t_estirar := 0.0
var _t_prox_estirar := 6.0
var _est := Vector3.ZERO        # estiramiento actual: x = pie abierto (0..1), y = lado (-1..1, + = derecha), z = pulso
var _w_estirar := 0.0
var _w_idle_loc := 0.0
var _incl_pie := -1.0           # inclinación del hueso del pie en reposo (rad); se calcula al usarla
var _w_borde := 0.0             # 0..1: pose de asomarse al borde
const _DUR_ESTIRAR := 5.6
var _mirar_extra := 0.0         # yaw de la cabeza que se suma después de "cabeza al frente"
var _lado_adelante := 0   # 0 = derecha, 1 = izquierda
var _sk: Skeleton3D
var _huesos := {}
var _derecha := Vector3.RIGHT
var _arriba := Vector3.UP
var _fase := 0.0
var _tiempo := 0.0
var _w_mov := 0.0
var _w_aire := 0.0
var _w_freno := 0.0
var _k_correr := 0.0
var _agachar := 0.0
var _agachar_vel := 0.0
var _k_imp := 0.0          # fuerza del último aterrizaje (0 suave .. 1 fuerte)
var _t_aterr := 99.0       # tiempo desde el último aterrizaje
var _cab_lag := 0.0        # cabeza que sigue al agachado con retraso
var _brazo_lag := 0.0      # brazos que siguen al agachado con retraso


func _ready() -> void:
	jugador = owner
	var contenedor := get_node_or_null(buscar_en)
	var lista: Array = contenedor.find_children("*", "Skeleton3D", true, false) if contenedor else []
	if lista.is_empty():
		push_warning("AnimacionEsqueleto: no se encontró ningún Skeleton3D.")
		set_process(false)
		return
	_sk = lista[0]
	_calcular_ejes()
	for rol in huesos:
		_registrar(rol, huesos[rol])
	# Manos: solo las toca la IK, así que se devuelven a su reposo cada cuadro
	for s in ["_d", "_i"]:
		var hc = _huesos.get("codo" + s)
		if hc != null:
			var hijos := _sk.get_bone_children(hc["idx"])
			if not hijos.is_empty():
				_manos.append(hijos[0])
	_P = poses.new() if poses else null
	_escala_sk = _sk.global_transform.basis.get_scale().y
	# Dedos (por nombre, si existen): se cierran en puño al correr
	for lado in [["Right", 1.0], ["Left", -1.0]]:
		for dedo in ["Index", "Middle", "Ring", "Little"]:
			for parte in ["Proximal", "Intermediate"]:
				var i := _sk.find_bone(lado[0] + dedo + parte)
				if i >= 0:
					_dedos.append([i, lado[1], _quat(_sk.get_bone_rest(i)), _quat(_sk.get_bone_global_rest(i)), false])
		for parte in ["ThumbProximal", "ThumbDistal"]:
			var i := _sk.find_bone(lado[0] + parte)
			if i >= 0:
				_dedos.append([i, lado[1], _quat(_sk.get_bone_rest(i)), _quat(_sk.get_bone_global_rest(i)), true])
	_t_mirar = randf_range(intervalo_mirar.x, intervalo_mirar.y)
	_t_prox_estirar = tiempo_estiramiento
	jugador.aterrizo.connect(_al_aterrizar)
	jugador.pisoton_impacto.connect(func(impacto: float): _al_aterrizar(maxf(impacto, aterr_rango_impacto.y)))


## Calcula los ejes del modelo en el espacio del esqueleto, usando el nodo "Modelo"
## (cuyo -Z es "adelante" para el juego) como referencia.
func _calcular_ejes() -> void:
	var modelo := get_parent().get_parent() as Node3D
	var base_sk := _sk.global_transform.basis.orthonormalized().inverse()
	var base_modelo := modelo.global_transform.basis.orthonormalized()
	var adelante := (base_sk * (-base_modelo.z)).normalized()
	_arriba = (base_sk * base_modelo.y).normalized()
	_derecha = adelante.cross(_arriba).normalized()
	_adelante = adelante


func _registrar(rol: String, nombre: String) -> void:
	if nombre == "":
		return
	var idx := _sk.find_bone(nombre)
	if idx < 0:
		for i in _sk.get_bone_count():
			if _sk.get_bone_name(i).ends_with(nombre):
				idx = i
				break
	if idx < 0:
		push_warning("AnimacionEsqueleto: no existe el hueso '%s' (rol %s)." % [nombre, rol])
		return
	_huesos[rol] = {
		"idx": idx,
		"local": _quat(_sk.get_bone_rest(idx)),
		"global": _quat(_sk.get_bone_global_rest(idx)),
	}


func _quat(t: Transform3D) -> Quaternion:
	return t.basis.orthonormalized().get_rotation_quaternion()


## Gira un hueso 'angulo' radianes alrededor de 'eje' (en espacio del esqueleto), sobre su pose de reposo.
## Ángulo positivo sobre el eje "derecha" = extremidad que cuelga se mueve hacia adelante.
func _girar(rol: String, eje: Vector3, angulo: float) -> void:
	_girar_q(rol, Quaternion(eje, angulo))


## Igual que _girar pero con una rotación ya compuesta (en espacio del esqueleto).
func _girar_q(rol: String, qr: Quaternion) -> void:
	var h = _huesos.get(rol)
	if h == null:
		return
	var qg: Quaternion = h["global"]
	var delta := qg.inverse() * qr * qg
	_sk.set_bone_pose_rotation(h["idx"], (h["local"] as Quaternion) * delta)


func _process(delta: float) -> void:
	_tiempo += delta
	for m in _manos:
		_sk.set_bone_pose_rotation(m, _sk.get_bone_rest(m).basis.get_rotation_quaternion())
	var vel_h := Vector2(jugador.velocity.x, jugador.velocity.z).length()
	var suelo: bool = jugador.esta_en_suelo() and jugador.is_on_floor()
	var suave := 1.0 - exp(-10.0 * delta)

	# Pesos de mezcla entre poses (en la pared corre igual que en el suelo)
	var pared: bool = jugador.has_method("esta_en_pared") and jugador.esta_en_pared()
	_w_pared = lerpf(_w_pared, 1.0 if pared else 0.0, 1.0 - exp(-12.0 * delta))
	var pisa := suelo or pared
	_w_mov = lerpf(_w_mov, clampf(vel_h / 1.2, 0.0, 1.0) if pisa else 0.0, suave)
	_w_aire = lerpf(_w_aire, 0.0 if pisa else 1.0, suave)
	_actualizar_aire(delta, pisa, vel_h)
	var en_borde: bool = borde_activo and suelo and vel_h < 0.4 and not jugador.esta_frenando() and _hay_borde()
	_w_borde = lerpf(_w_borde, 1.0 if en_borde else 0.0, 1.0 - exp((-5.0 if en_borde else -9.0) * delta))
	if pared:
		# El brazo que toca la pared es el del lado donde está la pared (derecha del personaje = +X del Modelo)
		var modelo_p := get_parent().get_parent() as Node3D
		var n_l: Vector3 = modelo_p.global_transform.basis.orthonormalized().inverse() * jugador.normal_pared()
		_lado_pared = 0 if n_l.x < 0.0 else 1
	var freno: bool = suelo and jugador.esta_frenando()
	# Entra rápido al derrape y sale un poco más lento (se recupera)
	_w_freno = lerpf(_w_freno, 1.0 if freno else 0.0, 1.0 - exp((-20.0 if freno else -7.0) * delta))
	if freno:
		_k_freno_vel = maxf(_k_freno_vel, smoothstep(freno_rango_vel.x, freno_rango_vel.y, vel_h))
	elif _w_freno < 0.02:
		_k_freno_vel = 0.0
	var wf := _w_freno * _k_freno_vel
	_k_correr = lerpf(_k_correr, smoothstep(rango_caminar_correr.x, rango_caminar_correr.y, vel_h), suave)
	_k_sprint = lerpf(_k_sprint, smoothstep(rango_sprint.x, rango_sprint.y, vel_h), 1.0 - exp(-5.0 * delta))

	# Fase del ciclo de paso (la zancada crece con la velocidad para que los pies no patinen)
	var zancada := lerpf(lerpf(zancada_caminar, zancada_correr, _k_correr), zancada_sprint, _k_sprint)
	var f_max := lerpf(frecuencia_max, frecuencia_max_sprint, _k_sprint)
	_fase = fmod(_fase + TAU * clampf(vel_h / zancada, 0.0, f_max) * delta, TAU)

	# Agachado al aterrizar (muelle amortiguado)
	# Agachado al aterrizar: muelle amortiguado. En impactos fuertes se queda abajo un momento.
	_t_aterr += delta
	var obj_ag := (0.55 + 0.45 * _k_imp) if _t_aterr < aterr_pausa * _k_imp else 0.0
	var rig := lerpf(240.0, 150.0, _k_imp)
	_agachar_vel += (-rig * (_agachar - obj_ag) - lerpf(15.0, 13.0, _k_imp) * _agachar_vel) * delta
	_agachar = clampf(_agachar + _agachar_vel * delta, -0.3, 1.0)
	# Si va corriendo, solo amortigua un poco y sigue corriendo (no se detiene)
	var k_run := smoothstep(aterr_rango_correr.x, aterr_rango_correr.y, vel_h)
	var agachado := maxf(_agachar, 0.0) * (1.0 - 0.7 * k_run)
	var agach_ov := maxf(_agachar, 0.0) * (1.0 - k_run)   # cuánto tapa a la locomoción
	_cab_lag = lerpf(_cab_lag, agachado, 1.0 - exp(-11.0 * delta))
	_brazo_lag = lerpf(_brazo_lag, agach_ov, 1.0 - exp(-16.0 * delta))
	var piv0 := get_parent()
	var p: float = float(piv0.get("agacho")) if piv0 and piv0.get("agacho") != null else 0.0
	var pm: float = float(piv0.get("prep_movimiento")) if piv0 and piv0.get("prep_movimiento") != null else 0.0
	# Pose de locomoción (idle / caminar / correr / sprint) a partir de las poses clave
	var L := _locomocion(delta, suelo)
	# Al empezar a agacharse, la pierna que va adelante en la zancada será la de adelante
	if p > 0.01 and not _prep_activo:
		_lado_adelante = 0 if (L["muslo_d"] as Vector3).x >= (L["muslo_i"] as Vector3).x else 1
	_prep_activo = p > 0.01
	# Al empezar a derrapar, la pierna que iba adelante en la zancada se clava adelante
	if wf > 0.01 and not _freno_activo:
		_lado_freno = 0 if (L["muslo_d"] as Vector3).x >= (L["muslo_i"] as Vector3).x else 1
	_freno_activo = wf > 0.01

	# Despegue y bolita (los calcula animacion_procedural.gd en el Pivote)
	var piv := get_parent()
	var d: float = piv.get("despegue") if piv and piv.get("despegue") != null else 0.0
	var b: float = piv.get("bolita") if piv and piv.get("bolita") != null else 0.0
	var mo: float = piv.get("mortal") if piv and piv.get("mortal") != null else 0.0
	var pk: float = piv.get("pose_final") if piv and piv.get("pose_final") != null else 0.0
	var co: float = piv.get("columpio") if piv and piv.get("columpio") != null else 0.0
	var ja: float = piv.get("jalon") if piv and piv.get("jalon") != null else 0.0
	var bo := _w_borde
	var es: float = piv.get("escalar") if piv and piv.get("escalar") != null else 0.0
	var sp: float = piv.get("salto_pared") if piv and piv.get("salto_pared") != null else 0.0
	# Cuánto está estirado en el impulso de la escalada (0 = agazapado en la pausa)
	var ext_esc := _extension_escalar() * es
	# En el columpio las piernas van atrás al bajar y adelante al subir
	var k_col := smoothstep(-6.0, 6.0, jugador.velocity.y)
	# Cuánto tapan las otras poses (aire, frenado, aterrizaje, salto) a la locomoción
	var ov := clampf(maxf(maxf(maxf(_w_aire, wf), maxf(maxf(agach_ov, p), maxf(d, b))), maxf(maxf(mo, pk), maxf(maxf(co, ja), maxf(maxf(bo, es), sp)))), 0.0, 1.0)
	var ex := 1.0 - ov

	for lado in 2:
		var s := "_d" if lado == 0 else "_i"
		var signo := 1.0 if lado == 0 else -1.0
		var Lm: Vector3 = L["muslo" + s]
		var La: Vector3 = L["brazo" + s]

		# --- Piernas
		var muslo := deg_to_rad(Lm.x)
		var rodilla := deg_to_rad((L["rodilla" + s] as Vector3).x)
		# Aire: una pierna adelante y otra atrás, rodillas flexionadas
		var A := _pose_aire(lado)
		muslo = lerpf(muslo, A.x, _w_aire)
		rodilla = lerpf(rodilla, A.y, _w_aire)
		# Frenado: piernas adelante
		var fr_adel := lado == _lado_freno
		muslo = lerpf(muslo, deg_to_rad(freno_muslo if fr_adel else -4.0), wf)
		rodilla = lerpf(rodilla, -deg_to_rad(6.0 if fr_adel else freno_rodilla_atras), wf)
		# Agachado al aterrizar
		muslo += deg_to_rad(agachado_muslo) * agachado
		rodilla -= deg_to_rad(agachado_rodilla) * agachado
		# Preparar salto: agachado (quieto) o estocada (en movimiento)
		var adelante := lado == _lado_adelante
		var pm_muslo := mov_muslo_adelante if adelante else mov_muslo_atras
		var pm_rodilla := mov_rodilla_adelante if adelante else mov_rodilla_atras
		muslo = lerpf(muslo, deg_to_rad(lerpf(prep_muslo, pm_muslo, pm)), p)
		rodilla = lerpf(rodilla, -deg_to_rad(lerpf(prep_rodilla, pm_rodilla, pm)), p)
		# Despegue: piernas estiradas; bolita: rodillas al pecho
		muslo = lerpf(muslo, deg_to_rad(despegue_muslo), d)
		rodilla = lerpf(rodilla, -deg_to_rad(despegue_rodilla), d)
		muslo = lerpf(muslo, deg_to_rad(bolita_muslo), b)
		rodilla = lerpf(rodilla, -deg_to_rad(bolita_rodilla), b)
		# Voltereta: estirado; al terminar, rodilla derecha arriba y pierna izquierda abajo
		var pateando := lado == 0
		muslo = lerpf(muslo, deg_to_rad(mortal_muslo if pateando else mortal_muslo_otra), mo)
		rodilla = lerpf(rodilla, -deg_to_rad(mortal_rodilla if pateando else mortal_rodilla_otra), mo)
		muslo = lerpf(muslo, deg_to_rad(final_muslo if pateando else final_muslo_atras), pk)
		rodilla = lerpf(rodilla, -deg_to_rad(final_rodilla if pateando else final_rodilla_atras), pk)
		# Columpio: piernas juntas que se balancean (una un poco adelantada)
		var m_col := lerpf(columpio_muslo.x, columpio_muslo.y, k_col) + (6.0 if lado == 0 else -2.0)
		muslo = lerpf(muslo, deg_to_rad(m_col), co)
		rodilla = lerpf(rodilla, -deg_to_rad(lerpf(columpio_rodilla.x, columpio_rodilla.y, k_col)), co)
		# Jalón: piernas juntas y estiradas hacia atrás (una un poco más)
		muslo = lerpf(muslo, deg_to_rad(jalon_muslo + (0.0 if lado == 0 else -6.0)), ja)
		rodilla = lerpf(rodilla, -deg_to_rad(jalon_rodilla + (0.0 if lado == 0 else 14.0)), ja)
		# Borde: la derecha apoyada (la coloca la IK); la izquierda estirada atrás y enrollada hacia arriba
		if lado == 0:
			muslo = lerpf(muslo, deg_to_rad(-4.0), bo)
			rodilla = lerpf(rodilla, -deg_to_rad(6.0), bo)
		else:
			muslo = lerpf(muslo, deg_to_rad(borde_muslo_atras), bo)
			rodilla = lerpf(rodilla, -deg_to_rad(borde_rodilla_atras), bo)
		# Escalar: agazapado con las rodillas abiertas (la IK coloca los pies)
		muslo = lerpf(muslo, deg_to_rad(lerpf(70.0, 30.0, ext_esc)), es)
		rodilla = lerpf(rodilla, -deg_to_rad(lerpf(115.0, 30.0, ext_esc)), es)
		# Wall jump: piernas estiradas hacia atrás tras empujar
		muslo = lerpf(muslo, deg_to_rad(wj_muslo + (0.0 if lado == 0 else 8.0)), sp)
		rodilla = lerpf(rodilla, -deg_to_rad(wj_rodilla if lado == 0 else wj_rodilla_otra), sp)
		# Pie: el de la locomoción; en las otras poses intenta mantenerse plano
		var pie := lerpf(deg_to_rad((L["pie" + s] as Vector3).x), -(muslo + rodilla) * 0.7, ov)
		pie = lerpf(pie, deg_to_rad(bolita_pie), b)
		pie = lerpf(pie, deg_to_rad(mortal_pie), mo)
		pie = lerpf(pie, deg_to_rad(final_pie if pateando else final_pie_atras), pk)
		if lado == 1:
			pie = lerpf(pie, deg_to_rad(borde_pie_atras), bo)

		# Apertura de la pierna (roll) solo en locomoción; signo espejado por lado
		var abrir_muslo := deg_to_rad(Lm.z) * ex + (deg_to_rad(final_muslo_abrir) * pk if pateando else 0.0)
		var q_muslo := Quaternion(_derecha, muslo) * Quaternion(_adelante, -signo * abrir_muslo)
		_girar_q("muslo" + s, q_muslo)
		_girar("rodilla" + s, _derecha, rodilla)
		_girar_q("pie" + s, Quaternion(_derecha, pie) * Quaternion(_adelante, -signo * deg_to_rad((L["pie" + s] as Vector3).z) * ex))
		_girar("punta" + s, _derecha, deg_to_rad((L["punta" + s] as Vector3).x) * ex)

		# --- Brazos (opuestos a la pierna del mismo lado)
		var brazo := deg_to_rad(La.x)
		var codo := deg_to_rad((L["codo" + s] as Vector3).x)
		var AB := _brazo_aire(lado)
		brazo = lerpf(brazo, AB.x, _w_aire)
		codo = lerpf(codo, AB.y, _w_aire)
		# Aterrizaje: los brazos bajan (con algo de retraso) y se abren para equilibrarse
		brazo = lerpf(brazo, deg_to_rad(aterr_brazo), _brazo_lag)
		codo = lerpf(codo, deg_to_rad(28.0), _brazo_lag)
		# Derrape: el brazo del lado de la pierna adelantada va atrás, el otro adelante y arriba; ambos aletean
		var aleteo := sin(_tiempo * 15.0 + lado * 2.1) * deg_to_rad(freno_aleteo)
		brazo = lerpf(brazo, (-deg_to_rad(freno_brazo_atras) if fr_adel else deg_to_rad(freno_brazo)) + aleteo, wf)
		codo = lerpf(codo, deg_to_rad(freno_codo), wf)
		# Preparar salto: brazos estirados hacia atrás
		# En movimiento: el brazo del lado de la pierna adelantada va atrás y arriba, el otro baja adelante
		var b_mov := -mov_brazo_atras if adelante else mov_brazo_bajo
		var c_mov := mov_codo_atras if adelante else mov_codo_bajo
		brazo = lerpf(brazo, deg_to_rad(lerpf(-prep_brazo, b_mov, pm)), p)
		codo = lerpf(codo, deg_to_rad(lerpf(prep_codo, c_mov, pm)), p)
		# Despegue: brazos arriba; bolita: abrazando las rodillas
		brazo = lerpf(brazo, deg_to_rad(despegue_brazos), d)
		codo = lerpf(codo, deg_to_rad(10.0), d)
		brazo = lerpf(brazo, deg_to_rad(bolita_brazo), b)
		codo = lerpf(codo, deg_to_rad(bolita_codo), b)
		# Voltereta y pose final: brazos abiertos
		brazo = lerpf(brazo, deg_to_rad(mortal_brazo), mo)
		codo = lerpf(codo, deg_to_rad(mortal_codo), mo)
		brazo = lerpf(brazo, deg_to_rad(final_brazo), pk)
		codo = lerpf(codo, deg_to_rad(final_codo), pk)
		brazo = lerpf(brazo, deg_to_rad(columpio_brazo), co)
		codo = lerpf(codo, deg_to_rad(columpio_codo), co)
		brazo = lerpf(brazo, deg_to_rad(jalon_brazo), ja)
		codo = lerpf(codo, deg_to_rad(jalon_codo), ja)
		# Wall jump: brazos abiertos hacia arriba
		brazo = lerpf(brazo, deg_to_rad(wj_brazo), sp)
		codo = lerpf(codo, deg_to_rad(wj_codo), sp)
		# Escalar: brazos arriba hacia la pared (la IK coloca las manos)
		brazo = lerpf(brazo, deg_to_rad(150.0), es)
		codo = lerpf(codo, deg_to_rad(60.0), es)
		# Borde: la derecha sube a la frente (la termina de colocar la IK); la izquierda atrás para equilibrarse
		brazo = lerpf(brazo, deg_to_rad(70.0 if lado == 0 else borde_brazo_libre), bo)
		codo = lerpf(codo, deg_to_rad(120.0 if lado == 0 else 18.0), bo)
		# Brazos pegados al cuerpo (roll) en locomoción
		# Pared: el brazo de afuera va atrás y abierto (el de la pared lo coloca la IK)
		var libre := _w_pared * (0.0 if lado == _lado_pared else 1.0)
		brazo = lerpf(brazo, -deg_to_rad(pared_brazo_libre), libre)
		codo = lerpf(codo, deg_to_rad(30.0), libre)
		var roll_brazo := deg_to_rad(La.z) * ex - deg_to_rad(freno_abrir) * wf - deg_to_rad(pared_brazo_abrir) * libre
		roll_brazo -= AB.z * _w_aire * (1.0 - b) * (1.0 - d) * (1.0 - mo) * (1.0 - pk) * (1.0 - sp)
		roll_brazo -= deg_to_rad(mortal_brazo_abrir) * mo + deg_to_rad(final_brazo_abrir) * pk + deg_to_rad(columpio_brazo_abrir) * co + deg_to_rad(jalon_brazo_abrir) * ja
		roll_brazo -= deg_to_rad(wj_brazo_abrir) * sp
		roll_brazo -= deg_to_rad(25.0 if lado == 0 else borde_brazo_abrir) * bo
		roll_brazo -= deg_to_rad(aterr_brazo_abrir) * _brazo_lag * (0.5 + 0.5 * _k_imp)
		_girar_q("brazo" + s, Quaternion(_derecha, brazo) * Quaternion(_adelante, signo * roll_brazo))
		_girar("codo" + s, _derecha, codo)

	# --- Dedos: puño al correr, abiertos en sprint y en el aire
	var cierre := deg_to_rad(lerpf(float(L["dedos"]), 15.0, ov))
	for dd in _dedos:
		var ang := cierre * (0.6 if dd[4] else 1.0)
		var qr := Quaternion(_adelante, ang * float(dd[1]))
		var qg: Quaternion = dd[3]
		_sk.set_bone_pose_rotation(dd[0], (dd[2] as Quaternion) * (qg.inverse() * qr * qg))

	# --- Cadera: sube y baja con el paso y se mece de lado
	var hc = _huesos.get("cadera")
	if hc != null:
		var reposo := _sk.get_bone_rest(hc["idx"]).origin
		var desp := (_arriba * float(L["bob"]) + _derecha * float(L["vaiven"])) * ex / maxf(_escala_sk, 0.0001)
		desp -= _arriba * freno_bajada * wf / maxf(_escala_sk, 0.0001)
		desp -= _arriba * aterr_bajada * agachado / maxf(_escala_sk, 0.0001)
		desp += _arriba * 0.06 * _w_borde / maxf(_escala_sk, 0.0001)   # de puntillas: la cadera sube
		_sk.set_bone_pose_position(hc["idx"], reposo + desp)

	# --- Torso: torsión de cadera y pecho de la locomoción + poses de salto
	var Lc: Vector3 = L["columna"]
	var Lp: Vector3 = L["pecho"]
	var Lh: Vector3 = L["cadera"]
	# Bolita/estocada: la espalda se curva hacia adelante (ángulo negativo en huesos que apuntan hacia arriba)
	var curva_salto := -deg_to_rad(bolita_espalda) * b - deg_to_rad(lerpf(prep_espalda, mov_espalda, pm)) * p
	# En la estocada el torso gira hacia el lado del brazo que baja
	var signo_t := -1.0 if _lado_adelante == 0 else 1.0
	var tor_c := lerpf(deg_to_rad(Lc.y) * ex, deg_to_rad(mov_torsion) * signo_t, p * pm)
	var tor_p := lerpf(deg_to_rad(Lp.y) * ex, deg_to_rad(mov_torsion) * signo_t, p * pm)
	# Derrape: torso hacia atrás y girado hacia la pierna de adelante
	var signo_f := 1.0 if _lado_freno == 0 else -1.0
	curva_salto += deg_to_rad(freno_espalda) * wf
	# Aire: arqueado hacia atrás al subir, encorvado y atento al caer, adelante si va rápido
	var w_aire_libre := _w_aire * (1.0 - b) * (1.0 - d) * (1.0 - p) * (1.0 - mo) * (1.0 - pk) * (1.0 - co) * (1.0 - ja) * (1.0 - es) * (1.0 - sp)
	curva_salto += deg_to_rad(mortal_espalda) * mo + deg_to_rad(final_espalda) * pk
	curva_salto -= deg_to_rad(borde_espalda) * 0.5 * bo   # se reparte en columna y pecho
	curva_salto += deg_to_rad(wj_espalda) * 0.5 * sp
	# Escalar: encogido contra la pared en la pausa, se estira (arquea) en el impulso
	curva_salto += deg_to_rad(lerpf(-6.0, 5.0, ext_esc / maxf(es, 0.001))) * 0.5 * es
	var torso_aire := lerpf(lerpf(6.0 * _k_sube - 4.0 * _k_cae, -12.0, _k_aire_rapido), 2.0, _k_aterriza)
	curva_salto += deg_to_rad(torso_aire) * w_aire_libre
	# Aterrizaje: el torso se dobla hacia adelante con el impacto
	curva_salto -= deg_to_rad(aterr_espalda) * agachado * (0.6 + 0.4 * _k_imp)
	tor_c += deg_to_rad(freno_torsion) * 0.5 * signo_f * wf
	tor_p += deg_to_rad(freno_torsion) * 0.5 * signo_f * wf
	var cad_pitch := -deg_to_rad(mov_cadera) * p * pm if ik_activo else 0.0
	_girar_q("cadera", Quaternion(_derecha, cad_pitch) * Quaternion(_arriba, deg_to_rad(Lh.y) * ex) * Quaternion(_adelante, deg_to_rad(Lh.z) * ex))
	# Pared: el torso se curva de lado hacia la pared
	var lado_c := (1.0 if _lado_pared == 0 else -1.0) * SIGNO_CURVA_PARED
	var q_lado := Quaternion(_adelante, deg_to_rad(pared_curva) * _w_pared * lado_c)
	# Borde: se tambalea un poquito para mantener el equilibrio
	q_lado = q_lado * Quaternion(_adelante, deg_to_rad(2.5) * sin(_tiempo * 1.7) * bo)
	_girar_q("columna", q_lado * Quaternion(_derecha, curva_salto + deg_to_rad(Lc.x) * ex) * Quaternion(_arriba, tor_c))
	_girar_q("pecho", q_lado * Quaternion(_derecha, curva_salto + deg_to_rad(Lp.x) * ex) * Quaternion(_arriba, tor_p))
	var cabeza := deg_to_rad((L["cabeza"] as Vector3).x) * ex
	# Aire: mira arriba al subir, hacia abajo (al suelo) al caer; al frente si va rápido
	var cab_aire := lerpf(12.0 * _k_sube - caida_mirar_abajo * _k_cae, 18.0, _k_aire_rapido)
	cab_aire = lerpf(cab_aire, -8.0, _k_aterriza)
	cabeza = lerpf(cabeza, deg_to_rad(cab_aire), w_aire_libre)
	# Aterrizaje: la cabeza cae con retraso (inercia) y luego vuelve
	cabeza -= deg_to_rad(aterr_cabeza) * _cab_lag * (0.5 + 0.5 * _k_imp)
	cabeza = lerpf(cabeza, deg_to_rad(lerpf(prep_cabeza, mov_cabeza, pm)), p)
	cabeza = lerpf(cabeza, deg_to_rad(despegue_cabeza), d)
	cabeza = lerpf(cabeza, -deg_to_rad(bolita_cabeza), b)
	cabeza = lerpf(cabeza, deg_to_rad(mortal_cabeza), mo)
	cabeza = lerpf(cabeza, deg_to_rad(final_cabeza), pk)
	cabeza = lerpf(cabeza, deg_to_rad(columpio_cabeza), co)
	cabeza = lerpf(cabeza, deg_to_rad(jalon_cabeza), ja)
	cabeza = lerpf(cabeza, deg_to_rad(borde_cabeza), bo)
	cabeza = lerpf(cabeza, deg_to_rad(escalar_cabeza), es)
	cabeza = lerpf(cabeza, deg_to_rad(wj_cabeza), sp)
	_girar("cabeza", _derecha, cabeza)
	if ik_activo and p * pm > 0.001:
		_ik_estocada(p * pm)
	if ik_activo and wf > 0.001 and suelo:
		_ik_freno(wf)
	# Idle: pies plantados y, al estirar las piernas, manos en los muslos
	var w_idle := _w_idle_loc * (1.0 - ov)
	if ik_activo and suelo and w_idle > 0.01 and agach_ov < 0.01:
		_ik_idle(w_idle)
	# Aterrizaje quieto: los pies quedan plantados mientras la cadera baja
	if ik_activo and agach_ov > 0.01 and suelo and wf < 0.5 and p < 0.01 and b < 0.5 and d < 0.5:
		_ik_aterrizaje(minf(agach_ov * 3.0, 1.0))
	_mano_en_pared = false
	if ik_activo and _w_pared > 0.01 and pared:
		_ik_pared(_w_pared)
	_actualizar_polvo_pared()
	_encoger_hombro(bo if suelo else 0.0)
	_estirar_brazos(bo if suelo else 0.0, es)
	if ik_activo and es > 0.01 and jugador.has_method("esta_escalando") and jugador.esta_escalando():
		_ik_escalar(es)
	if ik_activo and bo > 0.01 and suelo:
		_ik_borde(bo)
	# Solo cuando no está girando hecho bolita (al girar, la vertical del mundo no sirve de referencia)
	# (ni durante la mortal del impulso aéreo)
	var en_mortal: bool = piv != null and piv.get("_t_mortal") != null and float(piv.get("_t_mortal")) >= 0.0
	if cabeza_al_frente and b < 0.999 and _w_pared < 0.999 and not en_mortal and maxf(co, ja) < 0.999:
		_cabeza_al_frente((1.0 - b) * (1.0 - _w_pared) * (1.0 - co) * (1.0 - ja) * (1.0 - es) * (1.0 - sp))


# ---------------------------------------------------------------- Locomoción por poses clave

const SIGNO_CURVA_PARED := 1.0
const _ROLES_LADO :=["muslo", "rodilla", "pie", "punta", "brazo", "codo"]
const _ROLES_TORSO := ["cadera", "columna", "pecho", "cabeza"]


## Devuelve, para cada rol, Vector3(pitch, yaw, roll) en grados (+ "bob", "vaiven" y "dedos"),
## mezclando idle -> caminar -> correr -> sprint según la velocidad.
func _locomocion(delta: float, suelo: bool) -> Dictionary:
	var res := {}
	if _P == null:
		for r in _ROLES_LADO:
			res[r + "_d"] = Vector3.ZERO
			res[r + "_i"] = Vector3.ZERO
		for r in _ROLES_TORSO:
			res[r] = Vector3.ZERO
		res["bob"] = 0.0; res["vaiven"] = 0.0; res["dedos"] = 0.0
		return res
	var ph := _fase / TAU
	var w := _w_mov
	var quieto := 1.0 - w
	_actualizar_idle(delta, suelo and w < 0.15)

	for r in _ROLES_LADO:
		var idle: Vector3 = _P.IDLE[r]
		res[r + "_d"] = idle.lerp(_mezcla(r, ph), w)
		var izq: Vector3 = _mezcla(r, ph + 0.5)
		izq.y = -izq.y   # la torsión se espeja; pitch y roll ya son simétricos por convención
		res[r + "_i"] = idle.lerp(izq, w)
	for r in _ROLES_TORSO:
		res[r] = (_P.IDLE[r] as Vector3).lerp(_mezcla(r, ph), w)
	res["bob"] = float(_mezcla("bob", ph)) * w
	res["vaiven"] = float(_mezcla("vaiven", ph)) * w
	var dedos_mov := lerpf(lerpf(float(_P.CAMINAR["dedos"]), float(_P.CORRER["dedos"]), _k_correr), float(_P.SPRINT["dedos"]), _k_sprint)
	res["dedos"] = lerpf(float(_P.IDLE["dedos"]), dedos_mov, w)

	# --- Idle alegre: los brazos se balancean juntos adelante y atrás con un rebote de rodillas
	#     (arriba en cada extremo del balanceo, abajo al pasar por el centro). Tras un rato
	#     quieto hace un estiramiento de piernas: zancada lateral a un lado y luego al otro.
	_w_idle_loc = quieto
	if quieto > 0.001:
		var t := _t_idle
		var est := _estado_estiramiento()
		_est = est
		var k_est := est.x                                    # 0 = idle normal, 1 = estirando
		var k_bal := smoothstep(0.0, 0.8, _t_quieto) * (1.0 - k_est)
		var fase := t * TAU * ritmo_idle
		var bal := sin(fase)                                  # + = brazos adelante
		var rebote := -cos(2.0 * fase)                        # + = arriba (en los extremos)
		var resp := sin(t * 2.1) * respiracion
		_w_estirar = k_est * quieto
		var lunge := absf(est.y)
		for lado in 2:
			var s := "_d" if lado == 0 else "_i"
			var signo := 1.0 if lado == 0 else -1.0
			# Rodillas un poco flexionadas, listas para salir corriendo
			var flex := 0.5 + 0.5 * (-rebote) * k_bal
			var pierna := {
				"muslo": Vector3(6.0 + 4.0 * flex, 0, 5.0),
				"rodilla": Vector3(-10.0 - 9.0 * flex, 0, 0),
				"pie": Vector3(4.0 + 5.0 * flex, 0, 0),
				"punta": Vector3.ZERO,
			}
			# Estiramiento: la pierna del lado hacia el que va se dobla, la otra queda estirada
			var dob := clampf(est.y * signo, 0.0, 1.0)
			var rec := clampf(-est.y * signo, 0.0, 1.0)
			pierna["muslo"] = pierna["muslo"].lerp(Vector3(28.0, 0, 22.0), dob).lerp(Vector3(0.0, 0, 26.0), rec)
			pierna["rodilla"] = pierna["rodilla"].lerp(Vector3(-70.0, 0, 0), dob).lerp(Vector3(0.0, 0, 0), rec)
			# Brazos: balanceo péndulo (un brazo un pelín retrasado), codo se dobla al ir adelante
			var b := sin(fase - 0.25 * lado)
			var brazo := Vector3(-4.0 + balanceo_brazos * b * k_bal, 0, 20.0 - 4.0 * absf(b) * k_bal + resp * 1.0)
			var codo := Vector3(14.0 + 18.0 * maxf(b, 0.0) * k_bal + 4.0 * (1.0 - k_bal), 0, 0)
			for r in pierna:
				res[r + s] = (res[r + s] as Vector3).lerp(pierna[r], quieto)
			res["brazo" + s] = (res["brazo" + s] as Vector3).lerp(brazo, quieto)
			res["codo" + s] = (res["codo" + s] as Vector3).lerp(codo, quieto)
		# Torso: acompaña el balanceo (se inclina un poco hacia atrás cuando los brazos van adelante)
		res["columna"] += Vector3(resp * 0.6 + 2.5 * bal * k_bal - 10.0 * lunge, 0, 0) * quieto
		res["pecho"] += Vector3(resp * 1.8 + 3.0 * bal * k_bal - 8.0 * lunge, 0, 0) * quieto
		res["cabeza"] += Vector3(-resp * 1.0 - 3.0 * bal * k_bal + 14.0 * lunge, 0, 3.0 * sin(t * 1.3) * k_bal) * quieto
		var bob := rebote * rebote_idle * k_bal + resp * 0.003 - 0.012
		bob -= (estiramiento_bajada + 0.025 * est.z) * lunge
		res["bob"] = float(res["bob"]) + bob * quieto
		# La cadera se centra entre los pies abiertos y se va hacia la pierna doblada
		var vaiven := 0.5 * estiramiento_ancho * k_est + estiramiento_lateral * est.y
		res["vaiven"] = float(res["vaiven"]) + vaiven * quieto
		res["dedos"] = lerpf(float(res["dedos"]), lerpf(14.0, 30.0, k_est), quieto)
	else:
		_w_estirar = 0.0
		_est = Vector3.ZERO
	_mirar_extra = _mirar * quieto * (1.0 - _w_estirar)
	return res


## Estiramiento de piernas: x = pie derecho abierto (0..1), y = lado de la zancada (-1..1, + = derecha),
## z = pulso (pequeños rebotes mientras mantiene la zancada).
func _estado_estiramiento() -> Vector3:
	if not _estirando:
		return Vector3.ZERO
	var t := _t_estirar
	var ancho := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(5.05, 5.5, t))
	var lado := smoothstep(0.45, 1.15, t) - 2.0 * smoothstep(2.35, 3.25, t) + smoothstep(4.3, 5.0, t)
	var pulso := 0.5 - 0.5 * cos(t * TAU * 1.5)
	return Vector3(ancho, lado, pulso)


## Altura extra (m) del pie derecho mientras da el paso para abrirse o cerrarse.
func _paso_estiramiento() -> float:
	if not _estirando:
		return 0.0
	var t := _t_estirar
	var a := sin(PI * clampf(t / 0.45, 0.0, 1.0))
	var b := sin(PI * clampf((t - 5.05) / 0.45, 0.0, 1.0))
	return 0.07 * maxf(a, b)


func _actualizar_idle(delta: float, idle: bool) -> void:
	_t_idle += delta
	if idle:
		_t_quieto += delta
		_t_mirar -= delta
		if _t_mirar <= 0.0:
			var opciones := [-angulo_mirar, 0.0, angulo_mirar]
			opciones.erase(_mirar_obj)
			_mirar_obj = opciones[randi() % opciones.size()]
			_t_mirar = randf_range(intervalo_mirar.x, intervalo_mirar.y)
		# Estiramiento de piernas tras un rato quieto
		if _estirando:
			_t_estirar += delta
			_mirar_obj = 0.0
			if _t_estirar >= _DUR_ESTIRAR:
				_estirando = false
				_t_prox_estirar = randf_range(intervalo_estiramiento.x, intervalo_estiramiento.y)
		else:
			_t_prox_estirar -= delta
			if _t_prox_estirar <= 0.0 and _w_borde < 0.1:
				_estirando = true
				_t_estirar = 0.0
	else:
		_t_quieto = 0.0
		_estirando = false    # moverse cancela el estiramiento
		_mirar_obj = 0.0
		_t_mirar = randf_range(1.5, intervalo_mirar.y)
		_t_prox_estirar = tiempo_estiramiento
	# Giro de cabeza suave
	_mirar = lerpf(_mirar, _mirar_obj, 1.0 - exp(-5.0 * delta))


## Mezcla caminar -> correr -> sprint para un rol en la fase dada.
func _mezcla(rol: String, ph: float):
	var a = _ciclo(_P.CAMINAR[rol], ph)
	var c = _ciclo(_P.CORRER[rol], ph)
	var s = _ciclo(_P.SPRINT[rol], ph)
	var m = a + (c - a) * _k_correr
	return m + (s - m) * _k_sprint


## Interpola poses clave repartidas uniformemente en un ciclo (Catmull-Rom, cerrado).
func _ciclo(k: Array, ph: float):
	var n := k.size()
	var x := fposmod(ph, 1.0) * n
	var i := int(floor(x))
	var t := x - i
	var p0 = k[(i - 1 + n) % n]
	var p1 = k[i % n]
	var p2 = k[(i + 1) % n]
	var p3 = k[(i + 2) % n]
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((p1 * 2.0) + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2 + (p1 * 3.0 - p0 - p2 * 3.0 + p3) * t3)


# ---------------------------------------------------------------- Aire (subida / caída / planeo / aterrizaje)

func _actualizar_aire(delta: float, pisa: bool, vel_h: float) -> void:
	var vy: float = jugador.velocity.y
	var s := 1.0 - exp(-8.0 * delta)
	if pisa:
		_t_aire = 0.0
		_k_aterriza = lerpf(_k_aterriza, 0.0, s)
		_k_sube = lerpf(_k_sube, 0.0, s)
		_k_cae = lerpf(_k_cae, 0.0, s)
		_k_aire_rapido = lerpf(_k_aire_rapido, 0.0, s)
		return
	_t_aire += delta
	_k_sube = lerpf(_k_sube, smoothstep(0.5, 6.0, vy), s)
	_k_cae = lerpf(_k_cae, smoothstep(0.5, caida_vel_max, -vy), s)
	_k_aire_rapido = lerpf(_k_aire_rapido, smoothstep(aire_rango_rapido.x, aire_rango_rapido.y, vel_h), s)
	# Pedaleo/aleteo: más rápido cuanto más rápido cae
	_fase_aire += TAU * caida_pedaleo * (0.5 + _k_cae) * delta
	# Anticipar el aterrizaje: tiempo hasta el suelo con un rayo hacia abajo
	var obj := 0.0
	if vy < -1.0:
		var o: Vector3 = jugador.global_position + Vector3.UP * 0.1
		var q := PhysicsRayQueryParameters3D.create(o, o + Vector3.DOWN * maxf(-vy * anticipar_aterrizaje * 1.5, 1.0))
		q.exclude = [jugador.get_rid()]
		var r := _sk.get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty():
			var t_imp: float = (o.y - (r["position"] as Vector3).y) / -vy
			obj = 1.0 - smoothstep(anticipar_aterrizaje * 0.35, anticipar_aterrizaje, t_imp)
	_k_aterriza = lerpf(_k_aterriza, obj, 1.0 - exp(-22.0 * delta))


## Piernas en el aire: Vector2(muslo, rodilla) en radianes.
func _pose_aire(lado: int) -> Vector2:
	var adel := lado == 0
	var neutro := Vector2(22.0 if adel else -6.0, -48.0 if adel else -30.0)
	var sube := Vector2(48.0, -90.0) if adel else Vector2(-16.0, -22.0)
	var f := _fase_aire + (0.0 if adel else PI)
	var cae := Vector2(30.0 + caida_pedaleo_amp * sin(f), -(40.0 + 55.0 * (0.5 + 0.5 * cos(f))))
	var rapido := Vector2(12.0, -38.0) if adel else Vector2(-28.0, -85.0)
	var aterriza := Vector2(32.0 if adel else 20.0, -26.0 if adel else -34.0)
	var v := neutro.lerp(sube, _k_sube)
	v = v.lerp(cae, _k_cae)
	v = v.lerp(rapido, _k_aire_rapido)
	v = v.lerp(aterriza, _k_aterriza)
	return Vector2(deg_to_rad(v.x), deg_to_rad(v.y))


## Brazos en el aire: Vector3(brazo, codo, apertura) en radianes.
func _brazo_aire(lado: int) -> Vector3:
	# (brazo hacia adelante, codo, apertura hacia el lado). Apertura ~110 = brazos arriba en "V".
	var neutro := Vector3(30.0, 30.0, 60.0)
	var sube := Vector3(aire_brazos + sin(_t_aire * 6.0 + lado * 1.3) * 6.0, 4.0, aire_brazos_apertura)
	var f := _fase_aire * 1.4 + lado * PI * 0.6
	var cae := Vector3(caida_brazos + caida_aleteo * sin(f), 8.0 + 16.0 * (0.5 + 0.5 * sin(f + 1.0)), caida_apertura + 12.0 * sin(f + 0.7))
	var rapido := Vector3(-65.0, 16.0, 30.0)
	var aterriza := Vector3(45.0, 25.0, 55.0)
	var v := neutro.lerp(sube, _k_sube)
	v = v.lerp(cae, _k_cae)
	v = v.lerp(rapido, _k_aire_rapido)
	v = v.lerp(aterriza, _k_aterriza)
	return Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))


# ---------------------------------------------------------------- IK (estocada al saltar corriendo)

## Coloca la mano baja y los dos pies sobre el suelo. 'w' = cuánto se aplica (0..1).
func _ik_estocada(w: float) -> void:
	var modelo := get_parent().get_parent() as Node3D
	var adel := -modelo.global_transform.basis.z
	adel.y = 0.0
	adel = adel.normalized()
	var arriba := Vector3.UP
	var der := adel.cross(arriba).normalized()
	var suelo: float = jugador.global_position.y
	var to_sk := _sk.global_transform.affine_inverse()
	for lado in 2:
		var s := "_d" if lado == 0 else "_i"
		var signo := 1.0 if lado == 0 else -1.0
		var es_adelante := lado == _lado_adelante
		# --- Pierna
		var cadera := _pos_mundo("muslo" + s)
		if cadera != Vector3.INF:
			var obj := Vector3(cadera.x, suelo + tobillo_altura, cadera.z)
			if es_adelante:
				obj += adel * pie_adelante
			else:
				obj += -adel * pie_atras + arriba * 0.03
			var polo := cadera + adel * 1.0 + arriba * 0.3
			_ik2("muslo" + s, "rodilla" + s, to_sk * obj, to_sk * polo, w)
			# Pie: plano (adelante) o apoyado en la punta (atrás)
			if es_adelante:
				_pie_plano("pie" + s, adel, w)
			else:
				var a := deg_to_rad(talon_atras)
				_apuntar("pie" + s, to_sk.basis * (adel * cos(a) - arriba * sin(a)), w)
		# --- Brazo bajo (del lado de la pierna de atrás)
		if not es_adelante:
			var hombro := _pos_mundo("brazo" + s)
			if hombro != Vector3.INF:
				var obj := Vector3(hombro.x, suelo + mano_altura, hombro.z) + adel * mano_adelante + der * signo * mano_afuera
				var polo := hombro + der * signo * 1.0 - adel * 0.4 + arriba * 0.5
				_ik2("brazo" + s, "codo" + s, to_sk * obj, to_sk * polo, w)
				if palma_al_suelo:
					var hc = _huesos.get("codo" + s)
					var hijos := _sk.get_bone_children(hc["idx"]) if hc != null else PackedInt32Array()
					if not hijos.is_empty():
						var a2 := deg_to_rad(dedos_angulo)
						var dedos := adel * cos(a2) + der * signo * sin(a2)
						_orientar_mano(hijos[0], signo, to_sk.basis * dedos, to_sk.basis * -arriba, w)


## Quita el giro horizontal de la cabeza para que mire hacia adelante del cuerpo.
func _cabeza_al_frente(w: float) -> void:
	var h = _huesos.get("cabeza")
	if h == null:
		return
	var idx: int = h["idx"]
	var g := _sk.get_bone_global_pose(idx)
	var resto: Quaternion = h["global"]
	# Dirección de la cara: el "adelante" de reposo llevado por la rotación actual del hueso
	var cara := g.basis.orthonormalized() * (Basis(resto).inverse() * _adelante)
	# Referencias del mundo (no del cuerpo inclinado): vertical real y adelante del personaje
	var modelo := get_parent().get_parent() as Node3D
	var a_mundo := -modelo.global_transform.basis.z
	a_mundo.y = 0.0
	var inv := _sk.global_transform.basis.inverse()
	var up_sk := (inv * Vector3.UP).normalized()
	var fwd_sk := (inv * a_mundo.normalized()).normalized()
	fwd_sk = (fwd_sk - up_sk * fwd_sk.dot(up_sk)).normalized()
	# Si el cuerpo está muy inclinado (pared, rizos, giros) la corrección se apaga suavemente
	w *= smoothstep(0.5, 0.8, up_sk.dot(_arriba))
	if w <= 0.001:
		return
	var cara_h := cara - up_sk * cara.dot(up_sk)
	if cara_h.length() < 0.05:
		return
	var ang := cara_h.normalized().signed_angle_to(fwd_sk, up_sk) * w + deg_to_rad(_mirar_extra) * w
	var nueva := Basis(Quaternion(up_sk, ang)) * g.basis.orthonormalized()
	var padre := _sk.get_bone_parent(idx)
	var base_padre := _sk.get_bone_global_pose(padre).basis.orthonormalized() if padre >= 0 else Basis()
	_sk.set_bone_pose_rotation(idx, (base_padre.inverse() * nueva).get_rotation_quaternion())


## Orienta la mano: dedos hacia 'dedos' y palma hacia 'abajo_palma' (espacio del esqueleto).
func _orientar_mano(idx_mano: int, signo: float, dedos: Vector3, abajo_palma: Vector3, w: float) -> void:
	var rest := _sk.get_bone_global_rest(idx_mano).basis.orthonormalized()
	# En reposo la palma mira hacia el cuerpo
	var y_r := rest.y.normalized()
	var adentro := -_derecha * signo
	var palma_r := (adentro - y_r * adentro.dot(y_r)).normalized()
	var e := Basis(y_r.cross(palma_r).normalized(), y_r, palma_r)          # marco de reposo
	var f1 := dedos.normalized()
	var f2 := (abajo_palma - f1 * abajo_palma.dot(f1)).normalized()
	var f := Basis(f1.cross(f2).normalized(), f1, f2)                     # marco deseado
	var nueva := f * e.inverse() * rest
	var padre := _sk.get_bone_parent(idx_mano)
	var base_padre := _sk.get_bone_global_pose(padre).basis.orthonormalized()
	var local := (base_padre.inverse() * nueva.orthonormalized()).get_rotation_quaternion()
	_sk.set_bone_pose_rotation(idx_mano, _sk.get_bone_pose_rotation(idx_mano).slerp(local, w))


## Derrape: pie de adelante estirado clavando el talón, pie de atrás plano bajo la cadera.
func _ik_freno(w: float) -> void:
	var modelo := get_parent().get_parent() as Node3D
	var adel := -modelo.global_transform.basis.z
	adel.y = 0.0
	adel = adel.normalized()
	var arriba := Vector3.UP
	var suelo: float = jugador.global_position.y
	var to_sk := _sk.global_transform.affine_inverse()
	for lado in 2:
		var s := "_d" if lado == 0 else "_i"
		var es_adel := lado == _lado_freno
		var cadera := _pos_mundo("muslo" + s)
		if cadera == Vector3.INF:
			continue
		var obj := Vector3(cadera.x, suelo + tobillo_altura, cadera.z)
		obj += adel * (freno_pie_adelante if es_adel else -0.04)
		var polo := cadera + adel * 1.0 + arriba * 0.3
		_ik2("muslo" + s, "rodilla" + s, to_sk * obj, to_sk * polo, w)
		var a := deg_to_rad(freno_talon if es_adel else 0.0)
		_apuntar("pie" + s, to_sk.basis * (adel * cos(a) + arriba * sin(a)), w)


func _ik_idle(w: float) -> void:
	var modelo := get_parent().get_parent() as Node3D
	var adel := -modelo.global_transform.basis.z
	adel.y = 0.0
	adel = adel.normalized()
	var der := adel.cross(Vector3.UP).normalized()
	var arriba := Vector3.UP
	var base: Vector3 = jugador.global_position
	var suelo: float = base.y
	var to_sk := _sk.global_transform.affine_inverse()
	var est := _est
	var w_manos := w * est.x
	# --- Piernas: pies plantados respecto al personaje (no a la cadera, que rebota y se desplaza)
	for lado in 2:
		var s := "_d" if lado == 0 else "_i"
		var signo := 1.0 if lado == 0 else -1.0
		var hm = _huesos.get("muslo" + s)
		var cadera := _pos_mundo("muslo" + s)
		if hm == null or cadera == Vector3.INF:
			continue
		var reposo := _sk.global_transform.basis * _sk.get_bone_global_rest(hm["idx"]).origin
		var obj := Vector3(base.x, suelo + idle_tobillo, base.z)
		obj += der * (reposo.dot(der) + signo * 0.035) + adel * (reposo.dot(adel) + 0.01)
		var dob := clampf(est.y * signo, 0.0, 1.0)
		if lado == 0:
			# El pie derecho da un paso hacia afuera para abrir las piernas (y vuelve al final)
			obj += der * estiramiento_ancho * est.x + arriba * _paso_estiramiento()
		var polo := cadera + adel * 1.0 + der * signo * lerpf(0.25, 0.9, dob) + arriba * 0.2
		_ik2("muslo" + s, "rodilla" + s, to_sk * obj, to_sk * polo, w)
		var giro := deg_to_rad(lerpf(0.0, 28.0, dob))
		_pie_plano("pie" + s, adel * cos(giro) + der * signo * sin(giro), w)
	# --- Brazos: durante el estiramiento las manos se apoyan en los muslos (la del lado doblado, en la rodilla)
	if w_manos < 0.001:
		return
	for lado in 2:
		var s := "_d" if lado == 0 else "_i"
		var signo := 1.0 if lado == 0 else -1.0
		var hombro := _pos_mundo("brazo" + s)
		var muslo := _pos_mundo("muslo" + s)
		var rodilla := _pos_mundo("rodilla" + s)
		var hc = _huesos.get("codo" + s)
		if hombro == Vector3.INF or muslo == Vector3.INF or rodilla == Vector3.INF or hc == null:
			continue
		var dob := clampf(est.y * signo, 0.0, 1.0)
		var obj := muslo.lerp(rodilla, lerpf(0.82, 1.0, dob)) + der * signo * 0.06 + adel * 0.08 + arriba * lerpf(0.04, 0.07, dob)
		var polo := hombro + der * signo * 1.0 - adel * 0.4
		_ik2("brazo" + s, "codo" + s, to_sk * obj, to_sk * polo, w_manos)
		var hijos := _sk.get_bone_children(hc["idx"])
		if not hijos.is_empty():
			var dedos := (adel * 0.8 - arriba * 0.35 - der * signo * 0.2).normalized()
			_orientar_mano(hijos[0], signo, to_sk.basis * dedos, to_sk.basis * (-arriba), w_manos)

## true si delante de los pies (hacia donde mira) no hay suelo en una buena caída.
func _hay_borde() -> bool:
	var modelo := get_parent().get_parent() as Node3D
	var adel := -modelo.global_transform.basis.z
	adel.y = 0.0
	if adel.length() < 0.01:
		return false
	adel = adel.normalized()
	var base: Vector3 = jugador.global_position
	var desde := base + adel * borde_distancia + Vector3.UP * 0.4
	var q := PhysicsRayQueryParameters3D.create(desde, desde + Vector3.DOWN * (borde_caida + 0.4))
	q.exclude = [jugador.get_rid()]
	return _sk.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Sube el hombro derecho (para que la mano llegue a la frente en la pose del borde).
func _encoger_hombro(w: float) -> void:
	var h = _huesos.get("brazo_d")
	if h == null:
		return
	var idx: int = h["idx"]
	var reposo := _sk.get_bone_rest(idx).origin
	if w <= 0.001:
		_sk.set_bone_pose_position(idx, reposo)
		return
	var par := _sk.get_bone_parent(idx)
	var pb := _sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
	var to_b := _sk.global_transform.affine_inverse().basis
	var modelo := get_parent().get_parent() as Node3D
	var adel := -modelo.global_transform.basis.z
	adel.y = 0.0
	var mover := Vector3.UP * borde_hombro.x + adel.normalized() * borde_hombro.y
	_sk.set_bone_pose_position(idx, reposo + pb.inverse() * (to_b * mover * w))


## Estira un poco los brazos (antebrazo y mano más separados): el derecho para alcanzar la frente
## en la pose del borde, ambos para alcanzar la pared al escalar.
func _estirar_brazos(w_borde: float, w_esc: float) -> void:
	for rol in ["codo_d", "codo_i"]:
		var h = _huesos.get(rol)
		if h == null:
			continue
		var k := lerpf(1.0, escalar_estirar, clampf(w_esc, 0.0, 1.0))
		if rol == "codo_d":
			k = maxf(k, lerpf(1.0, borde_estirar_brazo, clampf(w_borde, 0.0, 1.0)))
		var idx: int = h["idx"]
		_sk.set_bone_pose_position(idx, _sk.get_bone_rest(idx).origin * k)
		var hijos := _sk.get_bone_children(idx)
		if not hijos.is_empty():
			_sk.set_bone_pose_position(hijos[0], _sk.get_bone_rest(hijos[0]).origin * k)


## Fase del impulso de escalada: 0 en la pausa (agazapado), 1 con las piernas estiradas.
func _extension_escalar() -> float:
	if not jugador.has_method("fase_escalar") or not jugador.esta_escalando():
		return 0.0
	var u: float = jugador.fase_escalar()
	var p: float = jugador.escalar_pausa
	return smoothstep(p, p + 0.26, u) * (1.0 - smoothstep(p + 0.32, p + 0.47, u))


## Escalar a impulsos: en la pausa, agazapado con las dos manos a la altura de la cabeza; en el impulso
## las piernas empujan (se estiran) y un brazo, alternando, sale disparado hacia arriba; luego se
## agarra arriba y recoge las piernas.
func _ik_escalar(w: float) -> void:
	var n: Vector3 = jugador.normal_escalar()
	if n.length() < 0.5:
		return
	var arriba := Vector3.UP
	var der := (-n).cross(arriba).normalized()
	var to_sk := _sk.global_transform.affine_inverse()
	var pecho: Vector3 = jugador.global_position + arriba * 0.9
	var p0: Vector3 = pecho - n * float(jugador.dist_escalar())   # un punto de la pared
	var u: float = jugador.fase_escalar()
	var pz: float = jugador.escalar_pausa
	var lado_alcanza: int = int(jugador.ciclo_escalar()) % 2
	var ext := _extension_escalar()
	# El brazo que se estira sube, se mantiene arriba y vuelve cuando el cuerpo lo alcanza
	var alc := smoothstep(pz - 0.02, pz + 0.24, u) * (1.0 - smoothstep(pz + 0.34, 1.0, u))
	var despega := sin(PI * clampf((u - pz + 0.02) / 0.28, 0.0, 1.0))
	var recoge := sin(PI * clampf((u - pz - 0.32) / 0.16, 0.0, 1.0))   # pies que suben al recogerse
	var resp := sin(_tiempo * 3.0) * 0.012 * (1.0 - ext)               # respira en la pausa
	# Pie apoyado: el contrario a la mano que se estira; cambia al recoger las piernas tras cada impulso
	var c: int = int(jugador.ciclo_escalar())
	var apoyo_ahora := 1.0 if c % 2 == 1 else 0.0          # 1 = el derecho es el apoyado
	var cambio := smoothstep(pz + 0.32, pz + 0.47, u)
	var apoyo_d := lerpf(apoyo_ahora, 1.0 - apoyo_ahora, cambio)
	for lado in 2:
		var s := "_d" if lado == 0 else "_i"
		var signo := 1.0 if lado == 0 else -1.0
		var es_alc := lado == lado_alcanza
		# --- Mano
		var hombro := _pos_mundo("brazo" + s)
		var hc = _huesos.get("codo" + s)
		if hombro != Vector3.INF and hc != null:
			var base_m := hombro - n * (hombro - p0).dot(n)
			var alto := escalar_mano_alto + resp
			var sep := escalar_mano_sep
			var fuera := 0.04
			if es_alc:
				alto += escalar_alcance_mano * alc
				sep -= 0.06 * alc
				fuera += 0.09 * despega
			else:
				alto -= 0.12 * ext          # la mano que se queda agarrada: el cuerpo sube y ella queda abajo
			var obj := base_m + arriba * alto + der * signo * sep + n * fuera
			var polo := hombro + der * signo * 0.8 - arriba * 0.5 + n * 0.4
			_ik2("brazo" + s, "codo" + s, to_sk * obj, to_sk * polo, w)
			var hijos := _sk.get_bone_children(hc["idx"])
			if not hijos.is_empty():
				var dedos := (arriba * 0.9 + der * signo * 0.15).normalized()
				_orientar_mano(hijos[0], signo, to_sk.basis * dedos, to_sk.basis * (-n), w)
		# --- Pie: agazapado en la pausa (rodillas abiertas), empuja estirándose en el impulso
		var cadera := _pos_mundo("muslo" + s)
		if cadera != Vector3.INF:
			var base_p := cadera - n * (cadera - p0).dot(n)
			# h = 1: este pie es el apoyado (punta en la pared, talón afuera); 0: el que queda más abajo
			var h := apoyo_d if lado == 0 else 1.0 - apoyo_d
			var bajo := lerpf(escalar_pie_bajo, escalar_pie_alto, h) + escalar_pie_estira * ext
			var sep_pared := lerpf(escalar_pie_pared_bajo, escalar_pie_pared, h)
			var obj_p := base_p - arriba * bajo + der * signo * escalar_pie_sep + n * (sep_pared + 0.07 * recoge)
			var polo_p := cadera + der * signo * 0.9 + n * 0.6
			_ik2("muslo" + s, "rodilla" + s, to_sk * obj_p, to_sk * polo_p, w)
			# Apoyado: el pie apunta casi horizontal hacia la pared (la punta la toca, el talón queda afuera).
			# Bajo: cuelga con la punta hacia abajo. Ambos un poco abiertos hacia afuera.
			var dir_alto := -n * 0.96 + arriba * 0.08 + der * signo * 0.2
			var dir_bajo := -n * 0.5 - arriba * 0.82 + der * signo * 0.15
			_apuntar("pie" + s, to_sk.basis * dir_bajo.normalized().lerp(dir_alto.normalized(), h).normalized(), w)

## Borde: pie derecho de puntillas en la orilla y mano derecha en la frente (visera).
func _ik_borde(w: float) -> void:
	var modelo := get_parent().get_parent() as Node3D
	var adel := -modelo.global_transform.basis.z
	adel.y = 0.0
	adel = adel.normalized()
	var der := adel.cross(Vector3.UP).normalized()
	var arriba := Vector3.UP
	var base: Vector3 = jugador.global_position
	var to_sk := _sk.global_transform.affine_inverse()
	# --- Pie derecho de puntillas: la parte de adelante del pie plana en el piso y el talón arriba
	var hm = _huesos.get("muslo_d")
	var hp = _huesos.get("punta_d")
	var cadera := _pos_mundo("muslo_d")
	if hm != null and hp != null and cadera != Vector3.INF:
		var reposo := _sk.global_transform.basis * _sk.get_bone_global_rest(hm["idx"]).origin
		var largo_pie := _sk.get_bone_rest(hp["idx"]).origin.length() * _escala_sk
		var a := deg_to_rad(borde_pie_angulo)
		var dir_pie := adel * cos(a) - arriba * sin(a)
		# La articulación de los dedos va al piso; el tobillo queda atrás y arriba
		var dedos_p := Vector3(base.x, base.y + borde_altura_dedos, base.z) + der * (reposo.dot(der) - 0.02) + adel * 0.1
		var obj := dedos_p - dir_pie * largo_pie
		var polo := cadera + adel * 1.0 + der * 0.2 + arriba * 0.2
		_ik2("muslo_d", "rodilla_d", to_sk * obj, to_sk * polo, w)
		_pie_plano("pie_d", adel, w, a - _inclinacion_pie())
		_pie_plano("punta_d", adel, w)
	# --- Mano derecha en la frente, como visera (sigue a la cabeza aunque se incline)
	var hc = _huesos.get("cabeza")
	var hb = _huesos.get("codo_d")
	var hombro := _pos_mundo("brazo_d")
	if hc == null or hb == null or hombro == Vector3.INF:
		return
	var cab_g := _sk.get_bone_global_pose(hc["idx"])
	var giro_cab: Basis = (_sk.global_transform.basis * cab_g.basis).orthonormalized() \
		* (_sk.global_transform.basis * _sk.get_bone_global_rest(hc["idx"]).basis).orthonormalized().inverse()
	var giro_mod := modelo.global_transform.basis.orthonormalized()
	# El desplazamiento se define en el marco del modelo en reposo y gira con la cabeza
	var off_rep := der * borde_mano.x + arriba * borde_mano.y + adel * borde_mano.z
	var off := giro_cab * (giro_mod * (giro_mod.inverse() * off_rep))
	# Visera: la mano horizontal por delante de la ceja, los dedos hacia dentro y la muñeca afuera
	var dedos := giro_cab * (-der * 0.85 + adel * 0.15 - arriba * 0.05).normalized()
	var obj_m := (_sk.global_transform * cab_g.origin) + off - dedos * 0.1
	var polo_m := hombro + der * 0.9 - adel * 0.15 + arriba * 0.1
	_ik2("brazo_d", "codo_d", to_sk * obj_m, to_sk * polo_m, w)
	var hijos := _sk.get_bone_children(hb["idx"])
	if not hijos.is_empty():
		var palma := giro_cab * (-arriba * 0.85 - adel * 0.3).normalized()
		_orientar_mano(hijos[0], 1.0, to_sk.basis * dedos, to_sk.basis * palma, w)


func _al_aterrizar(impacto: float) -> void:
	_k_imp = smoothstep(aterr_rango_impacto.x, aterr_rango_impacto.y, impacto)
	_t_aterr = 0.0
	_agachar_vel = lerpf(2.0, 9.0, _k_imp) if impacto > 1.5 else 0.0


## Aterrizaje: pies apoyados y planos bajo la cadera, algo abiertos, mientras ésta baja.
func _ik_aterrizaje(w: float) -> void:
	var modelo := get_parent().get_parent() as Node3D
	var adel := -modelo.global_transform.basis.z
	adel.y = 0.0
	adel = adel.normalized()
	var der := adel.cross(Vector3.UP).normalized()
	var suelo: float = jugador.global_position.y
	var to_sk := _sk.global_transform.affine_inverse()
	for lado in 2:
		var s := "_d" if lado == 0 else "_i"
		var signo := 1.0 if lado == 0 else -1.0
		var cadera := _pos_mundo("muslo" + s)
		if cadera == Vector3.INF:
			continue
		var obj := Vector3(cadera.x, suelo + tobillo_altura, cadera.z) + der * signo * 0.03 + adel * 0.02
		var polo := cadera + adel * 1.0 + der * signo * 0.25 + Vector3.UP * 0.2
		_ik2("muslo" + s, "rodilla" + s, to_sk * obj, to_sk * polo, w)
		_pie_plano("pie" + s, adel + der * signo * 0.08, w)


## Carrera de pared: la mano del lado de la pared se apoya sobre ella (palma contra la pared,
## dedos hacia atrás), en el punto real que devuelve un rayo.
func _ik_pared(w: float) -> void:
	var s := "_d" if _lado_pared == 0 else "_i"
	var hombro := _pos_mundo("brazo" + s)
	if hombro == Vector3.INF:
		return
	var n: Vector3 = jugador.normal_pared()
	var v: Vector3 = jugador.velocity
	v.y = 0.0
	if v.length() < 0.1:
		return
	var dir := v.normalized()
	var espacio := _sk.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(hombro + n * 0.3, hombro - n * 3.0)
	q.exclude = [jugador.get_rid()]
	var r := espacio.intersect_ray(q)
	if r.is_empty():
		return
	var nw: Vector3 = r["normal"]
	var contacto: Vector3 = r["position"] - dir * pared_mano_atras - Vector3.UP * pared_mano_abajo
	# La muñeca queda separada de la pared el grosor del guante
	var obj := contacto + nw * 0.05
	var to_sk := _sk.global_transform.affine_inverse()
	var polo := hombro - dir * 0.6 + Vector3.UP * 0.4 + n * 0.3
	_ik2("brazo" + s, "codo" + s, to_sk * obj, to_sk * polo, w)
	var hc = _huesos.get("codo" + s)
	if hc != null:
		var hijos := _sk.get_bone_children(hc["idx"])
		if not hijos.is_empty():
			var signo := 1.0 if _lado_pared == 0 else -1.0
			var dedos := (-dir * 0.8 - Vector3.UP * 0.35).normalized()
			_orientar_mano(hijos[0], signo, to_sk.basis * dedos, to_sk.basis * -nw, w)
			# ¿Llega de verdad a la pared?
			var muneca := (_sk.global_transform * _sk.get_bone_global_pose(hijos[0])).origin
			_mano_en_pared = w > 0.5 and (muneca - r["position"]).dot(nw) < 0.12
			_punto_pared = r["position"] - dir * (pared_mano_atras + 0.12) - Vector3.UP * pared_mano_abajo + nw * 0.03
			_dir_pared_polvo = (nw * 0.6 - dir * 0.6 + Vector3.UP * 0.3).normalized()


func _actualizar_polvo_pared() -> void:
	if not pared_polvo:
		return
	if _polvo_pared == null:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.local_coords = false
		p.amount = 30
		p.lifetime = 0.4
		p.spread = 30.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 2.5
		p.gravity = Vector3(0, -3.0, 0)
		p.damping_min = 2.0
		p.damping_max = 3.0
		p.scale_amount_min = 0.08
		p.scale_amount_max = 0.18
		var curva := Curve.new()
		curva.add_point(Vector2(0, 0.5)); curva.add_point(Vector2(0.2, 1.0)); curva.add_point(Vector2(1, 0))
		p.scale_amount_curve = curva
		var m := SphereMesh.new(); m.radius = 0.5; m.height = 1.0; m.radial_segments = 8; m.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.9, 0.86, 0.76, 0.6)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material = mat
		p.mesh = m
		jugador.add_child.call_deferred(p)
		_polvo_pared = p
		return
	if not _polvo_pared.is_inside_tree():
		return
	_polvo_pared.emitting = _mano_en_pared
	if _mano_en_pared:
		_polvo_pared.global_position = _punto_pared
		_polvo_pared.direction = _dir_pared_polvo


## Ángulo (rad) que baja el hueso del pie hacia la punta con la suela plana (medido en la pose de reposo).
func _inclinacion_pie() -> float:
	if _incl_pie < 0.0:
		_incl_pie = 0.0
		var h = _huesos.get("pie_d")
		if h != null:
			var y := _sk.get_bone_global_rest(h["idx"]).basis.y.normalized()
			_incl_pie = maxf(asin(clampf(-y.y, -1.0, 1.0)), 0.0)
	return _incl_pie


## Pone el pie con la suela plana sobre el suelo (igual que en reposo, sin ladearse),
## girado para mirar hacia dir_h (dirección horizontal en el mundo).
func _pie_plano(rol: String, dir_h: Vector3, w: float, bajar := 0.0) -> void:
	var h = _huesos.get(rol)
	if h == null or w <= 0.0:
		return
	var idx: int = h["idx"]
	var to_sk := _sk.global_transform.affine_inverse()
	var up_sk := (to_sk.basis * Vector3.UP).normalized()
	var reposo := _sk.get_bone_global_rest(idx).basis.orthonormalized()
	# Enderezar el reposo hacia el "arriba" real del mundo (por si el cuerpo está inclinado)
	var b := Basis(Quaternion(Vector3.UP, up_sk)) * reposo
	var f := b.y - up_sk * b.y.dot(up_sk)
	var d := to_sk.basis * dir_h
	d -= up_sk * d.dot(up_sk)
	if f.length() < 0.0001 or d.length() < 0.0001:
		return
	b = Basis(up_sk, f.normalized().signed_angle_to(d.normalized(), up_sk)) * b
	# "bajar" inclina la punta hacia abajo (p. ej. para ponerse de puntillas)
	if bajar != 0.0:
		var lado := d.normalized().cross(up_sk).normalized()
		b = Basis(lado, -bajar) * b
	var padre := _sk.get_bone_parent(idx)
	var base_padre := _sk.get_bone_global_pose(padre).basis.orthonormalized() if padre >= 0 else Basis()
	var local := (base_padre.inverse() * b).get_rotation_quaternion()
	_sk.set_bone_pose_rotation(idx, _sk.get_bone_pose_rotation(idx).slerp(local, w))


func _pos_mundo(rol: String) -> Vector3:
	var h = _huesos.get(rol)
	if h == null:
		return Vector3.INF
	return _sk.global_transform * _sk.get_bone_global_pose(h["idx"]).origin


## IK analítica de dos huesos (en espacio del esqueleto). El hueso 'inf' termina en su primer hijo.
func _ik2(rol_sup: String, rol_inf: String, obj: Vector3, polo: Vector3, w: float) -> void:
	var hs = _huesos.get(rol_sup)
	var hi = _huesos.get(rol_inf)
	if hs == null or hi == null:
		return
	var ia: int = hs["idx"]
	var ib: int = hi["idx"]
	var hijos := _sk.get_bone_children(ib)
	if hijos.is_empty():
		return
	# Largos de la pose actual (por si un hueso está estirado)
	var la := _sk.get_bone_pose_position(ib).length()
	var lb := _sk.get_bone_pose_position(hijos[0]).length()
	var A := _sk.get_bone_global_pose(ia).origin
	var hacia := obj - A
	var d := clampf(hacia.length(), 0.001, (la + lb) * 0.999)
	var dir := hacia.normalized()
	var cos_a := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0)
	var perp := (polo - A) - dir * (polo - A).dot(dir)
	perp = perp.normalized() if perp.length() > 0.0001 else Vector3.UP
	var codo := A + dir * la * cos_a + perp * la * sqrt(1.0 - cos_a * cos_a)
	_apuntar_idx(ia, codo - A, w)
	var B := _sk.get_bone_global_pose(ib).origin
	_apuntar_idx(ib, (A + dir * d) - B, w)


func _apuntar(rol: String, direccion: Vector3, w: float) -> void:
	var h = _huesos.get(rol)
	if h != null:
		_apuntar_idx(h["idx"], direccion, w)


## Gira el hueso para que su eje +Y apunte en 'direccion' (espacio del esqueleto), mezclado por 'w'.
func _apuntar_idx(idx: int, direccion: Vector3, w: float) -> void:
	if direccion.length() < 0.0001:
		return
	var g := _sk.get_bone_global_pose(idx)
	var actual := g.basis.y.normalized()
	var q := Quaternion(actual, direccion.normalized())
	var nueva := Basis(q) * g.basis.orthonormalized()
	var padre := _sk.get_bone_parent(idx)
	var base_padre := _sk.get_bone_global_pose(padre).basis.orthonormalized() if padre >= 0 else Basis()
	var local := (base_padre.inverse() * nueva).get_rotation_quaternion()
	var antes := _sk.get_bone_pose_rotation(idx)
	_sk.set_bone_pose_rotation(idx, antes.slerp(local, w))
