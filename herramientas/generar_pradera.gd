extends SceneTree
## Generador de la zona "Pradera Brote".
## Construye el terreno (colinas, sendero, cañones, lago), la decoración, los desafíos, los puntos
## de control y la meta, y lo guarda todo en res://niveles/pradera/ (escena + recursos).
##
## Ejecutar (desde la carpeta del proyecto):
##   godot --path . -s res://herramientas/generar_pradera.gd
## (SIN --headless: la decoración usa MultiMesh y necesita el renderizador real para guardarse).
## Para cambiar el recorrido, edita RUTA y HUECOS y vuelve a ejecutarlo.

const DIR := "res://niveles/pradera/"
const CELDA := 3.0
const X_MIN := -210.0
const X_MAX := 210.0
const Z_MAX := 70.0
const Z_MIN := -2770.0
const ANCHO := 12.0          # medio ancho del camino plano

## Recorrido: puntos clave (z, x, altura). "t" = forma del tramo que llega a ese punto:
## "suave" (colina redondeada), "lineal" (rampa recta) o "escalon" (pared vertical).
var RUTA := [
	{"z": 80.0, "x": 0.0, "h": 10.0},
	{"z": 0.0, "x": 0.0, "h": 10.0},
	{"z": -60.0, "x": 6.0, "h": 6.0},
	{"z": -120.0, "x": 22.0, "h": 1.0},
	{"z": -175.0, "x": 32.0, "h": 9.0},
	{"z": -214.0, "x": 32.0, "h": 9.0},
	{"z": -225.0, "x": 31.0, "h": 7.0, "t": "lineal"},
	{"z": -300.0, "x": 16.0, "h": 14.0},
	{"z": -345.0, "x": 0.0, "h": 15.0},
	{"z": -425.0, "x": -16.0, "h": -4.0},
	{"z": -450.0, "x": -20.0, "h": -3.0},
	{"z": -462.0, "x": -21.0, "h": 1.0, "t": "lineal"},
	{"z": -476.0, "x": -22.0, "h": -7.0, "t": "lineal"},
	{"z": -560.0, "x": -12.0, "h": -4.0},
	{"z": -575.0, "x": -10.0, "h": -4.0},
	{"z": -620.0, "x": -6.0, "h": -4.0, "t": "lineal"},
	{"z": -700.0, "x": 10.0, "h": -2.0},
	{"z": -718.0, "x": 12.0, "h": -2.0},
	{"z": -825.0, "x": 14.0, "h": -2.0, "t": "lineal"},
	{"z": -895.0, "x": 4.0, "h": -2.0},
	{"z": -900.0, "x": 4.0, "h": -2.0, "t": "lineal"},
	{"z": -901.0, "x": 4.0, "h": 14.0, "t": "escalon"},
	{"z": -975.0, "x": -8.0, "h": 14.0},
	{"z": -1009.0, "x": -10.0, "h": -9.0, "t": "lineal"},
	{"z": -1039.0, "x": -10.0, "h": -14.0, "t": "lineal"},
	{"z": -1100.0, "x": 8.0, "h": -8.0},
	{"z": -1119.0, "x": 10.0, "h": -8.0, "t": "lineal"},
	{"z": -1120.0, "x": 10.0, "h": 3.0, "t": "escalon"},
	{"z": -1180.0, "x": 4.0, "h": 3.0},
	{"z": -1250.0, "x": -18.0, "h": -6.0},
	{"z": -1300.0, "x": -26.0, "h": -10.0},
	{"z": -1310.0, "x": -27.0, "h": -11.0, "t": "lineal"},
	{"z": -1380.0, "x": -10.0, "h": -16.0},
	{"z": -1420.0, "x": 6.0, "h": -20.0},
	{"z": -1430.0, "x": 8.0, "h": -21.0, "t": "lineal"},
	{"z": -1520.0, "x": 20.0, "h": -28.0},
	# Colinas onduladas
	{"z": -1560.0, "x": 14.0, "h": -20.0},
	{"z": -1600.0, "x": 6.0, "h": -30.0},
	{"z": -1640.0, "x": 0.0, "h": -22.0},
	{"z": -1680.0, "x": -6.0, "h": -32.0},
	{"z": -1720.0, "x": -10.0, "h": -26.0},
	# Puente de troncos sobre un abismo
	{"z": -1760.0, "x": -14.0, "h": -26.0},
	{"z": -1805.0, "x": -16.0, "h": -26.0, "t": "lineal"},
	# Gran cañón con tres ramas para columpiarse
	{"z": -1850.0, "x": -10.0, "h": -24.0},
	{"z": -1910.0, "x": -4.0, "h": -24.0, "t": "lineal"},
	# Acantilado para escalar y muro de jalón encima
	{"z": -1964.0, "x": 0.0, "h": -24.0, "t": "lineal"},
	{"z": -1965.0, "x": 0.0, "h": -10.0, "t": "escalon"},
	{"z": -1994.0, "x": 2.0, "h": -10.0, "t": "lineal"},
	{"z": -1995.0, "x": 2.0, "h": 1.0, "t": "escalon"},
	{"z": -2030.0, "x": 0.0, "h": 1.0},
	# Gran bajada y hueco para el impulso aéreo
	{"z": -2120.0, "x": -16.0, "h": -30.0},
	{"z": -2150.0, "x": -20.0, "h": -30.0, "t": "lineal"},
	{"z": -2166.0, "x": -21.0, "h": -33.0, "t": "lineal"},
	# Más colinas y recta final
	{"z": -2220.0, "x": -10.0, "h": -26.0},
	{"z": -2280.0, "x": 6.0, "h": -34.0},
	{"z": -2340.0, "x": 14.0, "h": -28.0},
	{"z": -2420.0, "x": 8.0, "h": -34.0},
	{"z": -2560.0, "x": 0.0, "h": -36.0},
	{"z": -2680.0, "x": 0.0, "h": -36.0},
	{"z": -2780.0, "x": 0.0, "h": -36.0},
]

## Huecos del camino [z inicio, z fin, tipo]: "vacio" (abismo), "rio" (cañón con río), "lago".
var HUECOS := [
	[-214.0, -225.0, "vacio"],
	[-462.0, -476.0, "vacio"],
	[-575.0, -620.0, "rio"],
	[-718.0, -825.0, "lago"],
	[-1009.0, -1039.0, "vacio"],
	[-1300.0, -1310.0, "vacio"],
	[-1420.0, -1430.0, "vacio"],
	[-1760.0, -1805.0, "vacio"],
	[-1850.0, -1910.0, "rio"],
	[-2150.0, -2166.0, "vacio"],
	[-655.0, -685.0, "vacio"],
	[-2440.0, -2470.0, "vacio"],
]

