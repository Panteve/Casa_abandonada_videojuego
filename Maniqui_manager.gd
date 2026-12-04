class_name ManiquiManager
extends Node3D

@export var maniqui: Node3D
@export var posiciones: Array[Marker3D]

var aparicion_actual: int = 0
var activado: bool = false


func _ready():
	maniqui.hide()
	
# Primera aparición
func primera_aparicion():
	if activado:
		return

	activado = true
	aparicion_actual = 1

	colocar_maniqui()


# Segunda y tercera aparición
func siguiente_aparicion():
	if not activado:
		return

	if aparicion_actual >= 3:
		return

	aparicion_actual += 1

	colocar_maniqui()


# Cambiar la ubicación del maniquí
func colocar_maniqui():
	if aparicion_actual > posiciones.size():
		return

	var posicion = posiciones[aparicion_actual - 1]

	maniqui.global_transform = posicion.global_transform
	maniqui.show()

	print("Maniquí en aparición: ", aparicion_actual)
	
func _input(event):
	if event.is_action_pressed("ui_accept"):
		primera_aparicion()
