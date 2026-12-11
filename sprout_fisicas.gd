extends Node
## Físicas de movimiento para la cola y las orejeras del casco (Godot 4.4+).
## Uso: agrega un Node como hijo de la escena de Sprout (la instancia de sprout.glb)
## y ponle este script. Al iniciar crea un SpringBoneSimulator3D en el esqueleto,
## con colisiones para que la cola no atraviese la cadera/piernas
## y las orejeras no se metan en la cabeza.

@export_group("Cola")
@export var cola_rigidez := 1.6      ## mayor = regresa más rápido a su forma
@export var cola_amortiguacion := 0.45  ## mayor = se mueve menos / menos rebote
@export var cola_gravedad := 0.4
@export_group("Orejeras")
@export var orejera_rigidez := 0.9
@export var orejera_amortiguacion := 0.3
@export var orejera_gravedad := 1.2
@export_group("General")
## true: la inercia se calcula en el mundo (la cola se queda atrás al correr).
## false: solo reacciona a giros/animación del personaje, no al desplazamiento
## (útil a velocidades muy altas para que no se dispare).
@export var inercia_del_mundo := true

var simulador: SpringBoneSimulator3D

func _ready() -> void:
	var raiz := get_parent()
	var esq := _buscar_esqueleto(raiz)
	if esq == null:
		push_warning("sprout_fisicas: no encontré Skeleton3D")
		return
	simulador = SpringBoneSimulator3D.new()
	simulador.name = "FisicasCadenas"
	esq.add_child(simulador)
	simulador.setting_count = 3
	_cadena(0, "Cola_1", "Cola_4", 0.06, 0.035, cola_rigidez, cola_amortiguacion, cola_gravedad)
	_cadena(1, "Orejera_L", "Orejera_L_Punta", 0.03, 0.015, orejera_rigidez, orejera_amortiguacion, orejera_gravedad)
	_cadena(2, "Orejera_R", "Orejera_R_Punta", 0.03, 0.015, orejera_rigidez, orejera_amortiguacion, orejera_gravedad)
	if not inercia_del_mundo and raiz is Node3D:
		for i in 3:
			simulador.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE)
			simulador.set_center_node(i, simulador.get_path_to(raiz))
	# Colisiones
	_esfera(esq, "Hips", 0.075, 0.5)
	_capsula(esq, "LeftUpperLeg", 0.045)
	_capsula(esq, "RightUpperLeg", 0.045)
	_esfera(esq, "Head", 0.165, 0.35)   # cabeza, para las orejeras

func _cadena(i: int, raiz: String, fin: String, extra: float, radio: float, rig: float, amort: float, grav: float) -> void:
	simulador.set_root_bone_name(i, raiz)
	simulador.set_end_bone_name(i, fin)
	simulador.set_extend_end_bone(i, true)
	simulador.set_end_bone_length(i, extra)
	simulador.set_radius(i, radio)
	simulador.set_stiffness(i, rig)
	simulador.set_drag(i, amort)
	simulador.set_gravity(i, grav)

## Esfera pegada a un hueso; 'a_lo_largo' = posición relativa (0 = inicio, 1 = fin del hueso).
func _esfera(esq: Skeleton3D, hueso: String, radio: float, a_lo_largo: float) -> void:
	var c := SpringBoneCollisionSphere3D.new()
	c.name = "Col_" + hueso
	simulador.add_child(c)
	c.bone_name = hueso
	c.radius = radio
	c.position_offset = Vector3(0, _largo(esq, hueso) * a_lo_largo, 0)

func _capsula(esq: Skeleton3D, hueso: String, radio: float) -> void:
	var c := SpringBoneCollisionCapsule3D.new()
	c.name = "Col_" + hueso
	simulador.add_child(c)
	c.bone_name = hueso
	var largo := _largo(esq, hueso)
	c.radius = radio
	c.height = largo + radio * 2.0
	c.position_offset = Vector3(0, largo * 0.5, 0)

func _largo(esq: Skeleton3D, hueso: String) -> float:
	var b := esq.find_bone(hueso)
	if b < 0:
		return 0.1
	for h in esq.get_bone_children(b):
		return esq.get_bone_rest(h).origin.length()
	return 0.1

func _buscar_esqueleto(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _buscar_esqueleto(c)
		if r:
			return r
	return null
