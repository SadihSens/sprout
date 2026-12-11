extends Node
## Autoload "Ajustes": opciones del jugador (volumen, pantalla completa, sensibilidad de cámara).
## Se guardan en user://ajustes.cfg y se aplican al iniciar el juego.

const RUTA := "user://ajustes.cfg"

## Volumen general (0..1).
var volumen := 0.8
var pantalla_completa := false
## Multiplicador de la sensibilidad de la cámara (ratón y stick).
var sensibilidad := 1.0


func _ready() -> void:
	cargar()
	aplicar()


func cargar() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA) != OK:
		return
	volumen = float(c.get_value("audio", "volumen", volumen))
	pantalla_completa = bool(c.get_value("pantalla", "completa", pantalla_completa))
	sensibilidad = float(c.get_value("control", "sensibilidad", sensibilidad))


func guardar() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "volumen", volumen)
	c.set_value("pantalla", "completa", pantalla_completa)
	c.set_value("control", "sensibilidad", sensibilidad)
	c.save(RUTA)


func aplicar() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volumen, 0.0001)))
	AudioServer.set_bus_mute(bus, volumen <= 0.001)
	var completa := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if pantalla_completa != completa:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED)