var r1 := FastNoiseLite.new()
var r2 := FastNoiseLite.new()
var r3 := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var raiz: Node3D


func _init() -> void:
	r1.seed = 11
	r1.frequency = 0.012
	r2.seed = 23
	r2.frequency = 0.006
	r3.seed = 37
	r3.frequency = 0.05
	rng.seed = 2026
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	raiz = Node3D.new()
	raiz.name = "PraderaBrote"
	_entorno()
	_terreno()
	_decoracion()
	_desafios()
	_obstaculos()
	_controles_y_meta()
	_jugador()
	_poseer(raiz)
	var ps := PackedScene.new()
	var err := ps.pack(raiz)
	print("pack: ", err)
	print("guardar escena: ", ResourceSaver.save(ps, DIR + "pradera.tscn"))
	quit()


# ================================================================ Forma del terreno

## Devuelve Vector3(x del camino, altura del camino, medio ancho) en esa z.
func _ruta(z: float) -> Vector3:
	if z >= RUTA[0]["z"]:
		return Vector3(RUTA[0]["x"], RUTA[0]["h"], ANCHO)
	for i in range(1, RUTA.size()):
		var a: Dictionary = RUTA[i - 1]
		var b: Dictionary = RUTA[i]
		if z <= a["z"] and z >= b["z"]:
			var t: float = (a["z"] - z) / maxf(a["z"] - b["z"], 0.0001)
			var tipo: String = b.get("t", "suave")
			var suave := (1.0 - cos(PI * t)) * 0.5
			var k := t if tipo == "lineal" else (1.0 if tipo == "escalon" else suave)
			return Vector3(lerpf(a["x"], b["x"], suave), lerpf(a["h"], b["h"], k), ANCHO)
	var u: Dictionary = RUTA[RUTA.size() - 1]
	return Vector3(u["x"], u["h"], ANCHO)


func _hueco(z: float) -> String:
	for hu in HUECOS:
		if z < hu[0] and z > hu[1]:
			return hu[2]
	return ""


func _n(r: FastNoiseLite, x: float, z: float) -> float:
	return r.get_noise_2d(x, z) * 0.5 + 0.5


func altura(x: float, z: float) -> float:
	var c := _ruta(z)
	var ds := x - c.x
	var d := absf(ds)
	var h := c.y
	var lado := smoothstep(c.z + 2.0, c.z + 34.0, d)
	h += lado * (8.0 + 18.0 * _n(r1, x, z))
	h += smoothstep(c.z + 70.0, c.z + 190.0, d) * (18.0 + 28.0 * _n(r2, x, z))
	h += lado * (_n(r3, x, z) - 0.5) * 3.0
	# Colinas que cierran el inicio y el final
	h += smoothstep(25.0, 65.0, z) * 35.0 + smoothstep(Z_MIN + 45.0, Z_MIN + 5.0, z) * 35.0
	match _hueco(z):
		"vacio":
			h = -70.0
		"rio":
			h = -40.0
		"lago":
			if ds > -(c.z + 15.0):
				h = -12.0 + smoothstep(140.0, 200.0, ds) * 35.0
	return h


## 1 en el sendero de tierra (serpentea dentro del camino), 0 fuera.
func sendero(x: float, z: float) -> float:
	if _hueco(z) != "":
		return 0.0
	var c := _ruta(z)
	var xp := c.x + 3.0 * sin(z * 0.045)
	return 1.0 - smoothstep(1.6, 3.0, absf(x - xp))


func _pendiente(x: float, z: float) -> float:
	var dx := altura(x + 1.5, z) - altura(x - 1.5, z)
	var dz := altura(x, z + 1.5) - altura(x, z - 1.5)
	return sqrt(dx * dx + dz * dz) / 3.0


# ================================================================ Terreno (malla + colisión)

## Filas de la malla en z: la cuadrícula regular más dos filas pegadas en cada borde de hueco y
## en cada escalón, para que los acantilados sean verticales y el borde quede donde se diseñó.
func _filas_z() -> PackedFloat32Array:
	var extra: Array[float] = []
	for hu in HUECOS:
		extra.append_array([hu[0], hu[0] - 0.1, hu[1] + 0.1, hu[1]])
	for i in range(1, RUTA.size()):
		if RUTA[i].get("t", "") == "escalon":
			extra.append_array([RUTA[i - 1]["z"], RUTA[i - 1]["z"] - 0.1])
	var filas: Array[float] = extra.duplicate()
	var z := Z_MAX
	while z >= Z_MIN - 0.001:
		var lejos := true
		for e in extra:
			if absf(e - z) < 0.6:
				lejos = false
		if lejos:
			filas.append(z)
		z -= CELDA
	filas.sort()
	filas.reverse()
	return PackedFloat32Array(filas)


