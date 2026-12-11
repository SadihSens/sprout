extends Area3D
## Meta del nivel: al cruzarla se detiene el cronómetro y aparece "¡META!" con el tiempo.
## Se dibuja sola (un arco a cuadros). Si el tiempo es mejor que el récord, lo actualiza.

## Ancho y alto del arco (m).
@export var ancho := 14.0
@export var alto := 7.0

var _terminado := false


func _ready() -> void:
	monitoring = true
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ancho, alto, 1.5)
	forma.shape = caja
	forma.position = Vector3(0.0, alto * 0.5, 0.0)
	add_child(forma)
	_construir_arco()
	body_entered.connect(_al_entrar)


func _construir_arco() -> void:
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.95, 0.95, 0.95)
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.08, 0.08, 0.1)
	# Columnas a cuadros
	for lado in [-1.0, 1.0]:
		for i in int(alto):
			var bloque := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.8, 1.0, 0.8)
			bm.material = blanco if (i % 2 == 0) else negro
			bloque.mesh = bm
			bloque.position = Vector3(lado * ancho * 0.5, 0.5 + i, 0.0)
			add_child(bloque)
	# Travesaño a cuadros
	var n := int(ancho)
	for i in n + 1:
		var bloque := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.8, 0.8)
		bm.material = negro if (i % 2 == 0) else blanco
		bloque.mesh = bm
		bloque.position = Vector3(-ancho * 0.5 + i, alto + 0.4, 0.0)
		add_child(bloque)
	var cartel := Label3D.new()
	cartel.text = "META"
	cartel.font_size = 160
	cartel.pixel_size = 0.012
	cartel.outline_size = 36
	cartel.modulate = Color(1.0, 0.85, 0.2)
	cartel.position = Vector3(0.0, alto + 2.0, 0.0)
	cartel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(cartel)


func _al_entrar(cuerpo: Node3D) -> void:
	if _terminado or not cuerpo.is_in_group("jugador"):
		return
	_terminado = true
	var hud := get_tree().get_first_node_in_group("hud")
	var tiempo := -1.0
	if hud:
		hud.detener()
		tiempo = hud.tiempo
		if hud.tiempo_record < 0.0 or tiempo < hud.tiempo_record:
			hud.establecer_record(tiempo)
	_mostrar_mensaje(tiempo)


func _mostrar_mensaje(tiempo: float) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)
	var etiqueta := Label.new()
	var texto := "¡META!"
	if tiempo >= 0.0:
		var m := int(tiempo / 60.0)
		var s := int(tiempo) % 60
		var c := int((tiempo - floorf(tiempo)) * 100.0)
		texto += "\n%02d:%02d.%02d" % [m, s, c]
	texto += "\n\n[Esc] Menú"
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", 72)
	etiqueta.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	etiqueta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	etiqueta.add_theme_constant_override("outline_size", 14)
	etiqueta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(etiqueta)
