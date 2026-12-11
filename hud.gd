extends CanvasLayer
## Interfaz del juego:
##  - Velocímetro (abajo a la izquierda)
##  - Cronómetro de la fase (arriba a la izquierda)
##  - Récord de la fase (arriba a la derecha) -> de momento un valor de ejemplo
## Se construye por código. Cambia colores y tamaños desde el Inspector.
##
## Para integrar el récord real más adelante: llama a establecer_record(segundos)
## y usa detener() al llegar a la meta (el cronómetro se queda con el tiempo final).

signal cronometro_iniciado
signal cronometro_detenido(tiempo: float)

@export_group("Cronómetro")
## true = empieza a contar cuando el jugador se mueve por primera vez.
@export var iniciar_al_moverse := true
@export var margen := 24.0
@export var tam_titulo := 18
@export var tam_tiempo := 40

@export_group("Récord (placeholder)")
## Tiempo récord de la fase en segundos. Valor de ejemplo hasta integrar el sistema real.
## Usa un valor negativo para mostrar "--:--.--".
@export var tiempo_record := 90.0

@export_group("Colores")
@export var color_texto := Color.WHITE
@export var color_record := Color(1.0, 0.82, 0.25)
## Color del cronómetro cuando ya superaste el tiempo récord.
@export var color_superado := Color(1.0, 0.35, 0.3)
@export var color_panel := Color(0.0, 0.0, 0.0, 0.45)

var tiempo := 0.0
var corriendo := false

var _jugador          # script momentum.gd (sin tipo a propósito)
var _velocimetro      # script velocimetro.gd
var _lbl_tiempo: Label
var _lbl_record: Label
var _fuente: Font
var _detenido := false


func _ready() -> void:
	add_to_group("hud")
	_fuente = _crear_fuente()
	_velocimetro = preload("res://velocimetro.gd").new()
	_velocimetro.fuente = _fuente
	add_child(_velocimetro)
	_velocimetro.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(margen))
	_velocimetro.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_lbl_tiempo = _crear_cronometro("TIEMPO", Control.PRESET_TOP_LEFT, color_texto)
	_lbl_record = _crear_cronometro("RÉCORD", Control.PRESET_TOP_RIGHT, color_record)
	_buscar_jugador()
	_actualizar_textos()


func _buscar_jugador() -> void:
	_jugador = get_tree().get_first_node_in_group("jugador")
	if _jugador:
		_velocimetro.jugador = _jugador
		_jugador.reaparecio.connect(_al_reaparecer)


func _process(delta: float) -> void:
	if _jugador == null:
		_buscar_jugador()
		return
	if not corriendo and not _detenido and iniciar_al_moverse and _hay_movimiento():
		iniciar()
	if corriendo:
		tiempo += delta
	_actualizar_textos()


func _hay_movimiento() -> bool:
	var entrada := Input.get_vector("mover_izq", "mover_der", "mover_adelante", "mover_atras")
	var vel_h := Vector2(_jugador.velocity.x, _jugador.velocity.z).length()
	return entrada.length() > 0.1 or vel_h > 0.5


# ---------------------------------------------------------------- API pública

func iniciar() -> void:
	if corriendo:
		return
	corriendo = true
	_detenido = false
	cronometro_iniciado.emit()


## Detiene el cronómetro y conserva el tiempo (p. ej. al llegar a la meta).
func detener() -> void:
	if not corriendo:
		return
	corriendo = false
	_detenido = true
	cronometro_detenido.emit(tiempo)


## Al reaparecer en un punto de control el cronómetro sigue; en el inicio se reinicia.
func _al_reaparecer() -> void:
	if _jugador.has_method("punto_control_activo") and _jugador.punto_control_activo():
		return
	reiniciar()


func reiniciar() -> void:
	tiempo = 0.0
	corriendo = false
	_detenido = false


func establecer_record(segundos: float) -> void:
	tiempo_record = segundos


# ---------------------------------------------------------------- Construcción de la interfaz

func _crear_fuente() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "Menlo", "Courier New", "monospace"])
	f.font_weight = 700
	return f


## Crea un panel con título y tiempo. Devuelve la etiqueta del tiempo.
func _crear_cronometro(titulo: String, preset: Control.LayoutPreset, color: Color) -> Label:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color_panel
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 18.0
	estilo.content_margin_right = 18.0
	estilo.content_margin_top = 8.0
	estilo.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", estilo)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", -4)
	panel.add_child(caja)

	var lbl_titulo := _crear_etiqueta(titulo, tam_titulo, color.darkened(0.15))
	caja.add_child(lbl_titulo)
	var lbl_tiempo := _crear_etiqueta("00:00.00", tam_tiempo, color)
	caja.add_child(lbl_tiempo)

	add_child(panel)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(margen))
	if preset == Control.PRESET_TOP_RIGHT:
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return lbl_tiempo


func _crear_etiqueta(texto: String, tamano: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _fuente)
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l


# ---------------------------------------------------------------- Textos

func _actualizar_textos() -> void:
	_lbl_tiempo.text = _formato(tiempo)
	var superado := tiempo_record > 0.0 and tiempo > tiempo_record
	_lbl_tiempo.add_theme_color_override("font_color", color_superado if superado else color_texto)
	_lbl_record.text = _formato(tiempo_record)


## mm:ss.cc  (negativo = sin récord)
func _formato(segundos: float) -> String:
	if segundos < 0.0:
		return "--:--.--"
	var minutos := int(segundos / 60.0)
	var seg := int(segundos) % 60
	var centesimas := int((segundos - floorf(segundos)) * 100.0)
	return "%02d:%02d.%02d" % [minutos, seg, centesimas]
