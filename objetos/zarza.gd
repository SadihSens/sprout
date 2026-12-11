extends Area3D
## Zarza espinosa: si el jugador la toca, recibe un golpe (lo empuja hacia atrás y parpadea).
## Se puede saltar por encima. La forma se crea sola.

@export var tamano := 1.0
@export var color_hojas := Color(0.42, 0.12, 0.38)
@export var color_espinas := Color(0.97, 0.9, 0.78)
@export var color_bayas := Color(1.0, 0.25, 0.2)


func _ready() -> void:
	add_to_group("obstaculo")
	monitoring = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var raiz := Node3D.new()
	raiz.scale = Vector3.ONE * tamano
	add_child(raiz)
	var hojas := _mat(color_hojas, 0.12)
	var bola := SphereMesh.new()
	bola.radius = 0.6
	bola.height = 1.0
	bola.radial_segments = 10
	bola.rings = 5
	for p in [Vector3(0, 0.55, 0), Vector3(0.5, 0.4, 0.2), Vector3(-0.45, 0.42, -0.25), Vector3(0.1, 0.45, 0.5), Vector3(-0.1, 0.9, -0.1)]:
		var m := MeshInstance3D.new()
		m.mesh = bola
		m.material_override = hojas
		m.position = p
		raiz.add_child(m)
	# Espinas: conos que salen hacia afuera
	var cono := CylinderMesh.new()
	cono.top_radius = 0.0
	cono.bottom_radius = 0.09
	cono.height = 0.45
	cono.radial_segments = 6
	cono.rings = 1
	var espinas := _mat(color_espinas, 0.0)
	for i in 22:
		var a := rng.randf() * TAU
		var e := rng.randf_range(-0.1, 1.2)
		var d := Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a))
		var m := MeshInstance3D.new()
		m.mesh = cono
		m.material_override = espinas
		m.position = Vector3(0, 0.55, 0) + d * Vector3(0.75, 0.55, 0.75)
		m.basis = Basis(Quaternion(Vector3.UP, d))
		m.position += d * 0.15
		raiz.add_child(m)
	# Bayas
	var baya := SphereMesh.new()
	baya.radius = 0.1
	baya.height = 0.2
	var bayas := _mat(color_bayas, 0.5)
	for i in 6:
		var a := rng.randf() * TAU
		var m := MeshInstance3D.new()
		m.mesh = baya
		m.material_override = bayas
		m.position = Vector3(cos(a) * 0.62, rng.randf_range(0.5, 1.0), sin(a) * 0.62)
		raiz.add_child(m)
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.85 * tamano
	cil.height = 1.3 * tamano
	forma.shape = cil
	forma.position.y = 0.65 * tamano
	add_child(forma)
	body_entered.connect(_al_entrar)


func _mat(c: Color, brillo: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	if brillo > 0.0:
		m.emission_enabled = true
		m.emission = c * brillo
	return m


func _al_entrar(cuerpo: Node3D) -> void:
	if cuerpo.has_method("recibir_golpe"):
		cuerpo.recibir_golpe(global_position)
