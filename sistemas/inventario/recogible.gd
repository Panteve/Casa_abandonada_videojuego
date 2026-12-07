class_name Recogible
extends Area3D

## Se emite justo cuando el jugador lo recoge (lo usa, por ejemplo, el maniquí).
signal recogido

@export var item: Item
	
func interactuar(interactor: Interactor) -> void:
	if item == null:
		return
	if interactor.inventario.agregar(item):
		recoger()


func recoger() -> Item:
	recogido.emit()
	queue_free()
	Sonidos.reproducir("recoger", -15.0)
	return item
