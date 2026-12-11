extends Node3D
## Pantalla de título: de fondo una islita con Sprout haciendo su idle y la cámara moviéndose
## despacio; encima el logo del juego y el menú (Jugar, Zona libre, Opciones, Salir).
## Se maneja con teclado (flechas + Enter), ratón o mando.

const MenuUI := preload("res://menu_ui.gd")

@export var logo: Texture2D = preload("res://ui/sprout_logo.png")
@export_file("*.tscn") var escena_jugar := "res://niveles/pradera/pradera.tscn"
@export_file("*.tscn") var escena_tutorial := "res://nivel_pruebas.tscn"
@export var texto_pie := "© 2026 Froghop Games"
@export var version := "v0.1"
## Sonidos opcionales del menú (moverse entre opciones y aceptar).
@export var sonido_mover: AudioStream
@export var sonido_aceptar: AudioStream

@export_group("Colores")
@export var color_boton := Color(0.16, 0.55, 0.32)
@export var color_boton_foco := Color(0.55, 0.88, 0.3)

var _camara: Camera3D
var _t := 0.0
var _ui: Control
var _logo: TextureRect
var _menu: VBoxContainer
var _opciones: PanelContainer
var _fundido: ColorRect
var _fuente: Font
var _sfx_mover: AudioStreamPlayer
var _sfx_aceptar: AudioStreamPlayer
var _ocupado := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fuente = _crear_fuente()
	_crear_escenario()
	_crear_interfaz()
	_sfx_mover = _crear_sonido(sonido_mover)
	_sfx_aceptar = _crear_sonido(sonido_aceptar)
	_animar_entrada()


func _process(delta: float) -> void:
	_t += delta
	# La cámara se balancea despacio alrededor de Sprout (siempre de frente)
	var ang := sin(_t * 0.22) * 0.32
	var radio := 5.0
	var objetivo := Vector3(-1.5, 1.05, 0.0)
	_camara.global_position = Vector3(sin(ang) * radio - 0.4, 1.55 + sin(_t * 0.37) * 0.12, -cos(ang) * radio)
	_camara.look_at(objetivo, Vector3.UP)


# ---------------------------------------------------------------- Escenario 3D

func _crear_escenario() -> void:
	var cielo_mat := ProceduralSkyMaterial.new()
	cielo_mat.sky_top_color = Color(0.25, 0.5, 0.85)
	cielo_mat.sky_horizon_color = Color(0.72, 0.84, 0.95)
	cielo_mat.ground_horizon_color = Color(0.72, 0.84, 0.95)
	cielo_mat.ground_bottom_color = Color(0.35, 0.55, 0.75)
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_SKY
	entorno.sky = cielo
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = entorno
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 150, 0)
	sol.shadow_enabled = true
	add_child(sol)
	# Islita de pasto con tierra debajo
	var pasto := CSGCylinder3D.new()
	pasto.radius = 6.0
	pasto.height = 1.0
	pasto.sides = 40
	pasto.position = Vector3(0, -0.5, 0)
	pasto.use_collision = true
	pasto.material = _mat(Color(0.35, 0.68, 0.36))
	add_child(pasto)
	var tierra := CSGCylinder3D.new()
	tierra.radius = 5.8
	tierra.height = 3.0
	tierra.cone = true
	tierra.sides = 40
	tierra.rotation_degrees = Vector3(180, 0, 0)
	tierra.position = Vector3(0, -2.5, 0)
	tierra.material = _mat(Color(0.5, 0.34, 0.2))
	add_child(tierra)
	# Algunas plataformas flotando a lo lejos
	for datos in [[Vector3(-9, 2.5, 14), Vector3(5, 0.8, 5), Color(0.3, 0.5, 0.85)],
			[Vector3(10, 4.0, 18), Vector3(6, 0.8, 4), Color(0.3, 0.5, 0.85)],
			[Vector3(2, 7.0, 26), Vector3(9, 1.0, 1.0), Color(0.62, 0.36, 0.85)],
			[Vector3(-15, -1.5, 8), Vector3(4, 0.8, 4), Color(0.55, 0.38, 0.24)]]:
		var caja := CSGBox3D.new()
		caja.size = datos[1]
		caja.position = datos[0]
		caja.material = _mat(datos[2])
		add_child(caja)
	# Sprout haciendo su idle (sin control del jugador y sin su cámara)
	var pj: Node3D = load("res://personaje.tscn").instantiate()
	var rig := pj.get_node_or_null("CamaraRig")
	if rig:
		rig.process_mode = Node.PROCESS_MODE_DISABLED   # su cámara no se usa aquí
	pj.set("control_activo", false)
	pj.position = Vector3(0, 0.05, 0)
	add_child(pj)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE      # la cámara del personaje lo había capturado
	_camara = Camera3D.new()
	_camara.fov = 50.0
	add_child(_camara)
	_camara.current = true


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


