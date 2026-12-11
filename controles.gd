extends Node
## Autoload: registra las acciones de entrada por código.
## Si luego quieres editarlas en Project Settings > Input Map, define allí una
## acción con el mismo nombre y este script la respetará (no la sobrescribe).


func _ready() -> void:
	# Movimiento (WASD / flechas / stick izquierdo)
	_accion("mover_izq", [_tecla(KEY_A), _tecla(KEY_LEFT), _eje(JOY_AXIS_LEFT_X, -1.0)])
	_accion("mover_der", [_tecla(KEY_D), _tecla(KEY_RIGHT), _eje(JOY_AXIS_LEFT_X, 1.0)])
	_accion("mover_adelante", [_tecla(KEY_W), _tecla(KEY_UP), _eje(JOY_AXIS_LEFT_Y, -1.0)])
	_accion("mover_atras", [_tecla(KEY_S), _tecla(KEY_DOWN), _eje(JOY_AXIS_LEFT_Y, 1.0)])

	# Acciones
	_accion("saltar", [_tecla(KEY_SPACE), _boton(JOY_BUTTON_A)])
	_accion("pisoton", [_tecla(KEY_C), _tecla(KEY_CTRL), _boton(JOY_BUTTON_B)])
	# Lengua: mantener para columpiarse
	_accion("lengua", [_tecla(KEY_E), _raton(MOUSE_BUTTON_RIGHT), _boton(JOY_BUTTON_X)])
	# Menú de pausa
	_accion("pausa", [_tecla(KEY_ESCAPE), _tecla(KEY_P), _boton(JOY_BUTTON_START)])

	# Cámara con stick derecho (el ratón se maneja directo en camara_rig.gd)
	_accion("camara_izq", [_eje(JOY_AXIS_RIGHT_X, -1.0)])
	_accion("camara_der", [_eje(JOY_AXIS_RIGHT_X, 1.0)])
	_accion("camara_arriba", [_eje(JOY_AXIS_RIGHT_Y, -1.0)])
	_accion("camara_abajo", [_eje(JOY_AXIS_RIGHT_Y, 1.0)])


func _accion(nombre: String, eventos: Array, zona_muerta: float = 0.2) -> void:
	if InputMap.has_action(nombre):
		return
	InputMap.add_action(nombre, zona_muerta)
	for e in eventos:
		InputMap.action_add_event(nombre, e)


func _tecla(codigo: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	return e


func _eje(eje: JoyAxis, valor: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = eje
	e.axis_value = valor
	return e


func _raton(boton: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = boton
	return e


func _boton(boton: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = boton
	return e
