extends Area3D
## Hongo saltarín: al tocarlo lanza al jugador. La forma y la colisión se crean solas.
## - conservar_horizontal = true: solo cambia la velocidad vertical (rebote en el sitio).
## - conservar_horizontal = false: la velocidad es exactamente "direccion * fuerza" (lanzamiento
##   preciso, p. ej. para pasar por encima de una empalizada).

@export var fuerza := 20.0
## Dirección del lanzamiento en coordenadas locales del hongo (se normaliza).
@export var direccion := Vector3.UP
@export var conservar_horizontal := true
@export var color_sombrero := Color(0.95, 0.22, 0.55)
@export var color_motas := Color(1.0, 0.93, 0.35)
@export var color_tallo := Color(0.98, 0.93, 0.82)
@export var tamano := 1.0
@export var sonido: AudioStream

var _sombrero: Node3D
var _t_espera := 0.0
var _sfx: AudioStreamPlayer3D


func _ready() -> void:
	monitoring = true
	_construir()
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	_t_espera = maxf(_t_espera - delta, 0.0)


func _construir() -> void:
	var raiz := Node3D.new()
	raiz.scale = Vector3.ONE * tamano
	add_child(raiz)
	var tallo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.5
	cm.height = 0.9
	tallo.mesh = cm
	tallo.position.y = 0.45
	tallo.material_override = _mat(color_tallo, 0.0)
	raiz.add_child(tallo)
	_sombrero = Node3D.new()
	_sombrero.position.y = 0.8
	raiz.add_child(_sombrero)
	var cap := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.2
	sm.height = 1.5
	sm.is_hemisphere = true
	sm.radial_segments = 24
	sm.rings = 8
	cap.mesh = sm
	cap.material_override = _mat(color_sombrero, 0.25)
	_sombrero.add_child(cap)
	# Borde inferior del sombrero (más claro)
	var borde := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.0
	tm.outer_radius = 1.28
	borde.mesh = tm
	borde.material_override = _mat(color_sombrero.lightened(0.25), 0.15)
	_sombrero.add_child(borde)
	# Motas
	var mota := SphereMesh.new()
	mota.radius = 0.2
	mota.height = 0.2
	var mat_mota := _mat(color_motas, 0.4)
	for i in 7:
		var m := MeshInstance3D.new()
		m.mesh = mota
		m.material_override = mat_mota
		if i == 6:
			m.position = Vector3(0, 0.75, 0)
		else:
			var a := TAU * i / 6.0 + 0.3
			var e := 0.75
			m.position = Vector3(cos(e) * cos(a) * 1.2, sin(e) * 0.75, cos(e) * sin(a) * 1.2) * 1.02
		# Aplanada a lo largo de la normal del sombrero (su eje Y local apunta hacia afuera)
		var n := (m.position * Vector3(1.0 / 1.44, 1.0 / 0.5625, 1.0 / 1.44)).normalized()
		m.basis = Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(Vector3(1.0, 0.45, 1.0))
		_sombrero.add_child(m)
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.25 * tamano
	cil.height = 1.9 * tamano
	forma.shape = cil
	forma.position.y = 0.95 * tamano
	add_child(forma)
	_sfx = AudioStreamPlayer3D.new()
	_sfx.stream = sonido if sonido else (load("res://sonidos/salto.wav") if ResourceLoader.exists("res://sonidos/salto.wav") else null)
	_sfx.pitch_scale = 1.35
	_sfx.unit_size = 12.0
	add_child(_sfx)


func _mat(c: Color, brillo: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.55
	if brillo > 0.0:
		m.emission_enabled = true
		m.emission = c * brillo
	return m


func _al_entrar(cuerpo: Node3D) -> void:
	if _t_espera > 0.0 or not cuerpo.has_method("lanzar"):
		return
	_t_espera = 0.25
	var v := (global_transform.basis * direccion).normalized() * fuerza
	cuerpo.lanzar(v, conservar_horizontal)
	if _sfx and _sfx.stream:
		_sfx.play()
	var tw := create_tween()
	_sombrero.scale = Vector3(1.35, 0.55, 1.35)
	tw.tween_property(_sombrero, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