# ---------------------------------------------------------------- Interfaz

func _crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_ui)
	# Logo del juego (arriba a la derecha)
	_logo = TextureRect.new()
	_logo.texture = logo
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_logo)
	# Menú principal
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	_ui.add_child(_menu)
	_menu.add_child(_boton("JUGAR", _jugar))
	_menu.add_child(_boton("TUTORIAL", _tutorial))
	_menu.add_child(_boton("OPCIONES", _abrir_opciones))
	_menu.add_child(_boton("SALIR", _salir))
	# Opciones
	_opciones = _crear_panel_opciones()
	_opciones.visible = false
	_ui.add_child(_opciones)
	# Pie de página
	var pie := _etiqueta(texto_pie + "     " + version, 18)
	pie.modulate = Color(1, 1, 1, 0.85)
	pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_ui.add_child(pie)
	# Fundido a negro (para entrar y salir)
	_fundido = ColorRect.new()
	_fundido.color = Color(0, 0, 0, 1)
	_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fundido)
	_colocar()
	get_viewport().size_changed.connect(_colocar)


## Coloca el logo y el menú según el tamaño de la ventana (a la derecha, Sprout queda a la izquierda).
func _colocar() -> void:
	var tam := get_viewport().get_visible_rect().size
	var ancho := tam.x * 0.42
	var alto := ancho * float(logo.get_height()) / float(logo.get_width())
	_logo.size = Vector2(ancho, alto)
	_logo.position = Vector2(tam.x * 0.53, tam.y * 0.08)
	_logo.pivot_offset = _logo.size * 0.5
	var centro_x := _logo.position.x + ancho * 0.5
	_menu.size = Vector2(360, 0)
	_menu.reset_size()
	_menu.position = Vector2(centro_x - 180, _logo.position.y + alto + tam.y * 0.07)
	_opciones.reset_size()
	_opciones.position = Vector2(centro_x - _opciones.size.x * 0.5, _logo.position.y + alto + tam.y * 0.05)


func _boton(texto: String, accion: Callable) -> Button:
	return MenuUI.boton(texto, accion, _fuente, 360.0, 60.0, color_boton, color_boton_foco,
		func(): _sonar(_sfx_mover), func(): _sonar(_sfx_aceptar), func(): return not _ocupado)


func _etiqueta(texto: String, tamano: int) -> Label:
	return MenuUI.etiqueta(texto, tamano, _fuente)


func _crear_panel_opciones() -> PanelContainer:
	return MenuUI.panel_opciones(_fuente, get_node_or_null("/root/Ajustes"), _cerrar_opciones, func(): _sonar(_sfx_mover))

# ---------------------------------------------------------------- Animaciones y acciones

func _animar_entrada() -> void:
	_logo.scale = Vector2(0.2, 0.2)
	_logo.modulate.a = 0.0
	for b in _menu.get_children():
		(b as Control).modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fundido, "color:a", 0.0, 0.8)
	tw.tween_property(_logo, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(_logo, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for b in _menu.get_children():
		tw.tween_property(b, "modulate:a", 1.0, 0.15)
	tw.tween_callback(func(): (_menu.get_child(0) as Button).grab_focus())


func _jugar() -> void:
	_cambiar_a(escena_jugar)


func _tutorial() -> void:
	_cambiar_a(escena_tutorial)


func _salir() -> void:
	_ocupado = true
	var tw := create_tween()
	tw.tween_property(_fundido, "color:a", 1.0, 0.4)
	tw.tween_callback(func(): get_tree().quit())


func _abrir_opciones() -> void:
	_menu.visible = false
	_opciones.visible = true
	_colocar()
	(_opciones.get_meta("primero") as Control).grab_focus()


func _cerrar_opciones() -> void:
	var ajustes := get_node_or_null("/root/Ajustes")
	if ajustes:
		ajustes.guardar()
	_opciones.visible = false
	_menu.visible = true
	(_menu.get_child(2) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	# Atrás (Esc / B) cierra las opciones
	if _opciones.visible and event.is_action_pressed("ui_cancel"):
		_cerrar_opciones()
		get_viewport().set_input_as_handled()


func _cambiar_a(escena: String) -> void:
	if _ocupado:
		return
	_ocupado = true
	var tw := create_tween()
	tw.tween_property(_fundido, "color:a", 1.0, 0.45)
	tw.tween_callback(func(): get_tree().change_scene_to_file(escena))


func _crear_fuente() -> Font:
	return MenuUI.fuente()


func _crear_sonido(stream: AudioStream) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = stream
	add_child(s)
	return s


func _sonar(s: AudioStreamPlayer) -> void:
	if s and s.stream:
		s.play()
