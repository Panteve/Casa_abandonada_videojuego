class_name ManiquiManager
extends Node3D

@export var maniqui: Node3D
@export var posiciones: Array[Marker3D]

var aparicion_actual: int = 1
var activado: bool = false


func _ready():

	colocar_maniqui()


# Segunda y tercera aparición
func siguiente_aparicion():

	if aparicion_actual >= 3:
		return

	aparicion_actual += 1

	colocar_maniqui()


# Cambiar la ubicación del maniquí
func colocar_maniqui():

	var posicion = posiciones[aparicion_actual - 1]

	maniqui.global_transform = posicion.global_transform
	maniqui.show()