func _terreno() -> void:
	var filas := _filas_z()
	var nx := int((X_MAX - X_MIN) / CELDA) + 1
	var nz := filas.size()
	var alturas := PackedFloat32Array()
	alturas.resize(nx * nz)
	for r in nz:
		var z := filas[r]
		for c in nx:
			alturas[r * nx + c] = altura(X_MIN + c * CELDA, z)
	var verts := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	verts.resize(nx * nz)
	normales.resize(nx * nz)
	colores.resize(nx * nz)
	for r in nz:
		var z := filas[r]
		var ru := maxi(r - 1, 0)
		var rd := mini(r + 1, nz - 1)
		var dz := maxf(filas[ru] - filas[rd], 0.05)
		for c in nx:
			var x := X_MIN + c * CELDA
			var i := r * nx + c
			verts[i] = Vector3(x, alturas[i], z)
			var cl := maxi(c - 1, 0)
			var cr := mini(c + 1, nx - 1)
			var hl := alturas[r * nx + cl]
			var hr := alturas[r * nx + cr]
			var hu := alturas[ru * nx + c]      # z mayor
			var hd := alturas[rd * nx + c]      # z menor
			normales[i] = Vector3((hl - hr) / ((cr - cl) * CELDA), 1.0, (hd - hu) / dz).normalized()
			colores[i] = Color(sendero(x, z), _n(r3, x * 2.0, z * 2.0), 0.0)
	var indices := PackedInt32Array()
	for r in nz - 1:
		for c in nx - 1:
			var a := r * nx + c
			var b := a + 1
			var cc := a + nx
			var d := cc + 1
			indices.append_array([a, cc, b, b, cc, d])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normales
	arr[Mesh.ARRAY_COLOR] = colores
	arr[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load(DIR + "terreno_pradera.gdshader")
	malla.surface_set_material(0, mat)
	_guardar(malla, DIR + "terreno_malla.res")
	var forma := malla.create_trimesh_shape()
	_guardar(forma, DIR + "terreno_colision.res")
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Terreno"
	raiz.add_child(cuerpo)
	var mi := MeshInstance3D.new()
	mi.name = "Malla"
	mi.mesh = malla
	cuerpo.add_child(mi)
	var col := CollisionShape3D.new()
	col.name = "Colision"
	col.shape = forma
	cuerpo.add_child(col)
	print("terreno: ", nx, "x", nz, " vertices=", verts.size())


# ================================================================ Decoración

func _mat_color() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	return m


## Agrega una malla primitiva (transformada y coloreada) a un SurfaceTool. Devuelve los vértices agregados.
func _agregar(st: SurfaceTool, base: int, prim: PrimitiveMesh, xf: Transform3D, color: Color) -> int:
	var arr := prim.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in v.size():
		st.set_color(color)
		st.set_normal((xf.basis * n[i]).normalized())
		st.add_vertex(xf * v[i])
	for k in idx:
		st.add_index(base + k)
	return v.size()


func _esfera(r: float, alto: float, seg := 12, anillos := 6) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = alto
	s.radial_segments = seg
	s.rings = anillos
	return s


func _cilindro(r_arriba: float, r_abajo: float, alto: float, seg := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_arriba
	c.bottom_radius = r_abajo
	c.height = alto
	c.radial_segments = seg
	c.rings = 1
	return c


func _malla_compuesta(partes: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for p in partes:
		base += _agregar(st, base, p[0], p[1], p[2])
	var m := st.commit()
	m.surface_set_material(0, _mat_color())
	return m


func _arbol_redondo() -> ArrayMesh:
	var tronco := Color(0.45, 0.3, 0.18)
	return _malla_compuesta([
		[_cilindro(0.3, 0.45, 4.0, 8), Transform3D(Basis(), Vector3(0, 2.0, 0)), tronco],
		[_esfera(2.4, 4.4), Transform3D(Basis(), Vector3(0, 5.2, 0)), Color(0.28, 0.6, 0.22)],
		[_esfera(1.8, 3.3), Transform3D(Basis(), Vector3(1.4, 4.5, 0.6)), Color(0.34, 0.68, 0.26)],
		[_esfera(1.7, 3.1), Transform3D(Basis(), Vector3(-1.3, 4.7, -0.5)), Color(0.24, 0.54, 0.2)],
	])


func _pino() -> ArrayMesh:
	var verde := Color(0.15, 0.42, 0.24)
	return _malla_compuesta([
		[_cilindro(0.22, 0.32, 2.6, 8), Transform3D(Basis(), Vector3(0, 1.3, 0)), Color(0.4, 0.27, 0.16)],
		[_cilindro(0.0, 2.3, 3.2, 10), Transform3D(Basis(), Vector3(0, 3.4, 0)), verde],
		[_cilindro(0.0, 1.8, 2.8, 10), Transform3D(Basis(), Vector3(0, 5.0, 0)), verde.lightened(0.08)],
		[_cilindro(0.0, 1.2, 2.3, 10), Transform3D(Basis(), Vector3(0, 6.4, 0)), verde.lightened(0.15)],
	])


func _arbusto() -> ArrayMesh:
	return _malla_compuesta([
		[_esfera(1.0, 1.5, 10, 5), Transform3D(Basis(), Vector3(0, 0.5, 0)), Color(0.3, 0.6, 0.24)],
		[_esfera(0.8, 1.2, 10, 5), Transform3D(Basis(), Vector3(0.7, 0.4, 0.3)), Color(0.36, 0.66, 0.28)],
		[_esfera(0.7, 1.0, 10, 5), Transform3D(Basis(), Vector3(-0.6, 0.35, -0.2)), Color(0.26, 0.55, 0.22)],
	])


func _girasol() -> ArrayMesh:
	var b := Basis(Vector3.RIGHT, PI * 0.5)   # el disco mira hacia +z
	return _malla_compuesta([
		[_cilindro(0.08, 0.12, 3.4, 6), Transform3D(Basis(), Vector3(0, 1.7, 0)), Color(0.3, 0.55, 0.2)],
		[_esfera(0.95, 0.3, 14, 4), Transform3D(b, Vector3(0, 3.5, 0.05)), Color(1.0, 0.82, 0.15)],
		[_esfera(0.45, 0.32, 12, 4), Transform3D(b, Vector3(0, 3.5, 0.12)), Color(0.38, 0.22, 0.1)],
	])


func _multi(nombre: String, malla: Mesh, xfs: Array, colores: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, colores[i])
	_guardar(mm, DIR + "deco_" + nombre + ".res")
	var inst := MultiMeshInstance3D.new()
	inst.name = nombre.capitalize()
	inst.multimesh = mm
	_nodo("Decoracion").add_child(inst)
	print("deco ", nombre, ": ", xfs.size())


## Busca puntos válidos al azar. filtro(x, z, d) -> bool, con d = distancia lateral al camino.
func _puntos(cantidad: int, filtro: Callable, intentos_max := 30) -> Array:
	var res := []
	for i in cantidad:
		for k in intentos_max:
			var x := rng.randf_range(X_MIN + 6.0, X_MAX - 6.0)
			var z := rng.randf_range(Z_MIN + 10.0, Z_MAX - 25.0)
			var c := _ruta(z)
			var d := absf(x - c.x)
			if _hueco(z) != "" and d < 220.0:
				continue
			if not filtro.call(x, z, d):
				continue
			var h := altura(x, z)
			if h < c.y - 4.0 or _pendiente(x, z) > 0.7:
				continue
			res.append(Vector3(x, h, z))
			break
	return res


func _decoracion() -> void:
	var nodo := Node3D.new()
	nodo.name = "Decoracion"
	raiz.add_child(nodo)
	var xfs := []
	var cols := []
	# Árboles redondos en las colinas
	for p in _puntos(640, func(x, z, d): return d > ANCHO + 7.0):
		var s := rng.randf_range(0.8, 1.9)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3(0, 0.3, 0)))
		cols.append(Color.WHITE.lerp(Color(0.85, 1.0, 0.7), rng.randf()))
	_multi("arboles", _arbol_redondo(), xfs, cols)
	xfs = []; cols = []
	for p in _puntos(300, func(x, z, d): return d > ANCHO + 30.0):
		var s := rng.randf_range(0.9, 2.2)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)), p - Vector3(0, 0.2, 0)))
		cols.append(Color.WHITE.lerp(Color(0.8, 0.95, 0.85), rng.randf()))
	_multi("pinos", _pino(), xfs, cols)
	xfs = []; cols = []
	for p in _puntos(1120, func(x, z, d): return d > ANCHO + 0.5 and d < ANCHO + 40.0):
		var s := rng.randf_range(0.7, 1.6)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
		cols.append(Color.WHITE.lerp(Color(0.8, 1.0, 0.75), rng.randf()))
	_multi("arbustos", _arbusto(), xfs, cols)
	xfs = []; cols = []
	var tonos := [Color(1, 1, 1), Color(1.0, 0.92, 0.3), Color(1.0, 0.6, 0.75), Color(0.75, 0.6, 1.0), Color(1.0, 0.55, 0.3)]
	for p in _puntos(9800, func(x, z, d): return d < ANCHO + 45.0 and sendero(x, z) < 0.05):
		var s := rng.randf_range(0.7, 1.3)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.6, s)), p + Vector3(0, 0.12, 0)))
		cols.append(tonos[rng.randi() % tonos.size()])
	_multi("flores", _esfera(0.2, 0.12, 6, 2), xfs, cols)
	xfs = []; cols = []
	for p in _puntos(420, func(x, z, d): return d > ANCHO + 2.0):
		var s := rng.randf_range(0.6, 2.6)
		xfs.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)).scaled(Vector3(s * rng.randf_range(0.9, 1.5), s * rng.randf_range(0.5, 0.9), s)), p))
		cols.append(Color(0.62, 0.62, 0.6).lerp(Color(0.78, 0.76, 0.7), rng.randf()))
	var roca := _esfera(1.0, 2.0, 7, 4)
	var mroca := ArrayMesh.new()
	mroca.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, roca.get_mesh_arrays())
	mroca.surface_set_material(0, _mat_color())
	_multi("rocas", mroca, xfs, cols)
	xfs = []; cols = []
	for p in _puntos(70, func(x, z, d): return d > ANCHO - 1.0 and d < ANCHO + 7.0):
		var s := rng.randf_range(0.9, 1.4)
		var c := _ruta(p.z)
		var hacia := Vector3(c.x - p.x, 0, 3.0).normalized()   # miran hacia el camino
		xfs.append(Transform3D(Basis.looking_at(-hacia).scaled(Vector3.ONE * s), p))
		cols.append(Color.WHITE)
	_multi("girasoles", _girasol(), xfs, cols)
	# Montañas lejanas (fuera del terreno)
	xfs = []; cols = []
	for i in 40:
		var lado := -1.0 if i % 2 == 0 else 1.0
		var z := Z_MAX - 60.0 - float(i / 2) * 150.0 + rng.randf_range(-40, 40)
		var x := lado * rng.randf_range(300.0, 420.0)
		var r := rng.randf_range(90.0, 170.0)
		var hgt := rng.randf_range(110.0, 230.0)
		xfs.append(Transform3D(Basis().scaled(Vector3(r, hgt, r)), Vector3(x, -40.0 + hgt * 0.5, z)))
		cols.append(Color(0.48, 0.62, 0.7).lerp(Color(0.6, 0.72, 0.78), rng.randf()))
	var monte := ArrayMesh.new()
	monte.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _cilindro(0.08, 1.0, 1.0, 9).get_mesh_arrays())
	monte.surface_set_material(0, _mat_color())
	_multi("montanas", monte, xfs, cols)


