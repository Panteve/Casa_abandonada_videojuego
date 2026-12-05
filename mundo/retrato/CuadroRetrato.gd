
class_name CuadroRetrato
extends Area3D

signal fragmento_colocado(id: int)
signal retrato_completado

@export var visuales: Array[Node3D]   # arrastra aquí los 6 nodos, en orden de id

@export_group("Pensamientos")
@export var pensamiento_vacio := "Le faltan pedazos…"
@export var pensamiento_no_sirve := "Esto no va aquí."
@export var pensamiento_repetido := "Ese pedazo ya está puesto."
## %d se reemplaza por los que faltan.
@export var pensamiento_encaja := "¡Encaja! Faltan %d."
@export var pensamiento_completo := "¿Eso fue una puerta? Al fondo del pasillo…"

var piezas_colocadas: Array[bool] = []

func esta_completo() -> bool:
	return not piezas_colocadas.has(false)

func _ready() -> void:
	piezas_colocadas.resize(visuales.size())
	piezas_colocadas.fill(false)
	for v in visuales:
		v.visible = false


func interactuar(interactor: Interactor) -> void:
	if esta_completo():
		Pensamientos.decir(pensamiento_completo)
		return
		
	var item := interactor.item_seleccionado()

	# Comprobar que hay un objeto seleccionado.
	if item == null:
		Pensamientos.decir(pensamiento_vacio)
		return

	# Comprobar que sea un fragmento.
	if item.tipo != "fragmento":
		Pensamientos.decir(pensamiento_no_sirve)
		return

	var id := item.id_fragmento

	if id < 0 or id >= piezas_colocadas.size():
		return

	# Comprobar que la posición no esté ocupada.
	if piezas_colocadas[id]:
		Pensamientos.decir(pensamiento_repetido)
		return

	# Colocar el fragmento.
	piezas_colocadas[id] = true
	visuales[id].visible = true
	Sonidos.reproducir("madera", 10.0)
	# Eliminarlo del inventario.
	interactor.consumir_seleccionado()
	fragmento_colocado.emit(id)



	if esta_completo():
		Pensamientos.decir(pensamiento_completo)
		retrato_completado.emit()
	else:
		Pensamientos.decir(pensamiento_encaja % piezas_colocadas.count(false))
