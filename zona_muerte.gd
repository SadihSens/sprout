extends Area3D
## Zona de muerte (agua, pinchos...): si el jugador entra, reaparece en el último punto de control.
## La forma se crea sola con el tamaño indicado (centrada en el nodo).

@export var tamano := Vector3(10.0, 2.0, 10.0)


func _ready() -> void:
	monitoring = true
	if get_child_count() == 0:
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = tamano
		forma.shape = caja
		add_child(forma)
	body_entered.connect(_al_entrar)


func _al_entrar(cuerpo: Node3D) -> void:
	if cuerpo.has_method("reaparecer"):
		cuerpo.call_deferred("reaparecer")
