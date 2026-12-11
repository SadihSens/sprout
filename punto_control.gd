extends Area3D
## Punto de control: al pasar por aquí, si caes al vacío reapareces en este lugar.
## Se dibuja solo (un poste con una esfera que se pone verde al activarse).

## Tamaño de la zona que lo activa (m).
@export var tamano := Vector3(14.0, 6.0, 2.0)
## Altura sobre este nodo a la que reaparece el jugador (m).
@export var altura_reaparicion := 1.0
## Dónde va el poste, relativo al nodo (m).
@export var posicion_poste := Vector3(6.0, 0.0, 0.0)

var activo := false
var _mat_esfera: StandardMaterial3D


func _ready() -> void:
	monitoring = true
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tamano
	forma.shape = caja
	forma.position = Vector3(0.0, tamano.y * 0.5, 0.0)
	add_child(forma)
	# Poste
	var poste := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.07
	cil.bottom_radius = 0.09
	cil.height = 2.2
	var mat_poste := StandardMaterial3D.new()
	mat_poste.albedo_color = Color(0.85, 0.85, 0.9)
	cil.material = mat_poste
	poste.mesh = cil
	poste.position = posicion_poste + Vector3(0.0, 1.1, 0.0)
	add_child(poste)
	# Esfera
	var esfera := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	_mat_esfera = StandardMaterial3D.new()
	_mat_esfera.albedo_color = Color(0.9, 0.3, 0.25)
	_mat_esfera.emission_enabled = true
	_mat_esfera.emission = Color(0.5, 0.1, 0.08)
	sm.material = _mat_esfera
	esfera.mesh = sm
	esfera.position = posicion_poste + Vector3(0.0, 2.4, 0.0)
	add_child(esfera)
	body_entered.connect(_al_entrar)


func _al_entrar(cuerpo: Node3D) -> void:
	if activo or not cuerpo.has_method("establecer_punto_control"):
		return
	activo = true
	cuerpo.establecer_punto_control(global_position + Vector3.UP * altura_reaparicion)
	_mat_esfera.albedo_color = Color(0.3, 1.0, 0.4)
	_mat_esfera.emission = Color(0.1, 0.6, 0.15)
