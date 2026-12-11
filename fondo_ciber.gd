extends Node3D
## Fondo de "ciberespacio": cubos y esferas grises flotando alrededor del nivel, girando despacio.
## Se generan al iniciar (con una semilla fija, así siempre quedan igual). Solo es decoración:
## no tienen colisión.

## Zona donde se reparten las figuras (caja, en metros) y un corredor libre alrededor del
## recorrido del nivel (a lo largo de -z) donde no se ponen, para que no estorben.
@export var zona_min := Vector3(-320, -220, -780)
@export var zona_max := Vector3(320, 170, 280)
@export var corredor_ancho := 48.0
@export var corredor_alto := Vector2(-80.0, 45.0)
@export var corredor_largo := Vector2(-530.0, 40.0)
## Cantidad de cubos y esferas.
@export var cubos := 170
@export var esferas := 120
## Tamaño de las figuras (m).
@export var tamano := Vector2(3.0, 18.0)
## Tonos de gris (de más oscuro a más claro).
@export var gris_oscuro := Color(0.32, 0.33, 0.36)
@export var gris_claro := Color(0.72, 0.73, 0.76)
## Velocidad del vaivén de todo el conjunto (ciclos por minuto, muy lento).
@export var giro := 0.25
@export var semilla := 7

var _t := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var caja := BoxMesh.new()
	var esfera := SphereMesh.new()
	esfera.radial_segments = 24
	esfera.rings = 12
	add_child(_multimalla(caja, cubos, rng))
	add_child(_multimalla(esfera, esferas, rng))


## Todo el conjunto oscila un poco de lado a lado, muy despacio, para que el fondo se sienta vivo.
func _process(delta: float) -> void:
	_t += delta
	rotation.y = sin(_t * TAU * giro / 60.0) * 0.08


func _multimalla(malla: Mesh, cantidad: int, rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	malla.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = cantidad
	for i in cantidad:
		var pos := Vector3.ZERO
		for intento in 30:
			pos = Vector3(rng.randf_range(zona_min.x, zona_max.x), rng.randf_range(zona_min.y, zona_max.y), rng.randf_range(zona_min.z, zona_max.z))
			var en_corredor := absf(pos.x) < corredor_ancho and pos.y > corredor_alto.x and pos.y < corredor_alto.y \
				and pos.z > corredor_largo.x and pos.z < corredor_largo.y
			if not en_corredor:
				break
		# Más lejos = un poco más grandes
		var lejania := clampf(absf(pos.x) / zona_max.x, 0.0, 1.0)
		var lado := rng.randf_range(tamano.x, tamano.y) * lerpf(0.7, 1.4, lejania)
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * lado)
		mm.set_instance_transform(i, Transform3D(b, pos))
		mm.set_instance_color(i, gris_oscuro.lerp(gris_claro, rng.randf()))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst


