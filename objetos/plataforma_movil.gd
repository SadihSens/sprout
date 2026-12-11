extends AnimatableBody3D
## Balsa de madera que va y viene: posición = inicio + recorrido * sin(2π t / periodo + desfase).
## El jugador que está encima se mueve con ella. La forma y la colisión se crean solas.

@export var tamano := Vector3(8.0, 1.0, 8.0)
@export var recorrido := Vector3(6.0, 0.0, 0.0)
@export var periodo := 4.0
## 0..1: desfase del ciclo.
@export var desfase := 0.0

var _inicio := Vector3.ZERO
var _t := 0.0


func _ready() -> void:
	sync_to_physics = false
	_inicio = position
	_t = desfase * periodo
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.62, 0.42, 0.24)
	madera.roughness = 0.85
	var oscura := StandardMaterial3D.new()
	oscura.albedo_color = Color(0.42, 0.27, 0.15)
	var hojas := StandardMaterial3D.new()
	hojas.albedo_color = Color(0.3, 0.66, 0.26)
	# Tablones
	var n := int(maxf(round(tamano.x / 1.0), 2.0))
	var ancho_tablon := tamano.x / n
	for i in n:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(ancho_tablon * 0.92, tamano.y, tamano.z)
		m.mesh = b
		m.material_override = madera if i % 2 == 0 else oscura
		m.position = Vector3(-tamano.x * 0.5 + ancho_tablon * (i + 0.5), -tamano.y * 0.5, 0)
		add_child(m)
	# Travesaños y un borde de hojas para que se distinga del suelo
	for lado in [-1.0, 1.0]:
		var tr := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(tamano.x + 0.3, 0.3, 0.5)
		tr.mesh = b
		tr.material_override = oscura
		tr.position = Vector3(0, -tamano.y - 0.1, lado * (tamano.z * 0.5 - 0.6))
		add_child(tr)
	var bola := SphereMesh.new()
	bola.radius = 0.45
	bola.height = 0.6
	for i in 10:
		var a := TAU * i / 10.0
		var h := MeshInstance3D.new()
		h.mesh = bola
		h.material_override = hojas
		h.position = Vector3(cos(a) * tamano.x * 0.52, -tamano.y * 0.6, sin(a) * tamano.z * 0.52)
		add_child(h)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tamano
	forma.shape = caja
	forma.position.y = -tamano.y * 0.5
	add_child(forma)


func _physics_process(delta: float) -> void:
	_t += delta
	var antes := global_position
	position = _inicio + recorrido * sin(TAU * _t / maxf(periodo, 0.1))
	var mov := global_position - antes
	# Lleva consigo a quien esté parado encima (si el motor no lo hace ya)
	for j in get_tree().get_nodes_in_group("jugador"):
		var cb := j as CharacterBody3D
		if cb == null or not cb.is_on_floor() or cb.get_platform_velocity().length() > 0.01:
			continue
		for i in cb.get_slide_collision_count():
			var col := cb.get_slide_collision(i)
			if col.get_collider() == self and col.get_normal().y > 0.6:
				cb.global_position += mov
				break