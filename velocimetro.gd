extends Control
## Velocímetro de arco. Muestra la velocidad horizontal del jugador.
## Marca la velocidad mínima para engancharse a una pared (línea blanca) y se ilumina al superarla.
## Lo crea hud.gd, que le asigna el jugador y la fuente.

@export var factor_unidad := 3.6    # m/s -> km/h
@export var unidad := "km/h"
## false = solo velocidad horizontal (la que usa la carrera de pared); true = velocidad total.
@export var incluir_vertical := false
@export var radio := 110.0
@export var grosor := 20.0

@export_group("Colores")
@export var color_lento := Color(0.2, 0.45, 1.0)
@export var color_correr := Color(0.25, 0.9, 1.0)
@export var color_rapido := Color(1.0, 0.85, 0.2)
@export var color_extremo := Color(1.0, 0.3, 0.2)

var jugador   # script momentum.gd (sin tipo a propósito)
var fuente: Font

var _valor := 0.0
var _tiempo := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(290.0, 290.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if jugador == null:
		return
	_tiempo += delta
	var v: Vector3 = jugador.velocity
	var rapidez := v.length() if incluir_vertical else Vector2(v.x, v.z).length()
	_valor = lerpf(_valor, rapidez, 1.0 - exp(-12.0 * delta))
	queue_redraw()


func _color_para(v: float, v_correr: float, v_pared: float, v_max: float) -> Color:
	if v <= v_correr:
		return color_lento.lerp(color_correr, clampf(v / maxf(v_correr, 0.01), 0.0, 1.0))
	if v <= v_pared:
		return color_correr.lerp(color_rapido, clampf((v - v_correr) / maxf(v_pared - v_correr, 0.01), 0.0, 1.0))
	return color_rapido.lerp(color_extremo, clampf((v - v_pared) / maxf(v_max - v_pared, 0.01), 0.0, 1.0))


func _draw() -> void:
	if jugador == null:
		return
	var f: Font = fuente if fuente else ThemeDB.fallback_font
	var centro := size * 0.5
	var v_max: float = jugador.vel_max_absoluta
	var v_correr: float = jugador.vel_max_correr
	var v_pared: float = jugador.vel_min_pared
	var t := clampf(_valor / v_max, 0.0, 1.0)
	var a0 := deg_to_rad(135.0)          # el arco empieza abajo a la izquierda...
	var barrido := deg_to_rad(270.0)     # ...y da tres cuartos de vuelta en sentido horario

	# Fondo
	draw_circle(centro, radio + grosor * 0.5 + 8.0, Color(0.0, 0.0, 0.0, 0.4))
	draw_arc(centro, radio, a0, a0 + barrido, 96, Color(1.0, 1.0, 1.0, 0.12), grosor, true)

	# Marcas menores
	for i in 11:
		var d := Vector2.from_angle(a0 + barrido * float(i) / 10.0)
		var r_int := radio - grosor * 0.5 - 9.0
		draw_line(centro + d * r_int, centro + d * (r_int + 7.0), Color(1.0, 1.0, 1.0, 0.4), 2.0, true)

	# Relleno según la velocidad
	var color := _color_para(_valor, v_correr, v_pared, v_max)
	if t > 0.003:
		draw_arc(centro, radio, a0, a0 + barrido * t, maxi(8, int(96.0 * t)), color, grosor, true)

	# Línea de velocidad mínima para engancharse a paredes
	var d_pared := Vector2.from_angle(a0 + barrido * clampf(v_pared / v_max, 0.0, 1.0))
	draw_line(centro + d_pared * (radio - grosor * 0.8), centro + d_pared * (radio + grosor * 0.8), Color(1.0, 1.0, 1.0, 0.95), 3.0, true)

	# Brillo cuando se alcanza la velocidad de pared
	var puede_pared := _valor >= v_pared
	if puede_pared:
		var brillo := 0.45 + 0.3 * sin(_tiempo * 9.0)
		draw_arc(centro, radio + grosor * 0.5 + 5.0, a0, a0 + barrido * t, maxi(8, int(96.0 * t)), Color(1.0, 1.0, 1.0, brillo), 3.0, true)

	# Número y unidad
	var texto := str(int(round(_valor * factor_unidad)))
	var pos_num := Vector2(0.0, centro.y + 20.0)
	draw_string_outline(f, pos_num, texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, 64, 8, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(f, pos_num, texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, 64, Color.WHITE)
	var pos_uni := Vector2(0.0, centro.y + 46.0)
	draw_string(f, pos_uni, unidad, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(1.0, 1.0, 1.0, 0.8))

	if puede_pared:
		var pos_tag := Vector2(0.0, centro.y + radio * 0.95)
		draw_string_outline(f, pos_tag, "PARED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, 5, Color(0.0, 0.0, 0.0, 0.85))
		draw_string(f, pos_tag, "PARED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, color)