# ================================================================ Desafíos

func _nodo(nombre: String) -> Node3D:
	var n := raiz.get_node_or_null(nombre) as Node3D
	if n == null:
		n = Node3D.new()
		n.name = nombre
		raiz.add_child(n)
	return n


func _mat(color: Color, rugosidad := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	return m


func _caja(padre: Node3D, nombre: String, centro: Vector3, tam: Vector3, mat: Material, grupo := "", colision := true) -> CSGBox3D:
	var c := CSGBox3D.new()
	c.name = nombre
	c.size = tam
	c.position = centro
	c.material = mat
	c.use_collision = colision
	if grupo != "":
		c.add_to_group(grupo, true)
	padre.add_child(c, true)
	return c


func _cilindro_csg(padre: Node3D, nombre: String, base_y: float, tope_y: float, x: float, z: float, radio: float, mat: Material) -> CSGCylinder3D:
	var c := CSGCylinder3D.new()
	c.name = nombre
	c.radius = radio
	c.height = tope_y - base_y
	c.sides = 24
	c.position = Vector3(x, (base_y + tope_y) * 0.5, z)
	c.material = mat
	c.use_collision = true
	padre.add_child(c, true)
	return c


func _cartel(texto: String, pos: Vector3, tam := 48) -> void:
	var l := Label3D.new()
	l.name = "Cartel"
	l.text = texto
	l.font_size = tam
	l.pixel_size = 0.012
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	_nodo("Carteles").add_child(l, true)


func _agua(nombre: String, centro: Vector3, tam: Vector2) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var pm := PlaneMesh.new()
	pm.size = tam
	pm.subdivide_width = int(tam.x / 4.0)
	pm.subdivide_depth = int(tam.y / 4.0)
	var mat := ShaderMaterial.new()
	mat.shader = load(DIR + "agua.gdshader")
	pm.material = mat
	mi.mesh = pm
	mi.position = centro
	_nodo("Agua").add_child(mi)
	var zona := Area3D.new()
	zona.name = nombre + "_Muerte"
	zona.set_script(load("res://zona_muerte.gd"))
	zona.set("tamano", Vector3(tam.x, 3.0, tam.y))
	zona.position = centro - Vector3(0, 1.0, 0)
	_nodo("Agua").add_child(zona)


func _desafios() -> void:
	var d := _nodo("Desafios")
	var madera := _mat(Color(0.5, 0.33, 0.2))
	var piedra := _mat(Color(0.56, 0.54, 0.5))
	var roca_escalar := _mat_shader("roca_escalable.gdshader")
	var muro_carrera := _mat_shader("muro_carrera.gdshader", {"y_inicio": 3.0, "y_fin": -7.8, "z_inicio": -993.0, "z_fin": -1009.0})
	var muro_jalon := _mat_shader("muro_jalon.gdshader", {"base_y": -12.0, "tope_y": 3.0})
	var muro_jalon2 := _mat_shader("muro_jalon.gdshader", {"base_y": -10.0, "tope_y": 1.0})
	var nenufar := _mat(Color(0.22, 0.55, 0.25))
	# Las cajas de jalón quedan invisibles: la flor decorada (hija) es lo que se ve
	var flor_jalon := StandardMaterial3D.new()
	flor_jalon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flor_jalon.albedo_color = Color(1, 1, 1, 0)
	var enganche := _mat(Color(0.42, 0.28, 0.16))

	# --- Arco de salida
	var c0 := _ruta(-4.0)
	_caja(d, "ArcoSalidaIzq", Vector3(c0.x - 8.0, c0.y + 3.5, -4.0), Vector3(1.0, 7.0, 1.0), madera)
	_caja(d, "ArcoSalidaDer", Vector3(c0.x + 8.0, c0.y + 3.5, -4.0), Vector3(1.0, 7.0, 1.0), madera)
	_caja(d, "ArcoSalidaTablon", Vector3(c0.x, c0.y + 7.4, -4.0), Vector3(18.0, 1.4, 0.6), madera)
	_cartel("PRADERA BROTE", Vector3(c0.x, c0.y + 10.0, -4.0), 110)

	# --- Cañón del río: dos pilares de piedra con ramas entre ellos (para columpiarse)
	for zc in [-590.0, -606.0]:
		var c := _ruta(zc)
		_cilindro_csg(d, "PilarIzq", -40.0, c.y + 13.0, c.x - 12.0, zc, 2.4, piedra)
		_cilindro_csg(d, "PilarDer", -40.0, c.y + 13.0, c.x + 12.0, zc, 2.4, piedra)
		_decorar_rama(_caja(d, "RamaColumpio", Vector3(c.x, c.y + 12.0, zc), Vector3(24.0, 1.2, 1.2), enganche, "enganche_lengua"))
		# Copas de árbol sobre los pilares (decoración)
		for lado in [-1.0, 1.0]:
			var copa := CSGSphere3D.new()
			copa.name = "Copa"
			copa.radius = 3.6
			copa.position = Vector3(c.x + lado * 12.0, c.y + 15.0, zc)
			copa.material = _mat(Color(0.3, 0.62, 0.24))
			d.add_child(copa, true)
	var cr := _ruta(-597.0)
	_agua("Rio", Vector3(cr.x, -26.0, -597.5), Vector2(440.0, 46.0))
	_cartel("Mantén E en el aire para\ncolumpiarte de las ramas", Vector3(_ruta(-562.0).x, _ruta(-562.0).y + 4.0, -562.0))

	# --- Lago: nenúfares gigantes y una roca (el hueco grande pide el impulso aéreo)
	# Huecos de ~5 m entre nenúfares; el de la roca al cuarto nenúfar es de 13 m (impulso aéreo).
	var plataformas := [[-729.0, -3.5, 5.5, nenufar], [-745.0, -3.5, 5.5, nenufar], [-760.5, -2.0, 5.0, piedra],
		[-784.0, -5.5, 5.5, nenufar], [-799.5, -4.5, 5.5, nenufar], [-815.0, -3.5, 5.5, nenufar]]
	for p in plataformas:
		var c := _ruta(p[0])
		_cilindro_csg(d, "Nenufar" if p[3] == nenufar else "RocaLago", -12.0, p[1], c.x, p[0], p[2], p[3])
	var cl := _ruta(-776.0)
	_agua("Lago", Vector3(cl.x + 70.0, -6.5, -771.5), Vector2(260.0, 124.0))
	_cartel("Salta de nenúfar en nenúfar\n(el hueco grande: impulso aéreo)", Vector3(_ruta(-710.0).x, 2.0, -710.0))

	# --- Acantilado de roca para escalar (sube 16 m). Su cara (z -898.5) queda delante del talud del terreno.
	var ca := _ruta(-899.0)
	_caja(d, "AcantiladoEscalable", Vector3(ca.x, 4.0, -900.5), Vector3(30.0, 20.0, 4.0), roca_escalar, "pared_escalable")
	_cartel("Escala la roca", Vector3(ca.x, 2.0, -888.0))

	# --- Bajada empinada y carrera de pared sobre el abismo (z -1010..-1045)
	var cw := _ruta(-1010.0)
	_caja(d, "MuroCarrera", Vector3(cw.x - 7.0, -27.0, -1018.5), Vector3(2.0, 66.0, 51.0), muro_carrera)
	_cartel("¡Baja a toda velocidad, pégate al muro\nde la izquierda y salta para correr por él!", Vector3(_ruta(-972.0).x, 12.0, -972.0))

	# --- Muro con flores de jalón junto a una cascada (z -1120, sube 11 m)
	var cj := _ruta(-1119.0)
	_caja(d, "MuroJalon", Vector3(cj.x, -4.5, -1119.5), Vector3(28.0, 15.0, 4.0), muro_jalon)
	_decorar_flor(_caja(d, "FlorJalonIzq", Vector3(cj.x - 3.0, 2.0, -1117.48), Vector3(2.0, 2.0, 0.04), flor_jalon, "jalon_lengua", false))
	_decorar_flor(_caja(d, "FlorJalonDer", Vector3(cj.x + 3.0, 2.0, -1117.48), Vector3(2.0, 2.0, 0.04), flor_jalon, "jalon_lengua", false))
	var cascada := MeshInstance3D.new()
	cascada.name = "Cascada"
	var qm := QuadMesh.new()
	qm.size = Vector2(9.0, 14.0)
	var mc := ShaderMaterial.new()
	mc.shader = load(DIR + "cascada.gdshader")
	qm.material = mc
	cascada.mesh = qm
	cascada.position = Vector3(cj.x + 19.0, -2.0, -1117.1)
	d.add_child(cascada)
	_cartel("Usa la lengua en las flores rosadas", Vector3(cj.x, -3.0, -1106.0))

	# --- Puente de troncos: tres plataformas de madera sobre postes (huecos de 6 m)
	var tronco := _mat(Color(0.55, 0.36, 0.2))
	for pl in [[-1769.5, -26.0], [-1782.5, -25.0], [-1795.5, -26.0]]:
		var c := _ruta(pl[0])
		_caja(d, "Tablado", Vector3(c.x, pl[1] - 0.5, pl[0]), Vector3(9.0, 1.0, 7.0), tronco)
		for lx in [-3.5, 3.5]:
			_cilindro_csg(d, "Poste", -70.0, pl[1] - 1.0, c.x + lx, pl[0], 0.45, madera)
	_cartel("Puente de troncos", Vector3(_ruta(-1750.0).x, -21.0, -1750.0))

	# --- Gran cañón: tres ramas entre pilares (columpio encadenado)
	for zc in [-1864.0, -1880.0, -1896.0]:
		var c := _ruta(zc)
		_cilindro_csg(d, "PilarIzq", -40.0, c.y + 13.0, c.x - 12.0, zc, 2.4, piedra)
		_cilindro_csg(d, "PilarDer", -40.0, c.y + 13.0, c.x + 12.0, zc, 2.4, piedra)
		_decorar_rama(_caja(d, "RamaColumpio", Vector3(c.x, c.y + 12.0, zc), Vector3(24.0, 1.2, 1.2), enganche, "enganche_lengua"))
		for lado in [-1.0, 1.0]:
			var copa := CSGSphere3D.new()
			copa.name = "Copa"
			copa.radius = 3.6
			copa.position = Vector3(c.x + lado * 12.0, c.y + 15.0, zc)
			copa.material = _mat(Color(0.3, 0.62, 0.24))
			d.add_child(copa, true)
	_agua("Rio2", Vector3(_ruta(-1880.0).x, -36.0, -1880.0), Vector2(440.0, 62.0))
	_cartel("Tres ramas seguidas:\nsuelta E en la subida y vuelve a mantenerla", Vector3(_ruta(-1838.0).x, -20.0, -1838.0))

	# --- Acantilado escalable (14 m) y, encima, muro con flores de jalón (11 m)
	var ca2 := _ruta(-1963.0)
	_caja(d, "AcantiladoEscalable2", Vector3(ca2.x, -19.0, -1965.5), Vector3(30.0, 18.0, 4.0), roca_escalar, "pared_escalable")
	var cj2 := _ruta(-1993.0)
	_caja(d, "MuroJalon2", Vector3(cj2.x, -4.5, -1994.5), Vector3(28.0, 11.0, 4.0), muro_jalon2)
	_decorar_flor(_caja(d, "FlorJalon2Izq", Vector3(cj2.x - 3.0, 0.0, -1992.48), Vector3(2.0, 2.0, 0.04), flor_jalon, "jalon_lengua", false))
	_decorar_flor(_caja(d, "FlorJalon2Der", Vector3(cj2.x + 3.0, 0.0, -1992.48), Vector3(2.0, 2.0, 0.04), flor_jalon, "jalon_lengua", false))
	_cartel("Escala y luego usa la lengua", Vector3(ca2.x, -20.0, -1950.0))

	# --- Hueco tras la gran bajada
	_cartel("¡Salta y usa el impulso aéreo!", Vector3(_ruta(-2135.0).x, -25.0, -2135.0))

# ================================================================ Decoración de los puntos de habilidad

func _mat_shader(archivo: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + archivo)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _mat_brillo(c: Color, brillo: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = c * brillo
	return m


## Ramas para columpiarse: anillos dorados brillantes y lianas con hojas colgando.
func _decorar_rama(rama: CSGBox3D) -> void:
	var largo := rama.size.x
	var anillo := TorusMesh.new()
	anillo.inner_radius = 0.75
	anillo.outer_radius = 1.2
	anillo.rings = 20
	var dorado := _mat_brillo(Color(1.0, 0.8, 0.2), 0.8)
	var n := 6
	for i in n:
		var a := MeshInstance3D.new()
		a.name = "Anillo"
		a.mesh = anillo
		a.material_override = dorado
		a.rotation.z = PI * 0.5
		a.position.x = -largo * 0.5 + 2.0 + (largo - 4.0) * i / float(n - 1)
		rama.add_child(a, true)
	var liana := CylinderMesh.new()
	liana.top_radius = 0.06
	liana.bottom_radius = 0.06
	liana.height = 2.4
	var hoja := SphereMesh.new()
	hoja.radius = 0.35
	hoja.height = 0.4
	var verde := _mat(Color(0.25, 0.6, 0.22))
	var verde_claro := _mat(Color(0.45, 0.78, 0.3))
	for i in 5:
		var x := -largo * 0.5 + 3.0 + (largo - 6.0) * (i + 0.5) / 5.0
		var l := MeshInstance3D.new()
		l.name = "Liana"
		l.mesh = liana
		l.material_override = verde
		l.position = Vector3(x, -1.6 - 0.3 * (i % 2), 0)
		rama.add_child(l, true)
		var h := MeshInstance3D.new()
		h.name = "Hoja"
		h.mesh = hoja
		h.material_override = verde_claro
		h.position = Vector3(x, -2.9 - 0.3 * (i % 2), 0)
		rama.add_child(h, true)


## Flores de jalón: pétalos rosados alrededor de un centro dorado, con un halo verde claro detrás.
func _decorar_flor(caja: CSGBox3D) -> void:
	var flor := Node3D.new()
	flor.name = "Flor"
	flor.position.z = 0.08
	caja.add_child(flor)
	var halo := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 1.75
	hm.bottom_radius = 1.75
	hm.height = 0.04
	halo.mesh = hm
	halo.material_override = _mat_brillo(Color(0.6, 1.0, 0.45), 0.6)
	halo.rotation.x = PI * 0.5
	halo.position.z = -0.04
	flor.add_child(halo)
	var petalo := SphereMesh.new()
	petalo.radius = 0.5
	petalo.height = 1.0
	var rosa := _mat_brillo(Color(1.0, 0.45, 0.72), 0.35)
	for i in 8:
		var a := TAU * i / 8.0
		var m := MeshInstance3D.new()
		m.mesh = petalo
		m.material_override = rosa
		m.position = Vector3(cos(a), sin(a), 0) * 0.95
		m.rotation = Vector3(0, 0, a - PI * 0.5)   # el eje Y del pétalo apunta hacia afuera
		m.scale = Vector3(0.75, 1.0, 0.3)
		flor.add_child(m)
	var centro := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.6
	cm.height = 0.25
	centro.mesh = cm
	centro.material_override = _mat_brillo(Color(1.0, 0.8, 0.15), 0.9)
	centro.rotation.x = PI * 0.5
	centro.position.z = 0.12
	flor.add_child(centro)


# ================================================================ Obstáculos y objetos en los tramos de carrera

## Dirección del camino (hacia donde avanza el jugador) en esa z.
func _tangente(z: float) -> Vector3:
	var a := _ruta(z + 3.0)
	var b := _ruta(z - 3.0)
	return Vector3(b.x - a.x, 0.0, -6.0).normalized()


## Punto del camino en z, desplazado dx metros a la derecha, a la altura del terreno.
func _punto(z: float, dx := 0.0) -> Vector3:
	var c := _ruta(z)
	var der := _tangente(z).cross(Vector3.UP)
	var p := Vector3(c.x, 0.0, z) + der * dx
	p.y = altura(p.x, p.z)
	return p


## Transform en el camino mirando hacia donde avanza el jugador (-Z local = adelante).
func _en_camino(z: float, dx := 0.0) -> Transform3D:
	return Transform3D(Basis.looking_at(_tangente(z), Vector3.UP), _punto(z, dx))


func _objeto(script: String, nombre: String, xf: Transform3D, props := {}, clase := "Area3D") -> Node3D:
	var n: Node3D = ClassDB.instantiate(clase)
	n.name = nombre
	n.set_script(load(script))
	n.transform = xf
	for k in props:
		n.set(k, props[k])
	_nodo("Obstaculos").add_child(n, true)
	return n


func _zarza(z: float, dx: float, tam := 1.0) -> void:
	_objeto("res://objetos/zarza.gd", "Zarza", _en_camino(z, dx), {"tamano": tam})


func _acelerador(z: float, dx := 0.0) -> void:
	_objeto("res://objetos/acelerador.gd", "Acelerador", _apoyado(z, dx, 6.0, 3.2))


## Transform apoyado sobre el terreno (inclinado según la pendiente) para objetos planos de
## largo x ancho: mira hacia donde avanza el jugador y no se hunde en ninguna esquina.
func _apoyado(z: float, dx: float, largo: float, ancho: float) -> Transform3D:
	var t := _tangente(z)
	var der := t.cross(Vector3.UP).normalized()
	var c := _punto(z, dx)
	var fr := _punto(z, dx) + t * largo * 0.5
	var at := _punto(z, dx) - t * largo * 0.5
	fr.y = altura(fr.x, fr.z)
	at.y = altura(at.x, at.z)
	var iz := c - der * ancho * 0.5
	var de := c + der * ancho * 0.5
	iz.y = altura(iz.x, iz.z)
	de.y = altura(de.x, de.z)
	var adelante := (fr - at).normalized()
	var lado := (de - iz).normalized()
	var arriba := lado.cross(adelante).normalized()
	if arriba.y < 0.0:
		arriba = -arriba
	var b := Basis(lado, arriba, -adelante).orthonormalized()
	# Altura: la del plano que pasa por las esquinas, subida lo necesario para que ningún punto quede bajo tierra
	var origen := (fr + at + iz + de) * 0.25
	var subir := 0.0
	for k in 9:
		var u := (k % 3 - 1) * 0.5
		var v := (k / 3 - 1) * 0.5
		var q := origen + b.x * u * ancho + (-b.z) * v * largo
		subir = maxf(subir, altura(q.x, q.z) - q.y)
	origen += arriba * (subir + 0.04)
	return Transform3D(b, origen)


## Troncos que ruedan por el camino desde z_desde hasta z_hasta (cuesta abajo, hacia el jugador).
func _troncos(z_desde: float, z_hasta: float, carriles: Array, vel := 8.0) -> void:
	for i in carriles.size():
		var a := _punto(z_desde, carriles[i])
		var b := _punto(z_hasta, carriles[i])
		var xf := Transform3D(Basis(), a + Vector3.UP)
		_objeto("res://objetos/tronco_rodante.gd", "Tronco", xf,
			{"recorrido": b - a, "velocidad": vel, "desfase": float(i) / carriles.size(), "largo": 5.0}, "Node3D")


## Troncos cortos que cruzan el camino de lado a lado.
func _troncos_cruzando(z: float, vel := 7.0, cantidad := 2) -> void:
	for i in cantidad:
		var lado := 1.0 if i % 2 == 0 else -1.0
		var a := _punto(z - i * 6.0, 15.0 * lado)
		var b := _punto(z - i * 6.0, -15.0 * lado)
		_objeto("res://objetos/tronco_rodante.gd", "TroncoCruzando", Transform3D(Basis(), a + Vector3.UP),
			{"recorrido": b - a, "velocidad": vel, "desfase": 0.25 * i, "largo": 3.2, "radio": 0.7}, "Node3D")


## Empalizada de troncos de lado a lado, con tres hongos delante que lanzan por encima.
func _empalizada(z: float, alto := 5.5) -> void:
	var c := _ruta(z)
	var t := _tangente(z)
	var base := Basis.looking_at(t, Vector3.UP)
	var muro := CSGBox3D.new()
	muro.name = "Empalizada"
	muro.size = Vector3(50.0, alto + 3.0, 1.4)
	muro.use_collision = true
	muro.transform = Transform3D(base, Vector3(c.x, c.y + (alto - 3.0) * 0.5, z))
	muro.material = _mat(Color(0.58, 0.38, 0.22))
	_nodo("Obstaculos").add_child(muro, true)
	# Estacas (decoración)
	var estaca := CylinderMesh.new()
	estaca.top_radius = 0.0
	estaca.bottom_radius = 0.45
	estaca.height = 1.1
	estaca.radial_segments = 8
	var mat_estaca := _mat(Color(0.72, 0.5, 0.3))
	for i in 50:
		var m := MeshInstance3D.new()
		m.mesh = estaca
		m.material_override = mat_estaca
		m.position = Vector3(-24.5 + i, (alto + 3.0) * 0.5 + 0.55, 0)
		muro.add_child(m)
	# Bandas oscuras horizontales
	for yy in [-0.8, 0.8]:
		var banda := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(50.2, 0.35, 1.6)
		banda.mesh = bm
		banda.material_override = _mat(Color(0.35, 0.22, 0.12))
		banda.position.y = yy * alto * 0.35
		muro.add_child(banda)
	# Hongos a 7 m: el lanzamiento es fijo (10 m/s adelante, 22 m/s arriba) y la cima queda sobre la empalizada
	for dx in [-6.0, 0.0, 6.0]:
		var xf := _en_camino(z + 7.0, dx)
		_objeto("res://objetos/hongo_resorte.gd", "Hongo", xf,
			{"direccion": Vector3(0, 22, -10), "fuerza": Vector3(0, 22, -10).length(), "conservar_horizontal": false, "tamano": 1.3})
	_cartel("¡Rebota en los hongos!", Vector3(c.x, c.y + 4.0, z + 16.0))


## Dos balsas que van y vienen de lado sobre un abismo (en fases opuestas).
func _balsas(z_centros: Array) -> void:
	for i in z_centros.size():
		var c := _ruta(z_centros[i])
		var b := _objeto("res://objetos/plataforma_movil.gd", "Balsa", Transform3D(Basis(), Vector3(c.x, c.y, z_centros[i])),
			{"tamano": Vector3(8.0, 1.0, 10.0), "recorrido": Vector3(5.0, 0.0, 0.0), "periodo": 6.0, "desfase": 0.5 * i}, "AnimatableBody3D")
		b.add_to_group("plataforma_movil", true)


func _obstaculos() -> void:
	# Valle de salida
	_acelerador(-22.0)
	_zarza(-72.0, -4.0)
	_zarza(-86.0, 4.0)
	_zarza(-100.0, -1.5)
	_troncos(-172.0, -124.0, [-3.0, 3.0])
	# Colinas hasta el abismo con rampa
	_acelerador(-250.0)
	_empalizada(-292.0)
	_acelerador(-352.0)
	_zarza(-385.0, 3.0)
	_zarza(-398.0, -3.0)
	_zarza(-411.0, 2.5)
	# Antes del río
	_troncos_cruzando(-522.0)
	_zarza(-540.0, -4.5)
	# Abismo con balsas móviles
	_balsas([-663.3, -676.7])
	_cartel("Salta cuando la balsa\npase frente a ti", Vector3(_ruta(-646.0).x, _ruta(-646.0).y + 4.0, -646.0))
	# Antes del acantilado
	_zarza(-852.0, 3.5)
	_zarza(-864.0, -3.5)
	_zarza(-876.0, 1.5)
	# Tras la carrera de pared
	_troncos(-1095.0, -1049.0, [-3.0, 3.0])
	# Meseta tras el primer jalón
	_empalizada(-1165.0)
	_acelerador(-1192.0)
	_zarza(-1225.0, -3.0)
	_zarza(-1240.0, 3.0)
	_zarza(-1262.0, -2.0)
	_troncos_cruzando(-1338.0)
	_zarza(-1390.0, 3.0)
	# Colinas onduladas
	_acelerador(-1566.0)
	_zarza(-1640.0, -3.5)
	_zarza(-1643.0, 3.5)
	_empalizada(-1702.0)
	_zarza(-1730.0, 4.0)
	# Gran bajada
	_acelerador(-2040.0)
	_zarza(-2085.0, -4.0)
	_zarza(-2105.0, 4.0)
	# Tramo final
	_troncos(-2336.0, -2287.0, [-3.0, 3.0])
	_balsas([-2448.3, -2461.7])
	_empalizada(-2510.0)
	_zarza(-2545.0, -3.0)
	_zarza(-2560.0, 3.0)
	_zarza(-2575.0, 0.0)
	_acelerador(-2596.0)

# ================================================================ Puntos de control, meta, jugador

func _controles_y_meta() -> void:
	for z in [-240.0, -440.0, -500.0, -640.0, -845.0, -930.0, -1060.0, -1140.0, -1360.0, -1500.0, -1745.0, -1835.0, -1945.0, -2040.0, -2140.0, -2370.0, -2430.0]:
		var c := _ruta(z)
		var pc := Area3D.new()
		pc.name = "Control"
		pc.set_script(load("res://punto_control.gd"))
		pc.set("tamano", Vector3(30.0, 8.0, 3.0))
		pc.set("posicion_poste", Vector3(ANCHO - 1.5, 0.0, 0.0))
		pc.position = Vector3(c.x, c.y, z)
		_nodo("PuntosControl").add_child(pc, true)
	var cm := _ruta(-2620.0)
	var meta := Area3D.new()
	meta.name = "Meta"
	meta.set_script(load("res://meta.gd"))
	meta.set("ancho", 22.0)
	meta.set("alto", 9.0)
	meta.position = Vector3(cm.x, cm.y, -2620.0)
	raiz.add_child(meta)


func _jugador() -> void:
	var hud: Node = load("res://hud.tscn").instantiate()
	hud.name = "Interfaz"
	hud.set("tiempo_record", 300.0)
	raiz.add_child(hud)
	var pj: Node3D = load("res://personaje.tscn").instantiate()
	pj.name = "Personaje"
	var c := _ruta(8.0)
	pj.position = Vector3(c.x, c.y + 0.5, 8.0)
	pj.set("altura_muerte", -55.0)
	raiz.add_child(pj)


func _entorno() -> void:
	var cielo_mat := ShaderMaterial.new()
	cielo_mat.shader = load(DIR + "cielo_pradera.gdshader")
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.86, 0.97)
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sol.light_energy = 1.15
	sol.light_color = Color(1.0, 0.97, 0.9)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 220.0
	raiz.add_child(sol)


## Guarda un recurso en su propio archivo y hace que la escena lo referencie (no lo incruste).
func _guardar(res: Resource, ruta: String) -> void:
	var err := ResourceSaver.save(res, ruta)
	if err != OK:
		push_error("No se pudo guardar " + ruta)
	res.take_over_path(ruta)


## Todos los nodos creados pertenecen a la raíz (para que se guarden en la escena).
## Las escenas instanciadas (personaje, interfaz) solo se marcan en su nodo raíz.
func _poseer(n: Node) -> void:
	for h in n.get_children():
		h.owner = raiz
		if h.scene_file_path == "":
			_poseer(h)
