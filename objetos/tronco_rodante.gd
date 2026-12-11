extends Node3D
## Tronco que rueda desde la posición del nodo hasta "recorrido" (en coordenadas del mundo, relativo),
## pegado al terreno. Al llegar al final desaparece y vuelve a salir desde el principio.
## Si toca al jugador le da un golpe; se puede saltar por encima.

@export var recorrido := Vector3(0, 0, 40)
@export var velocidad := 9.0
## 0..1: en qué punto del recorrido empieza (para desfasar varios troncos).
@export var desfase := 0.0
@export var radio := 0.75
@export var largo := 7.0

var _inicio := Vector3.ZERO
var _t := 0.0
var _giro := 0.0
var _cuerpo: Node3D
var _area: Area3D
var _excluir: Array[RID] = []


func _ready() -> void:
	add_to_group("obstaculo")
	_inicio = global_position
	_t = desfase
	var eje := Vector3.UP.cross(recorrido.normalized()).normalized()   # el tronco queda atravesado
	if eje.length() < 0.1:
		eje = Vector3.RIGHT
	_cuerpo = Node3D.new()
	add_child(_cuerpo)
	_cuerpo.top_level = true
	var orient := Node3D.new()
	orient.name = "Orientacion"
	_cuerpo.add_child(orient)
	var tronco := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radio
	cm.bottom_radius = radio
	cm.height = largo
	cm.radial_segments = 14
	tronco.mesh = cm
	tronco.material_override = _mat(Color(0.45, 0.28, 0.16))
	tronco.rotation.z = PI * 0.5            # cilindro acostado sobre el eje X local
	orient.add_child(tronco)
	for lado in [-1.0, 1.0]:
		var tapa := MeshInstance3D.new()
		var t := CylinderMesh.new()
		t.top_radius = radio * 0.92
		t.bottom_radius = radio * 0.92
		t.height = 0.06
		tapa.mesh = t
		tapa.material_override = _mat(Color(0.93, 0.76, 0.5))
		tapa.rotation.z = PI * 0.5
		tapa.position.x = lado * largo * 0.5
		orient.add_child(tapa)
		var anillo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = radio * 0.35
		tm.outer_radius = radio * 0.5
		anillo.mesh = tm
		anillo.material_override = _mat(Color(0.7, 0.5, 0.3))
		anillo.rotation.z = PI * 0.5
		anillo.position.x = lado * (largo * 0.5 + 0.02)
		anillo.scale = Vector3(1, 0.2, 1)
		orient.add_child(anillo)
	# Rayas de corteza (para que se note que rueda)
	for i in 4:
		var raya := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(largo * 0.96, 0.08, 0.3)
		raya.mesh = b
		raya.material_override = _mat(Color(0.3, 0.18, 0.1))
		var a := TAU * i / 4.0
		raya.position = Vector3(0, sin(a), cos(a)) * radio
		raya.rotation.x = -a
		orient.add_child(raya)
	# El eje X local del cuerpo es "eje" (atravesado al recorrido)
	_cuerpo.basis = Basis(eje, Vector3.UP, eje.cross(Vector3.UP)).orthonormalized()
	orient.basis = Basis()
	_area = Area3D.new()
	_area.monitoring = true
	var forma := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radio
	cap.height = largo
	forma.shape = cap
	forma.rotation.z = PI * 0.5
	_area.add_child(forma)
	_cuerpo.add_child(_area)
	_area.body_entered.connect(_al_entrar)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _physics_process(delta: float) -> void:
	if _excluir.is_empty():
		var j := get_tree().get_first_node_in_group("jugador") as CollisionObject3D
		if j:
			_excluir.append(j.get_rid())
	var largo_rec := maxf(recorrido.length(), 0.1)
	_t += velocidad * delta / largo_rec
	if _t >= 1.0:
		_t -= 1.0
	var p := _inicio + recorrido * _t
	# Pegado al suelo
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 30.0, 1, _excluir)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		p.y = (r["position"] as Vector3).y + radio
	_cuerpo.global_position = p
	_giro += velocidad * delta / radio
	var orient := _cuerpo.get_node("Orientacion") as Node3D
	orient.rotation.x = -_giro
	# Aparece y desaparece en los extremos
	var s := clampf(minf(_t, 1.0 - _t) / 0.04, 0.0, 1.0)
	_cuerpo.scale = Vector3.ONE * maxf(s, 0.01)
	if _area.monitoring != (s > 0.5):
		_area.set_deferred("monitoring", s > 0.5)


func _al_entrar(cuerpo: Node3D) -> void:
	if cuerpo.has_method("recibir_golpe"):
		cuerpo.recibir_golpe(_cuerpo.global_position)


## Posición actual del tronco (centro) y eje (para pruebas automáticas).
func centro_actual() -> Vector3:
	return _cuerpo.global_position if _cuerpo else global_position


func eje_actual() -> Vector3:
	return _cuerpo.global_transform.basis.x.normalized() if _cuerpo else Vector3.RIGHT
