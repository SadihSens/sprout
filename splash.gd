extends Control
## Pantalla del logo de la empresa al iniciar el juego: aparece, se mantiene y se desvanece,
## y luego pasa a la pantalla de título. Cualquier tecla, clic o botón del mando la salta.

@export var logo: Texture2D = preload("res://ui/logo_empresa.png")
@export_file("*.tscn") var siguiente_escena := "res://titulo.tscn"
@export var color_fondo := Color(1, 1, 1)
## Ancho del logo como fracción del ancho de la pantalla.
@export_range(0.1, 1.0) var ancho_logo := 0.55
@export var t_entrada := 0.7
@export var t_mantener := 1.6
@export var t_salida := 0.6

var _logo: TextureRect
var _saliendo := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = color_fondo
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_logo = TextureRect.new()
	_logo.texture = logo
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_logo)
	_colocar_logo()
	get_viewport().size_changed.connect(_colocar_logo)
	# Aparece con un pequeño "pop", se mantiene y se desvanece
	_logo.modulate.a = 0.0
	_logo.scale = Vector2(0.85, 0.85)
	var tw := create_tween()
	tw.tween_property(_logo, "modulate:a", 1.0, t_entrada).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_logo, "scale", Vector2.ONE, t_entrada * 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(t_mantener)
	tw.tween_callback(_salir)


func _colocar_logo() -> void:
	var tam := get_viewport_rect().size
	var ancho := tam.x * ancho_logo
	var alto := ancho * float(logo.get_height()) / float(logo.get_width())
	_logo.size = Vector2(ancho, alto)
	_logo.position = (tam - _logo.size) * 0.5
	_logo.pivot_offset = _logo.size * 0.5


func _input(event: InputEvent) -> void:
	var pulsa: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pulsa:
		_salir()


func _salir() -> void:
	if _saliendo:
		return
	_saliendo = true
	var tw := create_tween()
	tw.tween_property(_logo, "modulate:a", 0.0, t_salida)
	tw.tween_callback(func(): get_tree().change_scene_to_file(siguiente_escena))
