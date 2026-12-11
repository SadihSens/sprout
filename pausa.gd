extends CanvasLayer
## Autoload "Pausa": menú de pausa del juego (Esc, P o Start del mando).
## Solo funciona mientras juegas (hay un jugador con control); en el título y el splash no hace nada.
## Opciones: Continuar, Reiniciar nivel, Opciones y Volver al título.

const MenuUI := preload("res://menu_ui.gd")

@export_file("*.tscn") var escena_titulo := "res://titulo.tscn"
## Sonidos opcionales (moverse entre opciones y aceptar).
@export var sonido_mover: AudioStream
@export var sonido_aceptar: AudioStream

var _fuente: Font
var _fondo: ColorRect
var _caja: VBoxContainer
var _menu: VBoxContainer
var _opciones: PanelContainer
var _sfx_mover: AudioStreamPlayer
var _sfx_aceptar: AudioStreamPlayer
var activa := false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS   # sigue funcionando con el juego pausado
	_fuente = MenuUI.fuente()
	_sfx_mover = _crear_sonido(sonido_mover)
	_sfx_aceptar = _crear_sonido(sonido_aceptar)
	_construir()
	visible = false


func _construir() -> void:
	_fondo = ColorRect.new()
	_fondo.color = Color(0.0, 0.05, 0.02, 0.55)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 18)
	centro.add_child(_caja)
	var titulo := MenuUI.etiqueta("PAUSA", 64, _fuente)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(titulo)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 14)
	_caja.add_child(_menu)
	_menu.add_child(_boton("CONTINUAR", reanudar))
	_menu.add_child(_boton("REINICIAR NIVEL", _reiniciar))
	_menu.add_child(_boton("OPCIONES", _abrir_opciones))
	_menu.add_child(_boton("VOLVER AL TÍTULO", _volver_titulo))
	_opciones = MenuUI.panel_opciones(_fuente, get_node_or_null("/root/Ajustes"), _cerrar_opciones, func(): _sonar(_sfx_mover))
	_opciones.visible = false
	_caja.add_child(_opciones)


func _boton(texto: String, accion: Callable) -> Button:
	return MenuUI.boton(texto, accion, _fuente, 380.0, 62.0, MenuUI.COLOR_BOTON, MenuUI.COLOR_FOCO,
		func(): _sonar(_sfx_mover), func(): _sonar(_sfx_aceptar))


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("pausa"):
		return
	if activa:
		if _opciones.visible:
			_cerrar_opciones()
		else:
			reanudar()
		get_viewport().set_input_as_handled()
	elif _puede_pausar():
		pausar()
		get_viewport().set_input_as_handled()


## Solo se pausa jugando: tiene que haber un jugador con control (en el título Sprout no lo tiene).
func _puede_pausar() -> bool:
	var j := get_tree().get_first_node_in_group("jugador")
	return j != null and j.get("control_activo") == true


func pausar() -> void:
	activa = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_opciones.visible = false
	_menu.visible = true
	(_menu.get_child(0) as Button).grab_focus()


func reanudar() -> void:
	activa = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _reiniciar() -> void:
	activa = false
	visible = false
	get_tree().paused = false
	get_tree().reload_current_scene()


func _volver_titulo() -> void:
	activa = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(escena_titulo)


func _abrir_opciones() -> void:
	_menu.visible = false
	_opciones.visible = true
	(_opciones.get_meta("primero") as Control).grab_focus()


func _cerrar_opciones() -> void:
	_opciones.visible = false
	_menu.visible = true
	(_menu.get_child(2) as Button).grab_focus()


func _crear_sonido(stream: AudioStream) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = stream
	add_child(s)
	return s


func _sonar(s: AudioStreamPlayer) -> void:
	if s and s.stream:
		s.play()
