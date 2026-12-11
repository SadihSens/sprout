extends RefCounted
## Piezas de interfaz compartidas por la pantalla de título y el menú de pausa:
## fuente, botones, etiquetas y el panel de opciones (volumen, sensibilidad, pantalla completa).
## Uso: const MenuUI := preload("res://menu_ui.gd")  ->  MenuUI.boton(...)

const COLOR_BOTON := Color(0.16, 0.55, 0.32)
const COLOR_FOCO := Color(0.55, 0.88, 0.3)
const COLOR_TEXTO := Color(1, 1, 1)
const COLOR_BORDE := Color(0.05, 0.2, 0.1)


static func fuente() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Arial Rounded MT Bold", "Segoe UI Black", "Arial Black", "Verdana"])
	f.font_weight = 800
	return f


static func estilo(color: Color, borde := COLOR_BORDE) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = color
	e.set_corner_radius_all(18)
	e.set_border_width_all(4)
	e.border_color = borde
	e.shadow_color = Color(0, 0, 0, 0.35)
	e.shadow_size = 6
	e.shadow_offset = Vector2(0, 4)
	return e


static func etiqueta(texto: String, tamano: int, f: Font) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", COLOR_TEXTO)
	l.add_theme_color_override("font_outline_color", COLOR_BORDE)
	l.add_theme_constant_override("outline_size", 6)
	return l


## Botón redondeado que crece un poco al tener el foco (teclado/mando) o al pasar el ratón.
## al_foco / al_pulsar: callables opcionales (p. ej. para sonidos). puede_pulsar: si devuelve false, no hace nada.
static func boton(texto: String, accion: Callable, f: Font, ancho := 360.0, alto := 64.0,
		color := COLOR_BOTON, color_foco := COLOR_FOCO,
		al_foco := Callable(), al_pulsar := Callable(), puede_pulsar := Callable()) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho, alto)
	b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", int(alto * 0.5))
	for estado in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(estado, COLOR_TEXTO)
	b.add_theme_color_override("font_outline_color", COLOR_BORDE)
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_stylebox_override("normal", estilo(color))
	b.add_theme_stylebox_override("hover", estilo(color_foco))
	b.add_theme_stylebox_override("focus", estilo(color_foco))
	b.add_theme_stylebox_override("pressed", estilo(color_foco.darkened(0.15)))
	b.pivot_offset = b.custom_minimum_size * 0.5
	b.pressed.connect(func():
		if puede_pulsar.is_valid() and not puede_pulsar.call():
			return
		if al_pulsar.is_valid():
			al_pulsar.call()
		accion.call())
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func():
		if al_foco.is_valid():
			al_foco.call()
		b.create_tween().tween_property(b, "scale", Vector2(1.07, 1.07), 0.1))
	b.focus_exited.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	return b


## Panel de opciones conectado al autoload Ajustes. al_volver se llama al pulsar VOLVER
## (guarda los ajustes antes). El primer control con foco queda en la metadata "primero".
static func panel_opciones(f: Font, ajustes: Node, al_volver: Callable, al_foco := Callable()) -> PanelContainer:
	var panel := PanelContainer.new()
	var e := estilo(Color(0.08, 0.25, 0.15, 0.92))
	e.content_margin_left = 28
	e.content_margin_right = 28
	e.content_margin_top = 20
	e.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", e)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	panel.add_child(caja)
	var titulo := etiqueta("OPCIONES", 34, f)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var vol := _deslizador(caja, f, "Volumen", 0.0, 1.0, 0.05, ajustes.volumen if ajustes else 0.8)
	vol.value_changed.connect(func(v):
		if ajustes:
			ajustes.volumen = v
			ajustes.aplicar())
	var sen := _deslizador(caja, f, "Sensibilidad de cámara", 0.25, 2.0, 0.05, ajustes.sensibilidad if ajustes else 1.0)
	sen.value_changed.connect(func(v):
		if ajustes:
			ajustes.sensibilidad = v)
	var pc := CheckButton.new()
	pc.text = "Pantalla completa"
	pc.button_pressed = ajustes.pantalla_completa if ajustes else false
	pc.add_theme_font_override("font", f)
	pc.add_theme_font_size_override("font_size", 24)
	pc.toggled.connect(func(activo):
		if ajustes:
			ajustes.pantalla_completa = activo
			ajustes.aplicar())
	caja.add_child(pc)
	var volver := boton("VOLVER", func():
		if ajustes:
			ajustes.guardar()
		al_volver.call(), f, 300.0, 56.0, COLOR_BOTON, COLOR_FOCO, al_foco)
	caja.add_child(volver)
	panel.set_meta("primero", vol)
	return panel


static func _deslizador(caja: VBoxContainer, f: Font, texto: String, minimo: float, maximo: float, paso: float, valor: float) -> HSlider:
	var fila := VBoxContainer.new()
	fila.add_child(etiqueta(texto, 22, f))
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = paso
	s.value = valor
	s.custom_minimum_size = Vector2(380, 28)
	fila.add_child(s)
	caja.add_child(fila)
	return s
