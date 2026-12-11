extends Area3D
## Placa aceleradora: al pisarla, el jugador sale disparado hacia delante (-Z local del nodo).

@export var rapidez := 32.0
@export var largo := 6.0
@export var ancho := 3.2

var _t_espera := 0.0


func _ready() -> void:
	monitoring = true
	var placa := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(ancho, 0.12, largo)
	placa.mesh = bm
	placa.position.y = 0.06
	var mat := ShaderMaterial.new()
	mat.shader = load("res://objetos/acelerador.gdshader")
	placa.material_override = mat
	add_child(placa)
	# Marco
	var marco_mat := StandardMaterial3D.new()
	marco_mat.albedo_color = Color(0.2, 0.22, 0.3)
	marco_mat.roughness = 0.4
	for lado in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.25, 0.2, largo + 0.25)
		m.mesh = b
		m.material_override = marco_mat
		m.position = Vector3(lado * (ancho * 0.5 + 0.06), 0.1, 0)
		add_child(m)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho, 1.6, largo)
	forma.shape = caja
	forma.position.y = 0.8
	add_child(forma)
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	_t_espera = maxf(_t_espera - delta, 0.0)


func _al_entrar(cuerpo: Node3D) -> void:
	if _t_espera > 0.0 or not cuerpo.has_method("acelerar"):
		return
	_t_espera = 0.3
	cuerpo.acelerar(-global_transform.basis.z, rapidez)
