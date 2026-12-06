class_name PuertaGabinete
extends StaticBody3D

@export var gabinete: Gabinete


func _ready() -> void:
	gabinete.gabinete_abierto.connect(_on_gabinete_abierto)


func usar(interactor: Interactor) -> void:
	gabinete.intentar_abrir(interactor)


func _on_gabinete_abierto() -> void:
	set_deferred("collision_layer", 0)  # la puerta abierta ya no bloquea el raycast
